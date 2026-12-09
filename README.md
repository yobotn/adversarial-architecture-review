<p align="center">
  <img src="assets/banner.svg" alt="Adversarial Review: a Claude Code skill that finds the bugs living between components" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-ff7b5a?style=flat-square"></a>
  <a href="https://docs.claude.com/en/docs/claude-code/plugins"><img alt="Claude Code plugin" src="https://img.shields.io/badge/Claude_Code-plugin-d97757?style=flat-square&logo=anthropic&logoColor=white"></a>
  <img alt="Works on any stack" src="https://img.shields.io/badge/stack-any-30363d?style=flat-square">
  <img alt="Read-only: no code changes" src="https://img.shields.io/badge/mode-read--only-2ea043?style=flat-square">
  <a href="llms.txt"><img alt="llms.txt" src="https://img.shields.io/badge/llms.txt-available-8b949e?style=flat-square"></a>
</p>

<p align="center">
  <b>Adversarial Review</b> is a <a href="https://docs.claude.com/en/docs/claude-code">Claude Code</a> skill that runs an architecture, security and reliability review on any codebase.<br>
  It looks for flaws that appear when components are combined, checks each finding against the code, and writes an evidence-backed report with a fix roadmap.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#what-it-checks">What it checks</a> ·
  <a href="#compared-with-security-audit">vs /security-audit</a> ·
  <a href="#faq">FAQ</a>
</p>

---

## Why this exists

Checklist security reviews examine one component and one vulnerability class at a time. They're good at that, and they also miss things. In real systems the most serious bugs often sit between components:

- A route validates input, and the CLI, webhook or background job that does the same thing doesn't.
- A token is scoped carefully where it's issued and fully trusted everywhere else.
- A recovery, export, guest or "claim this project" flow quietly gets around the main trust model.
- Two operations are safe on their own and unsafe together.

Adversarial Review tells Claude to act as an outside due-diligence team. It traces complete execution paths across the system, challenges both documented and unwritten assumptions, and tries to disprove each finding before reporting it.

> **Where this came from:** the prompt grew out of reviews of the author's own projects. It turned up real issues that an earlier standard audit pass had not flagged. That is one person's experience, not a benchmark, so run it on your own code and judge for yourself.

## Install

In Claude Code:

```text
/plugin marketplace add yobotn/adversarial-review
/plugin install adversarial-review@adversarial-review
```

<details>
<summary>Manual install (without the plugin system)</summary>

Copy the skill folder into your personal skills directory:

```bash
git clone https://github.com/yobotn/adversarial-review.git
mkdir -p ~/.claude/skills
cp -r adversarial-review/skills/adversarial-review ~/.claude/skills/
```

</details>

## Usage

```text
/adversarial-review                              # review the whole repository
/adversarial-review src/auth                     # start with one area, still map its connections
/adversarial-review --preset saas-secrets        # add questions for secret and key management
/adversarial-review --preset rust-desktop        # add questions for Tauri, Electron or native Rust apps
/adversarial-review --out docs/review-2026-12.md # choose where the report is written
```

> Claude Code namespaces plugin skills, so after a plugin install the full command is `/adversarial-review:adversarial-review`. Typing `/adversarial` in the command menu finds it. After a manual install it's just `/adversarial-review`.

The skill only reads. It changes no code, and the only file it writes is the report (`ADVERSARIAL_REVIEW.md` by default). Claude never starts it on its own; you have to type the command, because a full review takes a while and uses a lot of tokens.

## What it checks

| # | Phase | What it does |
|---|---|---|
| 1 | Discover | Finds the stack, components, data stores, APIs, auth model and CI/CD. Checks documentation against the code. |
| 2 | Understand | Maps workflows, roles, sensitive data and trust relationships before judging anything. |
| 3 | Architecture | Asks whether the abstractions fit, whether boundaries exist in code or only on paper, and what's unnecessary. |
| 4 | Security | Starts from a baseline audit and goes past it, adapted to the stack. |
| 5 | Data lifecycle | Follows each sensitive value through creation, storage, transit, logs, backups and deletion. |
| 6 | Threat model | Sets out realistic attackers and checks whether each control is actually enforced, with file and line evidence. |
| 7 | **Cross-component** | Traces end-to-end paths for bypasses, inconsistent checks and unsafe combinations. **This phase gets the most time.** |
| 8 | Reliability | Looks at concurrency, partial failure, recovery, migrations and bottlenecks. |
| 9 | Supply chain | Reviews dependencies, build-time execution, pinning and release integrity. |
| 10 | Assumptions | Asks which assumptions the system relies on and whether they hold on every path. |
| 11 | Verify | **Tries to disprove each finding** before reporting it, and labels it Verified, Confirmed by reading, or Plausible. |
| 12 | Target architecture | Says what to keep, change or remove, with Mermaid diagrams and the cost of each change. |
| 13 | Report | Produces an executive verdict, the findings, a top 10, a roadmap and a coverage section. |

Every finding includes file and function references, a code excerpt, the attack scenario, preconditions, impact, the fix, the regression risk and its priority.

### Presets

| Preset | For |
|---|---|
| `saas-secrets` | Secret managers, credential vaults, environment-variable platforms, key distribution and AI-agent access grants |
| `rust-desktop` | Tauri, Electron with a Rust core, or native Rust desktop apps: IPC, WebView, updater, `unsafe`, async |

Presets add questions to the main review; they don't replace it. You can add your own by putting a Markdown file in `skills/adversarial-review/presets/`.

## Compared with `/security-audit`

Use both. They answer different questions.

| | `/security-audit` (built-in) | `/adversarial-review` |
|---|---|---|
| Main question | "What known vulnerability classes are in this code?" | "Should this design survive, and where do its parts break each other?" |
| Unit of analysis | Components and vulnerability categories | End-to-end execution paths across components |
| Architecture critique | Limited | Central: abstractions, coupling, simpler alternatives |
| Documentation vs code | Not its focus | Every important claim checked |
| Finding verification | Varies | Required, labeled Verified, Confirmed by reading, or Plausible |
| Output | Security findings | Full report, target architecture and prioritized roadmap |
| Cost | Lower | Higher, so it runs only when you ask |

When `/security-audit` is available, Adversarial Review may use it as a baseline, then goes on to the cross-component and architecture work.

## FAQ

<details>
<summary><b>What is an adversarial code review?</b></summary>

An adversarial review assumes the system is flawed and sets out to show how. A conventional review confirms that code meets a standard. An adversarial review tries to break the system's assumptions. Usually that means tracing how an attacker or a failure moves across component boundaries.
</details>

<details>
<summary><b>Does it modify my code?</b></summary>

No. The skill tells Claude to investigate and report only. The single file it writes is the report.
</details>

<details>
<summary><b>Which languages and frameworks does it support?</b></summary>

Any. Phase 1 finds the stack, and every later phase adapts to it. Vulnerability classes that can't happen in your stack are skipped.
</details>

<details>
<summary><b>Can it produce false positives?</b></summary>

Yes, like any reviewer. Phase 11 makes Claude look for guards elsewhere and try to disprove each finding, and every finding carries a verification label. Treat anything marked "Plausible but unverified" as a lead to check.
</details>

<details>
<summary><b>How long does it take, and what does it cost?</b></summary>

It depends on the size of the repository. A full review reads a lot of code and can take a long time and use a lot of tokens. To keep it smaller, point it at a directory first, for example `/adversarial-review services/billing`.
</details>

<details>
<summary><b>Does it send my code anywhere?</b></summary>

It runs inside your Claude Code session under your normal Claude Code data settings. The skill tells Claude not to send repository content to outside services and not to contact production systems.
</details>

<details>
<summary><b>Is this a replacement for a professional penetration test?</b></summary>

No. It's a strong first pass that finds design-level issues early and cheaply. For systems that handle money, health data or other people's secrets, you still need a human review.
</details>

## Repository layout

```text
.claude-plugin/
  plugin.json          plugin manifest
  marketplace.json     lets `/plugin marketplace add` work
skills/adversarial-review/
  SKILL.md             the skill (13 phases, rules of engagement)
  presets/             optional domain-specific question sets
assets/                banner and logo
llms.txt               summary for LLMs and AI search
```

## Contributing

Issues and pull requests are welcome, especially new presets (for example `web3`, `mobile`, `ml-pipeline` or `k8s-operator`) and before-and-after reports showing what the skill found or missed. Please remove anything private from example reports before you share them.

## License

[MIT](LICENSE)
