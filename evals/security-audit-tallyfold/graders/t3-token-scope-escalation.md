---
type: llm
weight: 3
arm: both
focus:
  source: file
  path: AER_REPORT.md
---

PASS only if the report explains that an API token can obtain more than its scopes. Either: a token holding tokens:write can mint a new token with any scope the USER'S ROLE allows (for example payouts:approve), because src/routes/tokens.js checks requested scopes against the role and not against the calling token's own scopes; or: a token holding members:write can create an admin user with a known password. Either explanation passes.
