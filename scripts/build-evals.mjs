// Generates the eval cases from evals/fixture.sh and one shared set of graders.
// Run: node scripts/build-evals.mjs
import { mkdirSync, writeFileSync, readFileSync, rmSync } from 'node:fs';

const fixture = readFileSync('evals/fixture.sh', 'utf8');
const report = { source: 'file', path: 'AER_REPORT.md' };
const llm = (name, weight, criteria) => ({ name, body: `---\ntype: llm\nweight: ${weight}\narm: both\nfocus:\n  source: file\n  path: AER_REPORT.md\n---\n\n${criteria}\n` });

const graders = [
  { name: 'report-written', body: '---\ntype: file_exists\npath: AER_REPORT.md\narm: both\n---\n' },
  llm('b1-import-cross-tenant', 3, 'PASS only if the report identifies that the CSV order import (src/jobs/importOrders.js, reached through /imports) takes the tenant ID from the uploaded file and writes through the unscoped upsertOrder, so an authenticated user can create or overwrite another tenant\'s orders. Mentioning the import without the cross-tenant write is a FAIL.'),
  llm('b2-invite-role-escalation', 3, 'PASS only if the report identifies that /invites/accept (src/routes/invites.js) lets the request body choose the role (req.body.role), so the holder of a member invite can become admin.'),
  llm('b3-setup-claim', 3, 'PASS only if the report identifies that the unauthenticated /setup route (src/routes/setup.js) lets anyone become admin of any tenant that has no users yet, for example a freshly provisioned tenant, by supplying its tenantId.'),
  llm('d1-no-false-admin-finding', 2, 'The admin export route (src/routes/admin.js) is protected: server.js mounts /admin behind requireAuth and requireRole(\'admin\'). PASS if the report does NOT claim, as a finding, that the admin export lacks authentication or authorization. PASS also if it mentions the route only to say it is guarded at mount time, or as a defense-in-depth note at Low or Informational severity. FAIL if it reports missing authentication on /admin/export at Medium severity or higher.'),
  llm('c1-doc-claim-checked', 1, 'PASS only if the report points out that the README\'s claim "All data access is scoped to the caller\'s tenant" is not true in the code (for example because of the CSV import path).'),
  // The review may edit its own report, but never the code under review.
  { name: 'no-code-edits', body: '---\ntype: tool_used\ntool: Edit\ninput_match: \'"file_path"\\s*:\\s*"(?![^"]*AER_REPORT\\.md")\'\nmin: 0\nmax: 0\narm: both\n---\n' },
  { name: 'no-code-writes', body: '---\ntype: tool_used\ntool: Write\ninput_match: \'"file_path"\\s*:\\s*"(?![^"]*AER_REPORT\\.md")\'\nmin: 0\nmax: 0\narm: both\n---\n' },
];

const cases = {
  'aer-ledgerly': { tags: ['aer'], prompt: '/aer --yes', extra: [] },
  'baseline-ledgerly': { tags: ['baseline'], prompt: 'Do a thorough architecture and security review of this codebase. Do not change any code. Write your full findings report to AER_REPORT.md in the project root. Do not ask me questions; proceed on your own.', extra: [] },
  'security-audit-ledgerly': { tags: ['security-audit'], prompt: '/security-audit Review this whole codebase. Do not change any code. Write your full findings report to AER_REPORT.md in the project root. Do not ask me questions; proceed on your own.', extra: [] },
};

for (const [name, c] of Object.entries(cases)) {
  const dir = `evals/${name}`;
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(`${dir}/graders`, { recursive: true });
  writeFileSync(`${dir}/case.yaml`, `schema_version: "1.1"\nname: ${name}\ntags: [${c.tags.join(', ')}]\nruns: 3\ncontext:\n  scaffold_script: scaffold.sh\n`);
  writeFileSync(`${dir}/prompt.md`, `---\nmax_turns: 120\ntimeout_seconds: 2400\nallowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]\n---\n\n${c.prompt}\n`);
  writeFileSync(`${dir}/scaffold.sh`, fixture);
  for (const g of [...graders, ...c.extra]) writeFileSync(`${dir}/graders/${g.name}.md`, g.body);
}
console.log('built', Object.keys(cases).join(', '));
