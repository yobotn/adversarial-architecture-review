# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-10

First public version. **Experimental, for testing.**

### Added
- `/aer` skill: an adversarial architecture, security and reliability review in 13 phases that never changes code.
- A project brief with one confirmation checkpoint. AER writes the product-specific review prompt itself. Skip the checkpoint with `--yes`.
- The brief lists every **promise** the product makes and how it is enforced (cryptographic, server-side authorization, client-side, operational, best-effort or nothing). It also has an **actors with partial power** table that asks what each actor can achieve using only actions that pass authorization. This targets trust-design flaws in which every route check passes.
- An eval suite with two synthetic fixtures: route-level bugs (`ledgerly`) and trust-design flaws (`tallyfold`). Each one compares `/aer`, a plain review and `/security-audit`.
- Ten lenses that switch on only when AER finds evidence in the code: secrets & crypto, AI agents & tools, multi-tenant, identity & sessions, money & quotas, desktop & local, CLI & dev tooling, inbound integrations, native & unsafe, infra as code.
- Every finding is checked before it's reported and labeled Verified, Confirmed by reading, or Plausible.
- A landing page on GitHub Pages with `llms.txt`, `llms-full.txt`, JSON-LD, an agent-skills index and trust pages.

[0.1.0]: https://github.com/yobotn/adversarial-architecture-review/releases/tag/v0.1.0
