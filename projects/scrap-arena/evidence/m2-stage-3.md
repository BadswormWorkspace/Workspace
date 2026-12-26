# M2 stage 3 evidence: cel shading and light

Date: 2026-12-26. Machine: Windows 11 Pro, Intel Core i7-12700K (20 threads),
NVIDIA GeForce RTX 4070. Engine: Godot 4.8.stable.official.6b1d9928d, Vulkan
Forward+, Jolt Physics, physics interpolation on.
Source revision: `72d2de5` plus the changes of this stage; the commit that added
this file (`9356c10`) is the build the results below describe, up to the
review fix, which gives its own.

Commands run from `projects/scrap-arena/game/` (the captures from
`projects/scrap-arena/`, as `game`), with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`, `<card>` for
`workspace/2026-12-25_scrap-arena` and `<scratch>` for a scratch folder
outside the repository.

Every result here is an agent check or an agent's look at a capture. None is
the owner's acceptance: the owner has not seen the district in the new look
yet.

## What the stage adds

The district is drawn in the look the owner chose, matched to
`<card>/references/m2-look-wasteland.png` and its numbers in
`art/studies/cel_study.py` ("cel-wasteland"). The M1 arena keeps its old look.

- **One switch.** `project.godot` declares the shader global `cel_look`.
  `Look.set_cel_look` sets it through
  `RenderingServer.global_shader_parameter_set`: `M1Level.build_environment`
  sets 0, `DistrictLevel.build_environment` sets 1. `Look` keeps the last value,
  because the rendering server gives no globals back when it runs headless.
- **The bands** (`shaders/cel_light.gdshaderinc`, the `light()` of the module
  and surface shaders). At `cel_look` 1 the sun is cut into three hard bands:
  the darkest is the albedo times `shadow_tint` (0.38, 0.26, 0.42, linear),
  the brightest the albedo in the sun's colour, the middle one 45% of the way
  between, as in the study. A hard highlight band, as strong as the material's
  metal, shows where the sun reflects. Faces seen nearly edge on take a little
  of the sky's colour, times their band. At `cel_look` 0 the same `light()` is
  the engine's own lighting for a shader without one (Lambert diffuse,
  Schlick-GGX specular), copied from Godot 4.8's
  `scene_forward_lights_inc.glsl`, so a robot looks as before.
- **The light and the sky** (`scripts/levels/look.gd`). `Look.environment()`:
  a procedural sky from the study's orange horizon to its top colour, depth
  fog in the haze colour, `TONE_MAPPER_LINEAR`, glow at 0.3, ambient light in
  the shadow tint and no reflected sky. `Look.sun()`: the study's sun colour
  and direction (from the south-east, about 50 degrees up), with shadows, and
  no disc drawn in the sky.
- **The outlines** (`shaders/outline.gdshader`, `Look.add_outlines`). One quad
  that the shader stretches over the screen, a child of the game camera. It
  reads the depth and normal buffers of the opaque pass and draws a dark brown
  line (0.11, 0.06, 0.04) where the depth jumps, by its second difference
  against the distance, or where the normal turns. Lines fade into the haze
  as the surfaces do. It draws before anything transparent and under the HUD.
  It sees whatever the opaque pass drew, so robots, buildings, fragments and
  debris all get lines, and a cube the module shader hides leaves none.
- **The surfaces** (`shaders/surface.gdshader`, `shaders/wear.gdshaderinc`,
  `data/materials/`). Wear as flat shapes cut hard from value noise in the
  world as each piece stood at rest, so a box of any size gets them at the
  same scale and a piece that falls carries them with it (see the review fix
  below). No textures.
  - asphalt: dark, with lighter worn patches and thin dark cracks, as the
    study's ground;
  - concrete: pale, with lighter patches and dirt low down;
  - brick: red-brown courses with mortar, some bricks darker, patches and dirt
    low down;
  - steel: grey, with two-toned rust patches, paint chipped to bare metal and
    dirt low down; painted copies give the containers, tanks, fences and the
    second building's cladding their colours;
  - glass: dark teal, with two hard diagonal streaks of reflected sky.

  `instance uniform float crack` draws dark cracks as a piece loses health;
  Task 4 owns its curve (see below).
- **Pieces with surfaces.** `PieceType` has `surface` and `material`.
  `BuildingPiece.setup` draws a piece with its type's material when it has
  one, otherwise with its graybox colour as before. `Building.build_house`
  takes the piece types, the graybox ones by default. The district's workshop
  has concrete pillars and floors and brick walls; the second building has
  painted steel walls and a concrete roof. Every other district box has a
  surface too: the ground and yard asphalt, the perimeter walls and barriers
  concrete, the catwalk, railings, water tower, poles, tanks, containers and
  fences steel, the lamp heads glass.
- **Grime.** `ModuleType.grime` (Appearance group), passed by `ModuleView` to
  `module.gdshader`'s `grime_amount`: a flat band of dirt with a ragged edge,
  up to about 0.6 m, in the study's dirt colour, drawn only at `cel_look` 1.
  The vehicle's own module types (`vehicle_chassis`, `vehicle_cabin`,
  `vehicle_ram`, `wheel`, `vehicle_turret`, `vehicle_gun`) have 0.55, the
  study's amount; every other type 0, so the generic core the vehicle shares
  stays clean. No rust on robots.
- **A capture for the reference angle.** `--scenario=look`: the vehicle in
  front of the workshop, the dummy behind it, seen from low down at its front
  right with the sun behind the camera.

## Agent checks

**RED.** The new test written first, before any of the code:

```text
> godot --headless --path . -s res://tests/test_m2_stage3.gd
SCRIPT ERROR: Parse Error: Identifier "Look" not declared in the current scope.
   at: GDScript::reload (res://tests/test_m2_stage3.gd:69)
SCRIPT ERROR: Parse Error: Identifier "Look" not declared in the current scope.
   at: GDScript::reload (res://tests/test_m2_stage3.gd:85)
   ... (each use printed twice)
ERROR: Failed to load script "res://tests/test_m2_stage3.gd" with error "Parse error".
exit code 1
```

**The checks can fail.** With the district's environment hook put back to the
M1 sky and sun (as before this stage), the wheel's `grime` taken out and
building pieces drawn in their graybox colour whatever their type, the test
printed `m2 stage 3: FAIL (6 failed)`, exit code 1:

```text
FAIL  in the district cel_look is 1 (0.0)
FAIL  the district's environment has fog and linear tonemapping (fog false, tonemap 2)
FAIL  its sun is warm and casts shadows ((1.0, 1.0, 1.0, 1.0))
FAIL  the district has one outline pass, on the game camera (0)
FAIL  a district piece of brick draws with data/materials/brick.tres, a surface.gdshader material (Bay0UpperWallBack: )
FAIL  every vehicle module type has grime, and its modules' materials have grime_amount above 0 (without: ["wheel", "wheel", "wheel", "wheel"])
```

The three changes were then undone and the files compared with copies taken
before; the first run after the implementation had passed every check.

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage3.gd
PASS  project.godot declares the shader global cel_look, a float that is 0 by default ({ "type": "float", "value": 0.0 })
PASS  asphalt, concrete, brick, steel and glass are materials of surface.gdshader (wrong: none)
PASS  each surface has its own colour (5 colours)
PASS  in the district cel_look is 1 (1.0)
PASS  the district's environment has fog and linear tonemapping (fog true, tonemap 0)
PASS  its sun is warm and casts shadows ((1.0, 0.9357, 0.8095, 1.0))
PASS  the district has one outline pass, on the game camera (1)
PASS  in the M1 arena cel_look is 0 (0.0)
PASS  the M1 environment is unchanged: the procedural sky, filmic tonemapping and no fog
PASS  the M1 arena has no outline pass
PASS  every piece of the district's buildings has a surface and a material (missing: none)
PASS  a district piece of brick draws with data/materials/brick.tres, a surface.gdshader material (Bay0UpperWallBack: res://data/materials/brick.tres)
PASS  every M1 house piece still draws with a StandardMaterial3D in its type's colour (wrong: none)
PASS  every vehicle module type has grime, and its modules' materials have grime_amount above 0 (without: none)
PASS  the starter's modules' materials have grime_amount 0 (with grime: none)
m2 stage 3: PASS
```

`tonemap 0` is `Environment.TONE_MAPPER_LINEAR`. The sun's colour is the
study's linear (1.0, 0.86, 0.62) written as the sRGB colour the light takes.

**Every earlier suite, exit code 0 each, no error or warning:**

- `tests/test_m2_stage1.gd` (22 checks, `m2 stage 1: PASS`)
- `tests/test_m2_stage2.gd` (24, `m2 stage 2: PASS`)
- `tests/test_stage1.gd` (10, `stage 1: PASS`)
- `tests/test_stage2.gd` (26, `stage 2: PASS`)
- `tests/test_stage2b.gd` (16, `stage 2b: PASS`)
- `tests/test_stage2c.gd` (26, `stage 2c: PASS`)
- `tests/test_stage2d.gd` (13, `stage 2d: PASS`)
- `tests/test_stage3.gd` (19, `stage 3: PASS`)
- `tests/test_stage4.gd` (31, `stage 4: PASS`)
- `tests/test_stage5.gd` (47, `stage 5: PASS`)
- `tests/test_stage6.gd` (29, `stage 6: PASS`)

None of them changed.

`tests/check_physics_engine.gd` prints only the Jolt pin joint warning, as in
stage 2. Three headless boots each exit with code 0 and print nothing but the
engine banner: `godot --headless --path . --quit-after 1800` (the district),
the same with `res://scenes/arena.tscn` (M1), and the district with
`-- --design=4` (the vehicle). The editor import
(`godot --headless --path . --editor --quit`) prints no error or warning.

### The M1 arena looks as it did

The module shader now has its own `light()`, so M1's robots are drawn by a
copy of the engine's lighting rather than the engine's. Native captures of the
M1 arena taken before any change of this stage and after all of them, in the
scenarios whose captures are the same from run to run, compared pixel by
pixel (`<scratch>/diff.py`, with PIL):

| Capture (`res://scenes/arena.tscn`) | Before vs before | Before vs after |
|---|---|---|
| `--design=1 --scenario=vehicle-standing` | max 1, 1 pixel | max 1, 5,034 pixels (0.35%) |
| `--design=3 --scenario=vehicle-standing` | identical | max 1, 3,074 pixels (0.21%) |
| `--design=4 --scenario=vehicle-standing` | identical | max 1, 6,029 pixels (0.42%) |
| `--design=2 --scenario=house` | identical | max 1, 16,677 pixels (1.16%) |
| `--design=1 --scenario=aerial` | identical | max 1, 305 pixels (0.02%) |

Max is the largest difference of one channel, out of 255. The differing pixels
are on the robots only (the amplified difference image of the tank capture
shows nothing else), and none differs by more than 1. They come from the one
part of the engine's lighting a shader cannot copy: the specular's energy
compensation, which the engine reads from a lookup texture. The copy uses
Karis's analytic fit instead; without any compensation the tank capture
differed on 10,825 pixels, also by 1 at most. M1's robots now rely on a hand
copy of Godot 4.8's lighting, so these M1 captures should be checked again
after any engine upgrade. One of three aerial runs after
the change framed the arena from another place, so every pixel differed; the
two runs after it were as above. The aerial camera is not drawn by any shader
this stage touches.

### Frame time

A fight in the district with the outline pass on, the vehicle's bench of 500
projectiles and the enemies:

```text
> godot --path . --resolution 1600x900 -- --bench=500 --bench-frames=12000 --enemies
bench: 500 projectiles, 12000 frames after 120 warm-up frames
bench: the player's robot off its layer, with the enemies
cpu: 12th Gen Intel(R) Core(TM) i7-12700K, 20 threads
renderer: vulkan | adapter: NVIDIA GeForce RTX 4070
window: (1600.0, 900.0) | vsync: disabled | physics ticks: 60/s
projectiles alive at end: 500
frame time ms (12000 frames): mean 4.326 | p50 3.731 | p95 6.831 | max 34.152
projectile update per physics tick ms (3115 ticks): mean 0.543 | p50 0.509 | p95 0.777 | max 2.703
enemies: 3 alive at end, the current ones made 33 attacks and fired 153 shots, over 51.9 s measured
```

The target is p95 under 16.7 ms. One run on a machine in ordinary use.

## Native captures

```text
> godot --path game --resolution 1600x900 res://scenes/arena.tscn -- --capture=<card>/captures/m2-stage-3-m1-overview.png
> godot --path game --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-3-district-overview.png
> godot --path game --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-3-vehicle.png --design=4 --scenario=vehicle-standing
> godot --path game --resolution 1600x900 res://scenes/district.tscn -- --capture=<card>/captures/m2-stage-3-look.png --design=4 --scenario=look
```

Each run exits with code 0 and prints no error. Seen in the captures:

- **`m2-stage-3-m1-overview.png`** and **`m2-stage-3-district-overview.png`:**
  the same view (the overview scenario: the starter at the level's spawn, the
  camera behind it, ten shots fired) in each level. M1: the blue-grey sky, the
  grey floor with its grid, the starter's flat-lit cubes, as in M1. The
  district: an orange sky, the starter's cubes in flat bands with dark brown
  outlines and purple shadow sides, worn asphalt with cracks, concrete
  barriers with dirt low down, rusty painted containers and tanks, the
  workshop, catwalk and water tower going pale in the haze.
- **`m2-stage-3-vehicle.png`:** the vehicle in the yard from its front left,
  the camera looking towards the sun, so the sides it sees are in the darkest
  band: the grey paint turns lavender, the orange accents and the glass keep
  their colours. Brown dirt covers the lower half of the wheels. Lines run
  round every part, including bolts and louvres.
- **`m2-stage-3-look.png`:** the reference's angle, near enough. The vehicle in
  front of the workshop (concrete frame, brick walls with courses), the dummy
  behind it to the right under the rusty steel catwalk, the painted steel
  second building at the right edge, an orange sky. The vehicle's front is in
  the middle band, the faces of its ram turned up to the sun in the brightest,
  its left side in the purple shadow band, the dirt on its wheels and the
  bottom of the ram, and its shadow on the asphalt.

**Compared with the reference render** (`m2-look-wasteland.png`):

- **The same:** the three colours of light on a surface and where they fall:
  sunlit walls and ground in the middle band (the reference's sunlit wall
  samples at (123, 101, 95) and the band computed from the study at
  (122, 106, 97); lit asphalt here (62, 53, 49) against the reference's ground
  (62, 54, 49)); shadows tinted purple (the vehicle's shadow on the yard's
  asphalt samples at (33, 25, 33), the study's shadow band computed for that
  asphalt); the orange sky; dark brown outlines about 2 pixels
  wide; cracked, patchy ground; hard shadow edges.
- **The models differ, as expected:** the reference has its own rusty red
  truck, a yellow robot and a plastered building with windows and a porch.
  Here: the grey vehicle of stage 2, clean but for its dirt (the owner ruled
  out rust on it), the box-built dummy, and the blocked-out buildings that
  Task 4 replaces.
- **Haze:** weaker at middle distances here. The study's fog runs from 12 to
  70 m for a scene seen from close by; the district is fought across 40 to
  60 m, so here it runs from 15 to 100 m (`Look.HAZE_BEGIN`, `HAZE_END`), with
  the engine's smoothstep rather than the study's straight ramp.
- **The far ground** is darker here. In the reference the ground seen at a
  grazing angle takes the rim light as well as the haze. In the game that rim
  drew a hard ring round the camera, about 15 to 30 m away, that moved with
  it, so faces that look up take no rim here.
- **Outlines inside shapes:** the study drew lines with an inverted shell, so
  only round silhouettes and where one thing passes in front of another. The
  screen pass also draws creases where the normal turns, so the detailed
  vehicle carries more lines than the reference's truck; its bolts show as
  small crosses.
- **The brightest band** shows here only on faces turned close to the sun (the
  ram's slopes, the turret's top). In the study it never shows at all: the
  study's sun is too weak for it, so its sunlit faces are all in the middle
  band. Ground and walls stay in the middle band here, as there.
- **The camera** is the game's (field of view 70 degrees, on the spring arm
  1.6 m up), wider and a little higher than the render's.

The agent also looked at the vehicle with a third of its ram and cabin cubes
shot off (a scratch script outside the repository, from the look scenario's
view): the holes show what is behind them, with no lines over them, and the
fragments that fly off have outlines and the bands too.

## Review fix: wear fixed to each piece

Source revision: `da0bdec` (the stage's `9356c10` and a plan change) plus
this fix; the commit that adds this section is the build it describes.

**The finding.** `surface.gdshader` drew wear from the world position and the
world normal. A falling piece takes over the standing piece's mesh and its
shared material, and rubble takes the same material, so patches, rust and
brick courses slid across them as they fell. A wall that settled flat lost
its courses, because whether a face is a wall came from the world normal, and
a tilted wall kept rows level with the ground.

**The fix.**

- `BuildingPiece.rest_frame` is where the piece stood: its global transform,
  recorded by `record_rest_frame()`, which `Building.add_piece` calls once the
  piece is placed. `BuildingPiece.pin_wear(view, frame)` sets the surface
  shader's instance uniforms `rest_x`, `rest_y`, `rest_z` and `rest_origin`
  (the columns and origin of the frame) on a mesh.
- The shader draws all wear from the vertex and normal in that frame, so a
  piece at rest draws what it drew before. A mesh never pinned uses its own
  frame: the scenery boxes and the yard, which never move, and the robots'
  cel materials, which draw no wear.
- A falling piece takes over the piece's mesh and so keeps its uniforms. A
  chunk of rubble at `local` in the piece is pinned to `rest_frame * local`,
  the place it came from (`Building._scatter_rubble`, through
  `CubeFragment.view`). Task 4's fragments copy `rest_frame` the same way;
  its doc comment says so.
- A full frame rather than an origin, so a turn is kept too: a model turned
  by Task 4's `yaw_quarters`, or a fragment turned in its piece, draws the
  pattern it had in place.
- The derivatives for brick joints and glass glints are now taken before the
  branch on whether a face is a wall, which differs from pixel to pixel.

**The checks can fail.** Two mutations, each undone and the file compared
with a copy taken before:

- `Building.add_piece` not calling `record_rest_frame()`: `m2 stage 3: FAIL (3
  failed)`, exit code 1 (the standing pieces, the rubble and the falling
  pieces);
- `_scatter_rubble` not pinning its chunks: `m2 stage 3: FAIL (1 failed)`, exit
  code 1:

```text
FAIL  each chunk of rubble from a broken pillar is pinned to where it came from in the pillar (6 chunks, wrong: <null>, <null>, <null>, <null>, <null>, <null>)
```

**GREEN.** Exit code 0, no error or warning:

```text
> godot --headless --path . -s res://tests/test_m2_stage3.gd
PASS  project.godot declares the shader global cel_look, a float that is 0 by default ({ "type": "float", "value": 0.0 })
PASS  asphalt, concrete, brick, steel and glass are materials of surface.gdshader (wrong: none)
PASS  each surface has its own colour (5 colours)
PASS  in the district cel_look is 1 (1.0)
PASS  the district's environment has fog and linear tonemapping (fog true, tonemap 0)
PASS  its sun is warm and casts shadows ((1.0, 0.9357, 0.8095, 1.0))
PASS  the district has one outline pass, on the game camera (1)
PASS  in the M1 arena cel_look is 0 (0.0)
PASS  the M1 environment is unchanged: the procedural sky, filmic tonemapping and no fog
PASS  the M1 arena has no outline pass
PASS  every piece of the district's buildings has a surface and a material (missing: none)
PASS  a district piece of brick draws with data/materials/brick.tres, a surface.gdshader material (Bay0UpperWallBack: res://data/materials/brick.tres)
PASS  surface.gdshader declares the instance uniforms rest_x, rest_y, rest_z and rest_origin (missing: none)
PASS  every standing district piece has its own transform as its rest frame, and its mesh is pinned to it (wrong: none)
PASS  each chunk of rubble from a broken pillar is pinned to where it came from in the pillar (6 chunks, wrong: none)
PASS  the pieces that fall keep the rest frame of the pieces they were, after 5 of them moved more than 0.5 m (8 fell, 2 walls; lost: none)
PASS  every M1 house piece still draws with a StandardMaterial3D in its type's colour (wrong: none)
PASS  every vehicle module type has grime, and its modules' materials have grime_amount above 0 (without: none)
PASS  the starter's modules' materials have grime_amount 0 (with grime: none)
m2 stage 3: PASS
```

The new checks are the four after the brick one. The falling pieces are the
workshop's left bay above its two front ground pillars, broken one after the
other; the count of moved pieces is after 45 physics frames.

**Every other suite, exit code 0 each, no error or warning:**
`test_m2_stage1` (22 checks), `test_m2_stage2` (24), `test_stage1` (10),
`test_stage2` (26), `test_stage2b` (16), `test_stage2c` (26), `test_stage2d`
(13), `test_stage3` (19, the M1 house and its collapse), `test_stage4` (31),
`test_stage5` (47) and `test_stage6` (29). The editor import prints no error
or warning, and the headless district boot (`--quit-after 1800`) exits with
code 0.

**The look did not change.** The two district captures were taken again after
the fix with the commands under "Native captures" and replace the earlier
ones. Compared with the earlier ones and with a run of the build before the
fix taken the same day (`<scratch>/diff.py`):

| Capture | Before vs before (run to run) | Before vs after |
|---|---|---|
| `m2-stage-3-look.png` | max 39, 88 pixels, 3 above 2 | max 101, 486 pixels (0.03%), 4 above 2 |
| `m2-stage-3-district-overview.png` | max 238, 3,497 pixels, 668 above 2 | max 236, 1,713 pixels (0.12%), 482 above 2 |

- **The look capture:** most of the differing pixels are on the workshop's
  upper brick wall and differ by 1 or 2 out of 255. A capture with the
  derivatives put back inside the wall branch is identical to the one after
  the fix, so these come from the rest frame's arithmetic in the shader, not
  from the moved derivatives. One pixel on the edge of the vehicle's orange
  stripe differs by 101, in both runs after the fix. The vehicle is not drawn
  by the surface shader, and the two runs before the fix also differed by
  single pixels on and around the vehicle (39 at most); this one was not
  traced further. Nothing differs that an eye can see.
- **The overview capture:** the differing pixels are on the shots in flight
  and, in the earlier capture, a red fragment flying in front of the starter,
  as between two runs of the same build. The buildings, the yard and the
  boxes are the same.

A scratch script outside the repository dropped the workshop's left bay and
captured it from above once it had settled, with the fallen floor and roof
hidden: the two brick walls that fell lie tilted, one almost flat, and their
courses run along their own edges.

## Choices made in this stage

- **The middle band for sunlit ground and walls,** as in the reference. The
  brightest band starts at N·L 0.8 (`CEL_LIT_FROM`), above the ground's 0.76.
- **No rim on faces that look up,** as above.
- **Haze from 15 to 100 m,** as above.
- **No glint on asphalt** (`shine` 0): the study's highlight on its ground
  drew a pale ellipse on the asphalt that followed the camera. Concrete and
  brick keep the study's 0.15.
- **Pieces with a surface are drawn to their full size.** Building pieces are
  5 cm narrower than their place so falling pieces do not stick to their
  neighbours (`BuildingPiece.JOINT`). The outline pass drew the 5 cm gaps as
  dashed lines, so a piece with a surface material is now drawn to its full
  place and still collides narrower. Graybox pieces, the M1 house's, are drawn
  as before.
- **The district's floor grid is gone,** and the yard is a plane rather than a
  1 cm box: the pass drew dotted lines along the grid's lines and the box's
  sides. The asphalt's patches and cracks show movement over the ground.
- **Fragments in the bands.** In the district a piece a shot flings off a
  robot is drawn with a surface material in its own colour
  (`Look.cel_like`, used by `CubeFragment.spawn`), so it is in the same bands
  as its robot. Rubble from a building piece takes the piece's surface
  material.
- **Damage on a piece with a surface** sets its `crack` instance uniform to
  the health it has lost (0 to 1), as its graybox colour darkened before.
  Task 4's `crack_amount()` replaces that curve.

## Open after this stage

- **Not seen by the owner.** The look is the agent's match of the reference.
  For the owner to look at:
  - whether the vehicle reads as a war machine in the new look (the design's
    revision asks): from its shadow side its grey paint turns lavender, and the
    outline pass draws every small part;
  - the haze distances, and the far ground without the rim;
  - the amount of rust on steel and of dirt on the vehicle;
  - whether the brightest band showing only on robot slopes is enough of a
    third band.
- **The district's buildings** are still blocked out; Task 4 brings the kit and
  its fragments, which draw with these materials.
- **Dirt height** is measured from world height 0, the floor of both levels.
  A vehicle standing on something raised would show no dirt.
- **The HUD and effects** keep their M1 look; effects are Task 5's.
