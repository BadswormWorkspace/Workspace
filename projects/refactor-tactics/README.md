# RefactorTactics

Added to the studio's projects in progress by the owner on 2026-12-28.

The game lives in its own repository,
[DegrassiAaron/refactor-tactics-main](https://github.com/DegrassiAaron/refactor-tactics-main),
where work continues through its issues until the owner decides to move it.
Then it moves into this workspace with its history and the old repository is
archived (see
[direction.md](direction.md)). Until the move is done, that repository is the
source of truth for the specification, the roadmap and the current state. This
card only points to it and does not copy its counts, milestones or status,
which would go stale.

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

## Direction

Approved direction is in [direction.md](direction.md).
