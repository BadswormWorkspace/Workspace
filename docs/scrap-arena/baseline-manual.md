# Scrap Arena: manual of the Godot baseline

Issue #406, 2027-01-01, by ilan-gameplay-programmer. How to start the game of
`concept/scrap-arena`, play it, use its development options and run its tests. Read
from the code at `b085191f`. What the game does, with its numbers:
[rules and numbers](baseline-rules.md).

**What was tried**, on Windows and without a window: restoring the assets, the import,
the tests in the three ways below, and loading every scene, and the options
`--design`, `--hold-fire`, `--debug-hangar` and `--sound`, for a moment. Nothing was
played or looked at, and the benches, the captures and the scripted sessions were not
run.

## Before the first start

1. **Godot 4.8-stable**, standard build (`4.8.stable.official.6b1d9928d`). Below,
   `godot` stands for its executable. On Windows use the console one, which prints to
   the terminal.
2. **The assets.** Models and sounds are not on GitHub. From the repository root:

   ```
   npm run assets -- restore
   ```

   It needs the studio's [asset store](../asset-store/README.md) on the same
   computer.
3. **The import**, once in a new checkout, and again after new assets:

   ```
   godot --headless --path projects/scrap-arena/game --import
   ```

## Start the game

From the repository root:

```
godot --path projects/scrap-arena/game --resolution 1600x900
```

It opens the industrial district with the vehicle. The game starts without sound: `M`
turns it on.

## Controls

Source: `projects/scrap-arena/game/scripts/input_actions.gd`. Letters are places on
the keyboard, so they stay where they are on any layout.

### In a fight

| Key | What it does |
|---|---|
| `W` `S` | drive forward and back; on wheels `S` brakes first |
| `A` `D` | steer on wheels; on tracks, turn, also standing still |
| Mouse | aim |
| Left button | fire every weapon that reaches the crosshair; hold it to go on |
| Right button, held | look round without moving the aim |
| `Enter` | with the wave cleared: open the workshop |
| `1` `2` | start again with the vehicle or the tank |
| `R` | start again from the first wave |
| `M`, or the button at the top right | sound on and off |
| `Esc` | free the mouse |

Salvage is collected by driving close to it.

### In the workshop

| Key | What it does |
|---|---|
| Mouse | point at a face: green where the part fits, red with the reason where it does not |
| `Q` `E` | previous and next part held |
| `F` | turn the part |
| Left button | mount it |
| Right button | take off the part pointed at |
| `U` | upgrade the part pointed at; on a see-through wheel, buy it back |
| `X` | turn the part held into scrap |
| `A` `D`, `W` `S` | turn the camera round the robot; raise and lower it |
| Mouse wheel | zoom |
| `Enter` | next wave |

After an enemy is killed at its core the game may first ask for a part to unlock:
click a card, or press its number. Until then no other key answers but `M` and `Esc`.

On the end screen, `Enter` or `R` plays again.

## Scenes

Run one by naming it, from the repository root:

```
godot --path projects/scrap-arena/game res://scenes/<name>.tscn
```

| Scene | What it is |
|---|---|
| `district` | the game; the one that starts without a name |
| `arena` | the M1 test bench, with its prototypes: keys `1` starter, `2` strider, `3` tank, `4` vehicle |
| `debug_hangar` | the developer's editor: any part, at any level, for free |
| `mount_bench` | the same cannon on a plate, a rotor and a hinge |
| `scale_bench` | a city of 1000 m, measured frame by frame |
| `blast_bench` | the exploding barrel, every 5 seconds or with the space bar |

In the **debug hangar** a copy of the machine drives by itself in the yard. `T` drives
it, and `T` again goes back to the editor. `Enter` saves the design and starts the
district with it. Design: [debug hangar](debug-hangar-design.md).

## Development options

They go after `--`, for example:

```
godot --path projects/scrap-arena/game -- --design=2 --hold-fire
```

The whole list, with every capture scenario, is at the head of
`projects/scrap-arena/game/scripts/dev_run_options.gd`.

| Option | What it does |
|---|---|
| `--design=<1 to 4>` | start with the design of that key |
| `--hold-fire` | play as usual, with enemies that never attack |
| `--debug-hangar` | start in the debug hangar |
| `--sound` | start with the sound on |
| `--bench=<shots>` | keep that many shots in flight, print the frame times and quit. With `--bench-frames=<n>` for how long (600 without it), and `--bench-drive` to drive and ram as well |
| `--bench-collapse` | bring down the level's largest building, print the frame times and quit. With `--log-slow-frames` it lists each slow frame |
| `--capture=<absolute path.png>` | set up a scene, save a picture of it and quit. With `--scenario=<name>` and `--capture-frames=<n>` |
| `--autoplay=<absolute folder>` | play a scripted session, save a log and pictures, and quit. With `--autoplay-session=modules`, `vehicles`, `enemies`, `waves`, `run` or `run-loss` |
| `--enemies` | bring the enemies into a mode that runs without them |

- Some scenarios and sessions need the prototypes of the M1 bench. In the district
  they print an error and quit with code 2: name `res://scenes/arena.tscn` before
  `--`.
- `scale_bench` takes `--capture-dir=<folder>` and `--log-slow-frames`.
  `mount_bench` has its own options, at the head of
  `projects/scrap-arena/game/scripts/mount_bench/mount_bench.gd`.
- Frame times count only with a window, on a computer with nothing else running.

## Tests

From the repository root, with `GODOT` naming the executable:

```
node projects/scrap-arena/game/tests/run_tests.mjs                 every test
node projects/scrap-arena/game/tests/run_tests.mjs test_stage3     only the files named
```

- **They need no window.** Four files run at once; `JOBS` changes it.
- **A file fails** on its exit code, on any `SCRIPT ERROR` in its output, or after 10
  minutes. The last line says how many passed and where the logs are.
- **One by hand**, which shows all its output:

  ```
  godot --headless --fixed-fps 60 --path projects/scrap-arena/game -s res://tests/test_stage3.gd
  ```

  `--fixed-fps 60` keeps a busy computer from failing a test. Leave it out for
  `test_scale_bench.gd`, which measures real time.
- **GitHub does not run them:** its checks do not start Godot. Whoever changes the
  game runs them.
- In the same folder, `bench_*`, `capture_*`, `measure_*` and `trace_*` are not tests:
  they measure, or make the evidence. Each says at its head how to run it.

## What the game writes

Both are in Godot's user folder for the project, outside the repository.

| File | What it holds |
|---|---|
| `user://unlocks.cfg` | the unlocked types, and whether a working part was ever taken. Written only when the game is played. Delete it to start from nothing, and to see the first help again |
| `user://debug_hangar_design.tres` | the design saved in the debug hangar |
