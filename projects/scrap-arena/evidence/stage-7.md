# Stage 7 evidence: the M1 review

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Reviewed build: `e732bd3`,
the end of stage 6. Stage 7 changes only the evidence tools in
`scripts/dev_run_options.gd`; the game itself is the one the owner played.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

The plan asks for three separate results: the agent's checks pass, the
behaviour is visible in the game, and the owner accepts it after playing.

## The owner's verdict

The owner played build `e732bd3` on 2026-12-26, in the game window the agent
started. That session printed no errors or warnings. The owner's answers:

- **The M1 question.** Is breaking enemies in combat and rebuilding between
  fights fun? **Yes.**
- **Faults:** none seen.
- **Difficulty:** hard, but "too early to say, the models are basic".
- **Outcome in play:** only defeats; the owner did not destroy the Warlord.
- **The agent's choices** (the enemies and their numbers, one attacker at a
  time, the silent dummy, upgrades and bonus rules, the Warlord, the end
  screen): "don't know". They stand as built, not reviewed by the owner.
- **M1 is accepted.**

## Acceptance checks

| M1 check | Agent check, on the reviewed build | Visible in the game |
|---|---|---|
| Shooting off an enemy's weapon stops that enemy firing into that weapon's arc | `test_stage4.gd`: with its east cannon gone, an enemy neither telegraphs nor fires to the east, and still attacks to the north; a gunner without cannons never telegraphs or fires | `stage-7-gunner.png` and `stage-7-gunner-one-cannon.png`: the same staging, two red aim lines, then one with a cannon shot off |
| A weapon on the player's robot fires only at targets within its arc | `test_stage2.gd`: a cannon fires inside its 120 degree arc and holds fire at 70 and 180 degrees | In play, the tank's heavy cannon holds fire until its turret faces the crosshair. A still cannot show a weapon holding fire, so none was captured |
| Destroying a building's supports makes the unsupported part fall, and a robot under it takes damage | `test_stage3.gd`: the dummy under the left bay takes 184 damage from the floor | `stage-7-collapse.png`: the left bay's floor coming down on the dummy |
| A piece collected from an enemy during a fight, mounted in the workshop, works in the next wave | `test_stage5.gd`: the collected cannon fires in wave 2, at level 2 | `stage-7-workshop.png`: a collected cannon's green ghost on the armour's top; in both winning stage 6 runs the collected cannon fired in the final wave |
| A run can end in a win and in a loss | `test_stage6.gd`: destroying the Warlord's core wins, losing the core loses | `stage-6-victory.png` and `stage-6-defeat.png`, from the agent's runs on this build. The owner reached the loss, not the win |
| Frame time during a full building collapse, target p95 under 16.7 ms | Collapse bench below: p95 3.8 to 4.3 ms | Measured in the rendered game at 1600 x 900 |
| The owner plays and decides whether it is fun | Not an agent check | The owner: yes, and M1 is accepted |

## Agent checks

Every check passes on the reviewed build, each with exit code 0:

- `tests/test_stage1.gd` (10 checks, `stage 1: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage5.gd` (47, `stage 5: PASS`)
- `tests/test_stage6.gd` (29, `stage 6: PASS`)

`tests/check_physics_engine.gd` prints only the Jolt pin joint warning. The
main scene runs with `godot --headless --path game --quit-after 1800`. It
exits with code 0 and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-7-gunner.png --scenario=enemy-gunner
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-7-gunner-one-cannon.png --scenario=enemy-gunner-one-cannon
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-7-collapse.png --scenario=collapse --capture-frames=40
> godot --path game --resolution 1600x900 -- --capture=<card>/captures/stage-7-workshop.png --scenario=workshop
```

`<card>` is `workspace/2026-12-25_scrap-arena`. Each run exits with code 0
and prints no errors. Seen in the captures:

- **The gunner, whole:** 16 m ahead, a red aim line from each of its two
  cannons to the player's robot.
- **The gunner with one cannon:** the same staging and framing. One red line
  remains; the other cannon's last cubes lie on the floor, right of the
  gunner in the picture, under a yellow scrap diamond.
- **The collapse:** the left bay's floor tilting down onto the dummy, with
  rubble from the broken front pillars. The right bay stands.
- **The workshop:** the starter repaired, a green ghost of a cannon on top of
  its armour plate. The panel names the final wave and the Warlord, lists a
  cannon and an armour plate, and says it points at the armour plate.

## Measurements

The machine was loaded during these runs: Docker was running for another
project, as in earlier stages. Absolute numbers are higher than in stage 5;
the comparison between builds ran in turn, under the same load.

**A full collapse**, `godot --path game --resolution 1600x900 --
--bench-collapse`, the measure M1 names:

| Run | Frames | Mean | p50 | p95 | Max | All at rest after |
|---|---|---|---|---|---|---|
| 1 | 2126 | 2.248 ms | 2.095 ms | 3.834 ms | 16.071 ms | 4.77 s |
| 2 | 1763 | 2.707 ms | 2.474 ms | 4.331 ms | 17.682 ms | 4.77 s |
| 3 | 4005 | 1.822 ms | 1.594 ms | 3.811 ms | 13.173 ms | 7.28 s |

The target, p95 under 16.7 ms, is met with room to spare. The slowest frame
of each run came 0.48 s after the break, when the floors strike the dummy, as
in stage 3.

**The projectile bench**, 500 projectiles and 12,000 frames after 120 frames
of warm-up, run in turn on stage 5 (`a65e55b`, extracted with `git archive`
into a scratch folder) and on the reviewed build. Both builds carry the bench
fix described below.

```text
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000
> godot --path game --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
```

| Round | Stage 5 | Reviewed build |
|---|---|---|
| 1 | 1.337 ms (p95 2.486, max 13.383) | 1.350 ms (p95 2.408, max 4.819) |
| 2 | 1.270 ms (p95 2.370, max 6.847) | 1.297 ms (p95 2.292, max 8.685) |
| 3 | 1.402 ms (p95 2.549, max 6.686) | 1.308 ms (p95 2.327, max 4.096) |

With the enemies:

| Round | Stage 5 | Reviewed build |
|---|---|---|
| 1 | 2.525 ms (p95 4.295, max 7.100) | 2.646 ms (p95 4.631, max 7.603) |
| 2 | 2.640 ms (p95 5.087, max 8.385) | 2.578 ms (p95 4.582, max 8.098) |
| 3 | 2.700 ms (p95 4.696, max 8.154) | 2.513 ms (p95 4.167, max 10.179) |

- **Stages 6 and 7 cost nothing measurable** over stage 5, with and without
  the enemies.
- **What the enemies did.** In every run all three were alive at the end,
  after 20 or 21 attacks and 89 to 97 shots over 30 to 32 s measured.
- **Not measured:** frame time in the final wave, with the Warlord. No bench
  covers it.

## Faults found by the review

Both were in the evidence tools, not the game, and both are fixed:

- **A bench that never ended.** Under this load the projectile bench without
  enemies ran long enough in game time for the dummy to destroy the player's
  robot. A loss stops the game since stage 2c, so the bench waited forever:
  400 s, then killed by the timeout. Stage 5's build did the same. The
  player's robot is now taken off its layer in every projectile bench, as it
  already was with `--enemies`, so the dummy's shots pass through it. In
  earlier stages the robot took those hits, so these numbers are not
  directly comparable with them.
- **A workshop capture that followed the real mouse.** The first workshop
  capture showed no ghost. The workshop takes its pointing from any mouse
  motion over the window, and the owner's cursor was there. The capture
  scenario now ignores mouse input once it has set the face. The autoplay
  sessions read the real mouse too; keep the cursor off the window while one
  runs.

One scenario was added for this review: `enemy-gunner-one-cannon`, the
gunner's staging with one of its cannons shot off first, for a fair comparison
with `enemy-gunner`.

## Open after M1

- **Difficulty.** The owner found it hard, and did not win, while the agent's
  scripted runs won quickly by aiming perfectly. The owner judged it too
  early to tune with graybox models.
- **The agent's numbers,** not reviewed by the owner: the enemies' ranges,
  telegraphs and damage, one attacker at a time, the silent dummy, salvage
  reach, upgrade costs, bonus rules, the Warlord and the end screen. The
  decision log lists them with their reasons.
- **Known limits** of each stage remain as recorded in `stage-2b.md` to
  `stage-6.md`.
