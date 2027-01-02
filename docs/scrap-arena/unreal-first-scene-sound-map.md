# Scrap Arena: which sound each event of the first scene plays

Issue #485, teo-audio-vfx, 2027-01-02. **On paper: no sound file was opened, and nothing is built or
heard.** The events and values are those of the scene's data, in #533 (not merged, read at
`9351e73f`); the sounds are those of [the scene's page](unreal-first-scene.md#what-is-heard-and-seen-by-event)
and the owner's later choices.

## In short

- **Under the producer's rule, today the scene can sound** the shot, the tank's engine and the hits on
  steel and concrete. The rest is chosen or planned, but suspended.
- **Still without a sound:** a shell that meets neither the tank nor the ground.
- **The loudest moment is the turret coming off:** four sounds start at once.

## What the states mean

| State | Meaning |
| --- | --- |
| chosen | the owner chose it, and nothing known holds it back |
| suspended | chosen or planned, but no AI session processes the file |
| missing | no sound is chosen for it |

The suspension is the producer's working rule, not the owner's decision: a file stays suspended when
its licence forbids any use with AI, or our right to our copy is not established, and no AI receives
or processes samples whose licence has a clause on AI
([the audio notes](../../projects/scrap-arena/audio/README.md#licences-of-the-library-sounds) and #529,
not merged). What it means for the files already in the asset store has not been said in those words;
they are counted here as suspended.

## Events

Priority 1 is never lowered, 2 gives way to 1, 3 may be dropped when its voices are all playing.
Priorities and what to do about overlaps are **proposed**.

| Event (#533) | Sound | State | Priority | Overlaps |
| --- | --- | --- | --- | --- |
| `shot_fired` | shot B, its takes in turn, 1.4 s | chosen | 1 | the gun waits 1.5 s, so a shot does not overlap the next one; the blast lands inside it |
| `shell_landed`, tank | blast E, 2.0 s; `impact_steel_*`, 2.8 s | blast suspended (Sonniss); hit chosen (ours) | 2; 3 | both last longer than the gun's wait: two shells in a row overlap, at most two of each |
| `shell_landed`, ground | blast E; `impact_concrete_*`, 1.6 s | as above | 2; 3 | as above |
| `shell_landed`, other | none | missing | 2 | proposed: as the ground, and steel for a loose piece |
| `cubes_broken` | `debris_*`, 1 to 2 s | suspended (the makers' terms not found, or our copy's) | 3 | one take for each event, however many cubes |
| `turret_off` | `steel_bend_*`, 2.3 to 8.3 s | suspended (Audio Hero) | 1 | starts with the shell, the blast and the cubes: proposed to start it just after the blast, by ear |
| `turret_landed` | `steel_crash_*`, 3.3 to 6 s | suspended (Audio Hero; one take Fusehive) | 1 | fades out what is left of the bending; once, at the first touch |
| `turret_collected` | the catch, `S5` | chosen, suspended (Fusehive) | 1 | the beds and any tail give way to it |
| `tank_core_gone` | none listed | none planned | | proposed: the tank's engine stops, and that tells it |
| `restarted` | none | none planned | | every sound of the last try stops (#533) |

## Sounds that go on

They are the beds: lower than every event, and they give way to priorities 1 and 2.

| Value (#533) | Sound | State | Overlaps |
| --- | --- | --- | --- |
| `throttle`, `speed` | the vehicle's engine, truck: `tank_c_idle` and `tank_c_load` | chosen, suspended (Fusehive) | both loops run, mixed by the throttle |
| `speed` | the wheels on the ground, `R1` | chosen, suspended (Fusehive) | its level follows the speed; silent when stopped |
| `tank_core_stands` | the tank's engine B, idling low | chosen | a second engine near the tank: quieter than the vehicle's, by distance |
| the place | wind «A»: `W5` or `W3`, to be confirmed | chosen, suspended (Audio Hero) | the lowest of all |
| `sound_on` | every sound | | off at the start; proposed to stay as the player left it after `Enter` |

The HUD has no sound of its own, and nothing is told by sound alone.

## Where the numbers come from

- Lengths: from the sizes recorded in `assets.manifest`, read as 48 kHz mono 16-bit, which the recipes
  write. The gun's 1.5 s is in #533.
- Starting levels for Unreal, if wanted, are those of the Godot game's `impact_sounds.gd`: cannon and
  blast 0 dB, steel giving way −9, steel landing −5, hits −6, debris −8. They were set for another
  mix and are judged again by ear.

## Open

| Question | Who |
| --- | --- |
| Lift, or keep, the suspension of each file | the owner |
| Which wind «A» is | the owner, asked by vera-partner |
| The proposals above for #533's questions to teo (tank engine, `other`, `sound_on`) | ilan and dante |
| Levels, the bending's delay, how much the beds give way | teo, in Unreal, then the owner by ear |
