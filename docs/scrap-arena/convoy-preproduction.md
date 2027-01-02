# Scrap Arena: THE CONVOY, light pre-production

**A proposal to discuss, not a rule, a feature or a production go.** Working title.
Issue [#448](https://github.com/BadswormWorkspace/Workspace/issues/448), by
mira-artist, 2027-01-01. On paper only: nothing was rendered, generated,
downloaded, bought or changed in the game. Game concept art, with no engineering
of real weapons, no assault tactics and no attack drones.

The owner approved the concept **in general** on 2027-01-01, and the vehicle
names below for creative exploration, as the issue records it.

## Brief

**The story in one line.** A caravan of the Fortress cities takes a precious load
across the Badlands, the Scavengers challenge it, and a Martian force arrives that
the load belongs to, or answers to.

**What the viewer should understand, without words**

- Who is who, from the outline alone, even against a low sun.
- That the caravan protects one thing, and where that thing is.
- That two enemies stop being each other's main concern. The alliance is a
  possibility at the end, not a fact.

**Look.** The [Art Bible](art-bible.md): photorealistic surfaces and light, bold
shapes, no cel shading. Fortress cities blue, grey and cream with amber signals;
Scavengers ochre, red primer and rust; Martians ivory and black ceramic with violet
light. Nothing hovers. No lettering of a real force and no marks of an existing
series.

**Not decided:** what the load is. The storyboard only needs it to be one closed
container with a light that can change.

## Two ways to build it

| | What it is | For | Against |
| --- | --- | --- | --- |
| **A. Reuse first** (recommended) | Cast the roles from the machines we have and model only what no machine can play | Little new modelling; the new pieces also serve the game and the garage storyboard | Scavenger roles keep the shapes we made before this concept |
| **B. A new cast** | Design every vehicle for the film | One coherent family | A model for every role before anything can be shown |

The rest of this document follows A. The owner has not chosen.

## The cast, as silhouettes

Size grows from the scouts to the Leviathan, so that the eye finds the centre of
the caravan at once.

| Role | Faction | Moves on | Its outline in one line |
| --- | --- | --- | --- |
| Leviathan | Fortress | Tracks | A long low block, the tallest straight wall in the picture, the load under a raised frame |
| Sentinel | Fortress | Four legs | A square body on thick legs with booted joints: a walking gate |
| Courier | Fortress | Six wheels | Small, level, equal wheels in a row, one tall mast |
| Atlas | Fortress | Wheels | A flat bed and one folded boom, heavier at the back |
| Jackal | Scavengers | Wheels | Low front, fat rear wheels, a head with a jaw |
| Hook | Scavengers | Wheels | One arm taller than the truck, ending in a hook that reads from far away |
| Mantis | Scavengers | Four legs | Uneven stance, a small body high on mismatched booms |
| Boiler | Scavengers | Wheels | A round tank and a chimney: the only big curve of the Earth side |
| Workshop truck | Scavengers | Wheels | A cab, then a bed piled with things tied on |
| Martians | Martians | To propose | One closed curve from front to back, in overlapping segments |

The issue calls the workshop truck "Scavenger". That is also the name of the
whole faction, so this document calls it the workshop truck until the owner picks
a name.

## Storyboard, in beats

Each beat is one picture. Left to right is the direction of travel.

```text
1  THE LINE        . . . Courier ——— Sentinel — [ LEVIATHAN ] — Atlas . . .
2  DUST                  caravan small below        /\ dust on the ridge /\
3  THE RIDGE             Jackal   Hook(arm up)   Mantis      (black outlines)
4  THE CHALLENGE         Hook's arm over the Leviathan's frame
5  THE LOAD WAKES        close: the container, its light turns violet
6  ARRIVAL               horizon:  ~~segmented backs~~ rising out of the dust
7  ONE DIRECTION         Fortress and Scavenger fronts turn the same way
8  THE QUESTION          the load in the foreground, three colours behind it
```

| Beat | What we see | Camera | What it tells |
| --- | --- | --- | --- |
| 1 | The caravan crosses an empty plain, the Leviathan in the middle | Wide, side, low sun | Who travels, and what they protect |
| 2 | The Courier stops, its mast turned to a ridge with dust behind it | Medium, then the ridge | Someone is coming |
| 3 | Scavenger outlines appear one by one; the Hook lifts its arm last | Low, looking up | Variety against order |
| 4 | The Hook's arm reaches over the Leviathan; the Sentinel steps across | Close, side | What is at stake, in one gesture |
| 5 | The light of the container changes; nobody touched it | Close, still | The load is not what either side thought |
| 6 | Martian shells rise on the horizon, moving smoothly while all else shakes | Very wide | A third way of moving, before we see them |
| 7 | A blue front and an ochre front turn side by side | Medium, front | An alliance may start here |
| 8 | The container, and behind it the three colours | Close, depth | End on a question, not on a winner |

## Inventory

Where a model is: `projects/scrap-arena/art/<name>/`, with the `.blend` in the
asset store. Every model listed was made for a cel-shaded look, so each one needs
new materials for the photorealistic finish. **No cost is known for that step.**

### What we have for each role

| Role | Closest model | What is missing |
| --- | --- | --- |
| Leviathan | None. `t05` gives the proportions of a hull on two tracks; `tank` shows fortress surfaces on tracks | The whole carrier |
| Sentinel | None with four legs. `m31` is an industrial walker on two legs; `spider_walker` has six jointed legs and waits for the owner | Chassis on four legs and its body |
| Courier | `r07` wheels and linkage | A light body and a mast: as it is, `r07` reads as a truck, not a scout |
| Atlas | `r07` flatbed | Fortress body, crane, winch, stabilisers |
| Jackal | `skull_buggy`, or `r03` | Nothing to model; the owner picks one |
| Hook | `fang_truck` body with the three-joint arm of `skull_buggy`; `twin_track` also has a claw arm | Hook, cable, mounting |
| Mantis | `spider_walker` without the middle legs | Knees (each leg is one rigid piece today) and the raised front |
| Boiler | `turbine_truck`, which has a boiler and a chimney; silas also offers `roller_tank` with a new drum, if it should be tracked | Nothing to model for a first pass with `turbine_truck` |
| Workshop truck | `r07` flatbed, or `turbine_truck` without its gun if the #77 locomotive plays the Boiler | Workshop body, crane post |
| Martians | `manta` ([#321](https://github.com/BadswormWorkspace/Workspace/issues/321)): white shell, violet light, legs on wheels; the owner approved its outline | The further vehicles, to propose later |

Courier, Atlas and perhaps the workshop truck start from the same `r07`: their
bodies must differ enough that nobody takes one for another.

Also available as Scavengers in the background: `fang_truck`, `spiked_coupe`,
`roller_tank`, `siege_artillery`, `twin_track`, `m04`, and the truck of
[#322](https://github.com/BadswormWorkspace/Workspace/issues/322) (in pull request
#369, not merged).

### The sketches of #77 to #83, compared first

The sketches exist, no model does. They were drawn before the three factions, and
are held by mira-artist outside the repository.

| Issue | Sketch | Could play | Note |
| --- | --- | --- | --- |
| #77 | Yellow and blue steam locomotive on wheels | Boiler | Stronger steam outline than `turbine_truck`; yellow and blue are to be repainted |
| #78 | Harvester with a front roller | None | |
| #79 | Red fire truck with toothed front pipes | Atlas | A rescue truck already reads as rescue; needs the fortress palette |
| #80 | Harvester with a toothed roller | None | |
| #81 | Tracked bulldozer with a spiked roller | None | `roller_tank` already covers this outline |
| #82 | Red truck with a front blade | Base for the Hook | Plain cab and bed; the blade rarely shows |
| #83 | Green six-wheeled truck with rocket blocks | Base for the Courier | Too heavy for a scout; only the six wheels carry over |

The sketches of #203 to #205 are buggies of the Jackal's family and can be extras.

### Fab packs, listed only

[fab-packs.md](fab-packs.md) covers places, not vehicles. For the Badlands it
lists Junkyard, Sandstorm FX, the canyon wall, the lone rock and the road bridges
(CC-BY). The owner approved taking a list of them, not using them in the game;
none is claimed as far as that document knows. **No vehicle pack was searched.**

### Modelling cost and constraints (silas)

Read from the files and the issues, with nothing run.

- **The only precedent for cost** is a whole new vehicle, sized L. The issues
  #114 to #119 were opened and closed the same afternoon of 2026-12-30, with
  Blender free: elapsed time, not working hours. The skull buggy needed its shape
  redone. Changing parts on an existing base has no recorded cost.
- **Legs:** no skeleton and no gait, only single-axis pivots between rigid parts.
  A walking shot of the Sentinel or the Mantis is the most unknown thing here.
- **Arms:** the saw arm's chain of pivots can be posed; other arms have one joint.
- **Tracks:** nothing animates them today; a Leviathan that moves needs that made.
- **Triangles:** the budget of 200,000 per base matters for reuse in the game, not
  for a still picture. `turbine_truck` (157,712) and `r07` (136,300) have less
  room for additions than the others (their evidence files).
- **Cube grid, 0.5 m:** a base cannot simply be scaled up for the game. The
  Leviathan is new geometry: `t05` gives its idea, not its size.
- **Finish:** the models have flat materials and no UVs, so the photorealistic
  finish needs materials made for each. Cost unknown.
- Of these machines none is in the game. Weapons are separate modules, so a
  cinematic build can leave them off.

## What is missing, in order

Who models is a proposal. Costs are written as unknown until there is a measured
base.

| Priority | Item | Who | Cost | Depends on |
| --- | --- | --- | --- | --- |
| 1 | Leviathan | mira-artist | unknown | Owner's yes to the concept cast; astra on the art direction |
| 1 | Jointed arm module, as hook and as crane | mira-artist | unknown | Joint limits checked with silas |
| 2 | Chassis on four legs, shared by Sentinel and Mantis | mira-artist, silas for the rig | unknown | A leg rig; nora on the two roles |
| 2 | Fortress body for the Courier | mira-artist | unknown | The fortress surfaces of [#323](https://github.com/BadswormWorkspace/Workspace/issues/323) |
| 3 | Atlas body and bed | mira-artist | unknown | The arm module |
| 3 | Further Martian vehicles | mira-artist proposes, astra reviews | unknown | What the load is |
| 3 | Photorealistic materials for the reused models | mira-artist, astra | unknown | The render window |
| Later | Sound of the caravan | teo-audio-vfx | unknown | An approved storyboard |

## Key assets to model first

1. **Leviathan.** It is the centre of every beat, nothing replaces it, and the
   garage storyboard of [#384](https://github.com/BadswormWorkspace/Workspace/issues/384)
   already draws a tracked fortress carrier with a raised frame: one model for two
   uses.
2. **Jointed arm.** One module, two hands: the Hook's hook and the Atlas's crane.
   It also gives the workshop truck its post, and it starts from a chain of pivots
   that can already be posed.
3. **Fortress body for the Courier.** It fixes the hatch, lamp and panel that every
   fortress machine repeats, on the smallest vehicle, before the larger ones.
4. **Chassis on four legs,** last. One rig, two outlines: the Art Bible keeps
   locomotion apart from faction, so the Sentinel and the Mantis can share the
   joints and differ in everything seen. It waits because legs are the least
   known work.

silas suggested the same first two, then the Jackal (ready as it is, so not in
this list of things to model) and the four legs after the others.

## Open questions for the owner

1. Way A, reuse first, or B, a new cast?
2. What is the load?
3. A name for the workshop truck.
4. For the Boiler: the turbine truck we have, or the steam locomotive of #77?
