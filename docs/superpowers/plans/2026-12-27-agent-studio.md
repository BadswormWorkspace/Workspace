# Agent Studio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the workspace a staff of agent employees: per-employee desks (role, memory, generated record), a start-up rule, hire/fire commands, and a ledger that measures each employee's estimated cost per accepted size point from native CLI transcripts, generation receipts and GitHub.

**Architecture:** Files and conventions under `studio/` plus two Node CLIs. `scripts/studio-ledger.mjs` composes small pure modules in `scripts/studio/` (transcript readers, receipts, prices, GitHub outcomes, ledger, review). `scripts/studio-staff.mjs` hires and fires. Everything that touches the network or Git is injected, so modules are tested with fixtures.

**Tech Stack:** Node 22 ESM (`.mjs`), `node:test`, `gh` CLI, `git`. Python 3 for the fal receipt change. No new npm dependencies.

**Spec:** `docs/superpowers/specs/2026-12-27-agent-studio-design.md`

## Global Constraints

- Stored studio content in English; no volatile totals in prose (name the command instead).
- No changes to `src/`, `desktop/`, `src-tauri/`. Reuse is by reading their formats, not by importing service code that pulls runtime state.
- No new npm dependencies. No new skill folder (`scripts/check-template.mjs` asserts the skill count).
- Size points: `size:S` = 1, `size:M` = 2, `size:L` = 4. Missing size label → unsized.
- Issue branch name: `<issue-number>-<slug>`; issue number = `/^(\d+)-/` on the branch.
- Labels: `staff:<name>`, `size:S|M|L`, `game:<slug>`.
- Employee name: `/^[a-z][a-z0-9-]{1,31}$/`. Worktree: `.claude/worktrees/<name>` (already Git-excluded).
- Partner, producer, QA and playtester are unranked (`ranked: false` in their role front matter); every other role is ranked.
- Efficiency = (issue costs + unattributed cost) ÷ accepted points, EUR; lower is better; `null` when accepted points are 0.
- A model or generation endpoint missing from the price list is unpriced: its cost is never 0, the total is a lower bound (`lowerBound: true`).
- `studio/staff/*/record.md` is Git-ignored and generated only by the ledger.
- Memory limit: `memory.md` over 12 KiB is flagged in the review (my call, spec leaves it to the builder).
- The ledger is read-only towards transcripts and receipts and never sends them anywhere.
- CLIs supported for token counts: Claude Code and Codex. OpenCode, Antigravity, Kimi, shell → `unknown` (lower bound). This narrows the spec's "OpenCode, Antigravity where available"; noted for the owner.
- Tests: `node --test scripts/studio/test/*.test.mjs` via `npm run test:studio`; fal helper tests with `python -m unittest`.

## Review Focus

1. Claude Code writes one assistant message as several JSONL records with the same `message.id` → count it once (Task 3 test `dedupes repeated message ids`).
2. Codex repeats `token_count` events with unchanged cumulative totals, and totals can restart → count deltas of `total_token_usage`, a decrease starts a fresh total (Task 4 tests).
3. A model missing from `prices.json` → cost `null` for that usage, issue `lowerBound: true`, never silently 0 (Task 6 test).
4. An issue without a size label → cost counted, no points, row flagged `unsized` (Task 8 test).
5. Windows paths: roster says `.claude/worktrees/nora`, transcript `cwd` says `d:\Repositories\…\nora` or uses `/` → same path (Task 2 test `samePath ignores case and separators on win32`).

---

### Task 1: Studio desk files and start-up rule

**Files:**
- Create: `studio/README.md`, `studio/roster.md`, `studio/prices.json`, `studio/roles/{partner,producer,game-designer,gameplay-programmer,artist,qa,playtester}.md`, `studio/staff/.gitkeep`, `studio/alumni/.gitkeep`
- Modify: `AGENTS.md` (repository map + "Studio employees" rule), `.gitignore`, `package.json` (scripts)
- Test: `scripts/studio/test/desk.test.mjs`

**Interfaces:**
- Produces: role file format — front matter `---\nrole: <slug>\nranked: true|false\n---` then sections `## Mission`, `## Scope`, `## Limits`, `## Skills`, `## Definition of done`. Roster format — a Markdown table with header exactly `| name | role | cli | model | hired | worktree | predecessor |` (empty predecessor = `-`). Price list format:
  ```json
  { "checked": "YYYY-MM-DD", "usdToEur": 0.0,
    "models": { "<model-id>": { "input": 0, "cacheRead": 0, "cacheWrite5m": 0, "cacheWrite1h": 0, "output": 0 } },
    "generation": { "<provider>/<endpoint>": { "perJob": 0 } } }
  ```
  Model prices are USD per million tokens; `perJob` is USD.
- npm scripts: `"test:studio": "node --test scripts/studio/test/*.test.mjs"`, `"studio:ledger": "node scripts/studio-ledger.mjs"`, `"studio:staff": "node scripts/studio-staff.mjs"`.

- [ ] **Step 1: Write the failing test** `desk.test.mjs`:
  - `every role template has front matter and the five sections` — for each of the seven role files, front matter `role` equals the file stem, `ranked` is `false` exactly for `partner`, `producer`, `qa` and `playtester`, and each `## ` section above is present.
  - `roster starts with the exact header and no rows`.
  - `prices.json parses with checked date, usdToEur > 0 and the models used by the CLIs` — has an entry for `claude-opus-5-5`, `claude-sonnet-5-5`, `claude-haiku-5-5`.
  - `AGENTS.md has the studio start-up rule` — matches `/You are <name>/` and mentions `studio/README.md` and `studio/staff/<name>/memory.md`.
  - `record.md is ignored` — `git check-ignore studio/staff/nora/record.md` exits 0.
- [ ] **Step 2: Run** `npm run test:studio` → FAIL (files missing).
- [ ] **Step 3: Write the files.**
  - `studio/README.md`: the spec's design condensed for employees — layout, work flow (issue → branch `<n>-<slug>` from the parent with `git config branch.<b>.parent` → PR to parent → `qa: approved` / `qa: changes requested` comment → owner decision → memory close-out), one active issue per employee, the `studio` checkout at `.claude/worktrees/studio` (desks are read and written there by path), receipts must be written inside the employee's worktree, role improvements are proposed as PRs to `studio/roles/<role>.md`, memory rules (12 KiB, consolidate older entries; studio-wide lessons → `knowledge/`; game decisions → `projects/<game>/`), employees never edit any `record.md`, and the setup steps for the `studio` branch (Task 11).
  - Role templates: mission and limits from the spec's staff table; skills listed there; producer: sizes every issue before work, never writes game code, proposes hires on the board for owner confirmation, runs `npm run studio:ledger -- --review` and builds the card with `workspace-authoring`; QA: verifies with `gameplay-visual-review`, posts the verdict comment on the PR; partner: discusses with the owner what to create and a project's direction, writes proposals, records approved direction in `projects/<game>/direction.md` and `context/goals.md`, never launches other sessions, writes no code or assets; playtester: plays real builds, files fun and feel findings as issues with captures or clips, never fixes them; artist: local models first (FLUX.1 schnell / FLUX.2 klein, TripoSG, Wan 2.2 TI2V-5B via ComfyUI), fal or Higgsfield only when local quality is not enough, and every job writes a receipt.
  - `roster.md`: a one-line intro plus the header row and separator only.
  - `prices.json`: `"generation"` includes `"local/*": { "perJob": 0 }`; `checked` = the date you verify prices; values from current published Anthropic and OpenAI pricing and a current USD→EUR rate; add the Codex model ids present in your local `~/.codex/sessions` `turn_context.payload.model`. `generation` may start empty.
  - `AGENTS.md`: add `studio/: agent staff, roles and the ledger.` to the map, and a "Studio employees" section: when a chat opens with "You are <name>", read `studio/README.md`, `studio/staff/<name>/role.md` and `memory.md` from the studio checkout, run `gh issue list --label staff:<name> --state open`, state in one line which issue you take or ask the owner; work only in your own worktree.
  - `.gitignore`: `studio/staff/*/record.md`.
- [ ] **Step 4: Run** `npm run test:studio` → PASS; `npm run test:template` → PASS.
- [ ] **Step 5: Commit** `Add the studio desks, role templates and start-up rule`.

### Task 2: Paths and roster

**Files:**
- Create: `scripts/studio/paths.mjs`, `scripts/studio/roster.mjs`
- Test: `scripts/studio/test/roster.test.mjs`

**Interfaces:**
- Produces:
  - `samePath(a: string, b: string, platform = process.platform): boolean` — resolves both; on `win32` compares case-insensitively with `\` and `/` equal; strips a trailing separator.
  - `claudeProjectDir(home: string, cwd: string): string` → `join(home, 'projects', cwd.replace(/[^A-Za-z0-9]/g, '-'))`.
  - `repoRoot(cwd: string): Promise<string>` → parent of `git rev-parse --path-format=absolute --git-common-dir`.
  - `resolveStudioDir({ studio?: string, root: string }): Promise<string>` → `studio` if given; else `<root>/.claude/worktrees/studio/studio` if it exists; else `<root>/studio`.
  - `parseRoster(markdown: string): Employee[]`, `Employee = { name, role, cli, model, hired, worktree, predecessor: string|null }`; `formatRoster(employees: Employee[]): string` (round-trips).
  - `readRole(studioDir: string, role: string): Promise<{ role: string, ranked: boolean, text: string }>`; unknown role → throws `Unknown role: <role>`.

- [ ] **Step 1: Write the failing tests:**
  - `samePath ignores case and separators on win32` — `samePath('D:\\R\\ws\\.claude\\worktrees\\nora', 'd:/R/ws/.claude/worktrees/nora/', 'win32') === true`; `samePath('/a/B', '/a/b', 'linux') === false`.
  - `claudeProjectDir encodes like Claude Code` — `claudeProjectDir('H', 'D:\\Repositories\\badsworm-workspace\\.claude\\worktrees\\nora')` ends with `D--Repositories-badsworm-workspace--claude-worktrees-nora`.
  - `parseRoster reads rows and maps "-" to null`; `formatRoster round-trips`; `parseRoster rejects a wrong header` (throws `Roster header`).
  - `readRole reads ranked from front matter` against a temp studio dir.
- [ ] **Step 2: Run** `npm run test:studio` → FAIL.
- [ ] **Step 3: Implement** the functions above.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Add studio paths and roster parsing`.

### Task 3: Claude Code usage

**Files:**
- Create: `scripts/studio/claude.mjs`, `scripts/studio/test/fixtures/claude/` (small hand-written JSONL)
- Test: `scripts/studio/test/claude.test.mjs`

**Interfaces:**
- Consumes: `samePath`, `claudeProjectDir` (Task 2).
- Produces: `Usage = { at: string, model: string|null, branch: string|null, tokens: { input, cacheRead, cacheWrite5m, cacheWrite1h, output } }` (integers ≥ 0), used by Tasks 4, 6, 8.
  - `claudeUsage(records: object[], worktree: string): Usage[]` — pure.
  - `readClaudeUsage({ home = env.CLAUDE_CONFIG_DIR ?? ~/.claude, worktree }): Promise<Usage[]>` — reads `*.jsonl` and `*/subagents/*.jsonl` in `claudeProjectDir(home, worktree)`; missing dir → `[]`; an unparsable line is skipped.

Mapping: only `type === 'assistant'` records whose `cwd` is `samePath` to the worktree and whose `message.model !== '<synthetic>'`; sidechain records count. `input = input_tokens`, `cacheRead = cache_read_input_tokens`, `cacheWrite5m/1h` from `cache_creation.ephemeral_5m_input_tokens` / `ephemeral_1h_input_tokens` (if that object is missing, all `cache_creation_input_tokens` go to 5m), `output = output_tokens`. `branch = gitBranch`, `at = timestamp`.

- [ ] **Step 1: Write the failing tests:**
  - `dedupes repeated message ids` — three records with one `message.id` (output 10, 10, 40) → one Usage with `output: 40` (keep the record with the largest output).
  - `splits cache writes by ttl` — `cache_creation: { ephemeral_5m_input_tokens: 3, ephemeral_1h_input_tokens: 7 }` → `cacheWrite5m: 3, cacheWrite1h: 7`.
  - `ignores other worktrees and synthetic messages`.
  - `reads subagent transcripts` — fixture dir with `s1.jsonl` and `s1/subagents/a.jsonl` → both counted.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Read Claude Code token usage for the studio ledger`.

### Task 4: Codex usage

**Files:**
- Create: `scripts/studio/codex.mjs`, fixtures under `scripts/studio/test/fixtures/codex/`
- Test: `scripts/studio/test/codex.test.mjs`

**Interfaces:**
- Consumes: `Usage`, `samePath`.
- Produces: `codexUsage(records: object[], worktree: string): Usage[]` (one rollout file); `readCodexUsage({ home = env.CODEX_HOME ?? ~/.codex, worktree }): Promise<Usage[]>` — walks `sessions/**/rollout-*.jsonl`.

Mapping: skip the file unless `session_meta.payload.cwd` is `samePath` to the worktree. `branch = session_meta.payload.git?.branch ?? null` for the whole file (a Codex session's branch is fixed at start; the README tells employees to use one session per issue). Model = latest `turn_context.payload.model` before the event. For each `event_msg` with `payload.type === 'token_count'` and `payload.info.total_token_usage`, take the delta from the previous total (a decrease in `total_tokens` means a restart: the delta is the new total). From the delta: `cacheRead = cached_input_tokens`, `input = input_tokens − cached_input_tokens`, `cacheWrite5m = cache_write_input_tokens ?? 0`, `cacheWrite1h = 0`, `output = output_tokens` (reasoning is already inside `output_tokens`). Zero deltas produce nothing.

- [ ] **Step 1: Write the failing tests:**
  - `counts deltas once when totals repeat` — totals 100 → 100 → 160 → two Usages summing to 160.
  - `restart counts the new total` — totals 500 → 40 → second Usage total 40.
  - `does not double count reasoning or cached input` — delta `{ input_tokens: 100, cached_input_tokens: 80, output_tokens: 20, reasoning_output_tokens: 5 }` → `{ input: 20, cacheRead: 80, output: 20 }`.
  - `uses the branch from session_meta and the latest model`; `skips other worktrees`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Read Codex token usage for the studio ledger`.

### Task 5: Generation receipts

**Files:**
- Modify: `.agents/skills/fal-ai-generation/scripts/fal_job.py` (`submit`), `.agents/skills/fal-ai-generation/scripts/test_fal_job.py`, `.agents/skills/higgsfield-workflow/SKILL.md`; then `npm run skills:sync`
- Create: `scripts/studio/receipts.mjs`
- Test: `scripts/studio/test/receipts.test.mjs`

**Interfaces:**
- Produces: receipt fields `cwd` and `git_branch` on every new fal `job.json`; Higgsfield receipts: the skill tells agents to write `job.json` beside the downloaded output with `{ "provider": "higgsfield", "endpoint_id": <job type>, "request_id": <job id>, "created_at": <ISO>, "cwd": <cwd>, "git_branch": <branch> }`.
  - `readReceipts(worktree: string): Promise<Job[]>`, `Job = { provider, endpoint, at, branch: string|null, path }` — recursive scan for files named `job.json` with `provider` and `endpoint_id`, skipping `.git`, `node_modules`, `.venv*`. A receipt with status `submission_pending` or without `request_id` is ignored (no job was charged for sure), except `provider: "local"`, which needs no `request_id`; `submission_unknown` is kept. The README documents the local receipt: `{ "provider": "local", "endpoint_id": "<tool>/<model>", "created_at", "cwd", "git_branch" }`.

- [ ] **Step 1: Write the failing tests:**
  - Python `test_receipt_records_cwd_and_branch` — patch a new helper `git_branch(cwd) -> str | None` to return `'12-boss-vfx'`; after `submit`, `job.json` has `cwd == os.getcwd()` and `git_branch == '12-boss-vfx'`. `test_receipt_without_git_keeps_null_branch` — helper returns `None`.
  - Node `reads fal and higgsfield receipts with their branch`, `ignores pending receipts and node_modules`, `reads a local receipt without request_id`.
- [ ] **Step 2: Run** `python -m unittest .agents/skills/fal-ai-generation/scripts/test_fal_job.py` and `npm run test:studio` → FAIL.
- [ ] **Step 3: Implement** `git_branch(cwd)` with `git rev-parse --abbrev-ref HEAD` (`None` on any error or `HEAD`), add both fields in `submit` before the first `save_json`; edit the Higgsfield paragraph "Save the returned job ID immediately" to name the receipt above; implement `readReceipts`; run `npm run skills:sync`.
- [ ] **Step 4: Run** both suites and `npm run test:template` → PASS.
- [ ] **Step 5: Commit** `Record the branch on generation receipts and read them for the ledger`.

### Task 6: Prices

**Files:**
- Create: `scripts/studio/prices.mjs`
- Test: `scripts/studio/test/prices.test.mjs`

**Interfaces:**
- Consumes: `Usage`, `Job`, price list format (Task 1).
- Produces: `loadPrices(file: string): Promise<Prices>` (throws on missing `checked` or `usdToEur`); `priceUsage(usage: Usage, prices): number|null` EUR = Σ(tokens × USD per M ÷ 1e6) × `usdToEur`; `priceJob(job: Job, prices): number|null` from `generation["<provider>/<endpoint>"].perJob × usdToEur`, falling back to `generation["<provider>/*"]`.

- [ ] **Step 1: Write the failing tests:** `prices a usage per token class` (exact value from a small table); `an unknown model is unpriced, not free` (`null`); `an unknown endpoint is unpriced`; `a null model is unpriced`; `a local job matches local/* and costs 0`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Price studio token usage and generation jobs`.

### Task 7: GitHub outcomes

**Files:**
- Create: `scripts/studio/github.mjs`
- Test: `scripts/studio/test/github.test.mjs`

**Interfaces:**
- Produces:
  - `issueNumber(branch: string|null): number|null`.
  - `fetchIssues(name: string, gh = runGh): Promise<Issue[]>` → `gh issue list --label staff:<name> --state all --limit 1000 --json number,title,labels,state,stateReason,closedAt,url`; `Issue = { number, title, url, state, stateReason, closedAt, size: 'S'|'M'|'L'|null, game: string|null }`.
  - `fetchPulls(gh = runGh): Promise<Pull[]>` → `gh pr list --state all --limit 1000 --json number,headRefName,baseRefName,state,mergedAt,comments,url`.
  - `issueOutcome(issue: Issue, pulls: Pull[]): { outcome: 'accepted'|'rework'|'rejected'|'open', attempts: number, qa: 'approved'|'changes requested'|null }` — pulls of the issue = `issueNumber(headRefName) === issue.number`; accepted if any is merged into one of `acceptedBases` (the list in `studio/config.json`, `["main"]` by default; a missing or unknown base is not accepted); rejected if the issue is closed with none merged; rework if open and at least one of its PRs was closed unmerged; otherwise open. `attempts` = number of its PRs. `qa` = latest comment on its PRs matching `/^qa:\s*(approved|changes requested)\b/im`.
  - `runGh(args: string[]): Promise<any>` — `execFile('gh', args)`, parses JSON; a non-zero exit throws with `gh` stderr.

- [ ] **Step 1: Write the failing tests** with a fake `gh` returning fixtures: one case per outcome; `attempts counts every PR of the issue`; `qa takes the latest verdict`; `size and game come from labels`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Read studio issue outcomes from GitHub`.

### Task 8: Ledger and record

**Files:**
- Create: `scripts/studio/ledger.mjs`
- Test: `scripts/studio/test/ledger.test.mjs`

**Interfaces:**
- Consumes: Tasks 3–7.
- Produces:
  - `buildLedger({ employee: Employee, ranked: boolean, usage: Usage[], jobs: Job[], issues: Issue[], pulls: Pull[], prices, since?: string }): Ledger`.
  - `Ledger = { employee, ranked, rows: Row[], unattributed: Cost, summary: { cost: Cost, acceptedPoints, rejectedPoints, efficiency: number|null } }`; `Cost = { eur: number, lowerBound: boolean, tokens: { input, cacheRead, cacheWrite5m, cacheWrite1h, output } }`; `Row = { number, title, url, game, size, points: number|null, unsized: boolean, outcome, attempts, qa, cost: Cost, jobs: number, date }`.
  - `formatRecord(ledger: Ledger): string` — Markdown: a generated-file notice ("Generated by npm run studio:ledger. Do not edit."), the summary, then a table with the Row fields.
  - `lockRecord(ledger: Ledger): object` — the JSON snapshot used at dismissal (`{ generatedAt, priceListChecked, ledger }`).

Rules: usage and jobs whose branch gives an issue number of one of the employee's issues go to that row; everything else is unattributed. `since` filters usage and jobs by `at`. Unpriced usage or jobs add nothing to `eur` and set `lowerBound`; the employee's CLI `unknown` (any `cli` other than `claude`, `codex`) sets `lowerBound` on the summary. `efficiency` = `summary.cost.eur ÷ acceptedPoints` when `ranked` and `acceptedPoints > 0`, else `null`; unattributed cost is inside `summary.cost`.

- [ ] **Step 1: Write the failing tests:**
  - `rework and rejected attempts cost and earn nothing` — accepted M (2 points) + rejected S: efficiency = total eur ÷ 2.
  - `unsized issue costs but earns nothing` — row `unsized: true`, `points: null`.
  - `unattributed cost counts in efficiency`.
  - `unpriced usage makes a lower bound`; `an unknown cli makes a lower bound`.
  - `unranked employees get no efficiency but keep cost and tokens`.
  - `formatRecord starts with the generated notice`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Build the studio ledger and generated records`.

### Task 9: Review and the ledger CLI

**Files:**
- Create: `scripts/studio/review.mjs`, `scripts/studio-ledger.mjs`
- Test: `scripts/studio/test/review.test.mjs`, `scripts/studio/test/ledger-cli.test.mjs`

**Interfaces:**
- Consumes: everything above.
- Produces:
  - `buildReview({ ledgers: Ledger[], predecessors: Record<string, object>, memoryBytes: Record<string, number>, prices, since: string|null }): Review` — `Review = { since, priceListChecked, ranked: { [role]: { median: number|null, employees: [{ name, efficiency, acceptedPoints, rejectedPoints, unattributedEur, tokens, lowerBound, predecessor: { name, efficiency }|null }] } }, unranked: [{ name, role, eur, tokens, lowerBound }], worstIssues: Row[] (top 5 by eur ÷ points, accepted rows only), sizes: [{ number, size, employee }], notes: string[], memoryOverLimit: string[] }`. Median per role over employees with non-null efficiency. Notes always include "Costs are estimates from list prices; on a subscription plan they are not what you pay." plus one note per unknown CLI, unpriced model and unpriced endpoint (named).
  - CLI: `node scripts/studio-ledger.mjs [--studio <dir>] (--issue <n> | --all | --review [--since YYYY-MM-DD] [--out <file>])`. `--issue` / `--all` rewrite the affected employees' `record.md` in the studio dir. `--review` writes the Review JSON to `--out` or stdout. Predecessor efficiency comes from `studio/alumni/<predecessor>/record.lock`. Exit 1 with a message when the roster is empty or `gh` fails.
  - `main(argv, deps)` exported from `scripts/studio-ledger.mjs` with `deps = { readClaudeUsage, readCodexUsage, readReceipts, runGh, now }` so the CLI test injects fakes.

- [ ] **Step 1: Write the failing tests:** review — `ranks only within a role`, `partner, producer, qa and playtester appear only as unranked with cost and tokens`, `notes name each unpriced model`, `flags memory over 12 KiB`, `reads predecessor efficiency from record.lock`; CLI — `--review prints JSON for a temp studio with two employees`, `--all writes record.md for each employee`, `an empty roster exits 1`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Smoke run** against the real repo with an empty roster: `npm run studio:ledger -- --review` → exits 1 with "The roster has no employees.".
- [ ] **Step 6: Commit** `Add the studio ledger command and review data`.

### Task 10: Hire and fire

**Files:**
- Create: `scripts/studio/staff.mjs`, `scripts/studio-staff.mjs`
- Test: `scripts/studio/test/staff.test.mjs`

**Interfaces:**
- Consumes: roster and role functions (Task 2), `buildLedger`/`lockRecord`/`formatRecord` (Task 8), `main` deps pattern (Task 9).
- Produces:
  - `hire({ studioDir, root, name, role, cli, model, base, predecessor? }, deps = { git, gh, today })` — validates name pattern, `cli` (`claude` or `codex`), unique among staff **and** alumni, role exists; creates `staff/<name>/role.md` (template copy; with a predecessor, append a "Predecessor" section linking `../../alumni/<p>/dismissal.md` and `record.lock`), empty `memory.md`; appends the roster row; `gh label create staff:<name> --force`; `git worktree add --detach .claude/worktrees/<name> <base>`. Does not copy any memory.
  - `fire({ studioDir, root, name, reason, abandon = false }, deps)` — requires a non-empty reason; refuses if `git -C <worktree> status --porcelain` is non-empty or a local branch in it has unpushed commits or if `jobs/night/<id>/assets/` still holds night outputs, unless `abandon`; copies every `job.json` of the worktree to `alumni/<name>/receipts/` (with or without `abandon`); computes the ledger and writes `alumni/<name>/record.lock`; moves `staff/<name>` to `alumni/<name>` unchanged; writes `dismissal.md` (reason, date, summary line); removes the roster row; `git worktree remove`; prints the employee's open issues (`gh issue list --label staff:<name> --state open`) for the producer to reassign.
  - CLI: `node scripts/studio-staff.mjs hire --name … --role … --cli … --model … [--base <ref>] [--predecessor …]` and `fire --name … --reason "…" [--abandon]`; both end by printing "Commit the change in the studio checkout: <dir>".

- [ ] **Step 1: Write the failing tests** (temp studio dir, fake `git`/`gh` recording calls): `hire creates the desk, roster row, label and worktree`; `hire refuses a name used by an alumnus`; `a replacement links the predecessor and gets no memory`; `fire refuses a dirty worktree unless abandon`; `fire moves the desk, writes dismissal and record.lock, removes the row`; `fire without reason throws`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Add studio hire and fire commands`.

### Task 11: CI, studio checkout and pull request

**Files:**
- Modify: `.github/workflows/*.yml` (the Checks workflow: add `- run: npm run test:studio` after `npm run test:template`, and `python -m unittest .agents/skills/fal-ai-generation/scripts/test_fal_job.py` if Python tests are not already run there), `studio/README.md` (setup section, if Task 1 left it short)

- [ ] **Step 1:** Add the CI steps. Run locally: `npm run lint`, `npm test`, `npm run test:template`, `npm run test:studio` → all PASS.
- [ ] **Step 2:** Make sure `studio/README.md` "Setup" says, in order: after this branch is merged to `main`, `git branch studio main`; `git worktree add .claude/worktrees/studio studio`; hire from that checkout; the producer opens a periodic PR `studio` → `main`; merge `main` into each game's parent branch so the start-up rule reaches game work.
- [ ] **Step 3: Commit** `Run the studio tests in CI`.
- [ ] **Step 4 (after Task 13):** Push `feature/agent-studio` and open a PR to `main` (parent recorded in `branch.feature/agent-studio.parent`). Do not merge: the owner merges.

### Task 12: Night shift queue

**Files:**
- Create: `scripts/studio/night.mjs`, `scripts/studio-night.mjs`, `studio/night-shift.md`
- Modify: `package.json` (`"studio:night": "node scripts/studio-night.mjs"`), `studio/roles/artist.md`
- Test: `scripts/studio/test/night.test.mjs`

**Interfaces:**
- Consumes: local receipt format (Task 5).
- Produces:
  - Queue: a job is a folder `<worktree>/jobs/night/<id>/` with `request.json` = `{ "tool": "comfyui", "model": "<model>", "workflow": "workflow.json", "queued_at", "cwd", "git_branch", "employee" }` and the ComfyUI API-format `workflow.json`. `jobs/` is Git-ignored (add to `.gitignore` if not covered).
  - `inWindow(date: Date, { start = '02:00', end = '07:00' }): boolean` (local time; `end` exclusive).
  - `nextJob(worktrees: string[]): Promise<string|null>` — oldest `queued_at` among folders without `job.json`.
  - *Superseded:* the blocking `runJob` below became non-blocking `submitJob` and `checkJob`: one short step per run, no polling loop (see `studio/night-shift.md`).
  - `runJob(folder: string, comfy = { url: 'http://127.0.0.1:8188', fetch }): Promise<Job>` — POST `/prompt` with the workflow, poll `/history/<prompt_id>` until done or 2 h, download outputs via `/view` into `<folder>/assets/`, write `job.json` `{ provider: 'local', endpoint_id: 'comfyui/<model>', request_id: <prompt_id>, created_at, cwd, git_branch, status: 'downloaded'|'failed', outputs }`. A folder with `job.json` is never run again.
  - CLI: `node scripts/studio-night.mjs [--studio <dir>] [--window 02:00-07:00]` — outside the window prints `outside window, next start <ISO>` and exits 0; inside, runs one job and prints its folder and status, or `queue empty`. ComfyUI not reachable → exit 1 with `ComfyUI is not running at <url>`.
  - `studio/night-shift.md`: the `/loop` prompt for the night session, verbatim, and how to start it: open a Claude Code chat in the studio checkout and type the `/loop` prompt (the first version, `Run npm run studio:night. If it says outside window, wait until the next start. If it ran a job, run it again. If the queue is empty, wait until the next window.`, is superseded: the live prompt is in `studio/night-shift.md`); the limits (session open, PC awake, no paid providers).

- [ ] **Step 1: Write the failing tests:** `inWindow is true at 02:00 and false at 07:00 and 01:59`; `nextJob picks the oldest unrun job across worktrees`; `runJob writes a local receipt and assets` (fake fetch); `a failed prompt writes status failed and is not rerun`; `the CLI exits 0 outside the window without contacting ComfyUI`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5:** In `artist.md`: by day queue local jobs in `jobs/night/`, never run local models during the day unless the owner asks; review night results in the morning.
- [ ] **Step 6: Commit** `Add the night shift queue for local generation`.

### Task 13: Leadership board

**Files:**
- Create: `scripts/studio/board.mjs`, `scripts/studio-board.mjs`, `studio/config.json`
- Modify: `package.json` (`"studio:board": "node scripts/studio-board.mjs"`), role templates of partner, producer, QA, playtester; `studio/night-shift.md`; `studio/README.md`
- Test: `scripts/studio/test/board.test.mjs`

**Interfaces:**
- Consumes: `validateCard` from `desktop/service/card-schema.mjs` (pure module, read-only use), `repoRoot` (Task 2).
- Produces:
  - `studio/config.json` = `{ "board": { "entity": "workspace-company-fbf03d21", "archive": "board-archive.md" } }`.
  - `boardPath(root, config): Promise<string>` — finds the entity in `<root>/workspace/workspace.json` and returns `<root>/workspace/<folder>/content.card.json`; missing entity → throws `Board card <id> not found in workspace.json`.
  - `post({ root, studioDir, author, title, body, status = 'review', now }): Promise<{ id }>` — author must be on the roster or `night-shift` (superseded: the owner is never an author; the owner answers in the app); entry `{ id: '<YYYYMMDD>-<author>-<n>', title: '[<author>] <title>', body, status }` appended; if the card would exceed 200 entries, move the oldest `done` entries to the archive (Markdown, newest last) first, and fail with `Board is full and has no done entries` if none; `validateCard` before writing; write via temp file + rename; set the entity's `updated` in `workspace.json` to today.
  - `setStatus({ root, id, status })`, `list({ root, status? })`.
  - CLI: `node scripts/studio-board.mjs post --as <name> --title "…" --body "…" [--status idea|in-progress|review|done]`, `status --id <id> --to <status>`, `list [--status …]`.
- Night shift: the `/loop` prompt in `studio/night-shift.md` ends the night, on `outside window` or `queue empty` after a night with submitted jobs, with one board post `[night-shift] Night report <date>` listing jobs downloaded and failed (author `night-shift` is allowed in addition to the roster).

- [ ] **Step 1: Write the failing tests** (temp root with a `workspace.json` and an empty Gallery card): `post appends a valid entry with author prefix and id`; `post refuses an author not on the roster`; `a full board archives the oldest done entries`; `a full board without done entries fails and leaves the card unchanged`; `post updates the entity's updated date`; `setStatus rejects an unknown status`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.
- [ ] **Step 5:** Role templates: partner posts proposals and approved direction; producer posts status, hire proposals and the review; QA and playtester post summaries of their findings with links to issues; all of them read open board posts at start-up. README: the board's purpose and the "board for talk, issues for measured work" rule.
- [ ] **Step 6: Commit** `Add the leadership board on the Workspace - Company card`.

After merge (owner, not part of this plan): create the `studio` checkout, choose names, CLIs and models for the seven initial hires; install ComfyUI and the local models with the owner (separate task), then start the night session with the `/loop` prompt in `studio/night-shift.md`, and run `npm run studio:staff -- hire …` for each.
