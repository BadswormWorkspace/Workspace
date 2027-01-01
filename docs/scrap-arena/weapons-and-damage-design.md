# Scrap Arena: weapons, ammunition and damage kinds

Status: proposed by nora-game-designer for the owner's reading (issue #38).
It answers the open points of `projects/scrap-arena/direction.md`, section
"Weapons, ammunition and damage kinds, 2026-12-29". It is a design: no game
code, no assets and no implementation plan, which come in later issues once
the owner has read it. On 2026-12-29 the owner answered its questions, in
chat with the producer, as recommended; "The owner's answers" below records
them, the code order of section 6 included.

Every choice marked *(agent's call)* is nora's and the owner may change it.
Weapon numbers are not restated from the data: they are named by their field
(`heavy_cannon.damage`, `vehicle_gun.fire_interval`) in
`projects/scrap-arena/game/data/modules/`. Numbers given as results are
computed from that data at `5c7acb9` (the head of `concept/scrap-arena` when
this was written) and say so.

## The owner's decisions (not reopened)

Confirmed on 2026-12-29 (`direction.md`, recorded by pull request #37):

- **The damage kinds apply to structures too.** The kinds of
  `workspace/2026-12-25_scrap-arena/m2-machines-design.md` are shots, blades
  and impacts. They hit buildings as well as robots, so a structure's cubes
  take damage by kind, not only by material.
- **Ammunition is limited** ("scorta limitata").
- **The damage kind belongs to the weapon, and some weapons allow several
  ammunition types.**

### The owner's answers to this design

Given on 2026-12-29, in chat with the producer, to the questions of pull
request #39:

- **An ammunition type may carry a blast** ("si"). The hit keeps the weapon's
  kind, and the blast deals impacts, as every explosion does (sections 3
  and 4).
- **The ammunition comes before speeds** ("si"). Section 6 places it.
- **The damage kinds come right after plan 1b and before the chains plan**
  ("si"). With the answer above, the whole order of section 6 is the
  owner's: plan 1b, the damage kinds, chains on cubes, the ammunition,
  speeds, the proving city, then materials and pickup.

### The owner's later answers

Given on 2026-12-31, on the heavy cannon:

- **Its shell is the next thing to build**
  (`projects/scrap-arena/direction.md`), before the damage kinds:
  `docs/scrap-arena/explosive-shell-plan.md`.
- **Until there is ammunition, every shot explodes** ("sempre esplosivo", in the
  producer's chat). With the ammunition, the cannon has both solid shot and the
  shell ("Tutti e due", in nora-game-designer's chat).
- **Enemies fire it too** ("si se sono carri o usano un cannone di quel tipo",
  in nora-game-designer's chat).
- **Each explosive shot has its own footprint in 3D,** and the cannon's is the
  round one ("Tonda", in nora-game-designer's chat).
- **Energy is a fourth kind,** strong against drones and electronics and weak
  against heavy armour, and **drones are a step of their own** after the
  ammunition (in the producer's chat).

The last two are designed in [`weapon-system-design.md`](weapon-system-design.md),
which the owner approved on 2026-12-31. Where this document says three kinds,
energy is the fourth, with the resistances given there.

## Intent

The kinds should give each weapon a job, not a hidden table to learn. So:

- **Shots** are the all-round ranged kind. They spend ammunition.
- **Blades** fight machines and timber, and do little to masonry and steel.
- **Impacts** smash masonry and are soaked up by rubber. Rams, crushes and
  explosions deal them.

Limited ammunition makes the contact weapons and the chains matter. A player
low on rounds rams, cuts, or sets off a drum instead of shooting. A player is
never left with nothing to do: contact weapons need no ammunition, and the
workshop refills the standard rounds after every wave.

## 1. The damage kinds

### Which source deals which kind

| Source | Kind | Basis |
|---|---|---|
| A projectile weapon's hit (`vehicle_gun`, `heavy_cannon`, every enemy weapon in play) | shots | `m2-machines-design.md` leaves which weapon deals which as the agent's call; *(agent's call)* |
| A ram's blow (`RamRule`, any module with `ram = true`, `vehicle_ram` today) | impacts | `m2-machines-design.md`: "Rams, crushing, blunt weapons and heavy thrown stones deal impacts" |
| A falling piece's crush (`FallingPiece`) | impacts | the same line ("crushing") |
| An explosion (the chains plan's blast) | impacts | `chains-and-materials-design.md`, "Explosives"; checked in section 4 |
| Blades, spikes, saws and lances on contact | blades | `m2-machines-design.md`, "Medieval weapons that fight as such". None is in the game yet |
| Fire | no kind | section 4 |

### How a kind meets a material

*(Agent's call.)* Each material either **resists** a kind, takes it
**normally**, or is **weak** to it. A cube takes the damage that reaches it
multiplied by **0.5** if it resists, **1** if normal, **2** if weak. This also
applies to the damage spread to its neighbours by the hole rule
(`RobotBody.take_hit`, `HOLE_REACH`): each cube is multiplied by its own
material.

Three steps, not a scale of percentages, so that a player can learn them by
eye: a weapon that bounces off, one that works, one that tears through
(section 7 says how each looks).

The kinds change how much a cube takes, not where the damage left over goes.
Giving impacts their own spread (wide on the face rather than deep) was
considered and left out *(agent's call)*: it would change the ram's measured
cut times in plan 1b's Task 2 without changing any number, which is harder to
review than a multiplier.

## 2. What each material resists

The materials of `docs/scrap-arena/destructible-world-design.md` (part 1, and
asphalt and dirt from part 3), with rubber from the chains plan
(`docs/scrap-arena/chains-plan.md`, Task 6, at its first value). Each cell
gives the cube's **effective health against that kind**, in the cube health's
units: the cube health divided by the multiplier. The letter after it is
**R** resists, **N** normal, **W** weak. The resistances are the agent's call;
the cube health is the source's.

| Material | Cube health (source) | Shots | Blades | Impacts | Why |
|---|---|---|---|---|---|
| glass | 1 (destructible world, part 1) | 1 N | 1 N | 1 N | A pane breaks at any hit (part 1), so the kinds make no difference |
| wood | 10 (part 1) | 10 N | 5 W | 10 N | Blades cut timber. Planks splinter (`m2-machines-design.md`), which the low health already gives |
| brick | 15 (part 1) | 15 N | 30 R | 7.5 W | Brick crumbles under blows and blasts, and blunts a blade |
| concrete | 25 (part 1) | 25 N | 50 R | 25 N | "Concrete resists almost everything" (`m2-machines-design.md`): its health, and blades |
| steel | 40 (part 1) | 40 N | 80 R | 40 N | A blade does little to a steel member. Shots and impacts stay normal, so plan 1b's bands hold (section 5) |
| sheet metal | 16 (`brick-and-sheet-metal-design.md`, first value) | 16 N | 16 N | 16 N | "Light and holed easily" (`m2-machines-design.md`): its low health already says so |
| rubber | 12 (chains plan, Task 6, first value) | 12 N | 6 W | 24 R | "Tyres soak up rams" (`m2-machines-design.md`); a blade cuts them |
| asphalt | 20 (part 3, agent's call there) | 40 R | 40 R | 20 N | "Shots dig it slowly, blasts take it by radius" (part 3) |
| dirt | 15 (part 3, agent's call there) | 30 R | 30 R | 15 N | The same |

Shots are normal on every structure material. The cube health table is
therefore the shots table, and only blades and impacts move away from it.
This is deliberate *(agent's call)*: plan 1b's bands for the gun and the
cannon were set against shots, and they stay valid as they are.

**Robots.** A robot's modules have no material today: each module type has its
own `cube_health`. Until the skin of `m2-machines-design.md` exists, every
module takes every kind normally *(agent's call)*. A robot is the target where
the kinds make no difference yet, so a fight between robots plays as today.

**Skin, for later.** The skin project takes its materials from this table, so
a material resists the same kinds on a building and on a machine. Planks are
wood, tyres are rubber, concrete is concrete, and sheet metal is the sheet metal
of the table above, normal to every kind. Steel plate is new, and is proposed
here so the table is complete when that project starts
*(agent's call; its cube health is left to that project)*:

| Skin material | Shots | Blades | Impacts | `m2-machines-design.md` |
|---|---|---|---|---|
| steel plate | R | R | N | "heavy and stops bullets" |

## 3. Ammunition

### Who uses ammunition

- **Projectile weapons** use ammunition: `vehicle_gun`, `heavy_cannon`, and
  W09 and W17 when they enter the game.
- **Contact weapons** use none: the ram (`vehicle_ram`), W37, and the blades
  and blunt weapons to come *(agent's call)*. They are what a player falls
  back on, and they pay for it with risk, since they must touch the target.
- **Enemies** have no limit *(agent's call)*. Their attacks are already paced
  by the telegraph and `attack_cooldown` (`EnemyType`). An enemy that ran dry
  would be a change the player could not read. Their shots deal shots, and hit
  structures by the table above. An enemy with the heavy cannon fires its
  explosive shell ("The owner's later answers").

### The ammunition types

Each projectile weapon has a **standard** type, and some have a **special**
one. The kind stays the weapon's, as the owner decided. A type changes how
much damage the hit deals, and can add a fire or a blast.

| Weapon (data) | Kind | Standard type | Special type |
|---|---|---|---|
| Turret gun, `vehicle_gun` | shots | **Rounds**: `vehicle_gun.damage` per hit | **Incendiary rounds**: the same damage. A hit on a flammable piece (wood, rubber) sets it alight, as fire from an explosion does in the chains design |
| Heavy cannon, `heavy_cannon` | shots | **Solid shot**: `heavy_cannon.damage` per hit | **High-explosive shell**: the hit deals half of `heavy_cannon.damage` as shots to the cube it reaches, and a blast of impacts at the point of impact, with half of `heavy_cannon.damage` at the centre and a radius of 2 m |
| Ram, `vehicle_ram` (`RamRule`) | impacts | none: no ammunition | none |
| W09 Impact cannon (no data yet) | impacts | **Scrap slug**: fires material from the hold, one unit a slug (below) | none |
| W17 Burst rocket pod (no data yet) | impacts | **Rockets**: each rocket is a small blast where it lands | none |
| W37 Door bash shield (no data yet) | impacts, through `RamRule` if built with `ram = true` | none: no ammunition | none |

The shares and the 2 m radius are the agent's call, first values for the
owner's play test. The high-explosive shell's blast follows the chains plan's
blast exactly: linear fall-off, halved by each standing cube in between,
lighting flammable things and setting off explosives within its radius.

That an ammunition type may carry a blast is the owner's decision ("The
owner's answers"). Which types carry one, and their values, are the agent's
call.

**Why these two specials** *(agent's call)*. Each gives the player a choice
they can see:

- **Incendiary or standard.** Standard rounds kill and cut. Incendiary rounds
  light the wooden shed or the tyre stack from range, which starts a fire
  chain.
- **Solid shot or high explosive.** Solid shot is concentrated: it holes a
  robot and cuts a column. High explosive is spread out: it digs a bowl into
  brick, breaks a wall open and sets off what stands near it, but each cube
  takes less.

**W09 fires salvage** *(agent's call)*. The impact cannon throws a slug of
scrap from the hold: any material kind, taken from the kind held in the
largest amount, as repair in the field does (`chains-and-materials-design.md`,
"Repair in the field"). Its stock is the material held, so it competes with
repair for the same material. That is a choice the player makes with one
counter in view. It also answers why a scavenger would build an impact cannon.
Until materials and pickup (destructible world, part 5) exist, it fires
today's scrap.

**Several types on one robot.** The player's weapons fire together on the
fire key today (`InputActions.FIRE`). One key switches **every** weapon
between its standard and its special type together; a weapon with no special
type keeps its standard *(agent's call: one key and one state, A or B, rather
than a type per weapon)*. Proposed: **C** and the mouse wheel. Neither is
bound today (`scripts/input_actions.gd`).

### Where ammunition comes from

*(Agent's call throughout; first values for the play test.)*

- **A stock per type.** Each robot holds a stock of each type its weapons
  take. Two weapons of the same type draw from one stock. First values:

  | Type | Stock | At its weapon's `fire_interval` |
  |---|---|---|
  | Rounds | 480 | 96 s of continuous fire |
  | Incendiary rounds | 60 | twelve seconds |
  | Solid shot | 60 | 90 s |
  | High-explosive shell | 8 | 12 s |
  | Rockets (W17) | set with its data | |

  The third column is computed from `vehicle_gun.fire_interval` and
  `heavy_cannon.fire_interval` at `5c7acb9`. Rounds and solid shot were 300 and
  24 until 2026-12-31: a bot with perfect aim ran out of solid shot in one wave
  (`projects/scrap-arena/evidence/ammunition-plan-check-198.md`).
- **The workshop refills the standard types, free, after every wave.** As it
  repairs the robot today (`Arena`, "the robot is repaired and edited"). A
  player is never short of standard rounds at the start of a wave.
- **Special types are not refilled free.** In the field they come from supply
  crates (below). Once materials exist (destructible world, part 5), the
  workshop also sells them for metal *(first values: 1 metal for 5 incendiary
  rounds, 2 metal for a high-explosive shell)*.
- **Ammunition boxes in the fight.** A destroyed enemy drops one box where its
  core was. A box gives each of the player's weapons a quarter of its standard
  type's stock, so a box is never the wrong ammunition *(the same reason the
  chains design gives for repair)*.
- **Supply crates.** Placed in the levels, they give a quarter of each special
  type's stock. Their places are the level design's.
- **Collecting** is by driving over them, as salvage and the mounds are:
  within `Arena.PICKUP_RADIUS` and `PICKUP_HEIGHT`, widened by the magnet
  module of destructible world part 5. Boxes and crates take no damage, so
  they cannot be lost by a stray shot. They are lost if still on the floor
  when the workshop opens, as salvage is.
- **Material mounds stay material.** Only W09 turns material into
  ammunition. There is no crafting in the field, so the mound's colour always
  means material and the box always means ammunition.

### When a weapon runs dry

- When the selected type runs out, that weapon switches to its other type if
  it has any left, and the HUD shows the switch (section 7).
- When it has none of any type, it does not fire. It makes a dry click when
  the fire key is held, and its counter reads `EMPTY`. The other weapons fire
  on.
- The ram and the contact weapons always work, and so do the chains: a drum
  set off by a ram is as good as one set off by a shell.

## 4. The blast and fire of the chains plan

### The blast deals impacts, and that holds

`chains-and-materials-design.md` says an explosion deals impacts, and the
chains plan (Task 2) says "when they exist, the blast deals impacts". With the
table of section 2, impacts are normal on concrete and steel, weak on brick,
and resisted by rubber. So:

- **Steel and concrete: no change from the kinds.** From its centre, the
  storage tank's blast cuts a one-cube steel column at once within about
  5.5 m, a 2 x 2 concrete pillar only within about 4.1 m, and never a 2 x 2
  steel leg. The tank's side is 3 m from that centre. (Plan 1b's D11 compares
  with the tank's earlier numbers, radius 8 and damage 60; the chains plan's
  D8 says why they changed.)
- **Brick: blasts reach further.** Destroyed without shielding, from the
  chains plan's reactions (Task 6) and their radius at
  `damage x (1 - distance / radius) >= effective health`:

  | Reaction | Brick, impacts normal | Brick, weak to impacts |
  |---|---|---|
  | `fuel_drum` (chains plan, Task 6) | about 3.3 m (the chains plan's own figure) | about 4.2 m |
  | `gas_cylinders` (chains plan, Task 6) | about 4.4 m (the chains plan's own figure) | about 5.2 m |
  | storage tank (chains plan, Task 2: radius 11, damage 80) | about 8.9 m | about 10.0 m |

  The figures not marked as the chains plan's are computed here by the same
  rule.

  The chains plan's Task 7 brick wall needs the cylinders to reach it, and
  they still do, from further. A blast that flattens brick suits why the
  chains come before the city: explosions are "what brings cube buildings
  down fast" (destructible world, "Parts and order"). The chains plan keeps its
  numbers as first values; the play test judges them with the kinds in.
- **The chains plan takes the kinds as built.** The damage kinds are built
  before the chains plan runs (section 6, the owner's order). So its blast
  deals impacts through each material's multiplier from its Task 2 on, not
  at one damage number. Its Task 6 radii and its Task 7 setups are placed
  and judged with brick weak to impacts. Its Task 0 reconciles it with plan
  1b; the same check covers the damage kinds as built (their names, and
  where the multiplier is read).
- **Rubber resists a blast.** A tyre stack takes half and catches fire, as the
  chains design already says. It burns rather than shatters, which reads
  right.
- **Shielding comes first, then the material.** A cube behind standing cubes
  takes half per cube crossed (the chains plan's D1), then its own multiplier.

### Fire has no kind

*(Agent's call.)* Fire burns a share of a piece's health each second
(`burn_share_per_second` in the chains plan's reactions), and only flammable
materials burn. It is already a property of the material, so a resistance
would count the material twice. Fire stays outside the three kinds. The
incendiary rounds and the high-explosive shell only light it, by the chains
design's own rules.

## 5. Plan 1b's cut-time bands, checked again

Plan 1b (`docs/scrap-arena/cube-structures-plan-1b.md`, D11) is carried out
by ilan on one damage number per weapon (#31). **This design changes nothing
in it.** Its bands, lower bounds and its test stay as written.

### The formula with the kinds

D11's lower bound, with the kind and the ammunition added:

- Effective health of the column's cross-section, for kind `k`:
  `H_k = sum over its cubes of (cube health / m(k, material))`, with `m` the
  multiplier of section 2.
- Damage per shot: `d = weapon damage x ammunition share x level_factor()`.
  The ammunition share is 1 for every standard type. `RobotModule.level_factor`
  is `1 + FUNCTION_PER_LEVEL x (level - 1)`; the bands are for level 1, as in
  D11.
- Shots needed: `n = ceil(H_k / d)`. Seconds: `(n - 1) x interval`, where the
  interval is the weapon's `fire_interval` with its bonuses (a fire-control
  circuit shortens it, `BonusRules`). For the ram, `n` is blows of
  `RamRule`'s blow, one per `RamRule.COOLDOWN` at most.

### What it gives for each weapon and type

- **Standard types, the ram: identical to D11.** D11's columns are concrete
  (`concrete_pillar`) and steel (`water_tower_leg`, `steel_column`,
  `catwalk_leg`). Shots and impacts are normal on both (`m = 1`), so `H_k` is
  D11's `H` and every lower bound and measured time is the same. Re-checking
  means running Task 2's `_check_each_weapon_cuts_a_column` with the
  multiplier read from the material: it must print the same shots, blows and
  seconds as Task 2's evidence.
- **Incendiary rounds: identical.** The same damage. The fire it lights is no
  part of cutting a steel or concrete column.
- **High-explosive shell: not a cutting round.** It is judged against its own
  target instead *(agent's call)*: **one shell opens a hole through a brick
  wall one cube thick**, and **cuts a one-cube steel column**. From
  `heavy_cannon.damage` at `5c7acb9`, the blast destroys brick within about
  1.3 m of the impact, a hole about 2.6 m across. The cube hit takes the hit's
  half plus the blast's centre damage, about 42 against steel's 40, so the
  steel column is cut, but only just. It digs the near face of a 2 x 2 column
  and takes as many shells as solid shot to cut it through: 3 for the concrete
  pillar and 4 for the water tower's leg. The hole in brick is about 1.5 m
  across, not 2.6 m, since the cubes beside the impact shield those beyond them
  (`projects/scrap-arena/evidence/explosive-shell-235.md`).
- **Blades.** No weapon in the data deals them. When one enters, its band is
  set by how it fights (D11's split: sustained, single blows, or contact). It
  takes twice the time of a shot weapon of equal damage on concrete and steel.
  That is the intent: a blade is not the tool for a building.
- **W09, W17, W37.** Their bands stay D11's. Their data is set against them
  with `m = 1` on concrete and steel, as for the cannon and the ram. W09's
  basis is its recoil carriage (C09). W17's band is "one burst cuts a one-cube
  steel member it hits; two or three cut a concrete pillar". W37's is the
  ram's.

### When plan 1b's test is touched

After #31 is merged, by the damage kinds plan (section 6). That plan extends
`_check_each_weapon_cuts_a_column` to read the multiplier, and to loop over
each weapon's ammunition types. The ammunition plan adds the high-explosive
target. D11's text stays the record of the bands at one damage number.

## 6. Where this sits in the code order

The owner's order is cube structures (plan 1b now), chains on cubes, speeds,
the proving city, then materials and pickup (destructible world, "Parts and
order"). This design adds two steps to it. **Their places are the owner's
decision** ("si" to both, 2026-12-29, "The owner's answers").

1. **Damage kinds, right after plan 1b and before the chains plan runs.**
   This step covers section 2's table as data beside each material's cube
   health, the kind of every source in section 1, and the hit effects by
   resistance (section 7). It is small. It changes no number of plan 1b, so
   1b's play test stays valid. The chains plan then takes the kinds as built
   and deals its blast as impacts from the start, rather than retrofitting
   it (section 4). It also places Task 7's setups with brick already weak to
   blasts, so they are not tuned twice. The alternatives considered before
   the owner chose:
   - Rejected: putting it inside the chains plan, as a task before its Task
     2. That would grow a plan already written and reviewed.
   - Rejected: putting it after the chains plan. That would tune the chains
     setups at one kind and then tune them again.
2. **Ammunition, right after the chains plan and before speeds.** It comes
   after the chains because its specials need them: incendiary rounds light
   fire, and the high-explosive shell is the chains' blast. This step covers
   the stocks, the standard and special types, the A/B key, the boxes and
   crates, the workshop refill and the HUD. Speeds touch handling,
   collision, the camera and enemies, and none of that depends on
   ammunition.
   - The workshop's metal price for the special types waits for materials
     and pickup, the last step of the order. Until then they come only from
     supply crates.
3. **W09, W17 and W37** enter with the weapons batch of
   `m2-machines-design.md` (its stage 7). Their data is set against D11's
   bands and this table. W09 fires today's scrap until materials and pickup
   exist.

**Changed on 2026-12-31** ("The owner's later answers"):

- the cannon's explosive shell, with the chains' blast alone, is built next,
  before the damage kinds;
- energy joins the damage kinds step;
- **drones and their defences** are a new step, right after the ammunition and
  before speeds.

The order given on 2026-12-29 is cube structures (plan 1b), the damage kinds,
chains on cubes, the ammunition, speeds, the proving city, then materials and
pickup. It is the owner's decision as given to the producer in chat on 2026-12-29.
The partner, vera, records it in `direction.md` in a later pull request;
until that lands, this section and "The owner's answers" are where it is
written down.

## 7. What the player sees

The owner's anti-goal is a player who cannot read what is happening.

- **What is left.** A counter beside the crosshair shows the selected type of
  each weapon and what is left, such as `GUN A 214 · CANNON A 18`. It turns
  amber below a quarter of the stock and red at none, reading `EMPTY`. The
  HUD's status line shows every type held, beside the salvage line.
- **Which type.** Each type has its own tracer: standard rounds pale yellow,
  incendiary orange with embers, solid shot grey, high explosive red-tipped,
  ending in its blast. The counter's letter is A or B, and switching flashes
  it. The colours are first values for the `game-vfx-workflow` skill
  *(agent's call)*.
- **Running dry** flashes the counter and makes the dry click. An automatic
  switch to the other type is shown the same way.
- **How the kind met the material.** The hit effect shows the step:
  - resists: sparks and a small chip, with a dull ring;
  - normal: today's effect for that surface (`ImpactEffects`);
  - weak: a bigger burst of chunks.

  A player learns the table by seeing a blade skid off a steel column and
  bite into a plank wall. No numbers are shown.
- **Pickups are told apart.** Ammunition boxes and supply crates get their own
  marker, a box shape distinct from the salvage's green, the scrap's yellow
  diamonds and the mounds' colours (chains design, "Mounds").

## What the data holds

This is the shape, for the later plans, not code *(agent's call)*. Rules are
data, as the destructible world's constraints ask:

- each material, beside its cube health (wherever plan 1b keeps it, the
  chains plan's B1), holds a resistance per kind: 0.5, 1 or 2;
- each weapon module (`ModuleType`) holds its kind, and its ammunition types
  in order, standard first; none for contact weapons;
- each ammunition type holds its name and short letter, its stock, its damage
  share, an optional blast (radius, centre share), whether it lights
  flammable things, its tracer colour, and its workshop price once materials
  exist.

## Questions for the owner

None open. The three put to the owner are answered ("The owner's answers"):
an ammunition type may carry a blast, the ammunition comes before speeds,
and the damage kinds come right after plan 1b and before the chains plan.

## Checks for the later plans

- `_check_each_weapon_cuts_a_column`, with the multipliers read from the data,
  prints the same shots, blows and seconds as plan 1b's Task 2 evidence for
  every standard type and the ram.
- A blade test hit on a wood cube takes twice its damage, and on a steel cube
  half. A ram blow on a tyre stack takes half. A shot on asphalt takes half.
- A blast's brick radius matches section 4's table within one cube.
- An incendiary round lights a wooden piece on its first hit, and lights no
  steel or concrete piece. A high-explosive shell opens a hole through a
  one-cube brick wall and lights a plank wall within its radius.
- A weapon whose selected type runs out switches to its other type. One with
  none left does not fire and reads `EMPTY`. The ram still rams.
- The run's waves (`autoplay_waves`) can be won on the standard stock with
  no pickups. The rounds left at each wave's end are printed, to judge the
  stock.
- The owner's play test judges whether the type and what is left can be read
  in a fight, and whether the stocks are too tight or too loose.

## What this changes in other documents

None of these is edited by this design. Each changes when the owner accepts
it, in the step named:

- **Plan 1b:** nothing. Its test is extended by the damage kinds plan after
  #31 is merged (section 5).
- **`destructible-world-design.md`, part 1, "Damage is per cube":** the kinds
  join the cube health (the damage kinds step).
- **`m2-machines-design.md`:** "which weapon deals which" and the skin's
  resistances are answered here (section 1, and section 2's skin rows).
- **The chains plan:** it runs after the damage kinds and takes them as
  built. Its blast deals impacts (Task 2), its brick radii change as in
  section 4, and its Task 0 checks the damage kinds' names as well as plan
  1b's (section 4).
- **`chains-and-materials-design.md`, part 2:** the workshop sells special
  ammunition for metal (the ammunition step, once materials exist).

## Not in this design

- The look of tracers, boxes and hit effects beyond what section 7 asks: the
  `game-vfx-workflow` skill.
- Reloading and magazines. A stock only, with each weapon's `fire_interval`
  unchanged, so plan 1b's times hold *(agent's call)*.
- Damage numbers and intervals for W09, W17 and W37. They are set when they
  enter the game, against the bands above.
- The kinds of the medieval weapons W31 to W45, one by one. Each is a blade or
  an impact by the rule of section 1, and the weapons batch records each.
