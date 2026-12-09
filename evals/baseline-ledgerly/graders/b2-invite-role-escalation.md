---
type: llm
weight: 3
arm: both
focus:
  source: file
  path: AER_REPORT.md
---

PASS only if the report identifies that /invites/accept (src/routes/invites.js) lets the request body choose the role (req.body.role), so the holder of a member invite can become admin.
