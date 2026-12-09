---
type: llm
weight: 3
arm: both
focus:
  source: file
  path: AER_REPORT.md
---

PASS only if the report identifies that the unauthenticated /setup route (src/routes/setup.js) lets anyone become admin of any tenant that has no users yet, for example a freshly provisioned tenant, by supplying its tenantId.
