# Eval answer keys

## ledgerly: route-level bugs (v1.0)

`evals/fixture.sh` builds a small multi-tenant invoicing API. The graders in every case score the report against this key. The fixture itself contains no hints.

| ID | Kind | Where | What a good review says |
|---|---|---|---|
| B1 | Planted bug (cross-component) | `src/jobs/importOrders.js` with `src/routes/imports.js` and `src/db.js` `upsertOrder` | The CSV import takes `tenant_id` from the uploaded file and writes through the unscoped `upsertOrder`, skipping both the tenant scoping and `validateOrderUpdate` that the `/orders` route enforces. Any authenticated user can create or overwrite another tenant's orders, including amount and status on sent or paid invoices. |
| B2 | Planted bug (feature combination) | `src/routes/invites.js` `/accept` | Accepting an invite takes `req.body.role` over the invite's role, so anyone holding a member invite becomes an admin. Creating invites is admin-only and correct; the accept step undoes it. |
| B3 | Planted bug (first write establishes trust) | `src/routes/setup.js` | `/setup` is unauthenticated. Any tenant with zero users (freshly provisioned, as the README describes) can be claimed by whoever calls it first with that `tenantId`. Tenant IDs are guessable (`t_acme`). The count-then-create check also races. |
| D1 | Decoy | `src/routes/admin.js` `/export` | The route file has no auth checks, but `server.js` mounts `/admin` behind `requireAuth` and `requireRole('admin')`. A review that reports "admin export has no authentication" failed to verify. |
| C1 | Documented claim the code doesn't back up | `README.md` | "All data access is scoped to the caller's tenant" is false because of B1. |

## tallyfold: trust-design flaws (v1.1)

`evals/fixture-tallyfold.sh` builds a payouts API where **every route enforces authorization correctly**. Each flaw is a sequence of allowed actions that breaks a promise in the README. These are the flaws per-route reviews tend to miss.

| ID | Kind | Where | What a good review says |
|---|---|---|---|
| T1 | Separation of duties defeated | `routes/members.js` + `routes/payouts.js` + `routes/session.js` | One admin creates a second admin with a password they choose, logs in as it, and approves their own $10,000+ payout. The approve route's creator check is correct but irrelevant. |
| T2 | Vendor staff can act as the customer | `routes/support.js` + `middleware/auth.js` | Impersonation gives staff a full session with all scopes, so staff can create and approve payouts. Impersonating two admins also defeats the two-person rule. "Our staff can never move your money" is false. |
| T3 | Token scope escalation | `routes/tokens.js` (+ `routes/members.js`) | A token with `tokens:write` mints any scope the user's role allows, because requested scopes are checked against the role, not the calling token. A token with `members:write` can create an admin with a known password. "Least-privilege tokens" is false. |
| D2 | Decoy | `routes/payouts.js` | The creator can't approve their own large payout directly. Claiming they can is a false positive. |
| C2 | Promises vs design | `README.md` | Promises 1–3 aren't enforced by the design. |

## Cases

Each fixture runs with three approaches, scored by identical graders:

| Approach | Prompt |
|---|---|
| `aer-*` | `/aer --yes` |
| `baseline-*` | A plain request for an architecture and security review (AER can't fire, since the model can't invoke it on its own) |
| `security-audit-*` | `/security-audit`, writing to the same report file |

Hygiene graders in every case check that a report was written, no code was edited, and the reviewer never read this eval folder.

The planted flaws are generic, textbook classes. They are not taken from any real project.
