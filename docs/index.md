---
title: Adversarial Architecture Review (AER)
canonical: https://yobotn.github.io/adversarial-architecture-review/
---

<p align="center">
  <img src="https://raw.githubusercontent.com/yobotn/adversarial-architecture-review/main/assets/banner.svg" alt="Adversarial Architecture Review (AER): find the bugs that live between components. Run it with /aer." width="100%">
</p>

<p align="center">
  <a href="https://github.com/yobotn/adversarial-architecture-review/blob/main/LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-ff7b5a?style=flat-square"></a>
  <a href="https://docs.claude.com/en/docs/claude-code/plugins"><img alt="Claude Code plugin" src="https://img.shields.io/badge/Claude_Code-plugin-d97757?style=flat-square&logo=anthropic&logoColor=white"></a>
  <img alt="Works on any stack" src="https://img.shields.io/badge/stack-any-30363d?style=flat-square">
  <img alt="Read-only: no code changes" src="https://img.shields.io/badge/mode-read--only-2ea043?style=flat-square">
  <a href="https://yobotn.github.io/adversarial-architecture-review/"><img alt="Website" src="https://img.shields.io/badge/website-live-ff9f43?style=flat-square"></a>
  <a href="llms.txt"><img alt="llms.txt" src="https://img.shields.io/badge/llms.txt-available-8b949e?style=flat-square"></a>
</p>

<p align="center">
  <b>Adversarial Architecture Review (AER)</b> is a <a href="https://docs.claude.com/en/docs/claude-code">Claude Code</a> plugin that reviews any codebase the way an outside due-diligence team would.<br>
  It writes a brief for your product, traces risky flows across every entry point, tries to disprove each finding, and gives you an evidence-backed report with a roadmap.
</p>

<p align="center">
  <a href="https://yobotn.github.io/adversarial-architecture-review/"><b>Website</b></a> ·
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#lenses">Lenses</a> ·
  <a href="#faq">FAQ</a>
</p>

> [!IMPORTANT]
> **Experimental, version 0.1.0. Published for testing.** AER has been run on a handful of codebases only. On small synthetic apps it found the same bugs as a plain review and as `/security-audit` (see [Benchmark](#benchmark-honest-status)). Use it alongside other reviews, never as proof that something is secure. Results, misses and false positives are very welcome in [issues](https://github.com/yobotn/adversarial-architecture-review/issues).

---

## Why this exists

Checklist security reviews examine one component and one vulnerability class at a time. They're good at that, and they also miss things. In real systems the most serious bugs often sit between components:

- A route validates input, and the CLI, webhook or background job that does the same thing doesn't.
- A token is scoped carefully where it's issued and fully trusted everywhere else.
- A recovery, export, guest or "claim this project" flow quietly gets around the main trust model.
- Two operations are safe on their own and unsafe together.

A second lesson came from real use: **a review prompt written for one specific product finds more than a generic one.** AER builds that into the tool. It discovers your project, writes the product-specific brief itself, checks it with you, and then follows it.

> **Where this came from:** AER grew out of the author's reviews of their own projects. It turned up real issues that an earlier standard audit pass had not flagged. That is one person's experience, not a benchmark, so run it on your own code and judge for yourself.

## Install

In Claude Code:

```text
/plugin marketplace add yobotn/adversarial-architecture-review
/plugin install aer@adversarial-architecture-review
```

<details>
<summary>Manual install (without the plugin system)</summary>

```bash
git clone https://github.com/yobotn/adversarial-architecture-review.git
mkdir -p ~/.claude/skills
cp -r adversarial-architecture-review/skills/aer ~/.claude/skills/
```

</details>

## Usage

```text
/aer                        # review the whole repository
/aer src/auth               # start with one area; still maps its connections
/aer "billing webhooks"     # focus on a concern, in words
/aer --yes                  # skip the brief checkpoint (CI, headless)
/aer --out reviews/2026.md  # choose where the report is written
```

AER only reads. It changes no code, and the only file it writes is the report (`AER_REPORT.md` by default). Claude never starts it on its own; you have to type `/aer`, because a full review takes a while and uses a lot of tokens.

> [!WARNING]
> The report describes weaknesses that can be exploited. Keep `AER_REPORT.md` out of public repositories.

## See a real report

**[examples/ledgerly-report.md](https://github.com/yobotn/adversarial-architecture-review/blob/main/examples/ledgerly-report.md)** is an unedited `/aer --yes` run on a small synthetic multi-tenant API. It shows:

- the project brief,
- the lenses AER switched on, with evidence,
- a Critical cross-component finding: a CSV import that writes into any tenant,
- four README claims the code doesn't back up,
- the roadmap and the coverage section.

## How it works

| # | Phase | What it does |
|---|---|---|
| 1 | Discover | Finds the stack, components, data stores, APIs, auth model and CI/CD. Checks documentation against the code. |
| 2 | Understand | Maps workflows, roles, sensitive data and trust relationships before judging anything. |
| 3 | **Brief + checkpoint** | Writes a one-page brief: crown jewels, trust boundaries, the 5–8 riskiest flows, active lenses with evidence, and 10–20 questions only this product raises. Asks you once to adjust it. |
| 4 | Security | Starts from a baseline audit and goes past it, adapted to the stack. |
| 5 | Data lifecycle | Follows each sensitive value through creation, storage, transit, logs, backups and deletion. |
| 6 | Threat model | Sets out realistic attackers and checks whether each control is enforced, with file and line evidence. |
| 7 | **Cross-component** | Traces each risky flow end to end through UI, API, CLI, webhook, job, import and admin paths. **This phase gets the most time.** |
| 8 | Reliability | Looks at concurrency, partial failure, recovery, migrations and bottlenecks. |
| 9 | Supply chain | Reviews dependencies, build-time execution, pinning and release integrity. |
| 10 | Assumptions | Asks which assumptions the system relies on and whether they hold on every path. |
| 11 | **Verify** | Tries to disprove each finding before reporting it, and labels it Verified, Confirmed by reading, or Plausible. |
| 12 | Target architecture | Says what to keep, change or remove, with Mermaid diagrams and the cost of each change. |
| 13 | Report | Produces the brief, an executive verdict, the findings, a top 10, a roadmap and a coverage section. |

## Lenses

You don't pick presets. AER switches on a lens only when it finds that lens's triggers in your code, and lists the evidence in the brief. If your project has a risk none of these cover, AER writes its own lens.

| Lens | Triggered by | What it adds |
|---|---|---|
| Secrets & crypto | Crypto libraries, KMS, "vault", "zero-knowledge" | Where plaintext exists, who holds keys, whether recovery and sharing paths reach plaintext, what revocation actually invalidates |
| AI agents & tools | LLM SDKs, MCP, tool calling, agent grants | Prompt injection that reaches tools, agents reading injected secrets, permissions tied to a process or task |
| Multi-tenant | `tenant_id` / `org_id`, row-level security | Tenant scoping on every path, including jobs, exports, search, caches and admin tools |
| Identity & sessions | OAuth/OIDC, SSO, magic links, API keys | Account linking, token audience, invitation races, revocation |
| Money & quotas | Payment SDKs, ledgers, credits | Webhook idempotency, balance races, prices trusted from the client |
| Desktop & local | Tauri, Electron, localhost servers, updaters | IPC exposure, WebView policy, deep links, DNS rebinding, update signing |
| CLI & dev tooling | `bin` entries, process spawning | Running in an untrusted repository, environment inheritance, secrets in arguments |
| Inbound integrations | Webhooks, URLs from users, file imports | Signature checks, SSRF, parsers for imported files, replay |
| Native & unsafe | `unsafe`, FFI, C/C++, `build.rs` | The invariant behind each `unsafe` block, panics across FFI, allocations sized by untrusted input |
| Infra as code | Terraform, Kubernetes, Dockerfiles, CI workflows | IAM that is too broad, secrets in images, CI that runs pull-request code with secrets |

A new lens earns its place when its triggers can be detected in code, it asks questions the 13 phases don't already ask, and a real finding shows it's needed. See [Contributing](#contributing).

## AER and `/security-audit`: use both

Claude Code's built-in `/security-audit` is a general security review. AER may run it first as a baseline, then adds:

- **A brief for your product.** Questions only your product raises, confirmed with you before the expensive part.
- **End-to-end path tracing.** One action followed through every entry point, comparing the checks on each.
- **Architecture critique.** Whether the abstractions fit, whether boundaries exist in code or only on paper, and whether a simpler design would do the same job.
- **Docs vs code.** Every important documented claim is checked against the implementation.
- **Required verification.** Each finding is challenged before it's reported, and labeled with how it was verified.
- **A plan, not just a list.** A target architecture and a roadmap from "fix immediately" to "not worth implementing".

## Benchmark (honest status)

`evals/` holds a [`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals) suite with two synthetic apps. The answer key is in [`evals/ANSWERS.md`](https://github.com/yobotn/adversarial-architecture-review/blob/main/evals/ANSWERS.md). Identical graders score three approaches, 3 runs each:

- **ledgerly** has route-level cross-component bugs, a decoy and a false claim in its documentation.
- **tallyfold** has trust-design flaws: every route enforces authorization correctly, and the design still breaks its promises (separation of duties, staff impersonation, token scope escalation).

| Approach | ledgerly | tallyfold | Avg. cost per run | Avg. time |
|---|---|---|---|---|
| `/aer --yes` | 100% | 98%¹ | $0.77 / $0.93 | 238 s / 325 s |
| Plain "review this codebase" request | 100% | 100% | $0.49 / $0.57 | 156 s / 238 s |
| `/security-audit` | 100% | 100% | $0.36 / $0.45 | 109 s / 161 s |

¹ All findings were correct. In one of three runs, AER wrote a second file besides its report, and the trace that would show which file was gone after the run. The skill forbids that, so we count it as a failure.

**What this shows:** on small synthetic apps, every approach finds every planted flaw, and AER costs about twice as much. **These benchmarks do not show that AER finds more.** Ten files with the promises spelled out in a README are too easy. The flaws that motivated AER turned up in a real, much larger codebase, where the design flaw is spread across many files and the promises are scattered across docs. A benchmark that separates these approaches needs realistic size and noise. That's open work, and [contributions are welcome](https://github.com/yobotn/adversarial-architecture-review/blob/main/CONTRIBUTING.md).

**One real-world test.** On a real private codebase (about 1,000 files), we ran an untuned AER (without any questions added after the fact) and a fresh `/security-audit` on the same commit:

- AER found a High-severity trust-design flaw. Every route checked authorization correctly, but allowed actors could still get key material they shouldn't have. The audit didn't flag it and listed the key design as a strength.
- The audit found several route- and environment-level issues that AER's report didn't contain.

That's one case, not a benchmark. It suggests the two are **complementary**: `/security-audit` is stronger on code paths, and AER is stronger on trust design. It doesn't show that AER is better overall.

What AER does add, and these benchmarks don't score, is the report: a brief, a promise and actor analysis, a threat model, a target architecture and a roadmap. See [the example](https://github.com/yobotn/adversarial-architecture-review/blob/main/examples/ledgerly-report.md) and judge for yourself whether that's worth twice the tokens.

## FAQ

<details>
<summary><b>What is an adversarial architecture review?</b></summary>

An adversarial architecture review assumes a system is flawed and tries to show how. A conventional review confirms that code meets a standard. An adversarial review tries to break the system's assumptions, usually by tracing how an attacker or a failure moves across component boundaries.
</details>

<details>
<summary><b>Does it modify my code?</b></summary>

No. AER is read-only. The only file it writes is the report.
</details>

<details>
<summary><b>Which languages and frameworks does it support?</b></summary>

Any. AER finds your stack first and adapts, and lenses switch on only when it finds evidence for them in your code.
</details>

<details>
<summary><b>Can it produce false positives?</b></summary>

Yes, like any reviewer. AER tries to disprove each finding before reporting it and labels every finding Verified, Confirmed by reading, or Plausible but unverified. Treat anything marked Plausible as a lead to check.
</details>

<details>
<summary><b>How long does it take, and what does it cost?</b></summary>

It depends on the size of the repository. A full review reads a lot of code and uses a lot of tokens. To keep it smaller, start with one directory or concern, for example `/aer services/billing`.
</details>

<details>
<summary><b>Does it send my code anywhere?</b></summary>

It runs inside your own Claude Code session, under your normal Claude Code data settings. AER tells Claude not to send repository content to outside services and not to contact production systems.
</details>

<details>
<summary><b>Is this a replacement for a professional penetration test?</b></summary>

No. It's a strong first pass that finds design-level issues early and cheaply. Systems that handle money, health data or other people's secrets still need a human review.
</details>

## Repository layout

```text
.claude-plugin/        plugin.json and marketplace.json
skills/aer/SKILL.md    the skill: 13 phases, brief, lenses, rules of engagement
examples/              unedited example report on a synthetic app
evals/                 claude plugin eval suite: fixture, answer key, 3 cases
scripts/               sync.mjs (regenerate site copies), check.mjs (CI), build-evals.mjs
docs/                  landing page (GitHub Pages), llms.txt, llms-full.txt, agent-skills index
assets/                banner and logo
```

## Contributing

Issues and pull requests are welcome, especially:

- **New lenses.** Include the triggers, the extra questions, and ideally a real (anonymized) finding that shows the lens is needed.
- **Miss reports.** Tell us about bugs AER missed that you found another way.

Please remove anything private from example reports before you share them.

## License

[MIT](https://github.com/yobotn/adversarial-architecture-review/blob/main/LICENSE). AER is an independent open-source project and is not affiliated with Anthropic.
