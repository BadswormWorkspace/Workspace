# Goals

- Make a game: Scrap Arena (working title), a 3D roguelike with block-built
  robots, an isometric bullet-hell overworld and third-person arenas where
  buildings and robots break apart. Specification:
  [projects/scrap-arena/README.md](../projects/scrap-arena/README.md).
- Engine: Godot 4.8 (standard build, GDScript), chosen and installed on
  2026-12-25. The reasons are in the specification.
- First playable milestone: one destructible third-person arena with a
  buildable robot, a few enemy types, and a win and a loss condition.
- Make a second game: Tenmark (working title), a personal third-person game of
  combat puzzle rooms. Skills are cast with seals and runes in front of a webcam
  and shape an elemental tile grid. Specification:
  [projects/tenmark/README.md](../projects/tenmark/README.md).
  - Engine: Godot 4.8 on desktop, with a separate Python process that reads the
    webcam, because Godot 4.8 has no Windows camera feed.
  - First step: M0, a recognition prototype in Python. First playable
    milestone: M1, three small rooms with two enemy types.

Add details as they are decided: the game idea, the engine and the first
playable milestone. Keep the game's specification and decisions in its folder
under `projects/`. Integrate third-party libraries through
[library integration](../processes/library-integration.md).
