# Scrap Arena: which sound each event of the first scene plays

Issue #485, teo-audio-vfx, 2027-01-02. **On paper: no sound file was opened, and nothing is built or
heard.** The events and values are those of the scene's data, in #533 (not merged, read at
`e8ec5818`); the sounds are those of [the scene's page](unreal-first-scene.md#what-is-heard-and-seen-by-event)
and the owner's later choices:

- the vehicle's engine, the truck:
  [direction](../../projects/scrap-arena/direction.md#2027-01-01-a-first-scene-to-see-and-hear-in-unreal-comes-earlier), point 3;
- the wind, the wheels and the catch, by letter: #530 (not merged, read at `ca1a8656`), in its section
  of `direction.md` on them. The [candidates' page](unreal-first-scene-sounds.md) and the scene's page
  were written before this choice.

## In short

- **Free today:** the shot, the tank's engine and the hits on steel and concrete.
- **Suspended:** the wind, the wheels and the catch.
- **To be confirmed:** the blast, the vehicle's engine, the cubes that break and the turret's steel.
- **No event that #533 gives a sound is left without one.**
- **The loudest moment is the turret coming off:** four sounds start at once.

## What the states mean

| State | Meaning |
| --- | --- |
| chosen | the owner chose it, and nothing known holds it back |
| suspended | chosen, not cut yet, and no AI session processes the file |
| to be confirmed | already cut and in the asset store; whether an AI session may process it has not been said |

The suspension is the producer's working rule, not the owner's decision: a file stays suspended when
its licence forbids any use with AI, or our right to our copy is not established, and no AI receives
or processes samples whose licence has a clause on AI
([the audio notes](../../projects/scrap-arena/audio/README.md#licences-of-the-library-sounds) and #529,
not merged).

The owner said to look in Sonniss and that no AI may be trained on the sounds, not whether AI sessions
may process them. So for the blast (Sonniss) and for the library files already cut the producer
neither widens nor narrows the rule: they are **to be confirmed**, and the question goes to the owner.
Until the answer, the holds written in the audio notes stay as they are.

## Events

Priority 1 is never lowered, 2 gives way to 1, 3 may be dropped when its voices are all playing.
Priorities and what to do about overlaps are **proposed**.

| Event (#533) | Sound | State | Priority | Overlaps |
| --- | --- | --- | --- | --- |
| `shot_fired` | shot B, its takes in turn, 1.4 s | chosen | 1 | the gun waits 1.5 s, so a shot does not overlap the next one; the blast lands inside it |
| `shell_landed`, tank | blast E, 2.0 s; `impact_steel_*`, 2.8 s | blast to be confirmed (Sonniss); hit chosen (ours) | 2; 3 | both last longer than the gun's wait: two shells in a row overlap, at most two of each |
| `shell_landed`, ground or `structure` | blast E; `impact_concrete_*`, 1.6 s | as above | 2; 3 | as above |
| `shell_landed`, `loose` | blast E; `impact_steel_*` | as on the tank | 2; 3 | as above |
| `cubes_broken` | `debris_*`, 1 to 2.1 s | to be confirmed (the makers' terms not found) | 3 | one take for each event, however many cubes |
| `turret_off` | `steel_bend_*`, 2.3 to 8.3 s | to be confirmed (Audio Hero) | 1 | starts with the shell, the blast and the cubes: proposed to start it just after the blast, by ear |
| `turret_landed` | `steel_crash_*`, 3.3 to 6 s | to be confirmed (Audio Hero; one take Fusehive) | 1 | fades out what is left of the bending; once, at the first touch |
| `turret_collected` | the catch, `S5` (chosen) | chosen, suspended (Fusehive) | 1 | the beds and any tail give way to it |
| `tank_core_gone` | none listed | none planned | | the tank's engine stops with a short fade, and that tells it (#533) |
| `restarted` | none | none planned | | every sound of the last try stops (#533) |

## Sounds that go on

They are the beds: lower than every event, and they give way to priorities 1 and 2.

| Value (#533) | Sound | State | Overlaps |
| --- | --- | --- | --- |
| `throttle`, `speed` | the vehicle's engine, truck: `tank_c_idle` and `tank_c_load` | chosen; to be confirmed (Fusehive) | both loops run, mixed by the throttle |
| `speed` | the wheels on the ground, `R1` | chosen, suspended (Fusehive) | its level follows the speed; silent when stopped |
| `tank_core_stands` | the tank's engine B, idling low | chosen | a second engine near the tank: quieter than the vehicle's, by distance |
| the place | wind «A»: `W5` or `W3`, which one to be confirmed | chosen, suspended (Audio Hero) | the lowest of all |
| `sound_on` | every sound | | off at the start; stays as the player left it after `Enter` (#533) |

The HUD has no sound of its own, and nothing is told by sound alone.

`W3` is on the candidates' page. `W5` (`Winds-GrassWindSteady-Ext-W_B04-09689.wav`, pack
`cozyandsafe`) was added after it, on a listening page kept outside the repository: «A» named one or
the other, as that page changed between two messages.

## Where the numbers come from

- Lengths: from the sizes recorded in `assets.manifest`, read as 48 kHz mono 16-bit, which the recipes
  write. The gun's 1.5 s is in #533.
- Starting levels for Unreal, if wanted, are those of the Godot game's `impact_sounds.gd`: cannon and
  blast 0 dB, steel giving way −9, steel landing −5, hits −6, debris −8. They were set for another
  mix and are judged again by ear.

## Open

| Question | Who |
| --- | --- |
| May AI sessions process the blast and the library files already cut? | the owner, asked by vera-partner |
| Lift, or keep, the suspension of the wind, the wheels and the catch | the owner |
| Which wind «A» is | the owner, asked by vera-partner |
| Levels, the bending's delay, how much the beds give way | teo, in Unreal, then the owner by ear |
