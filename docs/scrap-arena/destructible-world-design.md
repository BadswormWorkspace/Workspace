# Scrap Arena: a destructible world of cubes

Status: approved by the owner on 2026-12-28 ("si"), after answering the
builder check the same day. It builds on M2 part 1, which the owner
accepted on 2026-12-28 (`projects/scrap-arena/evidence/m2-stage-7.md`). It
changes the chains design (`docs/scrap-arena/chains-and-materials-design.md`)
and its plan (`docs/scrap-arena/chains-plan.md`), and it comes before the
proving city (`docs/scrap-arena/proving-city-design.md`), which is then
built in cubes. "Parts and order" and "What this changes" say how.

Coordinates are Godot's: x right, y up, -z forward, in metres. "Cube"
always means the game's 0.5 m cube.

## Intent

The owner, after the M2 part 1 play test, in Italian:

> "pure gli edifici dovrebbero avere la struttura a cubi, deve essere una
> caratteristica del gioco. una esplosione spaccherebbe i cubi del terreno,
> creando una conca. colpendo continuamente un punto sul ferro, si
> distruggerebbe una sezione importante per la struttura. se poi questa e'
> legata a dei tubi del gas, potrebbe fare esplodere qualcosa. il materiale
> che poi viene distrutto, puo' essere raccolto dal giocatore"

Buildings too should be made of cubes, and this must be a feature of the
game. An explosion would break the ground's cubes into a hollow. Hitting
one point of steel again and again would destroy a section that matters to
the structure, and if that is tied to gas pipes, something could explode.
The destroyed material can be collected by the player.

Then: "la conca era un esempio, il terreno deve essere distruggibile" (the
hollow was an example, the ground must be destructible), and, asked about
infrastructure, "linee elettriche, linee del gas, tunnel sotterranei,
trasporto di petrolio (mi immagino cisterne enormi e tubi usati per
distribuirli nella citta'). ispirati da just cause 3, per il livello di
distruzione" (power lines, gas lines, underground tunnels, oil transport, with
huge tanks and pipes that distribute it through the city; inspired by Just
Cause 3 for the level of destruction).

Why: the cube is already what robots are made of and how they are damaged.
Making the whole world of cubes makes destruction one system the player
learns once: every shot digs, every structure has sections that can be cut,
and the city's networks carry a chain from one end of the city to the
other. At the M2 part 1 close, the owner found that some buildings do not
break easily with the guns alone. Cubes change that: a gun digs where it
hits instead of wearing down a whole piece.

## What the player gets

- Every building is still the detailed, cel-shaded kit of M2 part 1, but each
  piece is cut into cubes. A shot digs a hole where it lands. Focused fire
  cuts through a column or a beam, and what it held up comes down.
- The ground digs too. Blasts tear hollows, collapses smash into it, and
  undermining a pillar brings it down. A hole never traps the vehicle.
- Service tunnels run under the main streets. The player can drive through
  them, and a broken tunnel ceiling drops the street into a sinkhole.
- The proving city has networks: power lines on pylons, gas mains along
  walls and under the streets, and an oil depot with huge tanks feeding the
  city through pipelines. Breaking a network cuts everything downstream of
  the break, and a chain can run along a line across the city.
- What is destroyed drops its material, which the player collects by driving
  over it. A magnet module widens the reach.

## Owner's decisions

All on 2026-12-28, among the options the agent laid out:

- **Look: detailed models cut into cubes**, as the tank and the vehicle are
  (option A). The cubes show only where something breaks: holes and stepped
  edges. A world of visible blocks (option B) was not chosen.
- **The ground is destructible in general**, not only by blasts into hollows.
- **The four networks as the agent proposed them**: power, gas, tunnels and
  oil, with the behaviours under part 4 ("va tutto bene").
- **Tunnels can be driven through.**
- **Approach B** (below): pieces become cube grids, as robot modules are, and
  the ground is a cube grid of its own.
- **The order** under "Parts and order" (option 1, "1"). Cubes come before
  anything else that touches buildings, and the proving city is built in
  cubes from the start. The owner had set an order that morning: the chains
  plan, then speeds, then the proving city, then the technological and
  electrical materials. Two other options were put: keep that order and
  convert to cubes afterwards, or prove cubes in the 100 x 90 m district
  first. Both were rejected, the first because it does much of the work
  twice, the second because a measure on the district says little about a
  kilometre.

The agent's calls, which the owner did not reject while they were played
back:

- The kit piece stays the unit of structure, as the module is on robots:
  "editing works on whole modules, damage works on cubes".
- Material is collected by driving over it, as salvage is today. The ability
  is a module: a magnet that widens the pickup radius and takes a place on
  the machine.
- Dirt and asphalt yield no material. Otherwise digging the floor would be
  the easiest way to farm.
- The answers to the builder check below the owner's question, each marked
  where it applies: pieces keep their own grid at any angle (part 1), tunnel
  linings are kit pieces (part 3), and enemies may fall into holes (part 3).

## Approaches

- **A. One voxel world.** Ground and buildings in a single grid of cubes,
  stored in chunks. A group of cubes cut off from the ground falls as one
  body (the model of Teardown). Uniform, with tunnels and collapses for free.
  But the kit pieces lose their identity, the approved section rule must be
  reinvented, the detailed look is hard to keep, and the support graph and
  the collapses, built and tested in M2, are thrown away.
- **B. Pieces as cube grids, as robot modules are, and the ground as a
  separate grid** (chosen). Each kit piece becomes what a tank module is
  today: a detailed model cut into cubes in Blender, damaged cube by cube
  with the robots' hole rule. A piece whose cubes come apart splits into
  parts, which stand or fall by the support rules and the collapses of
  today. The ground is a chunked cube grid with its materials, crumbling
  edges, and tunnels as voids in it. It reuses tested code on both sides,
  keeps physics bodies few and keeps the look. The cost is two cube systems
  that must work together, such as a pillar resting on ground cubes that go.
- **C. Whole pieces with a damage mask in the shader.** The model is not cut.
  A shader hides destroyed cubes and draws the faces of the hole. There is no
  cutting in Blender, but it is the riskiest graphics work: holes that look
  solid, with inner walls and outlines, are hard, and flying fragments must be
  made separately.

The owner chose B: the project already took this road for robots, when
stage 2d moved the tank to 0.5 m cubes.

## Parts and order

The owner's order, as changed on 2026-12-29: the owner placed the damage kinds
after cube structures and the ammunition before speeds
(`docs/scrap-arena/weapons-and-damage-design.md`, "The owner's answers to this
design"). `projects/scrap-arena/direction.md` records it under "The code
order" (pull request #40, merged on 2026-12-29). It started as option 1 ("The
owner's decisions" above). Each step has its own plan, its agent checks and
the owner's play test, and is playable when it ends:

1. **Cube structures** (part 1 below). The kit is cut into cubes, damage is
   per cube, pieces split, and parts stand or fall. The first stage measures
   the scale of the proving city before anything is built on it.
2. **The damage kinds** (`docs/scrap-arena/weapons-and-damage-design.md`,
   its section 6, step 1; plan `docs/scrap-arena/damage-kinds-plan.md`).
   Shots, blades and impacts, and what each material resists, on cube
   structures. It comes before the chains so their blast deals impacts from
   the start.
3. **Chains on cubes** (part 2). The chains design's part 1 (explosives, the
   fuse, fire, links that know their chain), on cube structures. It comes
   before the city so the owner gets explosions as soon as possible: the
   owner has not tried any yet, and they are what brings cube buildings down
   fast.
4. **Ammunition** (`docs/scrap-arena/weapons-and-damage-design.md`, its
   section 6, step 2). Limited stocks, the ammunition types and where they
   come from. Its special types need the chains' fire and blast.
5. **Speeds** (`docs/scrap-arena/speeds-design.md`, its content unchanged).
   They touch handling, collision, the camera and enemies, not buildings, and
   come after the chains and the ammunition.
6. **The proving city, in cubes** (`docs/scrap-arena/proving-city-design.md`).
   The city is built from cube structures. It holds the destructible ground
   and tunnels (part 3) and the networks (part 4) as parts of its districts:
   ground and tunnels first, then the networks. Its tunnel is part 3's
   tunnel, its fuel depot in the industrial zone is part 4's oil depot, and
   its power lines and gas mains are part 4's. One of each is designed and
   built, not one for the district and another for the city.
7. **Materials and pickup** (part 5), together with the city design's third
   piece of work, the technological and electrical materials.

## Part 1: cube structures

### Pieces are cut into cubes

- Every kit piece's model is cut into one piece of mesh per cube, by the
  pipeline of `art/vehicle/build_vehicle.py`. A cube is a 0.5 m cell of the
  piece's box that the piece's volume fills. Each cube's mesh is cut from the
  model by a boolean with the cube, and the cut faces get a dark cut
  material. Geometry outside every cube joins the nearest cube. Cubes are
  named `cell_x_y_z` after their cell. `art/kit/build_kit.py` keeps modelling
  the pieces and replaces its fragment pass with this cut.
- The pieces keep their sizes on the 0.5 m grid, their surfaces, their
  district colours and the cel look of M2 part 1.
- Glass panes are cubes of glass. A pane breaks at any hit.

### Each piece keeps its own grid

*Agent's call, from the builder check.* The proving city turns pieces by any
angle about the vertical, rests sloped pieces on supports at two heights,
and stands buildings on ground at several heights. Its design calls this
"the support rule, extended". So a piece's cubes live in the piece's own
grid and turn with it, as a robot's cubes turn with the robot. The ground's
grid stays aligned with the world.

- A piece's support and contacts are found by geometry: the footprint of its
  bottom cubes against what lies below it, whether a piece or the ground.
  Cell lookups across grids are not enough.
- A sloped piece collides as its real shape, as the city asks, not as the
  stairs of its cubes.
- Pieces on the quarter turns of today stay exactly as they are. The
  containers, which sit 0.25 m off the grid today, move onto it.

### Damage is per cube

- A shot, a crush or a ram damages the cube it reaches. Damage left over
  goes to the standing cubes nearest the hit, deeper along the shot sooner
  than to the sides, as on robots (`RobotBody.take_hit`, `HOLE_REACH`).
- A cube's health comes from its material, not from the piece's volume
  *(agent's call; first values, for the owner to tune)*:

  | Material | Cube health |
  |---|---|
  | glass | 1 |
  | wood | 10 |
  | brick | 15 |
  | concrete | 25 |
  | steel | 40 |

  Steel members are thin, so a cut through one is a few cubes of steel: the
  owner's "hitting one point of steel" cuts it with focused fire. The time to
  cut a load-bearing column depends on the weapon used (the owner,
  2026-12-29: "il tempo per distruggere una colonna di acciaio dovrebbe
  dipendere dall'arma che si usa"). Each weapon has its own target band, set
  by how it fights: the vehicle gun (10 a shot, 5 shots a second) cuts one in
  2 to 4 seconds of focused fire, a weapon of heavy single shots such as the
  tank's cannon in 2 to 4 shots, and the vehicle's ram in 2 to 3 blows at top
  speed. W09 cuts one in 2 to 4 shots, as the heavy cannon, if W09 is built as
  a heavy single-shot weapon; W37 in 2 to 3 blows at top speed, if it is
  built as a ram module (`ram = true`); and one burst of W17 cuts a one-cube
  steel member it hits (two or three cut a concrete pillar). These bands are the
  targets that cube structures plan 1b's play test judges (D11, confirmed by
  the owner on 2026-12-29). A blast cuts thin members outright near its
  centre and digs the near face of thick ones.
- A destroyed cube's mesh flies off as a fragment, as a robot's does, and
  disappears after a few seconds. Fragments no longer settle as debris. What
  settles is the parts that fell. Part 5 decides what a destroyed cube
  leaves to collect.
- The pieces' current health per cubic metre and their pre-cut fragments
  (`PieceType.health_per_cubic_metre`, `PieceType.fragments`) are retired.

### A piece that comes apart splits

- A piece splits into the face-connected groups of its standing cubes. A
  hole through a wall leaves one group, so the wall stands. A cut through a
  column's whole cross-section leaves two, and the column becomes two parts.
  This generalises stage 3b's sections, where a module breaks once a whole
  section is gone, to any cut, diagonal ones included.
- Each part is a piece of the same type that holds only its own cubes. It
  keeps the piece's links, its reaction once part 2 exists, and its network
  once part 4 does.

### Parts stand or fall

- A part stands or falls by the rule of today, read on its cubes. It stands
  on the ground, or rests on standing pieces where its bottom cubes meet their
  top cubes, with its centre of mass inside the area those contacts span. A
  part that no longer stands falls, crushes what it strikes and settles as
  today (`FallingPiece`, `SupportGraph`), and so does whatever rested on it.
- A part that falls keeps its cubes. Shots still dig it, and it can split
  again.
- Light props are still knocked over whole by a ram (`RamRule`). Anything
  else rammed takes the blow on the cubes at the contact.

### Scale comes first

- The first stage builds a scale test before any game rule changes, at the
  proving city's scale. A square kilometre is filled with buildings of kit
  pieces cut into cubes, as the city's generated filler would be, over a
  ground grid 1 km square and as deep as part 3's. The test adds a full
  collapse of a tall building and a stream of hits that dig. It measures
  frame time, draw calls, memory, load time and the cost of rebuilding a
  damaged piece's or chunk's mesh and collider, at 1600 x 900 on the
  development machine.
- The city's ground is about 2000 x 2000 x 6 cubes, too many to store one by
  one, so the ground is stored as what it was built as plus the cubes that
  changed. The city's distant stand-ins (`proving-city-design.md`, "When the
  city is too heavy") apply to cube buildings as they do to pieces.
- This stage is also the city design's "measure first" stage, so the
  architecture of both is settled on one set of numbers. If the target
  cannot be met, the stage reports how, and the design comes back to the
  owner before part 1 goes on.
- The standing cubes of a piece are drawn as one mesh, and collide as one
  shape made of merged boxes. Both are rebuilt when cubes go. Individual cube
  meshes or bodies per cube are not acceptable at this scale.

## Part 2: chains on cubes

The chains design's part 1 applies as approved, with these changes:

- A blast damages every cube within its radius by distance to that cube, with
  the design's linear fall-off. Standing cubes between the blast and a cube
  shield it, as walls do in the design. So a blast digs a bowl into a
  building, and into the ground from part 3.
- Reactions stay on the piece type, so every cube of a piece shares its
  piece's reaction. A part keeps it. An explosive goes off when its piece's
  cubes fall below a share given in its reaction *(agent's call: half of its
  cubes, as a first value)*, or when it catches fire.
- Fire burns a piece and its parts as the design says, piece by piece, not
  cube by cube.
- The chains plan is rewritten for cube structures before it runs.

## Part 3: destructible ground and tunnels

Built in the proving city (step 6 of the order), before the networks. The
100 x 90 m district's ground becomes cubes in the same step, as a smaller
grid of the same system.

### The ground is cubes

- The city's ground is a grid of cubes, 3 m deep (six layers), over a bed
  that cannot be destroyed. On top lie asphalt on the streets and concrete in
  the yards, with dirt below.
- It is damaged as everything else is: shots dig it slowly, blasts take it by
  radius, falling parts smash it. Its cube health uses the table of part 1,
  with asphalt and dirt added *(agent's call: asphalt 20, dirt 15)*.
- It is drawn and collides in chunks, each rebuilt when its cubes change.
- A building piece resting on ground cubes loses its support when they go,
  and falls by part 1's rules.

### Holes become hollows

- Dirt does not hold a steep wall. A dirt cube with an open side and nothing
  holding it up crumbles. Edges slump into steps of at most one cube, so every
  hole becomes a bowl and the vehicle can always drive out of it. Asphalt and
  concrete on top can bridge a gap of up to 1 m. Over a wider gap they fall
  into the hole.
- The vehicle must be able to drive out of the deepest hole the ground
  allows, unaided. How (climbing one-cube steps, or a collider smoothed over
  the steps) is left to the builder.

### Tunnels

- Service tunnels run under the main streets. They are wide and high enough
  for the vehicle and the tank *(agent's call: 5 m wide and 4 m high, to
  confirm against the machines)*. The ground is deeper where they run.
- *Agent's call, from the builder check:* a tunnel is lined with kit pieces,
  the city's portals and lining segments: walls and a roof slab of concrete,
  in segments along the tunnel *(first value: 5 m long)*. The street's
  ground cubes above rest on the roof slab, so support runs both ways:
  ground on pieces and pieces on ground. One support pass covers both.
- A roof segment that splits or falls drops the street above its span into
  the tunnel, with anything on it. That span is the sinkhole. A building
  above the segment sinks with it. Breaking a roof slab needs a blast or a
  heavy collapse.
- What falls into a tunnel lands as loose rubble that the vehicle drives
  through, as small fragments are today. A tunnel is never closed by what
  falls into it, so the portals and the sinkholes always lead out. A
  sinkhole's concrete sides do not slump, and the way out of one is along
  the tunnel.
- The player can drive through tunnels. They are entered by ramps at portals
  and through any sinkhole. The camera's spring arm keeps working
  underground.
- *Agent's call, from the builder check:* enemies steer as today, with no
  knowledge of the ground, so they can drive into holes and drop through
  sinkholes. The same guarantee as the vehicle's lets the tracked tanks climb
  out of any hole. An enemy in a tunnel drives along it to the nearest
  portal and comes back up. Enemies do not choose tunnels as paths.
- Gas mains and power cables run through tunnels from part 4.

## Part 4: networks

### What a network is

- A network is data. It has a source, lines and consumers: a transformer, a
  gas station or an oil pump station; cables, pipes and pipelines; lamps,
  signs and the gas lines of buildings.
- Each line piece belongs to one network. A line cut through, because its
  piece split or was destroyed, cuts the network from there on, and
  everything downstream of the cut is dead. Cutting upstream is a way to
  plan: no gas means no leak, and no power means dead cables.
- Every network event is a chain link, counted for its chain's owner as the
  chains design says: a cut, a shock, a flame jet, a leak, a pool catching
  fire, a main exploding.

### Power

- Steel lattice pylons carry cables across the city. There is a
  transformer for each block, and lamps and signs are powered.
- A pylon whose leg is cut through bends and falls by part 1's rules, and the
  cables it held snap. A cable also snaps when either of its ends falls.
- A snapped cable lies on the ground and stays live while its network is. It
  arcs along its length. A robot touching it shorts out: its weapons and
  drive stop for about 2 s, and it takes a little damage. Sparks light
  flammable things in the strip. Electricity is an effect, not a new kind of
  damage: the kinds stay shots, blades and impacts, from
  `m2-machines-design.md`.
- A transformer is explosive. It goes off in a blue flash, with a blast and a
  shock in its radius, and kills its network: dead cables and dark lamps
  across the block.

### Gas

- Pipes run along walls, under the streets and through tunnels. A station
  holds spherical tanks.
- A pipe cut on a live network throws a jet of flame from the cut. The jet
  burns what lies in front of it and lights flammables, for as long as the
  network has gas.
- A buried main that catches a blast or a flame explodes along its run. A
  blast travels along the pipe, tearing a trench in the street, until it
  reaches the station, which goes off, or a dead stretch of the network.
- The station's tanks are explosives.

### Oil

- A depot with huge tanks, about 20 m across, a pump station, raised
  pipelines on racks that carry crude into the city, and tanker trucks.
- **Crude burns and does not explode.** A tank holed below its level leaks.
  The leak spreads as a pool downhill over the ground's cubes, fills holes and
  hollows, and is limited by what the tank held. A pool lights from fire,
  sparks or a blast, and burns robots in it and flammables at its edge.
- A burning pool under another tank heats it. After a readable fuse of a few
  seconds it explodes in a fireball, and its roof flies off as a falling
  part.
- **Petrol explodes at once.** It is in the petrol station and the tanker
  trucks.
- A pipeline cut on a live network spills crude from the cut.
- The pool's spread is computed on the ground's grid. It is not a fluid
  simulation.

### Where the networks are

They are built in the proving city's districts (step 6 of the order). The
oil depot is the industrial zone's fuel depot, with its huge tanks, and its
pipelines run into the centre. Pylons cross the city, gas mains run under its
streets and through part 3's tunnels, and the electric plaza draws its power
from the grid. The city's layout is planned with the `game-level-design`
skill, and the owner approves it first, as the city design asks. The
100 x 90 m district keeps its layout and gains no networks.

## Part 5: materials and pickup

Built together with the proving city design's third piece of work, the
technological and electrical materials: what they yield is added to the
kinds below by that work's own design.

The chains design's part 2 applies (kinds of material, how a machine dies, the
chain multiplier and bounty, repair in the field), with these changes:

- A destroyed cube drops its material's share into a mound where it was
  destroyed. Mounds within 2 m of each other merge. A fallen part that has
  settled can be collected whole: collecting it removes it.
- Material is collected by driving over it, within the pickup radius of
  today (`PICKUP_RADIUS`, 2.5 m). A **magnet module** widens the radius
  *(agent's call: three times, as a first value)* and takes a place on the
  machine like any module.
- Materials, as in the chains design: steel gives metal, concrete and brick
  give concrete, wood gives wood, tyres give rubber. Glass, asphalt and dirt
  give nothing.

## Non-goals

- A fluid simulation for oil and gas, a real electrical model, or
  temperature.
- Breaking the bed under the ground, or anything finer than a 0.5 m cube.
- Enemies that path through tunnels (part 3).
- The overworld, multiplayer, and the machines design's skins and modules,
  which stay in `m2-machines-design.md`.
- Recreating any object, mission or look of Just Cause 3 or Teardown: they
  name the scale of the destruction and a neighbour, nothing to copy.

## Anti-goals

- **A world of visible blocks.** The cel-shaded wasteland look of M2 part 1
  stays. Cubes show only where things break.
- **A vehicle trapped in a hole it cannot leave.**
- **Frame time over the target**, in a collapse, a chain or a dig.
- **The floor as the best farm** for material.
- **A chain that replaces the fight**, as in the chains design.

## Constraints

- Godot 4.8 (`4.8.stable.official.6b1d9928d`), Jolt Physics, physics
  interpolation on. Blender 5.3 Python scripts for every model.
- Cubes are 0.5 m everywhere: robots, pieces and ground.
- Frame time p95 under 16.7 ms on the development machine at 1600 x 900, in
  the benches of M2 and in new ones for a full collapse, a blast chain and a
  dig.
- Rules are data (piece types, materials, reactions, networks), and outcomes
  are deterministic for the same inputs, as the chains design asks.
- Tests are `extends SceneTree` scripts run headless, one per stage, with
  every suite passing at each stage's end.
- The owner plays each part before the next part's code starts. Planning,
  models and level layout for later parts can go ahead in parallel.

## What this changes

- **README, decided technical rules.** Two rules decided on 2026-12-25 are
  replaced: "Building pieces (walls, floors, pillars) are larger than robot
  blocks, to limit the number of physics bodies" and "Structures are
  pre-divided into pieces. There is no fine fracture simulation". They become
  "Building pieces are cut into the robots' 0.5 m cubes and damaged cube by
  cube; a piece whose cubes come apart splits into parts, and physics bodies
  are only the parts that fall" and "The ground is cubes too, over a bed that
  cannot be destroyed". The decision log records the change when this design
  is approved.
- **The chains design**: its part 1 runs as part 2 here, with the changes
  above. Its part 2 runs as part 5 here. Its statements about pieces breaking
  into pre-cut fragments are superseded by part 1.
- **The chains plan** is not run as written. It is rewritten for part 2 once
  part 1 is done.
- **The proving city design** is built in cubes. Three of its statements
  are superseded:
  - "Building pieces are larger than robot blocks (README)";
  - "with the kit's fragments";
  - its order after the chains plan part 1 as written. The city now comes
    after steps 1 to 5 here.
  Its tunnel, fuel depot and power are parts 3 and 4 here. Its extended
  support rule (free angles, slopes, several ground heights) is built in
  part 1 here, on cubes. Its "measure first" stage is part 1's scale test.
  The city design is revised to say so once this design is approved.
- **The speeds design** keeps its content. Its place is after the chains and
  the ammunition ("Parts and order").
- **The kit pipeline** (`art/kit/build_kit.py`) cuts cubes instead of
  fragments. The M2 part 1 checks of fragments are replaced by checks of
  cubes, each change named in the stage's evidence.

## Checks

Agent checks, each a suite or a bench in the stage that builds it:

- Part 1:
  - a shot into a wall digs a hole of the robots' shape and the wall stands;
  - a column cut through splits into two parts, the upper one falls with what
    it holds, and the lower one stands;
  - a hole that does not cut through leaves one part;
  - every M2 collapse still happens, read on cubes;
  - a piece turned by a free angle, and a sloped piece on two supports,
    stand and fall as the city's extended rule says;
  - the scale test, at the city's scale, and every bench meet the
    frame-time target.
- Part 2: a blast digs a bowl into a wall, and cubes behind standing cubes
  take less. The chains design's checks still pass on cubes.
- Part 3:
  - a blast leaves a hollow with edges no steeper than one cube a step;
  - the vehicle and a siege tank drive out of the deepest possible hole
    unaided;
  - an undermined pillar falls;
  - the player drives through a tunnel from portal to portal;
  - a broken roof segment drops the street above its span into the tunnel,
    and the vehicle drives on through what fell;
  - an enemy that drops into a tunnel comes back up at a portal.
- Part 4:
  - cutting a line kills everything downstream and nothing upstream;
  - a snapped live cable shorts a robot that touches it for about 2 s;
  - a cut live gas pipe throws a jet for as long as the network has gas;
  - a buried main's blast travels to the station;
  - a crude leak fills a hollow and burns, and heats a second tank into
    exploding;
  - every network event is a link of its chain.
- Part 5:
  - a destroyed cube's material lands in a mound and is collected by driving
    over it;
  - the magnet module widens the radius;
  - dirt and asphalt give nothing.

Owner checks, at each part's end: play it, judge whether destroying things is
fun and whether buildings now break easily enough, and set the numbers.

## Left to the builder

- How cubes are stored, meshed and collided, within the scale constraint,
  including how chunks of the ground are sized and rebuilt.
- How the vehicle leaves a hole: step climbing, or a smoothed collider.
- The exact support test for irregular parts, as long as the M2 collapses
  still happen and the checks above pass.
- The cube health of materials not listed, and every first value marked as
  the agent's call, until the owner tunes it.
- How cables are drawn and how they snap, and how the gas blast travels
  along a main (speed, spacing of its blasts).
- The look of every new effect (arcs, jets, pools, the blue flash), within
  the cel look, through the `game-vfx-workflow` skill.
