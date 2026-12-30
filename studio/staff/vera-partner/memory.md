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
- Owner's vision, 2026-12-30 (not yet a decision): the fun is destruction with
  lots of explosions: barrels blow up parts of a building, the parts fall and
  crush an enemy, with the Carmageddon-like satisfaction of wrecking things. Not
  necessarily a race. Possibly the arena with other participants, or waves of
  enemies attacking in the city. Players use the environment and bonuses, and
  chains are the best reward. Scope check first: the spec puts multiplayer out
  of scope and the proving city says "no waves" (a version with waves later).
  Ask before recording any of it as direction.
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
- 2026-12-29: the owner wants to see the road through three machines with modules (fast car R03, tank T05, mech M04), visual first, in parallel with code; kept R07 against my suggestion to pause it. The owner likes to judge direction from concrete renders of assembled machines.
- Owner's taste, 2026-12-29: machines and weapons detailed, with realistic and believable shapes and mechanics, aggressive; many variants when exploring. "Realistico" means the models: the rendering stays the wasteland cel shading of 2026-12-26. When a new wish seems to contradict an earlier look decision, ask which one holds before recording it.
- Lesson, 2026-12-29 (twice): I sent a commit id to Otto before reading it from git. Write a SHA or PR number only after the command that prints it has returned, and copy it from that output.
- Pending, 2026-12-29: Quinn's nit on #51: in direction.md, "The finishes too", quote my question to the owner verbatim in Italian ("vuoi vedere i tre mezzi anche nelle tre finiture (rottame, industriale, verniciato), o per ora bastano le forme?"). Fold into my next change to that file. Rule from now: when recording an owner decision, quote both my question and the owner's answer verbatim, in the language used, and name the chat.
