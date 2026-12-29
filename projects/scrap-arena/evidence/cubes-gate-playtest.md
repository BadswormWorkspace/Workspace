# Cube structures, plan 1a gate: play test

Issue #19. Played by pip-playtester on 2026-12-29. No game code was changed.

## What was played

- **Build:** `concept/scrap-arena` at `5bce0bacfee60d46a21bcc8de19750654d71a460`
  (merge of PR #16). Compared against its first parent `2273711` (the build
  before plan 1a) for the visual checks.
- **Machine:** Windows 11, Intel Core i7-12700K, NVIDIA GeForce RTX 4070
  (Vulkan, Forward+), Godot 4.8.stable, native and windowed at 1600x900,
  vsync off in the benches. **Other processes were not all closed.** A
  headless Blender run of another employee (`build_weapon_review.py`, 10
  threads) was running when I started and when the first seven district
  captures were taken; I did not close it, because it was not mine. It was
  gone before the interactive play and every timing quoted below
  (`Get-Process blender,Godot*` returned nothing apart from the game under
  test). The static captures do not depend on frame time.
- **How it was driven.** The district was played with real keyboard and mouse
  input sent to the game window (`W`/`A`/`S`/`D`, mouse look, left click), with
  `--hold-fire` so the siege tanks did not shoot. Captures are native window
  grabs. The scripted `--capture --scenario=...` views, the scale bench and the
  district benches were run on top of that. It is a play test by an agent
  driving the input, not by the owner's hands: **feel questions (weight of the
  controls, whether a hitch is annoying) are not answered here.**

## How to reproduce

Commands run from `<repo>/projects/scrap-arena/game/`. `godot` stands for
`Godot_v4.8-stable_win64.exe` (the `_console` build for headless and to read
the log), `<captures>` for a folder outside the repository, `<before>` for an
empty folder outside the repository.

**Import** (once per checkout, including the "before" one):

```
godot --headless --path . --import
```

**The seven district captures**, one run each, output
`<captures>/<name>.png`, native 1600x900:

```
godot --path . --resolution 1600x900 -- --capture=<captures>/<name>.png --scenario=<name>
```

with `<name>` in `overview`, `aerial`, `kit-standing`, `kit-fragments`,
`kit-cracked`, `kit-catwalk`, `look`.

**The "before" build, `2273711`.** Extracted with `git archive`, no worktree
and no checkout, so the working tree stays on the issue branch:

```
git archive 2273711 projects/scrap-arena/game | tar -x -C <before>
cd <before>/projects/scrap-arena/game
godot --headless --path . --import
godot --path . --resolution 1600x900 -- --capture=<captures>/before-<name>.png --scenario=<name>
```

for `<name>` in `overview`, `aerial`, `kit-cracked`. The first run after the
import of that build once ended with a script error before saving
(`overview`); a second run saved it, so repeat a run that prints
`SCRIPT ERROR` before comparing.

**Scale bench**, the timing run (no captures, which is what the numbers in
finding 2 are), run twice:

```
godot --path . --resolution 1600x900 res://scenes/scale_bench.tscn
```

The same command with `-- --capture-dir=<captures>` saves the middle frame of
each phase as `cubes-stage-1-scale-<phase>.png`. The bench says that its frame
times are not valid in that run, so the captures and the timings come from
separate runs.

**District benches**, each from the same folder:

```
godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --bench-drive
godot --path . --resolution 1600x900 -- --bench-collapse
```

**Vsync.** I changed no setting. The benches turn it off themselves: the scale
bench always (`scale_bench.gd`, `window_set_vsync_mode(VSYNC_DISABLED)`) and
the district benches whenever `--bench=` or `--bench-collapse` is given
(`dev_run_options.gd`). They print `vsync: disabled` in their report. The
captures and the interactive play ran with the project's own setting, which
the project leaves at the engine default.

**Interactive play** is not scripted in the repository. I drove it from a
script outside it that sent `W`/`A`/`S`/`D`, relative mouse moves and left
clicks to the game window, started as
`godot --path . --resolution 1600x900 -- --hold-fire`; the steps are in the
next section.

## What I did, in order

1. Imported the project, then captured the district scenarios `overview`,
   `aerial`, `kit-standing`, `kit-fragments`, `kit-cracked`, `kit-catwalk` and
   `look` at 1600x900. Extracted `2273711` and captured `overview`, `aerial`
   and `kit-cracked` there for a before and after.
2. Played the district: drove forward from the spawn (rammed a siege tank),
   drove to the water tower, drove under its legs, looked up at its tank from
   below, fired at it, backed against the east wall, restarted with `R`.
3. Fired at the barrier and at the open ground, once for a few seconds and
   once for six seconds on one spot.
4. Aimed at the right storage tank from about 35 m and fired for three seconds.
5. Ran the scale bench (drive, collapse, dig), then the district benches
   `--bench=500 --enemies`, `--bench=500 --bench-drive` and `--bench-collapse`.

## What I saw

- **Cel look, normals, faces:** in the seven district captures and in the
  interactive play there are no cel-band seams, flat shading, missing faces or
  holes where cubes meet that were not in `2273711`. `overview`, `aerial` and
  `kit-cracked` look the same before and after, including the dashed dark
  lines on the brick wall in `kit-cracked`, which are in both builds.
- **Projectiles:** at 35 m a shot reaches the crosshair on the storage tank,
  throws sparks and neither passes through nor stops short. On open ground each
  shot raises a dust puff at the crosshair. On the barrier the same.
- **Collapse (scale bench capture):** the tower leans and its upper part tips as
  one block; nothing visibly detaches from the pieces below it.
- **Water tower from below:** the tank is closed on its underside and the
  legs read well from close.

## Findings

Each finding says how to reproduce it. None is sized: the producer decides.

1. **The ground cannot be dug in the district.** Six seconds of fire on one
   spot of open ground raised dust and left no hole. `GroundGrid.remove_cell`
   is called only by `scripts/bench/scale_bench.gd`, so the dig the issue asks
   to play exists in the bench, not as something the player does. Reproduce:
   run the game, hold left click on the ground ahead of the vehicle for six
   seconds, compare the spot before and after. The scale bench does dig
   (222 cells of ground in its phase) and shows small dark holes in the ground.
2. **Single slow frames.** Two runs of the scale bench at 1600x900, no captures:
   drive max 56.2 ms and 73.3 ms with p95 under 9.6 ms; collapse max 25.8 ms
   and 28.2 ms; dig max about 12 ms. `--bench-collapse` in the district: p95
   3.07 ms, one frame of 29.1 ms 0.03 s after the pillars break. The p95
   targets hold; the maxima are the hitches. I did not feel them because I
   was not at the controls; the owner should say if the one at the start of a
   collapse reads as a stutter. Reproduce: `godot --path . --resolution
   1600x900 -- --bench-collapse`, read "slowest frames".
3. **Cannot aim at the water tower's tank from under it.** Under the legs the
   camera is at its upward limit and the crosshair stays between the legs, so
   shots go into the sky; the tank above the crosshair cannot be hit from that
   spot. Reproduce: drive to the tower base (north east of the yard), pitch the
   camera fully up and fire. From a distance the tank is aimable.
4. **Vehicle stuck between the east wall and the tower legs (unconfirmed).**
   After driving under the tower I could not get the vehicle out in one
   attempt with `W` + `A` for two seconds then `W`; three siege tanks were
   crowded beside it. It may be my steering. Reproduce: drive onto the
   tower's footprint with the wall on the right and try to leave forward.
5. **After `R` the mouse is released, so the first click is not a shot.** With
   the mouse not captured the first click only captures it. A player who
   restarts and clicks at once loses that shot. This follows `camera_rig.gd`
   and may be intended; it is a feel note.
6. **Storage tank takes no visible damage from the starting weapon.** Three
   seconds of fire at 35 m left it unmarked. Probably damage per hit against
   cube health; the owner decides whether that reads as "solid" or as "my
   shots do nothing".
7. **Aerial view is a wall of orange haze.** From the `aerial` camera the
   containers and tanks read as dotted patterns and the district is washed out.
   It is the same in `2273711`, so it is not plan 1a's, but it is the first
   thing the aerial view shows.

## Not covered

- I did not collapse a building by hand: the district collapse was measured
  only with `--bench-collapse`, and the scale tower from the bench capture.
- I did not get close to a storage tank to look at its inside or the shot's
  path through it. The hollow interior of the storage tank and of the tank
  of the water tower were not seen.
- The other design (tank, key `2`) and the enemies' own fire (`--hold-fire`
  was on) were not played.
- Only the starting weapon was fired.
