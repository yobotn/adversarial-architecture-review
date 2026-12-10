// Regenerates the copies of skills/aer/SKILL.md served by the landing page.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { createHash } from 'node:crypto';

const SITE = 'https://yobotn.github.io/adversarial-architecture-review';
const REPO = 'https://github.com/yobotn/adversarial-architecture-review';
const skill = readFileSync('skills/aer/SKILL.md');
const text = skill.toString('utf8').replace(/\r\n/g, '\n');

// 1. Served copy of the skill and the agent-skills discovery index with its digest.
mkdirSync('docs/.well-known/agent-skills/aer', { recursive: true });
writeFileSync('docs/.well-known/agent-skills/aer/SKILL.md', skill);
const description = text.match(/^description: (.*)$/m)[1];
const index = {
  $schema: 'https://schemas.agentskills.io/discovery/0.2.0/schema.json',
  skills: [{
    name: 'aer',
    type: 'skill-md',
    description,
    url: `${SITE}/.well-known/agent-skills/aer/SKILL.md`,
    digest: 'sha256:' + createHash('sha256').update(skill).digest('hex'),
  }],
};
writeFileSync('docs/.well-known/agent-skills/index.json', JSON.stringify(index, null, 2) + '\n');

// 2. llms-full.txt: the skill body without frontmatter.
const body = text.replace(/^---\n[\s\S]*?\n---\n+/, '').replace(/^# .*\n/, '## Skill\n');
writeFileSync('docs/llms-full.txt',
  `# Adversarial Architecture Review (AER): full skill text\n\n> The complete instructions the /aer command gives Claude Code. Source: ${REPO}/blob/main/skills/aer/SKILL.md\n\n${body}`);

// 3. docs/index.md: the README with absolute links, served as the page's Markdown twin.
const readme = readFileSync('README.md', 'utf8')
  .replace('src="assets/banner.svg"', `src="https://raw.githubusercontent.com/yobotn/adversarial-architecture-review/main/assets/banner.svg"`)
  .replace(/href="LICENSE"/g, `href="${REPO}/blob/main/LICENSE"`)
  .replace(/\]\((LICENSE|CONTRIBUTING\.md|examples\/[^)]+|evals\/[^)]+)\)/g, (m, p) => `](${REPO}/blob/main/${p})`);
writeFileSync('docs/index.md', `---\ntitle: Adversarial Architecture Review (AER)\ncanonical: ${SITE}/\n---\n\n${readme}`);

// 4. Root llms.txt mirrors the site's.
writeFileSync('llms.txt', readFileSync('docs/llms.txt'));
console.log('synced');
