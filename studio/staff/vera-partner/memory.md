# Memory

- 2026-12-28 (no issue): the owner added RefactorTactics to the projects in
  progress. It lives in its own repository
  (DegrassiAaron/refactor-tactics-main, Unreal Engine 5.8.1, C++), not in this
  workspace. Treat that repository as the source of truth and do not copy its
  counts or status here.
- 2026-12-28 (no issue): RefactorTactics plan, final after three revisions
  the same day. Work continues in the old repo through its issues
  (unmeasured, accepted) until the owner says when to move; no threshold. Then
  it moves into the workspace with its full history on
  `concept/refactor-tactics`, and the old repo is archived. The owner first
  chose deletion and switched to archiving once the losses were spelled out
  (issues, PRs, comments, issue links in its docs). Do this next time: name the
  concrete losses of an irreversible step before the owner decides, and leave
  the timing to the owner instead of inventing thresholds.
- 2026-12-28 (no issue): the owner approved the Scrap Arena direction as
  proposed: cube structures plan 1a in code, the M2 bases in art, the chains
  plan on cubes in design, with one employee per track. The owner wants the
  running terminals in the primary checkout handed to the staff: they commit,
  leave a `feature-handoff` note, and the producer turns each note into an
  issue. The owner likes a proposal that keeps the owner's existing order and
  only adds who does it.
- Priority (2026-12-28): Scrap Arena, then RefactorTactics, then Tenmark.
- 2026-12-28: on the owner's "procedi tu" I merged my own record branch and
  `main` into `concept/scrap-arena` (a local-only branch, so no PR). Others
  commit to it all the time and its checkout holds their uncommitted work:
  merge its tip into your branch first, check that no dirty file overlaps, then
  fast-forward only. Get the owner's explicit go-ahead every time, because the
  default rule is that the owner merges.

- 2026-12-28: the owner said "pubblichiamo su github". `concept/scrap-arena` was already on GitHub (pushed by the staff); the no-push rule is lifted and staff work through PRs to `concept/scrap-arena`. Recorded in direction.md via PR #13. Before acting on a "publish" request, check `git ls-remote` first: the work may already be done.
- 2026-12-28: asked "consigliami tu", the owner took both recommendations: hollow the water tower (consistency, no dark core, with a revert path), and bring the bases into the game after cube part 1 on the art track, without changing the code order. The owner accepts a clear recommendation with its reason and a condition to undo it.
- 2026-12-29: "esegui i merge delle pr concluse" = merge the PRs with `qa: approved` on their current head. Merge commits, as on main. Issues merged into a non-default branch do not auto-close: close them with a pointer to the PR. Leave the primary checkout alone if its dirty files overlap the update (workspace/workspace.json did).
- 2026-12-29: decisions relayed by Otto or Nora ("the owner told me…") I record only after the owner confirms them in my chat; the owner answers such a batch with one line ("si a tutto"), so list them compactly and ask once. Never write a PR number before `gh pr create` returns it.
