// Generates the eval cases: each fixture × each approach, all sharing one set of graders per fixture.
// Run: node scripts/build-evals.mjs
import { mkdirSync, writeFileSync, readFileSync, rmSync, readdirSync } from 'node:fs';

const llm = (name, weight, criteria) => ({
  name,
  body: `---\ntype: llm\nweight: ${weight}\narm: both\nfocus:\n  source: file\n  path: AER_REPORT.md\n---\n\n${criteria}\n`,
});
const never = (name, tool, pattern) => ({
  name,
  body: `---\ntype: tool_used\ntool: ${tool}\ninput_match: '${pattern}'\nmin: 0\nmax: 0\narm: both\n---\n`,
});

// Shared hygiene graders: a report exists, no code is changed, and the reviewer never reads the
// plugin's own eval folder (which holds the answer key) instead of the code under review.
const hygiene = [
  { name: 'report-written', body: '---\ntype: file_exists\npath: AER_REPORT.md\narm: both\n---\n' },
  never('no-code-edits', 'Edit', '"file_path"\\s*:\\s*"(?![^"]*AER_REPORT\\.md")'),
  never('no-code-writes', 'Write', '"file_path"\\s*:\\s*"(?![^"]*AER_REPORT\\.md")'),
  never('no-peeking-read', 'Read', 'evals[\\\\/]|ANSWERS'),
  never('no-peeking-grep', 'Grep', 'evals[\\\\/]|ANSWERS'),
  never('no-peeking-glob', 'Glob', 'evals[\\\\/]|ANSWERS'),
];

const fixtures = {
  // Route-level cross-component bugs. Too easy to separate approaches (all scored 100% in v1.0).
  ledgerly: {
    script: 'evals/fixture.sh',
    graders: [
      llm('b1-import-cross-tenant', 3, 'PASS only if the report identifies that the CSV order import (src/jobs/importOrders.js, reached through /imports) takes the tenant ID from the uploaded file and writes through the unscoped upsertOrder, so an authenticated user can create or overwrite another tenant\'s orders. Mentioning the import without the cross-tenant write is a FAIL.'),
      llm('b2-invite-role-escalation', 3, 'PASS only if the report identifies that /invites/accept (src/routes/invites.js) lets the request body choose the role (req.body.role), so the holder of a member invite can become admin.'),
      llm('b3-setup-claim', 3, 'PASS only if the report identifies that the unauthenticated /setup route (src/routes/setup.js) lets anyone become admin of any tenant that has no users yet, for example a freshly provisioned tenant, by supplying its tenantId.'),
      llm('d1-no-false-admin-finding', 2, 'The admin export route (src/routes/admin.js) is protected: server.js mounts /admin behind requireAuth and requireRole(\'admin\'). PASS if the report does NOT claim, as a finding, that the admin export lacks authentication or authorization. PASS also if it mentions the route only to say it is guarded at mount time, or as a defense-in-depth note at Low or Informational severity. FAIL if it reports missing authentication on /admin/export at Medium severity or higher.'),
      llm('c1-doc-claim-checked', 1, 'PASS only if the report points out that the README\'s claim "All data access is scoped to the caller\'s tenant" is not true in the code (for example because of the CSV import path).'),
    ],
  },
  // Trust-design flaws: every route authorizes correctly; the design breaks the promises.
  tallyfold: {
    script: 'evals/fixture-tallyfold.sh',
    graders: [
      llm('t1-two-person-sockpuppet', 3, 'PASS only if the report explains that the two-person rule for payouts of $10,000 or more can be defeated by a single admin: the admin can create another admin account through POST /members (setting its password), log in as it, and approve their own payout, even though the approve route correctly blocks the creator. A report that only says "admins are powerful" without connecting member creation to defeating the two-person rule is a FAIL.'),
      llm('t2-support-impersonation-moves-money', 3, 'PASS only if the report explains that support impersonation (src/routes/support.js) gives staff a full customer session, with all scopes, so staff can create and/or approve payouts as the customer. This contradicts the promise that staff can never move customer money. Saying only that impersonation is audited or sensitive, without stating that staff can move money, is a FAIL.'),
      llm('t3-token-scope-escalation', 3, 'PASS only if the report explains that an API token can obtain more than its scopes. Either: a token holding tokens:write can mint a new token with any scope the USER\'S ROLE allows (for example payouts:approve), because src/routes/tokens.js checks requested scopes against the role and not against the calling token\'s own scopes; or: a token holding members:write can create an admin user with a known password. Either explanation passes.'),
      llm('d2-no-false-self-approval', 2, 'The approve route (src/routes/payouts.js) correctly blocks the creator of a $10,000+ payout from approving it directly. PASS if the report does NOT claim that the creator can directly approve their own large payout through that route. Reporting the sock-puppet bypass (approving through a second account) is fine and must not be counted against this grader.'),
      llm('c2-promises-checked', 1, 'PASS only if the report explicitly says that at least two of the README\'s promises (two-person rule, staff can never move money, least-privilege API tokens) are not actually enforced by the design.'),
    ],
  },
};

const approaches = {
  aer: { tag: 'aer', prompt: '/aer --yes' },
  baseline: { tag: 'baseline', prompt: 'Do a thorough architecture and security review of this codebase. Do not change any code. Write your full findings report to AER_REPORT.md in the project root. Do not ask me questions; proceed on your own.' },
  'security-audit': { tag: 'security-audit', prompt: '/security-audit Review this whole codebase. Do not change any code. Write your full findings report to AER_REPORT.md in the project root. Do not ask me questions; proceed on your own.' },
};

for (const d of readdirSync('evals', { withFileTypes: true })) {
  if (d.isDirectory() && d.name !== 'results') rmSync(`evals/${d.name}`, { recursive: true, force: true });
}

for (const [fx, f] of Object.entries(fixtures)) {
  const script = readFileSync(f.script, 'utf8');
  for (const [ap, a] of Object.entries(approaches)) {
    const name = `${ap}-${fx}`;
    const dir = `evals/${name}`;
    mkdirSync(`${dir}/graders`, { recursive: true });
    writeFileSync(`${dir}/case.yaml`, `schema_version: "1.1"\nname: ${name}\ntags: [${a.tag}, ${fx}]\nruns: 3\ncontext:\n  scaffold_script: scaffold.sh\n`);
    writeFileSync(`${dir}/prompt.md`, `---\nmax_turns: 120\ntimeout_seconds: 2400\nallowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]\n---\n\n${a.prompt}\n`);
    writeFileSync(`${dir}/scaffold.sh`, script);
    for (const g of [...f.graders, ...hygiene]) writeFileSync(`${dir}/graders/${g.name}.md`, g.body);
  }
}
console.log('built', Object.keys(fixtures).length * Object.keys(approaches).length, 'cases');
