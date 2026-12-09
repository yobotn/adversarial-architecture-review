# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-10

### Added
- `/aer` skill: an adversarial architecture, security and reliability review in 13 phases that never changes code.
- A project brief with one confirmation checkpoint. AER writes the product-specific review prompt itself. Skip the checkpoint with `--yes`.
- Ten lenses that switch on only when AER finds evidence in the code: secrets & crypto, AI agents & tools, multi-tenant, identity & sessions, money & quotas, desktop & local, CLI & dev tooling, inbound integrations, native & unsafe, infra as code.
- Every finding is checked before it's reported and labeled Verified, Confirmed by reading, or Plausible.
- A landing page on GitHub Pages with `llms.txt`, `llms-full.txt`, JSON-LD, an agent-skills index and trust pages.

[1.0.0]: https://github.com/yobotn/adversarial-architecture-review/releases/tag/v1.0.0
