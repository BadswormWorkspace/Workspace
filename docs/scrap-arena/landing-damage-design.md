# Scrap Arena: what a falling part does when it lands

Design for issue #87, 2026-12-30, by nora-game-designer. It replaces the first
sentence of D9 in `cube-structures-plan-1b.md` ("A falling part takes no damage
from its own landing"). It changes no code: the build is proposed at the end,
as two issues.

Each number is marked **data** (read from the game or a design, cited),
**measured** (with its evidence file), **worked out** (arithmetic, by
`projects/scrap-arena/evidence/landing_break_check.py`, whose output is in
`landing-break-check.md` beside it), **first value** (the
game designer's call, changed by the play test or by the measurement it
names) or **owner** (decided by the owner, cited).

## What the owner decided

The owner tested a tall building that loses a lower wall section: the upper
floors fall as one body, bounce and do not break, windows included
(`projects/scrap-arena/direction.md`, "revisit D9"). On 2026-12-30, in
nora-game-designer's chat:

- **Whether a falling part can break:** "si, si può rompere" (yes, it can).
- **When it breaks:** "Dipende dal materiale e dalla caduta" (it depends on the
  material and the fall). This is the owner's own answer, in place of three
  options that named only a height.
- **The glass of a part that lands hard:** the option "Si rompono tutti" (all
  of it breaks).
- **The bounce:** the option "Sì, toglilo" (yes, remove it). The question said
  that parts which do not bounce do not strike a second time, so a collapse
  can do a little less damage to robots and buildings nearby.

## The new D9

Three rules take D9's place: what stays, the break, and the bounce.

### D9a. What stays

- A falling part's crush damages standing pieces and robots, as today, and not
  other falling or settled parts. So a heap does not grind itself.
- A landing never wears a part down a little. It breaks it as D9b says, or it
  leaves every cube as it was.
- The M1 boxes, which have no cubes (plan 1b, D12), do not break.
- An explosive part does not break on landing (first value). A hard landing
  starts its fuse, as the chains plan says.

### D9b. A hard landing breaks the part

**A hard landing** is a part losing at least 5 m/s of its speed within 0.1 s
(first values, `LANDING_MIN_SPEED := 5.0`, `LANDING_WINDOW := 0.1`). 5 m/s is a
free fall of 1.3 m.

- The speed is that of its centre of mass. What counts is how much of it is
  lost, never more than the part had, so being thrown back adds nothing.
- It does not matter what stops the part: the ground, a building, a robot or
  the parts under it. This is what lets upper floors break. They fall
  together with the floors below, touching them, and never strike anything at
  speed. But they stop as hard: the roof of the workshop goes from 9.04 to
  2.81 m/s in one step (measured, `evidence/93-collapse-bounce.md`).
- 0.1 s is six physics steps. The tower's roof slows for four steps before it
  is thrown up (measured, the same file).
- The landing is over, and the part breaks, when it stops losing speed or when
  the 0.1 s end.

**The damage** is the part's mass times the speed lost, times 0.25 (first
value, `LANDING_PER_MASS_SPEED := 0.25`). It is dealt as impacts, so each
material takes it as in `weapons-and-damage-design.md`, section 2: brick is
weak to it.

**All its glass breaks,** whatever the damage (owner).

**Then it cracks.** A crack is a layer of cubes, one cube thick, that crosses
the part from side to side. Opening it costs the health its cubes have left,
against impacts. Those cubes are destroyed, and the part splits (plan 1b, D4
and D5).

- **Where:** across the longest side of the biggest part left, in the middle
  third of that side, at the layer that costs least. A window, or a hole the
  player has shot, is therefore where it gives way. Ties go to the layer
  nearest the middle, then to the lower index.
- **How many:** cracks open one after the other while the damage left pays for
  the next, up to 3 (first value, `MAX_CRACKS := 3`). What is left over is
  lost.
- **Not in a small part:** a part whose longest side is under 3 m does not
  crack (first value, `CRACK_MIN_SIDE := 3.0`).
- **Once a fall:** a part that landed hard, and every part it broke into, does
  not break again until it has settled and been woken (plan 1b, D10).

**What that gives,** worked out for whole pieces of the kit. 9.04 m/s is the
measured landing of a building that loses its ground storey. The other speeds
are free falls.

| Piece | 1.3 m | One storey, 9.04 m/s | 9 m | 18 m |
| --- | --- | --- | --- | --- |
| Window wall | 3 parts, no glass | 4 parts, no glass | 4 parts, no glass | 4 parts, no glass |
| Brick wall | 2 parts | 4 parts | 4 parts | 4 parts |
| Concrete floor slab | 2 parts | 3 parts | 4 parts | 4 parts |
| Concrete wall | whole | whole | 2 parts | 3 parts |
| Concrete pillar | whole | whole | 2 parts | 2 parts |
| Steel beam | whole | whole | 2 parts | 2 parts |
| Steel column | whole | whole | whole | whole |
| Corrugated roof (sheet metal) | whole | whole | 2 parts | 2 parts |
| Container (sheet metal) | 2 parts | 2 parts | 3 parts | 4 parts |
| Storage tank (sheet metal) | whole | 2 parts | 3 parts | 4 parts |

So brick and glass go first, wide concrete slabs and containers next, thick
concrete from two storeys, and light steel stays whole. Sheet metal is weaker
than steel since #337 (`brick-and-sheet-metal-design.md`).

**What a break does not do:**

- **It does not strike twice.** The landing's own strike on a robot or a
  building is worked out before the break, with the whole part's mass, as
  today. The parts it breaks into take over its `STRIKE_COOLDOWN` times, or
  each would strike the same robot again at once.
- **It is not a link of a chain** (first value). Otherwise one collapse would
  raise the multiplier and the bounty once for every floor.
- **It does not change what the piece yields** (first value). The piece pays
  the volume it had when it began to fall, once, shared among its parts by
  their cubes. It leaves up to 8 rubble cubes in all, not 8 for each part. The
  cubes a crack destroys leave none of their own.

### D9c. A landing does not throw a part up

**After each physics step, a falling part keeps at most 0.3 m/s of upward
speed** (first value, `MAX_REBOUND := 0.3`, the limit tried in
`evidence/93-collapse-bounce.md`).

The bounce is no rule of the game. It is an error of the physics engine on a
stack of parts that lands, and no elasticity is involved (the same file).

| Measured there | As it is | With the limit |
| --- | --- | --- |
| Workshop, highest climb | 0.39 m | 0.07 m |
| Tower, highest climb | 2.84 m | 0.52 m |
| Tower, last part moving | 9.1 s | 3.8 s |

These are from before parts break (D9b). Since #163 the tower climbs 0.74 to
0.87 m, never faster than the limit, and its last part moves until 13 s
(measured, `evidence/163-break-on-landing.md`).

- **A push that the game means is left alone.** When a ram, a blast or a robot
  sends a part up, the limit is the upward speed it was given, less what
  gravity has taken since, if that is over 0.3 m/s. A part held on a robot
  (`FallingPiece.is_held`) has no limit.
- **The first strike keeps its full damage.** Only the strikes after a bounce
  go. How much damage that takes from a collapse is not measured.

## Keeping the frame time

D9 was there for a reason: "every collapse would grind its own rubble into
fragments, and the frame time with it". These limits take its place.

- **One part broken in a physics step** (first value, `BREAKS_PER_STEP := 1`).
  Parts that landed wait their turn, the heaviest first. One with nothing to
  break does not take the step: the next has it. This was 3 ms a step
  (`BREAK_BUDGET_MS`) until #163: a budget read from the clock let the machine
  decide which parts had settled by their turn, so two runs of a collapse did not
  break the same parts.
- **A part that settles, or is held on a robot, while it waits opens no crack.** Nothing at rest comes
  apart by itself. Its glass still breaks, in its turn.
- **At most 300 parts falling at once** (first value, `MAX_BROKEN_FALLING :=
  300`). At the limit a landing breaks the glass and opens no crack.
- **Fragments keep their limit:** 160 alive at once, across everything (data,
  `CubeFragment.MAX_ALIVE`; plan 1b, D14 and D14a).

**What the tower would cost,** worked out for the scale bench's ten storeys
losing the ground one:

- 94 parts fall today. With this rule 247 are left, under the 300.
- 207 of them have to be drawn anew. One rebuild took 1.48 to 1.89 ms on
  average in the bench's dig (measured, `evidence/cubes-stage-2.md` on
  `65-stand-ins`, "The three runs (the gate)"). At that price they take 0.31 to
  0.39 s of work: 102 to 131 steps of 3 ms, about 2 s.
- So the tower breaks up over about 2 s, the slabs first, not in one frame. The
  dig's pieces are not the tower's, so this is an estimate.

## Measurements

**What supports the rule** (all measured before it, on today's D9):

| What | Value | Source |
| --- | --- | --- |
| Frame time of the tower's collapse, p95, three counted runs | 8.873, 9.419 and 13.136 ms, against 16.7 | `cubes-stage-2.md` on `65-stand-ins`, "Against plan 1b" |
| Loose bodies in it: falling parts at most | 102 | the same file, "The three runs (the gate)" |
| Loose bodies in the workshop's collapse | 30 falling parts at most | the same file, "The district" |
| Speed at landing, and how fast a stack stops | 9.04 m/s; one step (workshop), about four (tower) | `93-collapse-bounce.md` |

The third run leaves 3.6 ms under the target, and the breaking may take 3 ms of
a step. So the frame time is the risk of this rule, and its build is not
accepted without the first measurement below.

**What is missing,** and is asked of the build:

1. The p95 of the tower's collapse with the rule, in three runs of the scale
   bench, under 16.7 ms.
2. The most loose bodies at once: falling parts and fragments, counted
   together. The bench counts only falling parts today.
3. The damage a collapse deals, with and without D9c: `damage_dealt` summed
   over its parts, and what a robot standing beside the workshop loses.
4. The bounce, measured again once parts break, with
   `game/tests/trace_collapse_bounce.gd`: the stack that lands is another one.

**If the p95 is over the target,** the numbers come down in this order:
`MAX_CRACKS` to 2; then one crack of a part a turn, not all of them at once; then
`MAX_CRACKS` to 1. The glass always breaks, since the owner asked for it.

**If a robot beside the workshop loses under 80 % of what it loses today**
(first value), the builder writes to nora-game-designer before going on.

## What changes in plan 1b's code

- `falling_piece.gd`:
  - `_integrate_forces` already keeps the velocity from before the step. It
    also keeps the speed of the last six steps, to find a hard landing, and
    applies D9c.
  - A landing asks its building for a break, and is noted once a fall
    (`_fall_again` clears it).
  - `split_off` hands on the strike times and the landing's note.
- `piece_view.gd`: finds a part's cracks, from its standing cubes, their health
  and the damage. The order of the cracks does not depend on the speed, only
  how many of them open.
- `building.gd`: the queue of parts waiting to break, its budget and its
  limit. Each break goes through `Building.batch` and `_after_fall_change`, as
  a shot that cuts a part does.
- `test_cubes_falling.gd`, `_check_a_crush_digs_at_the_contact`: "the slab
  loses none (D9)" no longer holds. A slab falling from 4 m now breaks.
- The bench counts fragments beside falling parts.

## The build, as two issues

Proposed to the producer. The bounce comes first: it is small, and it changes
what the break is measured against.

1. **A landing does not throw a part up (D9c).**
   - The limit and its exceptions.
   - Tests: a stack that lands climbs no more than the values above; a part
     sent up by a ram, a robot or a blast rises as before.
   - Measurement 3.
2. **A hard landing breaks the part (D9b).**
   - The landing, the glass, the cracks, the queue and the limits.
   - Tests: the table above, piece by piece, against
     `landing_break_check.py`; a part breaks once a fall; a robot under a slab
     is struck once; two runs break the same parts the same way.
   - Measurements 1, 2 and 4, and captures of the tower before and after.

The code order of `direction.md` stays as it is: where these two go in it is
the producer's and the owner's to say.

**Human check:** the owner brings down a tall building and says whether it now
breaks as they expect, and whether the parts still seem to bounce.

## Open questions for the owner

None now. The numbers marked first value are judged at the play test.
