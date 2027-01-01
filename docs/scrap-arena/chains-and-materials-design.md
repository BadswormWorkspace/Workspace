# Scrap Arena: chain reactions and materials from destruction

Design, 2026-12-27, from a brainstorm between the owner and the agent acting as
the game designer. Status: approved by the owner on 2026-12-27, after a
reviewer's questions were settled as agent's calls. Choices marked
*(agent's call)* were made by the agent and the owner can still overturn them;
everything else the owner decided in the conversation.

On 2026-12-28 the owner approved `docs/scrap-arena/destructible-world-design.md`,
which builds pieces and the ground from cubes. This design's part 1 runs on
cube structures as that design's part 2, and its part 2 as that design's
part 5. Where this design says that pieces break into pre-cut fragments,
that design's part 1 supersedes it.

It builds on the M2 documents in `workspace/2026-12-25_scrap-arena/`:

- `m2-design.md`: the district, the building kit, the collapse and crush rules,
  ramming, and the open idea of a destruction score;
- `m2-machines-design.md` (proposed): skin, its materials and the three kinds
  of damage. It leaves open how material is found in a run; this document
  closes that.

## Intent

The owner asked for three things, in this order:

- **Resources from destruction.** "Distruggendo edifici e infrastrutture si
  formassero delle risorse, raccoglibili e usabili dal personaggio."
- **Chains of events, at the level of Just Cause 3.** Explosions that spread
  and set off other buildings, and "diversi modi e diverse catene di eventi da
  poter far partire (a cade su b che fa esplodere c che fa prendere fuoco D)".
- **What the resources are for.** "Può usare il materiale grezzo per ripararsi
  o modificare la geometria del mezzo."

Why it matters for the game:

- It gives destruction a purpose inside the run, not only in the moment.
  Tearing down the district pays for keeping the machine alive and growing.
- It serves the first pillar, "make it work with what you found": the
  machine is rebuilt from the district it has just wrecked.
- It answers open questions in existing documents. `m2-design.md` asks what a
  destruction score gives the player; `m2-machines-design.md` leaves open how
  skin material is found in a run; the README asks how parts are found.

Just Cause 3 is named for the kind of destruction (explosions that chain into
one another), not for anything to copy: no names, markings, assets or
recognisable elements are taken from it.

## What the player gets

1. **Chain reactions.** Every building piece, prop, module and skin material
   is inert, explosive or flammable. Explosions break and push, fire burns and
   spreads, and anything that breaks or falls can set off the next link. The
   chains come from these rules, not from scripted sequences. This is the
   README's existing pillar, "the arena is a weapon": a consequence of the
   system, not a scripted event.
2. **Materials from rubble.** A piece that breaks or falls leaves rubble cubes
   of raw material of its own kind where it settles. Standing still close to a
   rubble cube collects it (owner, 2026-12-29: one second to start, tuned at the
   play test).
3. **A chain multiplier** (owner's choice, option B of three). Links set off
   within a few seconds of one another raise a multiplier on the material that
   drops, so a prepared chain pays better than the same pieces shot down one at
   a time.
4. **Repair in the field** (owner's choice, option B of three). In a fight,
   the player holds a key and stands still to spend material closing the holes
   in modules still mounted.
5. **Skin in the workshop.** Between fights, material is welded onto the
   machine as skin, with the weight and toughness of its kind, as
   `m2-machines-design.md` describes. The machine's shape changes only in the
   workshop, never during a fight, as decided in M1.

## Goals: part 1, chain reactions

### Reactions are data

- `PieceType` gets a reaction: inert (the default), explosive or flammable,
  with its numbers: blast radius and damage, fuse time, burn time, burn damage
  and spread radius. The same fields exist on `ModuleType` and on skin
  materials, so robots follow the same rules (see "Robots" below).
- The kit's existing types stay inert: walls, pillars, slabs, beams, stairs,
  railings, fences, barriers, poles, containers. **The storage tank becomes
  explosive** *(agent's call: the district already holds it, so stage 1 needs
  no new model)*.

### Explosives

- An explosive starts its **fuse** when it loses all its health or catches
  fire. When the fuse ends it explodes and is destroyed. Damage during the
  fuse does not shorten it. Default fuse: 1 s *(agent's call)*.
- **The fuse can be read.** The explosive hisses, flashes faster and faster,
  and glows. A player must be able to see, before it happens, that something
  is about to blow and roughly where. Without this, chains are unreadable, which
  `m2-design.md` forbids.
- **An explosion is computed,** like the crush of a falling piece and the ram
  (`FallingPiece`, `RamRule`), not simulated:
  - everything within the radius that has `take_hit` takes damage through it,
    falling linearly from the full damage at the centre to nothing at the
    radius *(agent's call: linear)*: robots' cubes, standing pieces and other
    explosives;
  - a standing piece whose health runs out breaks as it does today, so a
    blast that breaks pillars brings down what they held;
  - loose bodies within the radius (falling pieces, fragments still moving,
    salvage) get an outward push;
  - flammable things within the radius catch fire;
  - **walls shield:** a target whose line to the centre crosses a standing
    piece takes half the damage *(agent's call)*.
- An explosion deals the "impacts" kind of damage, one of the three in
  `m2-machines-design.md` *(agent's call)*.
- **Explosives look like explosives.** They carry a hazard marking of the
  game's own, drawn in the cel look, such as a yellow and black band with a
  flame sign *(agent's call; the exact marking is left to the builder)*.

### Fire

- Fire is a state that only flammable things can have.
- **Catching fire:** from an explosion within its radius, or from a burning
  neighbour. A flammable thing within a burning thing's spread radius catches
  fire after it has been exposed for an ignite delay, 1.5 s by default. The
  delay is fixed, not a chance, so the same setup burns the same way every
  time *(agent's call)*.
- **Burning:** a burning thing takes burn damage each second for its burn
  time. If its health runs out it breaks as any piece does, and may fall,
  which is another link. When the burn time ends it is **charred**: it stops
  burning and never catches fire again *(agent's call: so fire cannot cycle
  forever)*.
- **Heat:** a robot within 1.5 m of a burning thing takes a low burn damage on
  its nearest cubes *(agent's call)*. A metal robot does not catch fire; only
  flammable modules and skin do.
- An explosive that catches fire starts its fuse.
- Fire is updated a few times a second, not every physics step
  *(agent's call)*.
- **Flames and smoke stay readable.** Smoke is thin and low, so it never hides
  an enemy's telegraph (an anti-goal of `m2-design.md`).

### What falls stays reactive

Today a piece that loses its support becomes a `FallingPiece` with no health,
then freezes into inert static debris. For chains, a reactive piece keeps its
reaction when it falls *(agent's call: otherwise a fuel drum dropped from the
catwalk, or a burning roof that comes down, would simply go out)*:

- **A whole piece that falls keeps its reaction and its state.** A fuse in
  progress runs on, and the piece explodes where it is when the fuse ends. A
  fire burns on, while falling and after settling, until the piece is charred.
- **A falling explosive that strikes hard enough to crush** (the existing
  crush rule, from `MIN_CRUSH_SPEED`) starts its own fuse: its landing hits it
  too. This covers an explosive prop knocked over by a ram.
- **Settled reactive pieces stay targets** for blasts and fire: they can be set
  off and can catch fire, until they have exploded or are charred. Then they
  are plain static debris. Only reactive pieces stay live, so settled inert
  debris costs nothing, as today.
- **Fragments are inert.** The fragments of a broken piece, an exploded or a
  burnt-through one included, neither explode nor burn.

### Every link knows its chain

- An event (a break, a fall, a crush, an ignition, an explosion) carries the
  chain of what caused it. A piece falling because its support broke inherits
  the support's chain. What a falling piece crushes inherits the falling
  piece's chain. An explosion inherits the chain that started its fuse. A fire
  inherits the chain of what lit it.
- **A chain starts** with an action by the player (a shot, a ram) or by an
  enemy (its shot). The chain belongs to whoever started it.
- **Links** are the consequences: a piece that falls or breaks other than by a
  direct shot, an ignition, an explosion, an enemy module destroyed by any of
  these. **Direct shots are not links**, otherwise riddling one wall would grow
  the multiplier.
- A link counts for its chain's owner, however long ago the chain started: a
  fire that kept burning and then sets off a drum is still the player's link.
- Part 1 tracks chains and their owners without rewarding them; the multiplier
  is part 2. The tests read the chains to check the rules.

### Robots

- One destruction rule for robots and buildings, as the README's pillar says.
  Robots take blast and burn damage through `take_hit`.
- A module type or skin material can be explosive or flammable. **The skin
  materials planks and tyres are flammable** *(agent's call)*.
- **Wheel modules are not flammable:** the vehicle's, R03's, R07's and U24
  *(agent's call)*. A wheel comes off at its first lost cube, so burning wheels
  would cost the default vehicle its steering near any fire, while the enemy
  tanks, on steel tracks, never burn. Until skin exists, then, no machine
  catches fire; machines take blast and heat damage.
- Which catalogue modules are
  explosive, the battery pack (U13) being the likely one, is settled when the
  owner approves each module batch in `m2-machines-design.md`, not here.
- An explosive module that blows damages the machine carrying it like anything
  else in its radius.
- **Everyone is hurt,** the player included: a chain does not tell friend from
  foe.
- The enemies' behaviour does not change: they do not avoid fuses or fires
  *(agent's call for part 1)*. Their shots can start chains, which belong to
  them.

### The district holds the ingredients

- **New props,** modelled by Blender scripts in the kit's style, each cut into
  fragments in advance like the kit's pieces:
  - explosive: fuel drums and a rack of gas cylinders, beside the existing
    storage tanks;
  - flammable: pallet stacks, a wooden lean-to shed, timber scaffolding and
    tyre stacks.
- **Setups.** The district is rearranged, with `game-level-design`, so that
  ingredients stand where chains can happen: a catwalk above a fuel store, gas
  cylinders against a timber shed, scaffolding against a brick wall that holds
  up a roof. The player discovers the chains; the level only makes them
  possible.
- The owner's example must exist in the district: **one action by the player
  makes something fall onto an explosive, whose blast sets fire to something
  that sets off a second explosive**, and each step can be seen.

## Goals: part 2, materials, multiplier and repair

### Kinds of material

The kinds follow the skin materials of `m2-machines-design.md`, and what a
piece gives follows its `surface` *(agent's call for the mapping)*:

| Piece surface or prop | Material | Skin it pays for |
|---|---|---|
| steel (canopy, beams, columns, containers, tanks, drums) | metal | sheet metal, steel plate |
| concrete, brick | concrete | concrete |
| wood (pallets, shed, scaffolding) | wood | planks |
| tyres | rubber | tyres |
| glass, asphalt | nothing | |

- **Robot scrap becomes metal** *(agent's call)*. The scrap that destroyed
  modules leave today counts as metal, upgrades cost metal (12 for level 2, 24
  for level 3, as today), and scrapping a module in the workshop gives metal.
  One kind of currency replaces scrap instead of running next to it.
- Modules shot off a robot stay salvage, as today. What an explosion or a fire
  tears off is salvage only if it still works, and metal otherwise ("How a
  machine dies").

### Rubble

- **Every piece that leaves a standing structure yields,** broken or fallen
  whole *(agent's call: a collapse must pay, or bringing a building down
  would earn only its broken supports)*.
  - A broken piece leaves **rubble cubes** where its fragments settle: the
    material cubes its destruction yields (owner, 2026-12-29: "vale per i cubi
    maceria, i cubi materiale che si ottengono dalle distruzioni"). How many
    cubes a piece leaves has a first value under "Rubble: the numbers"; the
    owner can change it.
  - A piece that falls whole leaves its rubble cubes where it settles.
- Robots and vehicles, the player's included, leave material the same way
  (owner, 2026-12-29: "robot e veicolo si, lasciano materiale").
- The amount a piece other than a module leaves is its volume times its
  material's yield, times the player's multiplier at the moment it broke or
  began to fall. What a module leaves is under "Rubble: the numbers", and is
  not multiplied ("How a machine dies").
- The rubble's colour shows the kind, distinct from the salvage's green and the
  scrap's yellow diamonds.
- **Rubble stays** on the ground and gets in the way until it is collected.
- **Collecting:** standing still within 2.5 m of a rubble cube for one second
  collects it (owner, 2026-12-29: one second to start, tuned at the play test).
  The 2.5 m reach is the design's own, confirmed by the owner on 2026-12-30
  (answer 1 below). A collected rubble cube disappears, clearing the way.
- Rubble cubes still on the floor when the workshop opens are lost, as salvage
  is today (owner, 2026-12-30, answer 4 below).
- The HUD's salvage line shows the material held by kind.

### Rubble: the numbers

Written for issue #84, on the owner's goal A of 2026-12-30 (PR #68). Each
number is marked **data** (read from the game or a design, cited), **first
value** (the game designer's call, changed by the owner's play test or by the
measurement it names) or **owner** (decided by the owner, cited). The owner's
answers are under "The owner's answers on rubble and the bounty".

- **A rubble cube** is one cube of its piece's material, the kit's 0.5 m cell
  (data, `PieceType.CELL`). It is what a thrown cube fragment becomes when it
  settles: it stays, instead of shrinking away after `CubeFragment.LIFETIME`,
  4 s (data, `cube_fragment.gd`). It is a loose body that machines push and
  drive over, so it gets in the way.
- **Up to 8 rubble cubes per piece and per batch** (first value,
  `RUBBLE_PER_PIECE := 8`). A batch of damage that destroys n cubes of a piece
  leaves min(n, 8) rubble cubes, picked every k-th among its thrown fragments,
  as cube structures plan 1b's D14 picks fragments. A shot that takes one cube
  leaves one; a blast that empties a piece leaves 8, about a 1 m heap, which
  lies within the collecting reach below. It changes by the scale bench of
  cube structures plan 1c run with rubble on: the rubble bodies alive and
  every phase's p95. If a phase passes 16.7 ms, this number comes down first.
- **The amount does not depend on the count.** What a batch yields for a piece
  other than a module (the volume of the cubes it destroyed, times the
  material's yield, times the player's multiplier) is shared equally among that
  batch's rubble cubes of the piece. Cubes that vanish past the fragment caps
  (plan 1b, D14 and D14a) still pay, through the rubble cubes that stay.
- **A piece that falls whole** yields its standing cubes' volume once, when
  it settles, as up to 8 rubble cubes beside where it lies; its cubes destroyed
  later yield nothing more (first value). If it breaks on landing, it yields
  the same volume and the same 8 rubble cubes at most, shared among its parts
  (`landing-damage-design.md`, D9b).
- **At most 400 rubble cubes at once** (first value, `MAX_RUBBLE := 400`).
  Past it, the oldest goes, and its material with it (owner, answer 3). The
  400 changes by the same scale bench measurement as `RUBBLE_PER_PIECE`.
- **Robots and vehicles.** A destroyed module's remaining cubes already fall
  as one `Debris` body that stays (data, `robot_body.gd`, `_detach`). That
  body is the module's rubble: one per module, its `scrap_cubes` paid as
  metal (data, `Debris.scrap_cubes`), collected as rubble cubes are. It is not
  multiplied ("How a machine dies").
- **The collecting reach: 2.5 m across the floor and 3.0 m in height**, from
  the middle of the player's machine to the nearest cube of the rubble (data,
  `Arena.PICKUP_RADIUS` and `PICKUP_HEIGHT`, today's salvage rule; owner,
  answer 1).
- **Standing still** means the machine moves at under 0.5 m/s (first value,
  `STILL_SPEED := 0.5`). After 1 s still (the owner, 2026-12-29), every rubble
  cube within reach is collected at once (owner, answer 2). The second counts
  again from 0 when the machine moves.

### Chain multiplier

- **There is one multiplier, the player's,** not one per chain
  *(agent's call: two setups set off together add up, and the one counter
  beside the crosshair means one thing)*.
- Every link of any chain the player started raises it by 0.1, from x1 up to
  x3 *(agent's call; numbers for the owner's play test)*.
- **It stays up** while a new link of any of the player's chains comes within
  3 s of the last one. After 3 s without one it drops back to x1.
- **It applies** to every piece other than a module ("How a machine dies")
  that the player brings down while it is up: pieces in the player's chains,
  and pieces broken by the player's direct shots, which do not raise it. Pieces
  in an enemy's chain yield at x1.
- While it is above x1, a plain counter beside the crosshair shows it with the
  links since it last stood at x1, such as `CHAIN x2.4 · 14`. It fades when
  the multiplier drops. The interface's final look stays out, as in M2.

### Chain bounty

The owner, 2026-12-29 (`projects/scrap-arena/direction.md`, PR #60): "3 e 2
possono coesistere e mi piacciono entrambe", and "un modulo recuperato intero
dentro una catena aggiunge alla taglia". Asked on 2026-12-30 in
nora-game-designer's chat how the bounty stands beside the multiplier, the
owner chose "Si aggiunge": the multiplier stays on the material, and the
bounty is a reward on top, which the chain gathers.

How it is banked is the owner's choice too, in the partner's chat on
2026-12-30 (`direction.md`, PR #60). Of two rules, the owner chose the first
("prima"): "incassi la taglia solo se ti fermi a raccogliere la maceria in
tempo, altrimenti la perdi" (you bank the bounty only if you stop to collect
the rubble in time, otherwise you lose it). The rule not chosen banked it by
itself after 3 s without a link. How long "in time" is, and which rubble
counts, are first values here. Numbers are marked as under "Rubble: the
numbers".

- **Each chain the player starts has its own bounty** (first value), unlike
  the multiplier, which is the player's. Two setups set off apart bank apart.
- **It grows by 1 metal for each link** (first value, `BOUNTY_PER_LINK := 1`;
  paid in metal: owner, answer 5), and by the value of each enemy module that
  comes off as salvage within the chain ("How a machine dies").
- **A module's value follows the cubes it has left.** Asked in the partner's
  chat on 2026-12-30 "Taglia dei moduli ammaccati: in proporzione ai cubi
  rimasti, sì o no?", the owner answered "si" (`direction.md`, PR #112).
  - The value is the cubes still standing as it comes off, times
    `Inventory.SCRAP_PER_CUBE`, 0.5 (data, `inventory.gd`). The rate is a first
    value: an intact module adds what scrapping it in the workshop gives.
  - A turret has 66 cubes (data, `turret.tres`). Intact it adds 33 metal; with
    40 cubes left it adds 20.
  - The bounty keeps the half metals, and is rounded once, when it is banked
    (first value).
  - The module also stays salvage. Once collected it is whole again, since the
    inventory keeps only its type and level (data, `inventory.gd`). So its
    missing cubes cost the player bounty, not the module.
- **It is banked by collecting the chain's rubble** (owner, 2026-12-30). The
  player stands still for the one second that collects rubble. If at least one
  of the rubble cubes collected came from that chain, everything its bounty
  holds is banked at once (one cube is enough: first value). Rubble cubes
  remember the chain that made them, and a module's `Debris` counts as its
  rubble.
- **In time** means until 10 s after the chain's last link (first value,
  `BOUNTY_WINDOW := 10.0`). The collapse of the district's workshop takes 4.28
  and 4.77 s to come to rest (measured, `evidence/cubes-stage-2.md`,
  `_check_the_workshop_falls_the_same_way_every_time`), so about 5 s are left
  to drive there and stand still. A new link starts the 10 s again. The
  multiplier keeps its own 3 s.
- **Banking does not end a chain** (first value). Links that come after start
  a new bounty for it from 0, to be banked by collecting again.
- **It is lost** when the 10 s run out, or if the player's machine is
  destroyed before it is banked (owner, answer 6). The rubble stays, and still
  gives its material.
- While a chain has a bounty, the chain counter shows it with the seconds
  left, such as `CHAIN x2.4 · 14 · +17 · 6 s`. The interface's final look
  stays out, as for the multiplier.

### How a machine dies

> **Replaced on 2026-12-31** by
> [`salvage-rule-design.md`](salvage-rule-design.md) (issue #255): the block's
> state decides what it gives, whatever tore it off, and after a core kill the
> blocks still attached leave scrap. A block that no longer works gives its unlock
> and no metal. What stays of this section: blocks that come off together are read
> one by one, only a recovered module adds to the bounty, and the multiplier does
> not raise a module's metal. The builder no longer needs to know what tore a
> module off.

The owner approved this in the partner's chat on 2026-12-29, with the chain
bounty: "3 e 2 possono coesistere e mi piacciono entrambe". The partner's
text, option 2 (issue #84, issuecomment-8217541415): a blow that takes a
module off whole leaves it as salvage; an explosion or a fire that reduces it
to scrap leaves only metal. "Così la mira e la scelta dell'arma diventano la
ricompensa" (so aim and the choice of weapon become the reward).

When a module counts as reduced to scrap is the owner's choice too, in the
partner's chat on 2026-12-30 (`direction.md`, PR #108): "con esplosioni e fuoco
il modulo si salva se funziona ancora, non solo se è perfetto" (with explosions
and fire the module is saved if it still works, not only if it is perfect).

- **Torn off by a shot, a blade, a ram or a falling piece:** the module is
  salvage, whatever cubes it has lost, as today (data, `robot_body.gd`,
  `_detach_modules`).
- **Torn off by an explosion or a fire:** the module is salvage if it still
  works (owner). Otherwise it falls as metal, its cubes left counted as a
  destroyed module's are today.
- **It still works** when its state is `INTACT` or `WORKING`, the two in which
  it has its full function (data, `robot_module.gd`; the partner's proposal,
  PR #108). A `DAMAGED` or `DESTROYED` one is metal.
  - The limit is the type's `working_threshold`, 60% of its cubes by default
    (data, `module_type.gd`). A turret still works with 40 of its 66 cubes,
    and not with 39.
  - A track or a wheel is also destroyed when one of its sections is empty
    (data, `RobotModule.is_cut`). Each cube of a wheel is a section of its
    own (data, `wheel.tres`), so a wheel is salvage intact or not at all.
  - The state is read as the module comes off, with the damage dealt so far
    (first value). A hit does not go on into a module that has already come
    off (data, `RobotBody.take_hit`).
- **Modules that come off together** fall as one `Debris`, as today, and the
  rule applies to each of them. That `Debris` can then hold modules and metal
  at once, and collecting it gives both.
- **When the core goes,** every module still mounted comes off (data,
  `_destroy`), and the same rule applies by what destroyed the core. A tank
  shot in the core leaves all its modules. One blown up leaves the modules that
  still work, and metal.
- **A destroyed module** is metal whatever destroyed it, as today.
- It holds for every enemy. The player's own lost modules stay salvage as
  today (first value), so an explosion never costs the player a module that
  was still mounted.
- **With the chain bounty:** only a module that falls as salvage adds to the
  bounty. How much it adds is under "Chain bounty".
- **The multiplier does not raise a module's metal** (first value). This is the
  game designer's call, not an answer of the owner: "Si aggiunge" keeps the
  multiplier on the material, and was not asked about modules. Sparing a module
  then pays more than shredding it, as long as the bounty is banked:
  - At the 60% limit, a module built with n cubes adds 0.3n to the bounty, and
    gives 0.5n if it is scrapped in the workshop: 0.8n, or a module to mount.
  - Just below the limit it falls as metal, a little under 0.6n. At x3 that
    would be 1.8n, and shredding would pay best.
- The markers already tell the two apart: green for a `Debris` with at least
  one module, yellow for one with only scrap (data, `salvage_marker.gd`).
- **For the builder:** the damage kind is not enough to tell what tore a
  module off. A ram deals impacts as an explosion does, and a fire has no
  kind. The blast and the fire have to say so themselves.

The partner named the risk: if the difference is small, nobody notices it. The
play test asks whether the player sees why a wreck left modules or metal. It
also counts the modules that blasts and fires leave as salvage, and those they
leave as metal (the partner's suggestion, issue #84). If almost all of them end
the same way, the limit goes back to the owner.

### The owner's answers on rubble and the bounty

Asked by nora-game-designer in its chat on 2026-12-30. The words in brackets
are the options the owner chose. Three answers came in the partner's chat
instead: how the bounty is banked and what a battered module adds to it, under
"Chain bounty", and which modules survive a blast, under "How a machine dies".

1. The collecting reach stays 2.5 m, today's salvage reach ("2,5 m va bene").
2. After the one second, every rubble cube in reach is collected at once
   ("Tutti insieme").
3. Past `MAX_RUBBLE`, the oldest rubble cube goes with its material
   ("Sparisce col materiale").
4. Rubble cubes still on the floor when the workshop opens are lost, as
   salvage is today ("Si perdono").
5. The bounty is paid in metal ("In metallo").
6. An unbanked bounty is lost when the player's machine is destroyed
   ("Si perde").

The seventh question asked for the text of the partner's option 2. It is in
issue #84, and its rule is under "How a machine dies". No question is open.

### Repair in the field

- **Hold a key and stand still** (G proposed, *agent's call*). Every 0.5 s one
  destroyed cube comes back, starting with the most damaged module still
  mounted *(agent's call)*.
- Each cube costs material. Any kind will do at the same cost, taken from the
  kind held in the largest amount *(agent's call: the kinds matter for skin,
  not for repair, so the player is never stuck holding the wrong one)*.
- **Moving stops the repair; being hit does not.** The price is standing still
  while the enemies aim, not a timer that resets.
- Only modules still mounted are repaired. A lost module, a wheel or a track
  that came off included, comes back only from the workshop.
- A module's state follows its cubes as always, so a repaired module can
  become intact again and get its circuit bonuses back.
- The repair stops when nothing is left to repair or no material is left.

## Part 3: skin costs material

The skin of `m2-machines-design.md` (its stage 1) is paid for with material in
the workshop: each skin piece costs material of its kind. The debug hangar
stays free, as a development tool. This is built with that project, not this
one.

## Non-goals

- The overworld and procedural worlds.
- Fire that spreads across the ground (approach C, set aside).
- Fracture computed at run time, Jolt vehicles: unchanged from M2.
- Enemies that repair, enemies that avoid fuses and fires.
- Putting fires out, for example with the water tower's water. An idea for
  later.
- The interface's final look. (Audio was left out here too, until the owner
  brought it into the game on 2026-12-30: `projects/scrap-arena/direction.md`,
  "Audio and effects, 2026-12-30".)
- Balance beyond first values. The builder sets them, and the owner tunes them
  by playing.

## Anti-goals

These would make it a failure even if it works:

- **A link without a visible cause:** the player cannot tell what set off
  what.
- **Fire or smoke that hides an enemy's telegraph.**
- **Frame rate lost to a big chain** (see the checks).
- **Debris or fires that keep costing after they have settled or burned out.**
- **A chain that replaces the fight** *(agent's call)*: one action clears a
  wave without the player fighting. Chains should help win fights, not end
  them.
- **Repair that makes the player invulnerable:** repairing faster than the
  enemies can damage a machine standing still.
- **Anything that reads as Just Cause 3:** its markings, names or look.
- **Broken M1 or M2:** a behaviour this design keeps stops working, or a test
  or bench checking one stops passing. Checks of rules this design replaces
  (scrap becoming metal, the HUD's salvage line, spots moved by the district's
  new layout) are updated to the new rule, not kept passing on the old one
  *(agent's call)*. The M1 test arena uses the same economy as the district:
  there is one.

## Constraints

- Godot 4.8, GDScript, Jolt; Blender 5.3 driven by Python scripts, editable
  sources next to their exports. Nothing paid or generated.
- The cel look of `m2-design.md`, with dark outlines on the new props too.
- One destruction rule: blast and burn damage go through `take_hit`.
- The chain rules are deterministic (no chances), so the same setup gives the
  same chain, which keeps tests stable and keeps deterministic multiplayer
  possible. Jolt's own motion is left as it is.
- **Order** (owner, 2026-12-27): after M2 part 1 is closed, before the game
  code of `m2-machines-design.md`. The Blender work on the new bases can go on
  meanwhile; it touches other files.

## Approaches

Three ways to build the chain reactions were weighed:

- **A. Reactions as data on the piece type, effects computed** (chosen).
  Reactions and their numbers are data; explosions are a computed rule like
  the crush and the ram; fire is a state that ticks and spreads to neighbours
  within a radius; every event inherits its chain. It keeps one destruction
  rule, costs little, is deterministic and tests like the existing rules. Fire
  jumps from one piece to the next instead of running over surfaces.
- **B. Godot physics and nodes.** Explosions as areas with physics impulses,
  fire as colliding particles that ignite what they touch. More spectacular
  for free, but many awake bodies at once is exactly the frame-time risk,
  damage would leave the shared rule, and chains would not repeat or test
  well. Set aside.
- **C. A heat grid over the arena.** Fire spreads by cells, over the ground
  too. A large extra system for a district of asphalt and concrete, where
  little burns on the ground. Set aside.

The owner chose A, handing the agent the choice of how.

## Stages

Each stage ends playable, with its evidence, as M1 and M2 did.

Part 1, chain reactions:

1. **Reactions and explosions.** Reaction data, the explosion rule, the fuse
   and its effects, chain tracking. The storage tanks become explosive.
2. **Fire.** Burning, spreading, charring, heat; the flame and smoke effects.
3. **The new props and the district's setups.** The explosive and flammable
   props, the district rearranged, robots under the rules (module and skin
   data fields; flammable skin waits for the skin itself), and the frame-time
   measurement.
4. **The owner's play test of the chains.**

Part 2, materials:

5. **Materials and rubble.** Kinds, yields, rubble cubes, collecting, scrap
   becomes metal, the HUD line. **"How a machine dies"** is built here: it
   needs the metal of this stage, and the explosions and fire of part 1. Until
   then a module that a blast or a fire tears off is salvage, as one torn off
   by a shot is today.
6. **The chain multiplier and the chain bounty,** with the one counter that
   shows both. The bounty needs the links of stage 1, the rubble that banks it
   and the modules that raise it from stage 5.
7. **Repair in the field.**
8. **The owner's play test** of collecting and repairing under fire, and of the
   bounty and of what a wreck leaves, with the questions at the end of "How a
   machine dies".

Part 3 is stage 1 of `m2-machines-design.md`.

## Checks

Part 1:

- Shooting a storage tank empty starts a visible fuse; when it ends, the tank
  explodes. A standing piece in the radius takes damage that falls with
  distance, half behind a wall; a pillar in the radius breaks, and what it
  held falls.
- A flammable piece in a blast catches fire, burns, takes damage and breaks
  when its health runs out. A flammable piece within a burning one's spread
  radius catches fire after the ignite delay. A charred piece never catches
  fire again.
- An explosive that catches fire explodes after its fuse.
- **The owner's chain**: in the district, one action by the player makes a
  piece fall onto an explosive, its blast sets fire to something, and the fire
  sets off a second explosive. A scripted scenario plays it and captures each
  step.
- Every link carries the chain of its cause; a chain started by the player
  belongs to the player, one started by an enemy shot to the enemy; a direct
  shot is never a link.
- A fuel drum whose support breaks while its fuse runs explodes where it
  lands; a burning piece that falls keeps burning until charred; a settled
  drum still explodes when a blast or a fire reaches it; a fragment never
  explodes or burns.
- A robot in a blast takes damage on its cubes; a robot next to a fire takes
  heat damage.
- **Frame time:** setting off the district's largest setup is measured and
  recorded with the machine and the scene, as stage 3 of M1 did. Target: p95
  under 16.7 ms on the development machine *(agent's call: the owner's target
  for the arena house's collapse, carried over)*.
- Every M1 and M2 test and bench still passes, apart from the checks of
  replaced rules, updated as the anti-goals say.
- **Human check:** the owner plays and decides whether setting off chains is
  fun. Passing agent checks does not settle this.

Part 2:

- Breaking a steel piece leaves metal rubble cubes where its fragments settle;
  standing still for a second within 2.5 m of one collects it (owner,
  2026-12-29); the amount follows the piece's volume. A piece that falls whole
  leaves its rubble cubes where it settles.
- A batch that destroys n cubes of one piece leaves min(n, 8) rubble cubes,
  and the material they carry adds up to what the batch yields, however many
  fragments the caps let fly. No more than 400 rubble cubes are alive at once.
- A chain's bounty grows by 1 metal a link and, for each enemy module that
  comes off as salvage in it, by 0.5 metal for each cube the module has left: a
  turret adds 33 intact, and 20 with 40 of its 66 cubes. It is banked when
  the player collects one of the chain's rubble cubes within 10 s of its last
  link. It is lost after those 10 s, or if the player's machine is destroyed
  first (owner, 2026-12-30 and answers 5 and 6).
- Rubble cubes left on the floor when the workshop opens are lost (owner,
  answer 4).
- A module torn off a siege tank by a shot is salvage, whatever cubes it has
  lost. Torn off by an explosion or a fire, it is salvage if it still works,
  and metal if not: the turret is salvage with 40 of its 66 cubes and metal
  with 39. Only the ones that fall as salvage add to a chain's bounty. The
  player's own modules stay salvage in every case.
- The metal a module leaves is the same at x1 and at x3 (first value).
- A piece other than a module, brought down while the multiplier stands at x2
  (ten links), gives twice its base material; one in an enemy's chain gives its
  base. Two of the player's setups set off together raise one multiplier. It
  drops to x1 3 s after the last link.
- Scrap from robots arrives as metal, and upgrades are paid in metal.
- Holding the repair key while still restores one cube every 0.5 s and spends
  material; moving stops it; a hit does not; a lost module is not restored;
  with no material nothing happens.
- **Human check:** the owner plays and decides whether collecting and
  repairing under fire is fun.

## Left to the builder

- First values for every number not given here: blast radius and damage, burn
  time and damage, spread radius, the yield per material, the repair cost per
  cube. The tests are qualitative; the owner tunes by playing.
- How explosions find their targets, how fire finds its neighbours, and how
  chains are tracked in code.
- The effects themselves (fuse, blast, flames, smoke), within the readability
  rules above.
- The hazard marking's design and the rubble's colours.
- The props' exact shapes and fragments, and how many setups the district
  holds, as long as the owner's chain is among them.
- The test scenes and scripted scenarios.
