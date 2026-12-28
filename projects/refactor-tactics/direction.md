# RefactorTactics: direction

Only what the owner approved is recorded here, with its date.

## 2026-12-28: move the repository into the workspace

Approved by the owner in chat.

- **Move.** RefactorTactics moves from
  [DegrassiAaron/refactor-tactics-main](https://github.com/DegrassiAaron/refactor-tactics-main)
  into this workspace repository, so studio employees can work on it in their
  own worktrees and the ledger can measure that work.
- **History is kept.** The repository's full Git history comes with it, under
  `projects/refactor-tactics/`. The owner accepted that the workspace
  repository grows by the size of that history.
- **Game branch.** Its parent branch is `concept/refactor-tactics`, created
  from `main` like `concept/scrap-arena`, and added to `acceptedBases` in
  `studio/config.json` so merged work counts.
- **The old repository stays active.** It is neither archived nor deleted.
- **Priority.** Scrap Arena first, RefactorTactics second, Tenmark last.

## Notes for the producer

Facts found while preparing this, not decisions:

- The old repository has Git LFS turned off. Its `.gitattributes` says the
  binary Unreal assets are not versioned, so a Git move does not bring them.
  Whoever runs the move has to find out where those assets are and how they
  reach the workspace.
- The repository has its own `AGENTS.md` and `CLAUDE.md`, and the workspace has
  its own. Which rules apply inside `projects/refactor-tactics/` has to be
  settled during the move.

## Open

- With both repositories active, where new RefactorTactics work happens after
  the move. Until the owner decides, nothing is assumed.
