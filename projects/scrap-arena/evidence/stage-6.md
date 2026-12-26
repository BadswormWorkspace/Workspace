# Stage 6 evidence: a complete run

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on. Base revision: `a65e55b` plus
the stage 6 changes in `game/`.

Commands run from `projects/scrap-arena/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`.

The owner gave the go-ahead for stage 6 on 2026-12-26 and left the agent to
build it overnight. The Warlord, its numbers and the end screen are the
agent's choices, for the owner's review (decision log).

## What was built

- **The run** (`scripts/arena.gd`). A run is wave 1, the workshop, then the
  final wave (`Arena.run_waves`).
  - Wave 1 is the three enemies of stage 5: gunner, walker and siege tank.
  - The final wave is the Warlord and a gunner. "Final wave: destroy the
    Warlord" shows as it begins, and the status line says "Final wave".
  - The workshop before it says "the final wave comes next, led by the
    Warlord".
  - Destroying the gunner does not end the final wave; only the Warlord
    counts.
- **The Warlord** (`data/robots/warlord.tres`, `data/enemies/warlord.tres`).
  A strider-legged robot, rust red, 5 m wide, 7 m tall and 4.5 m deep, built
  from 15 modules:
  - two strider legs;
  - a hip of four frames around a **heavy core**;
  - an armour plate under the hip;
  - a waist carrying a torso, a head, a heavy cannon at chest height, a
    second armour plate and two stacked cannons.

  Most modules start at level 2 or 3. The bonus rules give it a shielded
  core, front frame and torso, paired cannons, and all three weapons under
  the head's fire control. Its weight brings its mobility to 0.63.
- **The heavy core** (`data/modules/heavy_core.tres`). A new core module of
  4 x 2 x 4 cubes of 20 health each, so the Warlord's core holds 800 at
  level 2, against 80 for the other robots. Only the Warlord uses it. The run
  ends when it is destroyed, so it never becomes salvage.
- **How the Warlord fights.**
  - It holds about 24 m, moving at 0.6 of its speed and standing still to
    attack.
  - For 1.3 s it shows a thick cyan line from each weapon whose arc covers
    the player. The aim locks for the last 0.4 s, then each weapon fires two
    shots 0.3 s apart.
  - Its attack pause is 3 s, 2.4 s with fire control.
  - At its range the heavy cannon covers the player: the runs saw all three
    weapons fire from 23.8 m to 32.2 m. At 14 m the heavy cannon cannot point
    low enough, and only the two cannons fire.
- **The leader label.** At the top of the screen, while the Warlord fights:
  its name, its core health and its weapons, such as "WARLORD | Core 800/800 |
  Weapons 3".
- **The end of the run.**
  - **Win and loss.** Destroying the Warlord's core wins the run; losing the
    player's core loses it. Whichever comes first counts: destroying the
    Warlord after the loss does not win.
  - **The end screen** (`scripts/end_screen.gd`) replaces the stage 2c loss
    message. It shows:
    - "Victory" in green with "The Warlord is destroyed", or "Defeat" in red
      with "Your robot is destroyed in wave N";
    - two lines on the run: waves cleared, enemies destroyed, modules
      collected and time in the arena;
    - a Play again button;
    - "Enter or R to play again, 1 2 3 to choose a robot".
  - **What stops.** The crosshair, threat markers, status line, banners and
    salvage markers are hidden. The enemies left stop fighting, and nothing
    more is counted or collected.
  - **The pause.** The pieces fall for 2 s, then the game stops until the
    player restarts. Enter, R, the button and keys 1 to 3 all work while it
    is stopped, and each starts a new run at wave 1.
- **Robots no longer ride robots** (`scripts/robots/robot_body.gd`). Only the
  world and loose pieces carry a robot that stands on them. See the first
  fault below.
- **Agent sessions** (`scripts/autoplay_run.gd`). `--autoplay-session=run`
  plays a whole run, and `run-loss` stops fighting back in the final wave.
  The stage 2c and stage 5 checks were adjusted: the first reads the end
  screen, the second keeps wave 1 for its second wave.

## Automated checks

```text
> godot --headless --path game -s res://tests/test_stage6.gd
PASS  the Warlord builds all 15 modules around a heavy core
PASS  it is larger than every enemy of wave 1, with more modules and a core more than twice as strong: 158 m3, 15 modules, core 800 (Gunner 27 m3, 7 modules, core 80, Walker 60 m3, 10 modules, core 80, Siege tank 90 m3, 9 modules, core 80)
PASS  it carries three weapons: ["heavy_cannon", "cannon", "cannon"]
PASS  the armour plate under its hip shields the core, its cannons are paired, and all three weapons are under fire control: { "shielded": 3, "fire control": 3, "paired": 2 }
PASS  its weight slows it: mobility 0.63
PASS  the Warlord enemy is a leader
PASS  a run is wave 1, then the final wave
PASS  only the final wave has a leader, the Warlord: ["res://data/enemies/warlord.tres", "res://data/enemies/gunner.tres"]
PASS  a robot that appears where the player was is not carried away with it (moved 0.4 m)
PASS  at its range (24 m) the Warlord's telegraph names all three of its weapons (3)
PASS  the run starts with wave 1, with no leader: Wave 1
PASS  destroying wave 1 clears it
PASS  the workshop says the final wave comes next, led by the Warlord: WORKSHOP: the final wave comes next, led by the Warlord. Enter starts it.
PASS  Enter starts the final wave: the Warlord and a gunner, after the player ([&"gunner", &"warlord"])
PASS  the screen names the leader to destroy and shows its core: WARLORD   |   Core 800/800   |   Weapons 3
PASS  destroying the gunner neither wins nor clears the wave; its salvage lies on the floor
PASS  losing its torso does not end the Warlord
PASS  destroying the Warlord's core wins the run: Victory / The Warlord is destroyed
PASS  the end screen sums up the run: Waves cleared 2 of 2   |   Enemies destroyed 5 | Modules collected 0   |   Time in the arena 0:00
PASS  the fight's HUD is hidden behind it
PASS  the salvage markers are gone (2 before)
PASS  the enemies left stop fighting
PASS  the pieces fall for 2 s, then the game stops
PASS  nothing more is counted or collected once the run is over
PASS  Enter on the end screen starts a new run at wave 1, not a workshop
PASS  losing the core in the final wave loses the run: Defeat / Your robot is destroyed in wave 2 / Waves cleared 0 of 2   |   Enemies destroyed 0 | Modules collected 0   |   Time in the arena 0:00
PASS  destroying the Warlord after that does not win
PASS  the stopped game offers Play again: Enter or R to play again, 1 2 3 to choose a robot
PASS  the Play again button starts a new run at wave 1
stage 6: PASS
```

Exit code 0.

- **Fast forward.** The checks destroy cores directly, with the enemies'
  attacks off, so the times in the end screen's lines are 0:00.
- **The lost run.** That check jumps straight to the final wave, so no wave
  counts as cleared.
- **The regression check** places a robot where the player has just been
  teleported from. Without the fix it fails: the robot moves 20.2 m. It was
  run once with the fix taken out to confirm this.

The earlier checks pass with exit code 0 after the last change:

- `tests/test_stage5.gd` (47 checks, `stage 5: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage1.gd` (10, `stage 1: PASS`)

`tests/check_physics_engine.gd` still prints only the Jolt pin joint warning.
The main scene runs with `godot --path game --resolution 1600x900
--quit-after 1800`. It exits with code 0 and prints no errors or warnings.

## Native captures

```text
> godot --path game --resolution 1600x900 -- --capture=<scratch>/enemy-warlord.png --scenario=enemy-warlord
```

`stage-6-warlord.png` comes from this staged capture: the arena jumps to the
final wave and keeps the Warlord alone, 24 m ahead. It shows:

- three thick cyan lines from the heavy cannon and both cannons to the
  player's robot;
- the leader label "WARLORD | Core 800/800 | Weapons 3";
- the message "Final wave: destroy the Warlord".

The end screens come from the agent's runs below:

- `stage-6-victory.png`: "Victory", "The Warlord is destroyed", waves
  cleared 2 of 2, enemies destroyed 5, modules collected 20, 1:14 in the
  arena. Behind it, the Warlord's wreck comes apart.
- `stage-6-defeat.png`: "Defeat", "Your robot is destroyed in wave 2",
  waves cleared 1 of 2, enemies destroyed 3, modules collected 13, 1:14.
  The starter lies broken in front of the camera.

The `victory` and `defeat` scenarios of `DevRunOptions` stage the same
screens without a run; their counts are those of a staged scene.

## Frame time

Not measured in this stage. The projectile bench runs wave 1, which stage 6
does not change. What the stage adds runs only in the final wave or at the
end: the larger enemy, one label and the end screen. The stage 7 review
collects the measurements.

## Agent playthrough

`AutoplayRun`, through the input actions. It plays wave 1, the salvage and
the workshop as the stage 5 session does: it mounts a collected cannon and
upgrades it when there is scrap enough. Then it fights the final wave, waits
for the game to stop, logs and captures the end screen, and presses Enter.

One change to how the script plays, made after its first run: it aims at the
nearest enemy that can still fire, and at the nearest one only when none
can. See the last fault below.

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=run
[ 23.33 s] Siege tank destroyed (4 shots fired, shortest warning 1.22 s, unannounced 0)
[ 41.73 s] Gunner destroyed (15 shots fired, shortest warning 0.82 s, unannounced 0)
[ 41.75 s] wave 1 cleared after 41 s: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 3 intact, 4 working, 0 damaged | enemies: none
[ 61.71 s] left click: Mounted Cannon L1
[ 61.88 s] U: Upgraded to Cannon L2
[ 62.53 s] final wave: Starter | Core 80/80 | Weapons 3 | Mobility 96% | Modules: 8 intact, 0 working, 0 damaged | enemies: Warlord 15 modules at 49 m, Gunner 7 modules at 46 m
[ 64.46 s] Warlord telegraphs at 32.2 m, in view, with 3 weapons
[ 67.93 s] Gunner destroyed (3 shots fired, shortest warning 0.82 s, unannounced 0)
[ 68.50 s] Warlord telegraphs at 23.8 m, in view, with 3 weapons
[ 72.53 s] Warlord telegraphs at 14.0 m, in view, with 2 weapons
[ 75.75 s] Warlord lost its heavy_core
[ 75.76 s] Warlord destroyed (14 shots fired, shortest warning 1.32 s, unannounced 0)
[ 75.78 s] wave 2 won after 13 s: Starter | Core 71/80 | Weapons 3 | Mobility 100% | Modules: 5 intact, 3 working, 0 damaged | enemies: none
[ 75.78 s] the run is won
[ 77.93 s] end screen: Victory | The Warlord is destroyed | Waves cleared 2 of 2   |   Enemies destroyed 5 | Modules collected 20   |   Time in the arena 1:14 | game stopped: true
[ 78.11 s] pressing Enter
[  0.35 s] after Enter: wave 1, running, end screen hidden, game running, player complete | enemies: Gunner 7 modules at 19 m, Walker 10 modules at 27 m, Siege tank 9 modules at 27 m
```

```text
> godot --path game --resolution 1600x900 -- --autoplay=<scratch folder> --autoplay-session=run-loss
[ 44.04 s] wave 1 cleared after 44 s: Starter | Core 80/80 | Weapons 2 | Mobility 100% | Modules: 4 intact, 3 working, 0 damaged | enemies: none
[ 68.00 s] final wave: Starter | Core 80/80 | Weapons 3 | Mobility 96% | Modules: 8 intact, 0 working, 0 damaged | enemies: Warlord 15 modules at 31 m, Gunner 7 modules at 34 m
[ 68.17 s] standing still without firing back
[ 69.96 s] Warlord telegraphs at 27.9 m, out of view, marked at 145 degrees from ahead, with 3 weapons
[ 71.62 s] Gunner telegraphs at 20.2 m, out of view, marked at 72 degrees from ahead, with 2 weapons
[ 74.00 s] Warlord telegraphs at 27.9 m, out of view, marked at 145 degrees from ahead, with 3 weapons
[ 75.60 s] wave 2 lost after 8 s: Core destroyed - press R to restart | enemies: Warlord 15 modules at 28 m, Gunner 7 modules at 18 m
[ 75.60 s] the run is lost
[ 77.76 s] end screen: Defeat | Your robot is destroyed in wave 2 | Waves cleared 1 of 2   |   Enemies destroyed 3 | Modules collected 13   |   Time in the arena 1:14 | game stopped: true
[ 77.93 s] pressing Enter
[  0.34 s] after Enter: wave 1, running, end screen hidden, game running, player complete | enemies: Gunner 7 modules at 19 m, Walker 10 modules at 27 m, Siege tank 9 modules at 27 m
```

Lines are shortened and most are left out. Every run exits with code 0 and
prints no errors.

Runs on the final build:

| Session | Wave 1 | Final wave | End screen | After Enter |
|---|---|---|---|---|
| `run` | cleared in 32 s | Warlord destroyed after 9 s, core 80/80 | Victory, 1:11 | wave 1, complete robot |
| `run` | cleared in 41 s | Warlord destroyed after 13 s, core 71/80 | Victory, 1:14 | wave 1, complete robot |
| `run-loss` | cleared in 44 s | stood still, core destroyed after 8 s | Defeat in wave 2, 1:14 | wave 1, complete robot |

- **The win** is reached in play: in both `run` sessions the starter cleared
  wave 1, mounted the collected cannon and destroyed the Warlord's core.
- **The loss in these runs is scripted.** In `run-loss` the robot stops
  firing and dodging in the final wave, so the Warlord and the gunner
  destroy it in 8 s.
- **A loss in play.** The first `run` session ended in a defeat in wave 1,
  which the final build leaves as it was. The script went on firing at the
  gunner after the gunner had lost both cannons, while the siege tank wore its
  core down from behind. The robot was destroyed after 47 s. The end screen
  read "Defeat | Your robot is destroyed in wave 1", and Enter started a new
  run.

The session found five faults, all fixed before the runs above:

- **The Warlord flung 20 m.** A Warlord placed where the player had just
  been teleported from jumped 20 m to the player in one frame. For a frame it
  stood on the player's body, which had not yet left. Godot carries a body
  standing on another body along with it, so the Warlord was flung with the
  player's move. Robots are now carried only by the world and loose pieces.
- **The heavy cannon too high.** On the waist's top it could not point low
  enough at the player at 18 m, the Warlord's first range. It moved to chest
  height and the range went to 22 m. The Warlord then stood at 18.2 m, where
  it stops backing off (range minus 4 m). From there the heavy cannon needed
  10.6 degrees down and can point 10. The range went to 24 m.
- **A cluttered end screen.** A salvage marker hung over the title, the wave
  message showed through, and the threat arrows stayed. All three are now
  hidden.
- **The Warlord's tint.** The first pink was too close to the starter's
  cannons, so it became rust red.
- **The script's aim.** The loss in play above: the script kept firing at an
  enemy without weapons. It now aims at the nearest enemy that can still
  fire. This fault was in the script, not the game.

**For the owner's review.**

- **The Warlord falls fast.** In every win it fell in 7 to 13 s of the final
  wave. With an ordinary core at level 1, two runs took 7 s each. At level 3,
  with the armour plate under the hip, two took 8 s and 7 s. With the heavy
  core, the runs above took 9 s and 13 s.
- **The script aims perfectly.** It aims at the core directly, which a
  player does not.
- **Getting close.** At 14 m only the two cannons fired, so a player who
  closes in avoids the heavy cannon.
- The owner's play test decides whether the Warlord needs to be tougher.

## Known limits

- **Two waves.** A run is wave 1 and the final wave; there is no choice of
  route or reward between them.
- **The same arena.** A new run starts the same arena with the same enemies
  in the same places.
- **The heavy cannon up close.** It could not reach the player at 14 m (see
  above). Where between 14 m and 23.8 m it starts to reach was not measured.
- **The leader label** uses the Warlord's attack colour, cyan, not its tint.
- **The heavy core** exists only on the Warlord and is never salvage.
- **Owner play test pending.**
