# Scrap Arena: the smoke on a stopped part

Issue #363, teo-audio-vfx, 2027-01-01. For the game in Unreal. **All of it is [Proposed]**, on
paper: nothing was built, rendered or heard, and every number is a first value to be judged.

It adds to [how a stopped part and a warning look](stopped-part-and-warning-look.md), which
gives the three signs of a stopped part: smoke, a hanging piece and a dark lamp. This page is
only about the smoke and the sound that goes with the moment a part stops. The rule is the
salvage rule's: under 60% of its cubes a part [smokes](salvage-rule-design.md#what-the-player-sees).
Nothing here changes a rule: smoke and sound stop no shot and weigh nothing.

## Look

One thin, dark thread of soft puffs that climbs from the part.

| | First value |
| --- | --- |
| Puff, when born and at its end | 0.25 m across, opening to 0.5 m |
| Climb | 0.6 m/s |
| Life of a puff | 2.5 s, so the thread stands 1.5 m high |
| Puffs born, machine standing | one every 0.4 s or so: each touches the next |
| Opacity | in over 0.2 s, fading out over the last third of its life |

- **Dark, never black or opaque,** lit by the sun and the sky of the place, with soft edges.
- **No flame, spark or glow.** Fire is orange like the warning.
- **By faction,** as in the look page: black for Scavengers, grey for Fortress cities, hardly any
  for Martians, whose other two signs must then be enough.
- **From a cube that still stands.** Each part has a few places for its smoke. When the cube it
  rises from is shot away, it moves to another; the puffs already out finish where they are.

### While the machine moves

Puffs left where they are born would fall apart into dots: the [top speeds](speeds-design.md)
are many metres a second. So each puff keeps most of the part's speed and loses it slowly, and
more are born the further the part goes. What is wanted, at any speed: **a thread that leans
back, with no gap, reaching no more than about 3 m behind the part**, and never more than 12
puffs of one thread alive. Where both cannot be had, the thread gets shorter, not dotted.

### What it must not hide

- The line of a warning is drawn over it.
- From the gunner's seat it stays at least 24 pixels from the crosshair and off the arc of a hit.

## When it starts and ends

A part has no way back during a fight: its state comes from the cubes it has left, and only the
workshop gives them back. So the smoke starts once and ends once.

| What happens | Smoke | Sound |
| --- | --- | --- |
| A hit takes a part under 60% | first puff 0.1 s after the hit | [the stop](#sound) |
| A machine appears with a part already stopped | on, from the start | none |
| More hits, the part still stopped | stays as it is; moves if its cube is gone | none |
| The part is lost (under 25%, or 30% for ram and glacis, or cut) | no more puffs; those out finish | none of its own |
| The part comes off, still stopped | no more puffs: a part on the ground does not smoke | none of its own |
| The machine dies | every thread of it stops; puffs out finish | none of its own |
| The workshop repairs it | not there when the fight starts again | none |
| Restart or another place | all removed at once, puffs too | none |
| Pause | frozen | none |

**Several on one machine.** The salvage rule smokes every stopped part. The look page proposes
at most two threads on a machine, the weapon first, then what moves it; nora-game-designer has
not said yet. With that limit: a part that stops while two others smoke gets the sound and no
thread, unless it ranks above one of them, whose thread then stops.

## Sound

One short sound at the part, the moment it stops: **a dull knock and a mechanism that runs
down.**

| | First value |
| --- | --- |
| Starts | 0.15 s after the hit, so that the impact does not cover it |
| Length | under 0.8 s |
| Character | low and dry; no ring and no bell, no alarm, no electric chirp |
| How loud | under the shot and the blast, over the engine |
| Distance | falls off as the impacts do |
| Crowd | at most one every 0.3 s; parts stopped by the same hit share one |

- **The same for every kind of part and for player and enemies.** The picture and the HUD say which.
- **No loop** while the part stays stopped, and **no sound** when the smoke ends.
- **Mute** silences it; the smoke is unchanged, and must be enough by itself.
- **No file exists.** Takes are made or chosen when the owner asks for them, and judged by
  listening, with an engine and a shot playing.

## What the builder in Unreal needs

From the game's rules, to be given by whoever programs them:

- **A part changed state:** which part, from what, to what, and where its smoke places are.
- **A part came off its machine,** and **a machine died.** In the Godot game these are events of
  their own: a part that comes off still stopped does not change state.
- **A machine appeared,** with the state of its parts.
- The faction, and which parts rank first.

On the effects side:

- One Niagara system for a thread, taken from a pool, with puffs living in the world, not
  attached to the machine. No light, no collision, no shadow.
- The sound played once at the place of the smoke, with a distance setting and a limit on how
  many play at once.
- Few large puffs: see-through layers that overlap cost the most. silas's budget (#219) says how
  many threads the whole scene can afford; over that, the ones nearest the camera stay.

## To check before it is called done

- [ ] From the game's camera at 10, 25 and 54 m, in sun and in shade, two people who have not
  read this page say which part has stopped.
- [ ] At top speed, standing still and turning on the spot, it reads as one thread.
- [ ] Each row of [when it starts and ends](#when-it-starts-and-ends) is seen in the game.
- [ ] Neither a warning line nor the crosshair is hidden.
- [ ] The owner has chosen the sound by listening.
- [ ] silas has measured the cost with every thread the scene allows.

## Open

| What | Who |
| --- | --- |
| Two threads at most, or every stopped part | nora-game-designer |
| How many threads the scene can afford | silas |
| The events above, in Unreal | the Unreal programmer |
| The look, on pictures, and the sound, by ear | the owner |
