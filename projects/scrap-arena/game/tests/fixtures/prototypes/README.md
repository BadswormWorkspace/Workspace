# Prototype machines: test fixtures, not game content

These are the robots the game was prototyped with in M1, made only of plain
cubes, and they are test fixtures, not game content. The owner took them out
of the game on 2026-12-26 (design goal 9 of
`workspace/2026-12-25_scrap-arena/m2-design.md`): the game plays only the
detailed machines in `data/`. They stay here because the tests build on them
to check mechanics that stay: legs, joints, the workshop, the bonuses, enemy
behaviour and collapses. The cube robots return as detailed mechs in M2's
part 2, as game content of their own.

## What is here

- `robots/`: the designs of the starter (`player_starter.tres`), the strider
  (`strider.tres`), the target dummy (`target_dummy.tres`) and the Warlord
  (`warlord.tres`).
- `enemies/`: the gunner, walker and Warlord enemy types, built on those
  designs.
- `modules/`: the module types only they use, which no design in
  `data/robots/` has: `armor`, `cannon`, `frame`, `head`, `heavy_core`, `leg`,
  `strider_leg`, `torso` and `waist`. The core, the tank and the vehicle stay
  in `data/`, and the fixtures use them from there.

## Who uses them

- **The tests.** Module types are found by id through `ModuleCatalog`, which
  loads only `data/modules/`. A test that builds a prototype on its own calls
  `M1Level.register_prototypes()` first, which adds `modules/` to the catalog
  for that run.
- **The M1 bench**, `scenes/arena.tscn` with `scripts/levels/m1_level.gd`: the
  M1 arena, where the M1 checks, benches and captures run. Its keys, waves and
  dummy are these fixtures, and it registers their module types when it is
  built.
- **The mount bench**, `scenes/mount_bench.tscn` with
  `scripts/mount_bench/` and `data/mount_bench/`: its three bays carry the
  prototype `cannon`, at its real mass.
- **DevRunOptions** (`scripts/dev_run_options.gd`): its scenarios and
  autoplay sessions that need a prototype run on the M1 bench, and quit with
  code 2 elsewhere.

Nothing else under `scenes/`, `data/` or `scripts/` names a file under
`tests/`, and nothing the game opens reaches these files: not the main scene
(`scenes/district.tscn`), its keys, the workshop, the salvage or the waves.
`tests/test_m2_stage4b.gd` checks both.
