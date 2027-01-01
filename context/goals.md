# Goals

- Make a game: Scrap Arena (working title), a 3D game about block-built robots,
  played in runs, with an overworld to travel and arenas, seen from behind the
  robot or in first person, where buildings and robots break apart. Specification:
  [projects/scrap-arena/README.md](../projects/scrap-arena/README.md).
- Engine: Godot 4.8 (standard build, GDScript), chosen and installed on
  2026-12-25. The reasons are in the specification.
- First playable milestone: one destructible third-person arena with a
  buildable robot, a few enemy types, and a win and a loss condition.
- Now (approved 2026-12-28): destructible world part 1 (cube structures) in
  code, the M2 bases and module studies in art, and the chains plan rewritten
  for cubes in design. Who does what:
  [projects/scrap-arena/direction.md](../projects/scrap-arena/direction.md).
- Staff goals for Scrap Arena (approved 2026-12-30): the rewards and rubble
  numbers in design, a handling check of the three machines' variants, and a
  rubble look sheet in art. The code order does not change. See
  [projects/scrap-arena/direction.md](../projects/scrap-arena/direction.md).
- Make a second game: Tenmark (working title), a personal third-person game of
  combat puzzle rooms. Skills are cast with seals and runes in front of a webcam
  and shape an elemental tile grid. Specification:
  [projects/tenmark/README.md](../projects/tenmark/README.md).
  - Engine: Godot 4.8 on desktop, with a separate Python process that reads the
    webcam, because Godot 4.8 has no Windows camera feed.
  - First step: M0, a recognition prototype in Python. First playable
    milestone: M1, three small rooms with two enemy types.
- Make a third game: RefactorTactics, a PC-first competitive tactics game with
  simultaneous turns and deterministic resolution on a multi-level hex map.
  It lives in its own repository,
  [DegrassiAaron/refactor-tactics-main](https://github.com/DegrassiAaron/refactor-tactics-main).
  Work continues there through its issues until the owner decides to move it
  into this workspace, with its history, on the game branch
  `concept/refactor-tactics`; then the old repository is archived. Project card:
  [projects/refactor-tactics/README.md](../projects/refactor-tactics/README.md);
  direction: [projects/refactor-tactics/direction.md](../projects/refactor-tactics/direction.md).
  Added to the projects in progress by the owner on 2026-12-28.
  - Engine: Unreal Engine 5.8.1, C++ for the rules.
  - Release v0.1: a 2v2 offline vertical slice against bots.

Priority, set by the owner on 2026-12-28: Scrap Arena first, RefactorTactics
second, Tenmark last.

Add details as they are decided: the game idea, the engine and the first
playable milestone. Keep the game's specification and decisions in its folder
under `projects/`. Integrate third-party libraries through
[library integration](../processes/library-integration.md).
