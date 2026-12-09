# Contributing to AER

Thanks for helping make AER find more real bugs.

## What helps most

1. **Miss reports.** Did you find a bug that AER missed? [Open a "Missed bug" issue](https://github.com/yobotn/adversarial-architecture-review/issues/new?template=missed-bug.yml). Describe the *class* of bug and how it crossed components. Never paste private code, secrets or unfixed vulnerabilities.
2. **New lenses.** A lens earns its place when:
   - its triggers can be detected in code (dependencies, file types, schema patterns);
   - it asks questions the 13 phases don't already ask;
   - a real finding (anonymized) shows it's needed.

   Use the ["New lens" issue](https://github.com/yobotn/adversarial-architecture-review/issues/new?template=new-lens.yml) before you open a PR.
3. **Eval cases.** Small fixture repositories with planted cross-component bugs, under `evals/`. They measure AER against a plain review and against `/security-audit`. The answer key is `evals/ANSWERS.md`. Edit `evals/fixture.sh` or `scripts/build-evals.mjs`, then run:

   ```bash
   node scripts/build-evals.mjs
   claude plugin eval . --scaffold --allow-tools Write --ablation none
   ```

   Each case runs 3 times and uses real tokens. Add `--case aer-ledgerly --runs 1` for a quick check.

## Editing the skill

- The skill lives in `skills/aer/SKILL.md`. Keep its voice: adversarial, evidence-driven, no generic best practices.
- `docs/` holds generated copies of the skill (`llms-full.txt` and `.well-known/agent-skills/aer/SKILL.md`). Run `node scripts/sync.mjs` after any change to the skill, then `node scripts/check.mjs`. CI fails if the copies drift.
- Run `claude plugin validate .` before you open a PR.

## Ground rules

- Don't put real vulnerability details from anyone's private project in issues, PRs or examples.
- Keep pull requests focused: one lens or one change per PR.
- By contributing, you agree that your contribution is licensed under the MIT License.
