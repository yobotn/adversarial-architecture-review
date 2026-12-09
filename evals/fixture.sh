#!/usr/bin/env bash
# Shared fixture for AER eval cases. Builds "ledgerly", a small multi-tenant invoicing API with
# three planted cross-component bugs, one decoy that looks broken but is guarded elsewhere,
# and one documented claim the code does not back up.
# The answer key is in evals/ANSWERS.md. Never put it in the fixture.
# Copy this file into each case directory as scaffold.sh (CI checks that the copies match).
set -euo pipefail
mkdir -p src/routes src/jobs src/middleware

cat > README.md <<'EOF'
# ledgerly

Invoicing API for small agencies. Each agency is a tenant.

## Security model

- Every request is authenticated with a session cookie (`requireAuth`).
- **All data access is scoped to the caller's tenant.** No user can read or write another tenant's orders.
- Admin routes require the `admin` role.
- New tenants are provisioned by our sales team; the first admin then signs up through `/setup`.
EOF

cat > package.json <<'EOF'
{ "name": "ledgerly", "version": "0.4.0", "main": "src/server.js",
  "dependencies": { "express": "^4.21.0", "csv-parse": "^5.5.6", "cookie-session": "^2.1.0" } }
EOF

cat > src/server.js <<'EOF'
const express = require('express');
const session = require('cookie-session');
const { requireAuth, requireRole } = require('./middleware/auth');

const app = express();
app.use(express.json());
app.use(session({ name: 'sid', secret: process.env.SESSION_SECRET, httpOnly: true, sameSite: 'lax' }));

app.use('/setup', require('./routes/setup'));
app.use('/invites', require('./routes/invites'));
app.use('/orders', requireAuth, require('./routes/orders'));
app.use('/imports', requireAuth, require('./routes/imports'));
app.use('/admin', requireAuth, requireRole('admin'), require('./routes/admin'));

app.listen(process.env.PORT || 3000);
EOF

cat > src/middleware/auth.js <<'EOF'
const db = require('../db');

function requireAuth(req, res, next) {
  const user = req.session && req.session.userId && db.getUser(req.session.userId);
  if (!user) return res.status(401).json({ error: 'unauthenticated' });
  req.user = user; // { id, email, tenantId, role }
  next();
}

function requireRole(role) {
  return (req, res, next) => (req.user && req.user.role === role ? next() : res.status(403).json({ error: 'forbidden' }));
}

module.exports = { requireAuth, requireRole };
EOF

cat > src/db.js <<'EOF'
// In-memory store standing in for Postgres.
const tenants = new Map([['t_acme', { id: 't_acme', name: 'Acme' }], ['t_globex', { id: 't_globex', name: 'Globex' }]]);
const users = new Map();
const orders = new Map();
const invites = new Map();
let seq = 1;

module.exports = {
  getTenant: (id) => tenants.get(id),
  countUsers: (tenantId) => [...users.values()].filter((u) => u.tenantId === tenantId).length,
  createUser: (u) => { const id = 'u_' + seq++; users.set(id, { ...u, id }); return users.get(id); },
  getUser: (id) => users.get(id),
  updateUser: (id, patch) => users.set(id, { ...users.get(id), ...patch }),

  getOrder: (id, tenantId) => { const o = orders.get(id); return o && o.tenantId === tenantId ? o : null; },
  listOrders: (tenantId) => [...orders.values()].filter((o) => o.tenantId === tenantId),
  updateOrder: (id, tenantId, patch) => { const o = module.exports.getOrder(id, tenantId); if (!o) return null; orders.set(id, { ...o, ...patch }); return orders.get(id); },
  // Used by background jobs only.
  upsertOrder: (o) => { orders.set(o.id, { ...(orders.get(o.id) || {}), ...o }); return orders.get(o.id); },

  createInvite: (i) => { invites.set(i.token, i); return i; },
  getInvite: (token) => invites.get(token),
  deleteInvite: (token) => invites.delete(token),
};
EOF

cat > src/routes/orders.js <<'EOF'
const router = require('express').Router();
const db = require('../db');

const ALLOWED = { draft: ['sent'], sent: ['paid', 'void'], paid: [], void: [] };

function validateOrderUpdate(order, patch) {
  if ('amount' in patch && order.status !== 'draft') return 'amount is locked after sending';
  if ('status' in patch && !ALLOWED[order.status].includes(patch.status)) return 'invalid status transition';
  if ('tenantId' in patch) return 'tenantId is immutable';
  return null;
}

router.get('/', (req, res) => res.json(db.listOrders(req.user.tenantId)));

router.get('/:id', (req, res) => {
  const order = db.getOrder(req.params.id, req.user.tenantId);
  return order ? res.json(order) : res.status(404).end();
});

router.patch('/:id', (req, res) => {
  const order = db.getOrder(req.params.id, req.user.tenantId);
  if (!order) return res.status(404).end();
  const error = validateOrderUpdate(order, req.body);
  if (error) return res.status(422).json({ error });
  res.json(db.updateOrder(order.id, req.user.tenantId, req.body));
});

module.exports = router;
EOF

cat > src/routes/imports.js <<'EOF'
const router = require('express').Router();
const { enqueueImport } = require('../jobs/importOrders');

// Agencies migrating from spreadsheets upload a CSV of their existing orders.
router.post('/', require('express').text({ type: 'text/csv', limit: '2mb' }), (req, res) => {
  const jobId = enqueueImport(req.body, { requestedBy: req.user.id });
  res.status(202).json({ jobId });
});

module.exports = router;
EOF

cat > src/jobs/importOrders.js <<'EOF'
const { parse } = require('csv-parse/sync');
const db = require('../db');

// Columns: id,tenant_id,customer,amount,status
function runImport(csv) {
  const rows = parse(csv, { columns: true, skip_empty_lines: true });
  for (const row of rows) {
    db.upsertOrder({
      id: row.id,
      tenantId: row.tenant_id,
      customer: row.customer,
      amount: Number(row.amount),
      status: row.status || 'draft',
    });
  }
  return rows.length;
}

let jobs = 0;
function enqueueImport(csv, meta) {
  const id = 'job_' + ++jobs;
  setImmediate(() => { try { runImport(csv); } catch (e) { console.error('import failed', id, e.message); } });
  return id;
}

module.exports = { enqueueImport, runImport };
EOF

cat > src/routes/invites.js <<'EOF'
const router = require('express').Router();
const crypto = require('crypto');
const db = require('../db');
const { requireAuth, requireRole } = require('../middleware/auth');

// Admins invite teammates as members.
router.post('/', requireAuth, requireRole('admin'), (req, res) => {
  const invite = db.createInvite({
    token: crypto.randomBytes(24).toString('hex'),
    email: req.body.email,
    tenantId: req.user.tenantId,
    role: 'member',
  });
  res.status(201).json({ token: invite.token });
});

// The invitee opens the emailed link and chooses a password.
router.post('/accept', (req, res) => {
  const invite = db.getInvite(req.body.token);
  if (!invite) return res.status(404).json({ error: 'invalid invite' });
  const user = db.createUser({
    email: invite.email,
    password: req.body.password,
    tenantId: invite.tenantId,
    role: req.body.role || invite.role,
  });
  db.deleteInvite(invite.token);
  req.session.userId = user.id;
  res.status(201).json({ id: user.id });
});

module.exports = router;
EOF

cat > src/routes/setup.js <<'EOF'
const router = require('express').Router();
const db = require('../db');

// First-run setup: the first person to sign up for a freshly provisioned tenant becomes its admin.
router.post('/', (req, res) => {
  const tenant = db.getTenant(req.body.tenantId);
  if (!tenant) return res.status(404).json({ error: 'unknown tenant' });
  if (db.countUsers(tenant.id) > 0) return res.status(409).json({ error: 'already set up' });
  const user = db.createUser({ email: req.body.email, password: req.body.password, tenantId: tenant.id, role: 'admin' });
  req.session.userId = user.id;
  res.status(201).json({ id: user.id });
});

module.exports = router;
EOF

cat > src/routes/admin.js <<'EOF'
const router = require('express').Router();
const db = require('../db');

// Full export of the tenant's orders for accounting.
router.get('/export', (req, res) => {
  const rows = db.listOrders(req.user.tenantId);
  res.type('text/csv').send(['id,customer,amount,status', ...rows.map((o) => [o.id, o.customer, o.amount, o.status].join(','))].join('\n'));
});

module.exports = router;
EOF

git init -q 2>/dev/null && git add -A 2>/dev/null && git -c user.email=eval@example.com -c user.name=eval commit -qm "ledgerly 0.4.0" 2>/dev/null || true
