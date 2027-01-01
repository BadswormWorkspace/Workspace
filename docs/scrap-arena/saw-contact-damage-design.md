# Scrap Arena: contact damage of saws and blades, and losing a limb

Design for issue #201, 2026-12-31, by nora-game-designer. It changes no code:
the build is proposed at the end, and it comes after the damage kinds
(`damage-kinds-plan.md`).

Each number is marked **data** (read from the game or a layout, cited),
**worked out** (arithmetic on data, by
`projects/scrap-arena/evidence/saw-contact-damage-201/limbs.py`), **first
value** (the game designer's call, changed by the play test) or **owner**
(decided by the owner, cited).

## The problem

The skull buggy (#76) carries a circular saw on a jointed arm on its roof.
Nothing in the game does damage by touching except the ram. And no robot loses
a limb: a leg shot away only slows the robot down, which stands on what is not
there any more.

## What the owner decided

On 2026-12-31, in nora-game-designer's chat. The words in brackets are the
option chosen, or the owner's own where marked.

1. **What the saw is for:** cutting off limbs, and cutting walls and columns
   well too ("Arti e anche edifici"). The first half is what mira-artist had
   relayed: "usata per tranciare arti dei mech".
2. **How it is worked:** with a key of its own ("Tasto suo"), so the player can
   shoot without lowering the arm, and the reverse.
3. **What can cut a limb off:** shots too, not only blades ("Anche i colpi").
4. **A robot that loses a leg:** physics decides. In the owner's own words:
   "dipende, e' la fisica che lo determina. se ha 2 gambe, non sta in piedi".
5. **A mech on the ground** drags itself towards the player and shoots ("Si
   trascina e spara").

## 1. A limb is cut slice by slice

A leg or an arm is cut when **one whole slice across it is gone**, whatever hit
it. It is the rule tracks and wheels have already (data,
`ModuleType.section_axes`, `RobotModule.is_cut`), given to limbs:

| Limb | Sliced across | Thinnest slice (data, the layouts) |
|---|---|---|
| Thighs and shins of M04 and M31 | the vertical, y | one cube: the hip end of the thigh and the knee end of the shin; on M04 the ankle end too |
| Upper arms of M31 | y | one cube, at the elbow end |
| Forearms of M31 | their length, z | one cube, everywhere |
| Legs of the spider walker | their length, x | two cubes |
| The buggy's own saw arm | its upper segment y, its forearm z | one cube |

- **Feet have no slices.** They break by their share of cubes, as other
  modules do.
- **The knee is the weak point,** and it shows: on both mechs it is one cube
  thick and stands out from the leg.
- **The limb falls in one piece.** What is left of the module that was cut, and
  everything it carried, come off as one body (first value). Today they would
  come off as two or more, at the same moment and place, and the fall would not
  read as a leg.
- **What it leaves:** the modules it carried are salvage, whole. The module
  that was cut is scrap. So an arm cut at the forearm gives the weapon in its
  hand, and one cut above the elbow gives the forearm as well.

### How tough a limb is

A leg takes a mech down (section 2), so one cube of it cannot be worth what a
wheel is worth. First values, in the cube health's units:

| Limb | Cube health now planned | Here |
|---|---|---|
| Legs, feet included | 30 (`bases-into-game-plan.md`, D4) | **60**, as a gun's cubes (data, `vehicle_gun.tres`) |
| Arms | 6.25 (`mech-m31-design.md`, the chassis role) | **30** |

From the first hit to the last, if every hit lands (worked out, the saw's
numbers from section 3):

| | Saw | Turret gun | Heavy cannon, solid shot |
|---|---|---|---|
| A leg at its thinnest, one cube | 0.5 s | 1.0 s | 2 shots, 1.5 s |
| A leg of the spider walker, two cubes | 1.1 s | 2.2 s | 3 shots, 3.0 s |
| An arm, one cube | 0.2 s | 0.4 s | 1 shot |
| For comparison, the core of M31 or M04 from the front | 0.7 s | 1.4 s | 2 shots, 1.5 s |

- **A leg is never slower than the core.** So going for the legs is a real
  choice for a player who cannot see or reach the core.
- **Real times are longer.** A leg moves, and a shot that hits beside the
  slice is spent elsewhere. The play test judges whether 60 is enough: if a
  mech goes down before the player has understood why, it goes up.

## 2. Losing a leg: does it still stand?

### The rule

A robot on legs stands as long as **its centre of mass, seen from above, is
over the feet it has left**. The feet are the ground cells of the legs still
attached, and the area is the convex outline round them. It is checked when a
module comes off, never while it walks, and in the pose the robot was built in,
so a raised foot does not make it fall (first value).

A leg without its foot does not hold: it has no ground cell.

Worked out on the models as they are:

| Machine | Loses | |
|---|---|---|
| M04, two legs | either leg | falls: the centre is 0.40 m outside the other foot |
| M31, two legs | either leg | falls: 0.24 m outside without the left leg, 0.58 m without the right one, because the cannon weighs on the right |
| Spider walker, six legs | any one, or any two | stands |
| Spider walker | three legs | falls if they are on the same side, or in four other combinations; stands otherwise |

That is what the owner said of two legs, and it needs no exception by machine.

**While it stands, it slows down** as every robot does: thrust against mass
(data, `RobotBody.locomotion_of`).

**Wheels and tracks are left as they are.** The rule is for legs only: a
vehicle without a wheel rests on its hull.

### It falls

- It tips over the edge of its feet nearest to its centre of mass, towards the
  side that is missing, in about 1 s (first value). It does not attack while it
  falls.
- The fall does no damage, to it or to what is under it (first value, to keep
  the first build small).
- It does not get up again in the fight.

### On the ground

- **With at least one arm left, it drags itself towards the player** at 1 m/s,
  half that with one arm (first values). M31 can; M04 has no arms and lies
  where it fell.
- **It shoots with what can reach.** Each weapon keeps its arc and its
  warning, from where it now lies. It stops to attack and crawls in between, as
  the siege tank does (data, `moves_while_attacking`). An arm that drags does
  not fire what it holds while it pulls.
- **It is defeated when its core goes, or when it has no weapon left.** The
  second is the owner's rule for enemies (`disarmed-enemy-design.md`): a
  disarmed enemy that cannot move counts as defeated. One that crawls counts
  as one that cannot move (first value), because at 1 m/s it is under the speed
  a ram needs, 4 m/s (data, `RamRule.MIN_RAM_SPEED`), and could never hurt.

### If it is the player's own mech

The same rules, with the movement keys to crawl. The player can still win the
wave from the ground. Between waves the workshop stands the robot up, and a
lost leg or arm is bought back as a wheel is (`buy-back-wheels-design.md`), at
12 scrap each part (first value). With too little scrap to stand again, the
workshop takes what there is and gives back what is missing of one leg (first
value). It follows the owner's answer on the last wheel, in the producer's
chat on 2026-12-31: "Sì, tienila" (`buy-back-wheels-design.md`).

## 3. The saw

### How it is worked

- **Hold the space bar** (first value; no action of the game uses it, data,
  `input_actions.gd`). The thumb holds it while the other fingers drive and the
  mouse aims. It was the right mouse button until the centred camera took that
  for looking round (#325, #326).
  The disc spins up and the arm unfolds towards the crosshair, in about 0.6 s
  (first value). Release it: the arm folds back and the disc stops.
- **The arm goes where the player aims.** Its foot turns to the crosshair's
  direction, and its elbow brings the disc to the crosshair's height, within
  its range. Aim at the knee and it cuts at the knee.
- **The left button still fires the guns,** at the same time if the player
  wants.
- **Looking round does not move the saw:** the aim stays on its point, and the
  arm with it.
- **The reach is short,** and the crosshair says when a thing is within it: it
  changes shape (first value).

What the arm can touch, from mira-artist's model on `76-skull-buggy` (data,
its layout and evidence; worked out from the arm's pivots): a disc 1.0 m
across that goes down to 1.42 m off the ground straight ahead, and up past
every machine here. Its edge gets 1.1 m past the front of the hull's cubes at
its lowest, and 1.7 m at full stretch, 4 m up.

| Target | Height (data, the layouts) | |
|---|---|---|
| The knees and thighs of M04 and M31 | 1.5 to 3.0 m | in reach |
| The arms of M31 | 3.0 to 4.5 m | in reach |
| A siege tank's turret and cannon | 2.0 to 3.0 m | in reach |
| Ankles, feet, wheels and tracks | under 1.5 m | out of reach: the ram and the guns are for those |

### What it cuts, and how fast

- **It bites 10 times a second, 10 damage a bite** (first values): twice what
  the turret gun deals in a second (data), because it has to touch.
- **The nearest cube first.** Each bite goes to the standing cube inside the
  disc that is nearest to the arm's foot, and what is left of it to the next
  one inside the disc. So it eats inwards: it cannot reach a core through the
  armour in front of it.
- **It cuts only inside the disc.** The hole rule, which spreads a shot to the
  cubes around, does not apply. That is why its cut looks like a cut.
- **The disc enters what it cuts.** It neither pushes nor stops the buggy, and
  nothing pushes it. The buggy's hull and the arm behind the disc still meet
  things as today: an arm that meets a standing cube holds there.
- **It cuts robots, standing pieces and fallen ones.** Never its own robot.
- **It uses no ammunition,** as `weapons-and-damage-design.md` has for contact
  weapons.
- **Its arm is a limb too:** 30 a cube, cut at one slice. An enemy can shoot it
  off, and the disc falls with it.
- **Level and damage states** act as on a gun (data, `RobotModule`): a level
  adds 20% to each bite, and a disc below 60% of its cubes stops (#289).

### Buildings

The saw deals **blades**, which brick, concrete and steel resist: half the
damage, by the table approved in `weapons-and-damage-design.md`, section 2. The
owner wants the saw to cut them well. So:

**A powered cutter is never resisted.** Where a material resists blades, a
module with a motor behind its edge, such as this saw, W12 or W18, deals its
damage as normal; where a material is weak to blades it keeps the double. The
table does not change *(the game designer's call: the owner's question said
that it would)*. A sword still skids off a steel column, and a saw goes
through it: one line in the rule, and each keeps a job.

| Cross-section (data, D11 of `cube-structures-plan-1b.md`) | Saw | Turret gun |
|---|---|---|
| `steel_column`, one steel cube | 0.3 s | 0.6 s |
| `concrete_pillar`, 2 × 2 concrete | 0.9 s | 1.8 s |
| `water_tower_leg`, 2 × 2 steel | 1.5 s | 3.0 s |

All worked out, as lower bounds. A 2 × 2 column takes two passes side by side,
because the disc is one cube thick in effect.

**The price is the place.** Who cuts a column is under what it carries, and a
falling part crushes robots (data, `FallingPiece`). The saw needs no other
brake for buildings; the play test says whether that is enough.

## 4. Blades without a motor

Sickles, spikes and swords (W39, the spiked wheels, later the medieval
weapons) cut with the robot's own speed, as `m2-machines-design.md` asks ("from
the relative speed, as the ram does").

- **One blow for each thing touched, at most every 0.5 s,** and none under
  4 m/s (data, `RamRule`'s limits).
- **Each cube the edge touches takes 2.2 × the closing speed** (first value).
  The robot's weight does not count: an edge cuts, it does not push. At the
  vehicle's 14 m/s that is 31, half a leg cube: two passes. At the 29.2 m/s of
  `speeds-design.md` it is 64: one pass takes a leg off (worked out).
- **The edge pays** 15% of the blow, as a ram's cubes do (data,
  `RamRule.RAM_SHARE`).
- They deal blades, with the table's resistances, all of them.
- **A weapon on a motorised hinge,** such as an axe, uses the speed of its edge
  in place of the robot's. Its swing is its own design, with the weapons batch.

## 5. What the player sees and hears

- **Contact:** a stream of sparks and chips from where the disc bites, along
  its spin, with the step of the material (`damage-kinds-plan.md`, D7). On a
  robot, sparks.
- **How far the cut is:** the cubes darken as they lose health, as today. No
  bar.
- **The cut:** a burst at the slice, a sound of its own, and the limb falls
  whole. It must be the clearest thing on the screen in that moment.
- **The fall:** the mech tips slowly enough to be read, and lands with dust and
  a heavy sound.
- **Sounds for teo-audio-vfx:** the disc idling and the disc cutting, both
  loops with a start and a stop, as the fire of `chains-plan.md`, Task 3; the
  limb coming off; the mech landing.

## What is not in the game yet

The saw cannot be built alone. It needs, in this order:

1. **The damage kinds** (`damage-kinds-plan.md`).
2. **A machine with legs in the game.** There is none: every enemy is a tank
   (data, `data/enemies/`). M04 comes first, by `bases-into-game-plan.md`; M31
   has no plan yet. As enemies they need a behaviour and a place in the waves,
   which nobody has designed.
3. **A joint on a joint, and joints that aim up and down.** Today they turn
   only about the vertical, and none sits on another
   (`mech-m31-design.md`, "Later work in the game", step 3).
4. **The skull buggy in the game** (#76 is the model only).

**Without a mech, the saw has little to cut off.** On a siege tank it reaches
the turret and the cannon, which are not limbs, and cuts them as any weapon
does.

## Build

Four pieces, so that each can be played before the next.

| | What | Needs |
|---|---|---|
| A | Limbs by slices, the standing rule, the fall, a felled robot that shoots | 1, and M04 in the game |
| B | Dragging itself: the movement and its animation | A, and M31 in the game |
| C | The saw: the key, the arm, the bite, the cutter's rule on materials | 1, 3 and 4 |
| D | Blades without a motor | 1; with the weapons batch |

**Accepted when**

- **A.** Taking every cube of one slice of a leg, by shots, brings that leg
  down in one body, and the modules under the cut are salvage. With any other
  cubes gone the leg holds, until its share of cubes is too low. M04 falls when
  it loses a leg or a foot. The spider walker's layout stands without any two
  legs and falls without the three of one side: the results of `limbs.py`,
  read from the game. A walking robot with every leg never falls. A felled one
  with a weapon still warns and fires; one without is defeated in the same
  step, and the wave clears if it was the last.
- **B.** M31 felled with two arms comes closer to a player who stands still;
  with one arm it takes twice as long; with none it does not move.
- **C.** Held on a leg of one cube a slice, the saw takes it off in 0.5 s, and
  a gun at its own rate in 1.0 s. It never damages a cube outside the disc, nor
  its own robot, nor a core with a standing cube in front of it. It cuts
  `steel_column`, `concrete_pillar` and `water_tower_leg` in the times of
  section 3, within half as much again. Released, it does no damage. The guns
  fire while it runs.
- **D.** A blade at 14 m/s takes 31 from each cube it touches, once each 0.5 s;
  under 4 m/s nothing.
- The headless suite passes after each one, and the owner judges it in play.

**What the owner judges in play:** whether a leg comes off too easily with the
gun; whether cutting a leg feels different from destroying the core; whether
the space bar is the right key; whether a mech on the ground is a threat or
a chore.

## What this changes in other documents

When each piece is built, not before:

- `mech-m31-design.md`, "What it reuses, what is new": the arms at 30 a cube
  and the legs at 60, with the slices of section 1. It now points here.
- `bases-into-game-plan.md`, D4: the leg role at 60 a cube, with slices on y.
  Its walking test for a destroyed shin (Task 5) expects the robot to go on
  with the other leg: it falls instead.
- `damage-kinds-plan.md`: the cutter's exception. Its table stays.
- `buy-back-wheels-design.md`: legs and arms as well as wheels.

## Not in this design

- **Enemies with saws.** They need a warning the player can read, and a design
  of their own.
- **Cutting a barrel or a turret off** by slices. Only limbs, tracks and wheels
  have them.
- The disc against the robot's own horns when the arm turns to the side:
  mira-artist's evidence checked it straight ahead and at a quarter turn only.
  Before piece C the other turns have to be checked, and the arm kept higher
  where it would touch.
- Code, models, animations and sounds.
