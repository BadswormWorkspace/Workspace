# RefactorTactics

Added to the studio's projects in progress by the owner on 2026-12-28.

The game lives in its own repository, not in this workspace:
[DegrassiAaron/refactor-tactics-main](https://github.com/DegrassiAaron/refactor-tactics-main).
That repository is the source of truth for the specification, the roadmap and
the current state. This card only points to it and does not copy its counts,
milestones or status, which would go stale.

## In brief

Taken from the repository's README on 2026-12-28.

- A PC-first competitive tactics game with **simultaneous turns**: each player
  plans an action, the game builds a shared snapshot and a deterministic
  resolver applies the decisions.
- A multi-level hex map where elevation, cover, line of sight, terrain and
  topology are part of the strategy. Information is partial: vision, noise and
  team knowledge.
- Simulation and presentation are separate: animations and VFX never decide an
  outcome.
- Engine: Unreal Engine 5.8.1, C++ for the competitive rules, Blueprint and UMG
  for configuration and presentation.
- Release v0.1: a 2v2 offline vertical slice against bots. The competitive
  Standard format is 3v3.

## Where to look

- Current state: `docs/roadmap/roadmap-checkpoint.md` and
  `docs/roadmap/roadmap-v0.1.md` in that repository.
- Product plan: `docs/product/piano-canonico-mvp.md`.
- The repository's own working rules: its `AGENTS.md` and `CLAUDE.md`.

## Not yet decided

Recorded here so nobody assumes an answer:

- Whether studio employees work on it, and how: their worktrees and the ledger
  cover only this workspace's repository.
- Its priority against Scrap Arena and Tenmark.
- A direction beyond the repository's own roadmap. When one is approved, it
  goes in `direction.md` in this folder.
