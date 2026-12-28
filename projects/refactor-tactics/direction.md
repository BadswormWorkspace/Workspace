# RefactorTactics: direction

Only what the owner approved is recorded here, with its date.

## 2026-12-28: finish the open issues, then move the repository, then delete it

Approved by the owner in chat. Done in this order:

1. **Finish the open issues in the old repository.** Work on RefactorTactics
   continues in
   [DegrassiAaron/refactor-tactics-main](https://github.com/DegrassiAaron/refactor-tactics-main),
   through its own GitHub issues, until its open issues are done. To see what
   remains:
   `gh issue list -R DegrassiAaron/refactor-tactics-main --state open`.
   The owner accepted that this work is not measured by the studio ledger,
   which reads only this workspace's repository.
2. **Move the repository into the workspace.** Then RefactorTactics moves into
   this repository under `projects/refactor-tactics/`, **with its full Git
   history**. The owner accepted that the workspace repository grows by the
   size of that history.
   - Its parent branch is `concept/refactor-tactics`, created from `main` like
     `concept/scrap-arena`, and added to `acceptedBases` in
     `studio/config.json` so merged work counts.
3. **Delete the old repository.** Once the move is done, the old repository is
   deleted, not archived.

**Priority.** Scrap Arena first, RefactorTactics second, Tenmark last.

## Notes for the producer

Facts found while preparing this, not decisions:

- **Deleting is irreversible.** The commits survive in the workspace, because
  the history moves with them. What exists only on GitHub is lost: the issues,
  the pull requests and their comments. The repository's documents link to
  issue numbers, and those links will stop working. Before the deletion the
  owner confirms it again, and decides whether to export the issues first.
- The old repository has Git LFS turned off. Its `.gitattributes` says the
  binary Unreal assets are not versioned, so a Git move does not bring them.
  Whoever runs the move has to find out where those assets are and how they
  reach the workspace.
- The repository has its own `AGENTS.md` and `CLAUDE.md`, and the workspace has
  its own. Which rules apply inside `projects/refactor-tactics/` has to be
  settled during the move.
