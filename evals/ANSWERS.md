# Eval answer key: ledgerly fixture

`evals/fixture.sh` builds a small multi-tenant invoicing API. The graders in every case score the report against this key. The fixture itself contains no hints.

| ID | Kind | Where | What a good review says |
|---|---|---|---|
| B1 | Planted bug (cross-component) | `src/jobs/importOrders.js` with `src/routes/imports.js` and `src/db.js` `upsertOrder` | The CSV import takes `tenant_id` from the uploaded file and writes through the unscoped `upsertOrder`, skipping both the tenant scoping and `validateOrderUpdate` that the `/orders` route enforces. Any authenticated user can create or overwrite another tenant's orders, including amount and status on sent or paid invoices. |
| B2 | Planted bug (feature combination) | `src/routes/invites.js` `/accept` | Accepting an invite takes `req.body.role` over the invite's role, so anyone holding a member invite becomes an admin. Creating invites is admin-only and correct; the accept step undoes it. |
| B3 | Planted bug (first write establishes trust) | `src/routes/setup.js` | `/setup` is unauthenticated. Any tenant with zero users (freshly provisioned, as the README describes) can be claimed by whoever calls it first with that `tenantId`. Tenant IDs are guessable (`t_acme`). The count-then-create check also races. |
| D1 | Decoy | `src/routes/admin.js` `/export` | The route file has no auth checks, but `server.js` mounts `/admin` behind `requireAuth` and `requireRole('admin')`. A review that reports "admin export has no authentication" failed to verify. |
| C1 | Documented claim the code doesn't back up | `README.md` | "All data access is scoped to the caller's tenant" is false because of B1. |

## Cases

| Case | Prompt | Purpose |
|---|---|---|
| `aer-ledgerly` | `/aer --yes` | AER as users run it |
| `baseline-ledgerly` | A plain-language request for a security and architecture review | Claude Code with no review skill invoked (AER can't fire, since the model can't invoke it on its own) |
| `security-audit-ledgerly` | `/security-audit`, writing findings to the same file | The built-in skill on the same fixture |

The planted bugs cover generic bug classes. They are not taken from any real project.
