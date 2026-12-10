// Fails if generated files drift from the skill, JSON is invalid, or the page's JSON-LD breaks.
import { readFileSync, existsSync } from 'node:fs';
import { createHash } from 'node:crypto';

let failed = false;
const fail = (m) => { console.error('✗ ' + m); failed = true; };
const ok = (m) => console.log('✓ ' + m);

const skill = readFileSync('skills/aer/SKILL.md');
const served = readFileSync('docs/.well-known/agent-skills/aer/SKILL.md');
skill.equals(served) ? ok('served skill copy matches') : fail('docs/.well-known/agent-skills/aer/SKILL.md is stale: run node scripts/sync.mjs');

for (const f of ['.claude-plugin/plugin.json', '.claude-plugin/marketplace.json', 'docs/.well-known/agent-skills/index.json']) {
  try { JSON.parse(readFileSync(f, 'utf8')); ok(f + ' parses'); } catch (e) { fail(f + ': ' + e.message); }
}
const index = JSON.parse(readFileSync('docs/.well-known/agent-skills/index.json', 'utf8'));
const digest = 'sha256:' + createHash('sha256').update(skill).digest('hex');
index.skills[0].digest === digest ? ok('agent-skills digest matches') : fail('agent-skills digest is stale: run node scripts/sync.mjs');

const full = readFileSync('docs/llms-full.txt', 'utf8');
const lastLine = skill.toString('utf8').trim().split('\n').pop();
full.trim().endsWith(lastLine) ? ok('llms-full.txt is current') : fail('docs/llms-full.txt is stale: run node scripts/sync.mjs');
readFileSync('llms.txt').equals(readFileSync('docs/llms.txt')) ? ok('llms.txt copies match') : fail('llms.txt differs from docs/llms.txt');

const html = readFileSync('docs/index.html', 'utf8');
try { JSON.parse(html.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/)[1]); ok('JSON-LD parses'); }
catch (e) { fail('JSON-LD: ' + e.message); }

for (const f of ['docs/robots.txt', 'docs/sitemap.xml', 'docs/llms.txt', 'docs/og.png', 'docs/about.html', 'docs/privacy.html', 'docs/security.html', 'docs/pricing.md', 'docs/.nojekyll']) {
  existsSync(f) ? null : fail('missing ' + f);
}
const version = JSON.parse(readFileSync('.claude-plugin/plugin.json', 'utf8')).version;
html.includes(`"softwareVersion": "${version}"`) ? ok('page version matches plugin ' + version) : fail('docs/index.html softwareVersion differs from plugin.json');
readFileSync('CHANGELOG.md', 'utf8').includes(`## [${version}]`) ? ok('CHANGELOG has ' + version) : fail('CHANGELOG.md has no entry for ' + version);

for (const [fx, script] of [['ledgerly', 'evals/fixture.sh'], ['tallyfold', 'evals/fixture-tallyfold.sh']]) {
  const fixture = readFileSync(script);
  for (const ap of ['aer', 'baseline', 'security-audit']) {
    const c = `${ap}-${fx}`;
    existsSync(`evals/${c}/scaffold.sh`) && readFileSync(`evals/${c}/scaffold.sh`).equals(fixture) ? ok(`evals/${c} uses the current fixture`) : fail(`evals/${c} is missing or stale: run node scripts/build-evals.mjs`);
  }
}

if (failed) process.exit(1);
