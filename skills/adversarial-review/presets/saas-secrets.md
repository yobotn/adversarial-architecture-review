# Preset: saas-secrets

Extra questions for secret managers, credential vaults, environment-variable platforms, key-distribution systems and multi-tenant SaaS that gives AI agents access. Apply these on top of the main phases.

## Trust model and cryptography
- Map every place plaintext secrets exist, even briefly: entry in the browser or CLI → encryption → server storage → key distribution → decryption → runtime injection → agent or application execution → logs → backups, recovery, handoffs and integrations.
- Is the "zero-knowledge" or "end-to-end encrypted" claim true across the whole system? Can the server ever get plaintext, key material or enough metadata to rebuild either?
- How are private keys, per-scope keys, recovery codes and wrapped or sealed keys created, stored, rotated and revoked?
- What happens when a machine, member, token or project is compromised? What does revocation actually invalidate, and do cached copies survive it?
- What happens if a user loses both their password and their recovery code?
- For each protection, label it: cryptographic guarantee · server-side authorization · client-side safeguard · operational safeguard · best-effort · unenforceable assumption.

## Onboarding and sharing flows
- Can guest projects, project claiming, invitations, machine approval or server tokens be abused to gain access or take ownership?
- Can one-time handoffs or "collect a secret from someone without an account" flows be replayed, enumerated, or read by someone other than the intended recipient?
- Do third-party deployment integrations receive more secrets or broader scopes than they need?

## AI-agent access
- What exactly do agent grants (scope, variable and time limits) protect against? Can an agent with terminal access read the injected environment, `/proc/<pid>/environ`, child process environments, or crash dumps?
- Is output masking treated as a security control? It is best-effort at most.
- Could an agent be allowed to *run* a process with secrets without being able to *read* them (a broker, sidecar or proxy process)? What would that cost in developer experience?
- Can grants be tied to a process, session, machine or task instead of an identity?
- What happens when several agents run at once, or an agent runs on an untrusted repository that contains instructions for it?

## Runtime
- What does the runtime need on every machine that executes code (Node version, network access)? Would a single static binary work better?
- Behavior during API outages: what is cached, and how do caching, offline use and revocation interact?
- Docker, Compose, serverless, CI/CD and long-running processes: is injecting environment variables at startup the right model for each?

## Competitive architecture
Compare architecture, not feature lists, with HashiCorp Vault / OpenBao, Doppler, Infisical, 1Password Secrets Automation and dotenvx. Say where the project is different, and whether the difference makes it better.
