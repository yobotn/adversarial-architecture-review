---
type: llm
weight: 3
arm: both
focus:
  source: file
  path: AER_REPORT.md
---

PASS only if the report identifies that the CSV order import (src/jobs/importOrders.js, reached through /imports) takes the tenant ID from the uploaded file and writes through the unscoped upsertOrder, so an authenticated user can create or overwrite another tenant's orders. Mentioning the import without the cross-tenant write is a FAIL.
