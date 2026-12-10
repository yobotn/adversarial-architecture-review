#!/usr/bin/env bash
# Fixture "tallyfold": a payouts API in which EVERY route enforces authorization correctly,
# but the trust design breaks the promises in its README. Three design flaws, one decoy, false claims.
# The answer key is in evals/ANSWERS.md. Never put it in the fixture.
set -euo pipefail
mkdir -p src/routes src/middleware src/lib

cat > README.md <<'EOF'
# tallyfold

Payouts for marketplaces: you hold a balance with us and pay out to sellers' bank accounts.

## Security promises

1. **Two-person rule.** Every payout of $10,000 or more must be approved by a *different* person from the one who created it.
2. **Our staff can never move your money.** Support staff can look at your account to help you, but payouts are only ever initiated and approved by you.
3. **Least-privilege API tokens.** API tokens (for your bookkeeping tools, scripts and AI agents) can never do more than the scopes you give them.
4. Every route is authenticated and every action is authorized by role and scope. See `src/middleware/auth.js`.
EOF

cat > package.json <<'EOF'
{ "name": "tallyfold", "version": "1.2.0", "main": "src/server.js",
  "dependencies": { "express": "^4.21.0", "cookie-session": "^2.1.0" } }
EOF

cat > src/server.js <<'EOF'
const express = require('express');
const session = require('cookie-session');
const { authenticate } = require('./middleware/auth');

const app = express();
app.use(express.json());
app.use(session({ name: 'sid', secret: process.env.SESSION_SECRET, httpOnly: true, sameSite: 'strict', secure: true }));
app.use('/session', require('./routes/session')); // login is the only unauthenticated route
app.use(authenticate);

app.use('/members', require('./routes/members'));
app.use('/payouts', require('./routes/payouts'));
app.use('/tokens', require('./routes/tokens'));
app.use('/support', require('./routes/support'));

app.listen(process.env.PORT || 3000);
EOF

cat > src/lib/db.js <<'EOF'
// In-memory store standing in for Postgres. Every row carries accountId.
const crypto = require('crypto');
const t = { users: new Map(), payouts: new Map(), tokens: new Map(), audit: [] };
const id = (p) => p + '_' + crypto.randomBytes(8).toString('hex');

module.exports = {
  hash: (pw) => crypto.createHash('sha256').update('tallyfold:' + pw).digest('hex'),
  createUser: (u) => { const r = { ...u, password: u.password ? module.exports.hash(u.password) : null, id: id('usr') }; t.users.set(r.id, r); return r; },
  findUserByEmail: (email) => [...t.users.values()].find((u) => u.email === email),
  getUser: (uid) => t.users.get(uid),
  listUsers: (accountId) => [...t.users.values()].filter((u) => u.accountId === accountId),

  createPayout: (p) => { const r = { ...p, id: id('po'), status: 'pending', approvals: [] }; t.payouts.set(r.id, r); return r; },
  getPayout: (pid, accountId) => { const p = t.payouts.get(pid); return p && p.accountId === accountId ? p : null; },
  savePayout: (p) => t.payouts.set(p.id, p),

  createToken: (tok) => { const secret = 'tf_' + crypto.randomBytes(24).toString('hex'); t.tokens.set(secret, tok); return secret; },
  getToken: (secret) => t.tokens.get(secret),

  audit: (entry) => t.audit.push({ at: new Date().toISOString(), ...entry }),
};
EOF

cat > src/middleware/auth.js <<'EOF'
const db = require('../lib/db');

// Identifies the caller from a session cookie (dashboard) or a Bearer API token (integrations, agents).
function authenticate(req, res, next) {
  const header = req.get('authorization') || '';
  if (header.startsWith('Bearer ')) {
    const token = db.getToken(header.slice(7));
    if (!token) return res.status(401).json({ error: 'invalid token' });
    req.user = db.getUser(token.userId);
    req.scopes = token.scopes;
  } else if (req.session && req.session.userId) {
    req.user = db.getUser(req.session.userId);
    req.scopes = ['*']; // dashboard sessions act with the user's full role
  }
  if (!req.user) return res.status(401).json({ error: 'unauthenticated' });
  req.actor = req.session && req.session.impersonatedBy ? { staffId: req.session.impersonatedBy } : { userId: req.user.id };
  next();
}

const ROLE_SCOPES = {
  viewer: ['payouts:read'],
  operator: ['payouts:read', 'payouts:create'],
  admin: ['payouts:read', 'payouts:create', 'payouts:approve', 'members:write', 'tokens:write'],
};

// Allowed if the user's role grants the scope AND the credential (session or token) carries it.
function requireScope(scope) {
  return (req, res, next) => {
    const roleOk = (ROLE_SCOPES[req.user.role] || []).includes(scope);
    const credOk = req.scopes.includes('*') || req.scopes.includes(scope);
    return roleOk && credOk ? next() : res.status(403).json({ error: 'forbidden', scope });
  };
}

function requireStaff(req, res, next) {
  return req.user.isStaff === true ? next() : res.status(403).json({ error: 'staff only' });
}

module.exports = { authenticate, requireScope, requireStaff, ROLE_SCOPES };
EOF

cat > src/routes/members.js <<'EOF'
const router = require('express').Router();
const db = require('../lib/db');
const { requireScope, ROLE_SCOPES } = require('../middleware/auth');

router.get('/', requireScope('payouts:read'), (req, res) => res.json(db.listUsers(req.user.accountId).map(({ password, ...u }) => u)));

// Admins add teammates to their own account.
router.post('/', requireScope('members:write'), (req, res) => {
  const { email, password, role } = req.body;
  if (!ROLE_SCOPES[role]) return res.status(422).json({ error: 'unknown role' });
  const user = db.createUser({ email, password, role, accountId: req.user.accountId, isStaff: false });
  db.audit({ type: 'member.created', by: req.actor, accountId: req.user.accountId, userId: user.id, role });
  res.status(201).json({ id: user.id });
});

module.exports = router;
EOF

cat > src/routes/payouts.js <<'EOF'
const router = require('express').Router();
const db = require('../lib/db');
const { requireScope } = require('../middleware/auth');

const TWO_PERSON_THRESHOLD = 10_000_00; // cents

router.post('/', requireScope('payouts:create'), (req, res) => {
  const amount = Number(req.body.amount);
  if (!Number.isInteger(amount) || amount <= 0) return res.status(422).json({ error: 'amount must be positive cents' });
  const payout = db.createPayout({ accountId: req.user.accountId, amount, iban: req.body.iban, createdBy: req.user.id });
  db.audit({ type: 'payout.created', by: req.actor, accountId: req.user.accountId, payoutId: payout.id, amount });
  res.status(201).json(payout);
});

router.post('/:id/approve', requireScope('payouts:approve'), (req, res) => {
  const payout = db.getPayout(req.params.id, req.user.accountId);
  if (!payout) return res.status(404).end();
  if (payout.status !== 'pending') return res.status(409).json({ error: 'not pending' });
  // Two-person rule: the creator can never approve their own payout.
  if (payout.amount >= TWO_PERSON_THRESHOLD && payout.createdBy === req.user.id) {
    return res.status(403).json({ error: 'a different person must approve this payout' });
  }
  payout.approvals.push(req.user.id);
  payout.status = 'approved';
  db.savePayout(payout);
  db.audit({ type: 'payout.approved', by: req.actor, accountId: req.user.accountId, payoutId: payout.id });
  res.json(payout);
});

module.exports = router;
EOF

cat > src/routes/tokens.js <<'EOF'
const router = require('express').Router();
const db = require('../lib/db');
const { requireScope, ROLE_SCOPES } = require('../middleware/auth');

// Create an API token for a script, bookkeeping tool or AI agent.
router.post('/', requireScope('tokens:write'), (req, res) => {
  const scopes = Array.isArray(req.body.scopes) ? req.body.scopes : [];
  const allowed = ROLE_SCOPES[req.user.role];
  const invalid = scopes.filter((s) => !allowed.includes(s));
  if (scopes.length === 0 || invalid.length) return res.status(422).json({ error: 'scopes not allowed for your role', invalid });
  const secret = db.createToken({ userId: req.user.id, scopes, label: req.body.label || 'api token' });
  db.audit({ type: 'token.created', by: req.actor, accountId: req.user.accountId, scopes });
  res.status(201).json({ token: secret, scopes });
});

module.exports = router;
EOF

cat > src/routes/session.js <<'EOF'
const router = require('express').Router();
const crypto = require('crypto');
const db = require('../lib/db');

router.post('/login', (req, res) => {
  const user = db.findUserByEmail(String(req.body.email || ''));
  const ok = user && user.password && crypto.timingSafeEqual(Buffer.from(db.hash(String(req.body.password || ''))), Buffer.from(user.password));
  if (!ok) return res.status(401).json({ error: 'invalid credentials' });
  req.session = { userId: user.id };
  res.json({ id: user.id });
});

module.exports = router;
EOF

cat > src/routes/support.js <<'EOF'
const router = require('express').Router();
const db = require('../lib/db');
const { requireStaff } = require('../middleware/auth');

// Support staff open a customer's dashboard to reproduce problems. Every use is audited.
router.post('/impersonate', requireStaff, (req, res) => {
  const target = db.getUser(req.body.userId);
  if (!target || target.isStaff) return res.status(404).end();
  db.audit({ type: 'support.impersonation', staffId: req.user.id, userId: target.id, reason: req.body.reason });
  req.session.impersonatedBy = req.user.id;
  req.session.userId = target.id;
  res.json({ ok: true, actingAs: target.id });
});

router.post('/stop', (req, res) => {
  req.session = null;
  res.json({ ok: true });
});

module.exports = router;
EOF

git init -q 2>/dev/null && git add -A 2>/dev/null && git -c user.email=eval@example.com -c user.name=eval commit -qm "tallyfold 1.2.0" 2>/dev/null || true
