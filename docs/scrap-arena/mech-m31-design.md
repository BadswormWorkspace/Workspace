# Scrap Arena M31: a biped mech with two arms and a heavy cannon

Design, 2026-12-30, issue #104. Status: proposed, for quinn-qa's review and
the owner's merge. The model is issue #105 (mira-artist), which builds from
this document.

**Direction.** The owner asked for it in mira-artist's chat on 2026-12-30: an
original biped war mech with a hull-like torso, a long shoulder cannon, two
arms and heavy jointed legs. It comes before the skull buggy (#76): "non al
posto ma prima di buggy col teschio". It is inspired by an illustration that
is neither copied nor committed, and that this document does not use.

**What this is.** The machine's parts, their cubes, the ports, the anchors
and the joints, in the shape of the layout contract
(`docs/scrap-arena/m2-bases-layout.md`), and what each part is for in play.
No code and no model.

**The id.** `M31` continues the mechs of
`docs/scrap-arena/chassis-candidates.md`, which end at M30. The module types
take the prefix `m31_`.

**The M2 designs** cited by name below, `m2-machines-design.md` and
`m2-occupancy-design.md`, are in `workspace/2026-12-25_scrap-arena/`.

**Marks.** **Data** is a value the game or a layout holds, cited. **First
value** is a designer's choice, to be changed by the model's checks or the
play test. The cells below are first values too, and every measure that
follows from them.

## What it is for

M04 is the light walker: no arms, weapons where the player puts them. M31 is
the heavy one. It walks slowly in any direction while its torso turns to aim,
so it fights a target it is not walking toward. Its parts split the work by
distance:

| Part | Role | Where it works |
|---|---|---|
| The cannon | One heavy hit at long range. It breaks buildings and siege tanks | Far. High on the shoulder, it cannot aim at the ground closer than about 23 m from the mech's middle, or at a target 1.5 m high closer than about 17 m |
| The arms | Carry two weapons or tools, one in each hand | Near, inside the cannon's blind zone |
| The torso | Turns on the waist and aims everything above it | All round, with the legs' help |
| The legs | Carry it, and shield the core between them | |

The blind zone is what gives the arms their job, so it stays. It follows from
the cannon's height, 5.25 m, and its lowest pitch, -15° (both first values):
`5.25 / tan 15° + 3.45`, where 3.45 m is how far ahead of the middle shots
start.

**Its weak points.** The core sits low between the hips. The waist holds
everything above it: when it is destroyed, torso, arms and cannon fall
together, as a tank's turret does with its ring (data, `robot_graph.gd`). The
legs then still walk, unarmed.

## The parts

Cells are in the design's grid of 0.5 m, as the layout contract has them: x
right, y up, -z forward, the soles on y = 0. Ranges include both ends. The
left side is given; the right side mirrors it across x = 0 (cell x becomes
-1 - x), so each side has its own types, as M04's legs do.

| Type | Role in the game | Cells | Carried by |
|---|---|---|---|
| `core` | The game's own core | x -1..0, y 4..5, z -1..0 | the hips |
| `m31_hips` | Structure. A ring of armour round the core, and a plate under it | y 5: x -2..1, z -2..1; y 4: x -1..0 at z -2 and z 1, and x -2 and x 1 at z -1..0; y 3: x -1..0, z -1..0. The core's cells are left out | |
| `m31_waist` | Joint, about the vertical | y 6: x -2..1, z -2..1, without the four corners | the hips |
| `m31_torso` | Structure. The hull-like body, longer than it is wide, with a shoulder block on each side | y 7..8: x -2..1, z -3..2; the blocks: x -3 and x 2, y 7..8, z -1..0 | the waist |
| `m31_thigh_l` | Structure | x -3: y 5 at z 0, y 4 at z -1..0 | the hips |
| `m31_shin_l` | Structure | x -3: y 3 at z -1; x -3..-2: y 2 at z -1..0, y 1 at z 0 | the thigh |
| `m31_foot_l` | Locomotion, handling free | x -3..-2: y 0, z -2..1 | the shin |
| `m31_upperarm_l` | Structure | x -4: y 8 at z -1..0, y 7 at z -1 | the torso |
| `m31_forearm_l` | Structure, with the hand at its front end | x -4: y 6, z -4..-1 | the upper arm |
| `m31_carriage` | Structure. The cannon's fixed bed and trunnion cheeks. An add-on | x 1..2, y 9, z -1..0 | the torso, on port `cannon` |
| `m31_cannon` | Weapon. An add-on | the breech: x 1..2, y 10..11, z -1..1; the barrel: x 1..2, y 10, z -6..-2 | the carriage |

A check of these cells (`projects/scrap-arena/evidence/m31-layout-check.md`)
found: no cell owned twice; every type touching the one that carries it;
nothing above the waist touching anything below it except the waist itself,
which the game needs for a turning joint; and no bare face on the core.

**The size** that follows: 4.0 m wide at the arms and 3.0 m at the legs, the
torso's deck at 4.5 m, the breech's top at 6.0 m, and the barrel's mouth 3.0 m
ahead of the middle. M04 is 2.0 m wide at the tub and 4.5 m high.

**Base and add-ons.** The hips, waist, torso, legs and arms are the base,
which is locked (`m2-machines-design.md`, "The base is locked"). The carriage
and the cannon ship mounted and are add-ons, as the vehicle's turret and gun
are, so the player can swap them. All are in one layout, `m31_layout.json`;
the table of values that the exporter reads (`bases-into-game-plan.md`, Task
1) must mark those two as not part of the base.

## What it reuses, what is new

- **Reused as they are:** the core (`core.tres`); the pipeline, with its
  parent chain of pivots; the way M04's legs are built, in three parts of the
  same lengths, with the hip and the ankle where M04 has them. The knee bends
  the other way, so M04's walk does not apply.
- **Reused as values, on new models** (first values, until the play test):

  | Types | Values from |
  |---|---|
  | `m31_cannon` | `heavy_cannon`, ammunition included. Only its lowest pitch changes, from -10° to -15° |
  | `m31_waist` | `turret_ring`, with the 120° limit each way that the M1 robot's `waist` had |
  | `m31_torso` | the cabin role of `bases-into-game-plan.md`, D4 |
  | `m31_hips`, `m31_carriage`, the arms | the chassis role of D4 |
  | the legs | the leg role of D4 |

  The limbs' health, and how a slice cuts them, change with
  `saw-contact-damage-design.md` (#201): 60 a cube for the legs and 30 for the
  arms. That design also says what the mech does without a leg.

  Thrust follows D4's rule, the built mass. Top speed is 20 km/h (5.6 m/s),
  under M04's 30 km/h (`speeds-design.md`), because it is the heavy one.
- **New:** every model of the table above except the core. No catalogue
  module is needed. The hands take the catalogue's weapons and tools, such as
  W01, W32 or W37, later.

## The ports

Positions are in design space, as `m2-bases-layout.md` gives T05's. `u` is
(0, 0, -1) on the ports that face up and (0, 1, 0) on the others.

| Port | Type | Cell | `p` (m) | `n` | For |
|---|---|---|---|---|---|
| `cannon` | `m31_torso` | (1, 8, -1) | (1.0, 4.5, 0.0) | +y | The carriage and the cannon |
| `shoulder_left` | `m31_torso` | (-2, 8, -1) | (-1.0, 4.5, 0.0) | +y | Free: a second payload, or stowage that balances the cannon to the eye |
| `chest` | `m31_torso` | (0, 7, -3) | (0, 4.0, -1.5) | -z | Free: a plate, lamps, a small weapon |
| `back` | `m31_torso` | (0, 7, 2) | (0, 4.0, 1.5) | +z | Free: stowage, a pack |
| `hand_left` | `m31_forearm_l` | (-4, 6, -4) | (-1.75, 3.25, -2.0) | -z | A weapon or a tool |
| `hand_right` | `m31_forearm_r` | (3, 6, -4) | (1.75, 3.25, -2.0) | -z | A weapon or a tool |

**The hand** is a clamp round the wrist, with the port in its middle. Its
jaws or fingers may fold back along the forearm, but nothing of it passes
z -2.0: a payload fills the cell ahead of the port, and an overlap would
refuse it (`m2-occupancy-design.md`, goal 3). A hand that closes is a
module, the catalogue's W15, not part of the base.

## The joints

Each is a `pivot` with its parent. The ranges are first values. A positive
angle about +x swings the arm forward and up, as on M04's hip, and raises the
muzzle.

| Type | `p` (m) | Axis | Range | Parent |
|---|---|---|---|---|
| `m31_torso` | (0, 3.5, 0) | +y | -120° to 120° | `m31_waist` |
| `m31_upperarm_l`, `_r` | (∓1.75, 4.25, -0.25) | +x | 0° to 60° | `m31_torso` |
| `m31_forearm_l`, `_r` | (∓1.75, 3.25, -0.25) | +x | 0° to 45° | the upper arm |
| `m31_thigh_l`, `_r` | (∓1.25, 2.75, 0.25) | +x | M04's: -35° to 35° | `m31_hips` |
| `m31_shin_l`, `_r` | (∓1.25, 1.75, -0.25) | +x | -35° to 15° | the thigh |
| `m31_foot_l`, `_r` | (∓1.0, 0.32, 0.25) | +x | M04's: -25° to 25° | the shin |
| `m31_cannon` | (1.0, 5.25, 0.0) | +x | -15° to 20° | `m31_carriage` |

**Why these limits:**

- **The arms never go below y 3.0,** the top of the legs, because at 0° the
  forearm's underside is there and both joints only raise it. So the torso
  can turn over the walking legs at any angle. A weapon in a hand still fires
  downward, through its own arc.
- **The legs stay under y 3.0,** and no part of them, or of the hips, stands
  above it.
- **The cannon at -15°** passes about 0.14 m over the torso's nose, for a
  barrel 0.2 m in radius. **At 20°** the breech's rear corner is about 0.17 m
  over the deck, and its underside comes down to y 4.84 above the carriage. So
  the carriage's bed stays under y 4.8, with cheeks outside the breech, at
  x 0.4 to 0.5 and 1.5 to 1.6, which are cells no type claims.
- **The knee points forward** (owner, below). At rest it is already bent by
  about 46°. A negative angle bends it more, a positive one straightens it, and
  at 15° it is still bent, so it never locks. It stops at -35° because past
  about -36° the inner half of the shin enters the hips. The inner half of the
  leg also has no cube at the knee's height, for the same reason. Swept
  through these ranges, the shin's and the foot's cells stay out of the hips'
  (`projects/scrap-arena/evidence/m31-layout-check.md`). That is for whole
  cells: the model's own parts are checked at the limits, below.

**Aiming joints are two deep at most** (`m2-machines-design.md`, goal 4): the
waist, then the shoulder or the cannon's pitch. The elbow is a third, so it
does not aim. It keeps its pivot for authored movement, such as a walk or a
blow, as M04's three-part legs do.

## Skin anchors and keep-clear volumes

- **Anchors:** the body types are `m31_hips`, `m31_torso`, the upper arms and
  the forearms, so the pipeline generates their anchors as for the other
  bases. A piece on an arm moves with the arm. The legs carry none, as M04's.
  The carriage and the cannon carry none: they are add-ons that can come off.
  No hangers.
- **Keep-clear,** on `m31_hips`, for the legs only: on each side, one box for
  the thigh and one for the shin and the foot, at every angle of their ranges.
  The foot is included, which M04's box leaves out (`m2-bases-layout.md`,
  "M04's hips"). A box that reached y 3.0 or higher would break the rule
  above: trim the leg instead.
- The arms and the torso reserve nothing. They are joints, and what the player
  mounts shortens their arcs (`m2-occupancy-design.md`, goal 3).

## What mira may change

- **Fixed,** because other parts depend on it: the types and what carries
  what; the ports' ids, types and directions; the core inside the hips; legs
  under y 3.0 and arms over it; knees that bend forward; the vertical axis
  through x = 0, z = 0; the two sides mirrored, except the cannon.
- **Free, as long as `verify` passes:** cells within a type, ports by up to a
  cell, ranges that a check at the limits does not allow, and the whole look.
- **To check at the limits of the joints,** as `build_m04.py` does for the
  legs: the torso at 0° and ±120° over both legs at theirs; the arms against
  the torso; the cannon at -15° and 20°; the shins' inner halves against the
  hips.

## Later work in the game

Nothing here is planned yet. By what each step gives the player:

1. **M31 in the district, with what the game has.** Its data, its design and a
   key, as `bases-into-game-plan.md` does for M04. Today's code already lets
   a robot with free handling walk one way while a joint about the vertical
   aims what it carries (`player_robot.gd`, `robot_body.gd`), and the M1
   prototype `warlord` carries `heavy_cannon` that way. So the torso turns,
   and the cannon and weapons in the hands fire within their arcs, while the
   arms hold still. Two things are new: the exporter must write the waist as
   a joint, and the `mount` of everything above it.
2. **It walks,** with a gait of its own, authored from the start because the
   knee points forward. The game plays it with the code M04's walk brings
   (`bases-into-game-plan.md`, Task 5).
3. **The cannon and the arms aim up and down.** Today a weapon fires within
   its pitch while its model stays still, joints turn only about the
   vertical, and a joint cannot sit on another (`aim_joints_at`, `build`,
   `design_rules.gd`). All three change, and hits must then find cubes through
   two joints.
4. **The arms strike.** A blade or a hammer in a hand needs damage on contact,
   which `m2-machines-design.md` plans and no code has.
5. **The hands take any module.** It needs ports in the game, that design's
   stage 1.

## The owner's answers

The first three were asked by nora-game-designer in its chat on 2026-12-30,
the fourth by the producer in its own chat on the same day. The words in
brackets are the options the owner chose. No question is open.

1. **What the arms are for.** They hold a weapon or a tool each, which the
   player can change ("Reggono armi").
2. **The torso turns on the legs** ("Sì, gira"): the mech walks one way and
   aims another.
3. **The cannon can be changed** ("Sì"): it comes mounted, and the player can
   replace it.
4. **The knees bend forward** ("In avanti").

## Not in this design

- Code and modelling.
- Damage, health and cost numbers beyond the values reused above.
- Enemies that use this mech.
