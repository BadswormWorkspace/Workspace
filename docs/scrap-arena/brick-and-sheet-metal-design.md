# Scrap Arena: a shell opens brick and sheet metal

Design for issue #336, 2027-01-01, by nora-game-designer. The build is #337.

Marks: **owner** (decided by the owner), **measured** (in a trial on the game's
own pieces,
[evidence](../../projects/scrap-arena/evidence/brick-and-sheet-336.md)), **first
value** (the game designer's call, judged at the play test).

## What the owner asked

After trying the explosive shell, on 2027-01-01 (the words are in #335):
buildings take too little damage.

- One shell opens a hole **about 2.5 m wide in brick**.
- **Sheet metal becomes a material of its own,** with a visible hole **of about
  1 m**: containers, tanks, fences and sheet roofs. Steel beams and columns stay
  as they are.

The widths are aims. The damage to machines does not change.

## The values

| | Today | New |
|---|---|---|
| What a brick cube takes of a blast | once | **twice** |
| What a brick cube lets through to the cubes behind it | half | **0.9** |
| Health of a sheet metal cube | 40, as steel | **16** |

All three are first values. Nothing else moves: not the shell's 45 damage, its
half and half, its 2 m, nor the health of brick, concrete and steel.

**Why brick needs two numbers.** Each standing cube halves the blast for the
ones behind it, so the cubes at the edge of a hole protect the wall. Doubling
the damage alone opens 1.5 m, and tripling it 2.1 m (measured). Brick crumbles,
so it should not protect what is behind it: at 0.9 the hole is 2.5 m.

**Why not lower brick's health.** The turret gun, the ram and collapses read the
same number. The owner spoke of an explosive weapon, so only blasts change.

**Why sheet metal needs one.** Its cubes are as resistant as a steel beam's
today. At 16 a cube falls to the shell's direct hit, and its neighbours to the
blast. At 15 the hole is 1.2 m on average. At 17 it is 0.8 m, and 9 shells of
25 open only half a metre (measured).

## How a width is measured

One shell on a new piece, aimed at 25 places spread over the face of one cube.
The width is the distance between the outer sides of the cubes gone furthest
left and right. The mean of the 25 is what the aim is compared with, because
cubes are 0.5 m and a single shell can only give steps of that size.

| One shell (measured) | Today | New |
|---|---|---|
| Brick wall, half way up | 1.0 to 1.5 m, 3 to 6 cubes | **2.5 m, always**; 17 or 18 cubes, once 21 |
| Container, storage tank, fence, sheet roof | 0.5 m, 1 cube | **1.0 m on average**; 2 to 5 cubes |
| Concrete wall | 0.5 m, 1 cube | the same |
| Steel column | cut | the same |

- **Near the ground the hole in brick is lower,** 1.6 m high: the lowest row of
  a brick wall is concrete, and mostly stays as a sill of half a metre. So does
  the highest row.
- **A window wall** opens 2.5 m wide as well, and loses its glass there.
- **A better cannon digs more.** At level 3 (one and a half times the damage)
  brick opens 2.9 m and sheet metal 1.7 m.

## What changes around it

| | Brick | Sheet metal |
|---|---|---|
| Cover from shells | a wall loses its top after 2 shells side by side, where it took 3 | a container still takes 2 shells to shoot through, one for each side |
| Cover from the turret gun | the same | half as long: 4 rounds through a container, not 8; 2 through a fence, not 4 |
| A machine close behind it | the same: 6.5 damage to a vehicle half a metre behind | the same rule |
| Ram at full speed | the same: 3 cubes | 3 cubes of a container, not 1; 2 of a storage tank, not 1 |
| Something heavy falling on it | the same | about two and a half to three times the cubes |
| Falling itself | the same | first values, for the owner's trial to judge: in a free fall a container breaks in two from 1.3 m, not 6.7 m, a storage tank from 2.2 m, not 13.6 m, and a sheet roof from 8.4 m, where it did not up to 40 m (worked out by the landing rule; the last lines of `evidence/landing-break-check.md`) |

- **Machines behind brick stay shielded as today.** The 0.9 is for the cubes of
  buildings only. Otherwise a brick wall would stop being cover before it falls.
- **Fallen pieces** follow the same values, lying or falling.
- **Exploding tanks come later,** and do to a wall what they did before
  (measured). But a storage tank's fuse counts the health it has lost, so it
  will start after about half the shots (worked out). The chains plan checks
  that when it starts.
- **Containers are weaker cover, and that is accepted.** It is the price of a
  material that can be holed, and it makes concrete the cover to look for. If at
  the trial a container no longer feels like cover, the first number to raise is
  the 16, and the hole shrinks with it: at 20 it is 0.7 m.

## What is sheet metal

`container`, `storage_tank`, `water_tower_tank`, `water_tower_roof`,
`corrugated_roof` and `fence_panel`. In these pieces every cube that is steel
today, the frame included, becomes sheet metal; their concrete cubes (the
storage tank's base, the fence's feet) stay concrete.

Everything else of steel stays steel: beams, columns, catwalks, stairs,
railings, light poles and the water tower's legs.

**It looks and sounds as now.** The change is in how much a cube resists.
Sparks, sound, paint and rust stay those of steel, and no model is made again.

## For the build (#337)

- **The material.** The models call all their metal `steel`, so the piece's data
  says that its steel is sheet metal, and `PieceType.cube_material` answers
  `sheet_metal` for those cubes. `CUBE_HEALTH` gets `sheet_metal` at 16.
- **The blast.** In `Reactor`, a cube's damage is multiplied by its material's
  `IMPACT_MULTIPLIER` (brick is already 2 there), and the line to it by 0.9 for
  each brick cube it crosses, 0.5 for the others. Robots keep 0.5 for all.
- **The damage kinds come later** and will give blasts their kind, impacts, at
  ×2 on brick. Then the factor moves into the kind. It must not be applied
  twice.
- **Checks to rewrite,** since they measure what changes here: the count of
  cubes in `_check_the_hole_is_clear` (`test_explosive_shell.gd`) and the brick
  walls' shares in `test_blast.gd`. Others may turn up. A check that fails on
  concrete, steel members or machines is a fault, not one to rewrite.
- **New checks:** the table of "How a width is measured", over the same 25
  places: brick 2.5 m on average, within 0.25; sheet metal 1.0 m, within 0.25;
  concrete one cube. A ram and a round on brick take what they took before.
- **Frame time is not measured yet,** nor are the fragments counted. More are to
  be expected (worked out): each cube destroyed throws one, and a shell now
  destroys 17.6 cubes of a brick wall on average where it took 4.2 (measured);
  tanks that fall break into more parts. #337 measures the frames on the code
  that merges, three rendered runs each, from `projects/scrap-arena/game/`:

  ```
  <godot-4.8-console-exe> --path . --resolution 1600x900 \
    -s res://tests/bench_explosive_shell.gd
  ```

  and the fight, drive and collapse runs in the frame time table of
  `projects/scrap-arena/evidence/explosive-shell.md`.

## For the play test

- Are the two holes the size the owner had in mind?
- Is there enough cover left at the end of a fight, behind brick and behind
  containers?
- Do sheet metal and steel look different enough, once one opens and the other
  does not? Nothing new shows it before the shot.
