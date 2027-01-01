# Scrap Arena: the system of weapons, projectiles and drones

Status: **approved by the owner** on 2026-12-31, by nora-game-designer (issue
#258). Asked whether to approve this design with the three recommendations of
section 7, and that of the first prey (#303), the owner answered "si a entrambi".
Each step's own plan comes before its code. It extends
[`weapons-and-damage-design.md`](weapons-and-damage-design.md), which keeps the
damage kinds, the materials and the ammunition.

Every number and every choice not marked **owner** is the game designer's call,
a first value for the owner's play test.

## What the owner decided

All on 2026-12-31. In the producer's chat, where the owner confirmed the
producer's summary ("si a tutto"):

- a weapon is read by three questions, a family and a role, all used together
  ("ma a me sembra che tutte e 3 si possano usare");
- **energy** is a fourth damage kind, strong against drones and electronics and
  weak against heavy armour, and goes into the damage kinds step;
- **drones**: "immagino droni che in automatico facciano qualcosa. attaccano, si
  suicidano, riparano, etc. immagino sistemi di rete per bloccare  i
  suicida.immagino programmabili o definendo uno o piu' bersagli. immagino creati
  direttamente dal modulo." They are programmed in the workshop, and in a fight
  the player marks one or more targets ("si, 2"). They have a rate, a maximum in
  flight and a stock that runs out. Enemies use them too. Nets, a defence gun and
  a jammer stop them;
- drones and their defences are a step of their own, after the ammunition.

The first point and the quote on the drones are only in that chat.
`projects/scrap-arena/direction.md` records energy, the place of the drones, the
shapes below and the owner's approval of this whole design.

In nora-game-designer's chat, on explosive damage:

- **each explosive shot has a footprint in 3D**: "il danno esplosivo fa danno con
  una certa impronta 3d, alcuni colpi sono piu' profondi e circoscritti, altri
  hanno aree ampie ma colpiscono poco in profondità.";
- the tank's cannon has the **round** one ("Tonda"), as it is built;
- **the shape goes with the type of projectile.** Asked in the partner's chat to
  confirm the shapes, energy and the drones' place, the owner answered "si
  confermo per un tipo di proiettile" (as the partner relayed and reads it, #313).

## Intent

Each weapon has a job the player can see, and each threat has an answer the
player can mount. Three things follow:

- the words on a weapon's card are few, and each one is true in the rules;
- a drone is a part that works for you, so losing the part loses the drones;
- a defence stops one thing well, so choosing it is a choice.

## 1. How a weapon is classified

**The three questions** are what the rules use. Each weapon's data answers them:

| Question | Answers |
|---|---|
| How does the hit arrive? | a straight shot, a lob, a beam, a touch, an area around the machine, a drone |
| Which damage does it deal? | shots, blades, impacts, energy, or none; with a footprint if it explodes |
| How is it aimed? | by the crosshair within the weapon's arc, by driving into the target, by itself |

**The family** is what the player reads on the card. It follows from the answers,
so nobody assigns it by hand. The first line that fits wins:

1. **Drones:** a module that makes them.
2. **Control:** it deals no damage and changes what others can do.
3. **Contact:** it has to touch.
4. **Energy:** it deals energy.
5. **Explosive:** its shot has a footprint.
6. **Ballistic:** every other shot.

A weapon with two ammunition types shows the family of the one loaded: the cannon
is explosive with the shell, and ballistic with solid shot once that exists.

**The role** says what it is good at. A weapon has one or two:

| Role | It says |
|---|---|
| anti-armour | gets through thick modules |
| anti-swarm | hits many small or fast targets |
| demolition | brings structures down |
| defence | stops what comes at you |
| support | repairs, holds, marks or silences |

A role is a promise, checked before a weapon enters the game: an anti-armour
weapon must beat the turret gun against a tank's front, and a demolition weapon
must bring down at least one kind of structure faster than the turret gun.

### The catalogue, read this way

From the names in [`module-catalog.md`](module-catalog.md): a first reading, not
a decision. Each concept is settled when it is chosen to enter the game.

| Family | Kind | Concepts, with their role |
|---|---|---|
| Ballistic | shots | W01, W02, W23 anti-swarm |
| | blades | W04 anti-swarm |
| | impacts | W09, W21 demolition; W08 support, it leaves a burning patch |
| Explosive | impacts | W05 anti-swarm and demolition, wide; W17 demolition, wide; W10 anti-armour, deep |
| Energy | energy | W03, W06, W19 anti-swarm; W07 demolition, it lights what burns; W22, W25 support, they cut weapons and joints off |
| Contact | blades | W12, W14, W18, W27, W31, W32, W33, W41, W43 anti-armour; W39 anti-swarm |
| | impacts | W11, W13, W26, W34, W35, W36, W40, W44 demolition; W24, W45 anti-swarm; W37, W38 defence; W42 support |
| | energy | W20 support, it silences electronics |
| | none | W15 support, it holds |
| Control | none | W16, W28, W30 defence; W29 support |
| Drones | by drone | none |

**No concept in the catalogue is a drone module, a net, a defence gun or a
jammer.** The four new modules below need a concept before a model.

## 2. Footprints: the shape of an explosion

Four numbers give an explosive shot its shape. They belong to the type of
projectile, not to the weapon. Today each weapon fires one type, so they stand in
the weapon's data; with the ammunition they move to the ammunition type, and one
weapon can then fire two shapes:

| Number | What it is |
|---|---|
| **share** | how much of the damage explodes; the rest is the hit |
| **width** | how far it reaches across the shot, in metres |
| **depth** | how far it reaches along the shot, in metres |
| **pass** | how much of the blast each standing cube lets through |

- **The shape** is an ellipsoid along the shot's direction, centred where it
  lands. With `across` and `along` the distances of a point from the centre, its
  reach is `sqrt((across / width)² + (along / depth)²)`. It takes the blast's
  damage times `1 - reach`, times `pass` for each standing cube in between. With
  width and depth equal and a pass of 0.5 it is the rule built in #243.
- **Brick** lets 0.9 through and takes the blast twice, whatever the footprint
  (`brick-and-sheet-metal-design.md`, #337). Where a material and a footprint
  both have a pass, the higher one counts.
- **Backwards,** towards the shooter, it never reaches further than its width: a
  deep shot does not hurt who fired it from a few metres.
- **Behind a wall** a robot is shielded as today, half for each cube, whatever
  the footprint. `pass` is for the cubes of structures only, so cover keeps its
  meaning.
- **Loose bodies** are pushed inside the same shape.
- The explosions of the chains (tanks, drums, cylinders) come from no direction:
  they stay spheres, with a `pass` of 0.5.

| Footprint | Share | Width | Depth | Pass | Who has it |
|---|---|---|---|---|---|
| **Round** | 0.5 | 2 m | 2 m | 0.5 | the tank's cannon (**owner**), as built |
| **Wide** | 0.8 | 3 m | 0.9 m | 0.9 | W17 rockets, W05 mortar |
| **Deep** | 0.8 | 0.8 m | 4 m | 0.9 | W10, a dart that bursts inside |

What each digs with the same 45 damage of the cannon, in a thick wall. The
numbers come from a simplified model, not from the game
([evidence](../../projects/scrap-arena/evidence/footprints-258.md)). The brick and
sheet metal columns use the values of #337, which is not built yet; in today's
game a round shell opens 1.2 m in a brick wall and one cube of a container:

| Footprint | Brick, with #337 | Sheet metal, with #337 | Concrete, as today |
|---|---|---|---|
| Round | 31 cubes, 2.5 m across, 1.5 m deep | 6 cubes, 1.5 m across, 1.0 m deep | 1 cube |
| Wide | 37 cubes, 3.5 m across, 0.5 m deep | 13 cubes, 2.5 m across, 0.5 m deep | 1 cube |
| Deep | 17 cubes, 1.5 m across, 2.5 m deep | 3 cubes, 0.5 m across, 1.5 m deep | 2 cubes, 1.0 m deep |

**Why the pass changes too.** Brick lets the blast through by itself. In sheet
metal, with a pass of 0.5, the first cubes absorb it: the wide and the deep shot
would dig one cube each, and the shape would be in the data and not on the wall.

**What the player sees.** The effect has the shape of the damage: a flat ring
that runs across the face for the wide one, a narrow jet along the shot for the
deep one, today's ball for the round one. The weapon's card shows the shape as a
small side view, with its width and depth in metres.

## 3. Energy, the fourth kind

Energy fights machines and what is electronic. It is a poor way to bring a
building down.

**Structures**, added to the table of `weapons-and-damage-design.md`, section 2,
with its three steps (resists 0.5, normal 1, weak 2):

| Material | Energy | Why |
|---|---|---|
| glass, wood | normal | it heats and breaks them |
| brick, concrete, asphalt, dirt | resists | they carry no current |
| rubber | resists | an insulator |
| steel | resists | heavy armour is steel, so the same rule holds on both |
| sheet metal | normal | it is thin |
| steel plate (skin) | resists | heavy armour |

**Robots.** Today every module takes every kind normally. Energy is the first
kind for which modules differ, by a class in the module's data:

| Class | Energy | Modules |
|---|---|---|
| **electronic** | weak | drone bay, jammer, defence gun, the weapons that deal energy; of the catalogue's concepts, U13, U14, U17, U27 |
| **heavy** | resists | `glacis`, `hull`, `turret`, `vehicle_chassis`, `vehicle_ram`, `engine_deck`, `track` |
| **ordinary** | normal | the rest: `core`, `heavy_cannon`, `vehicle_gun`, `turret_ring`, `vehicle_turret`, `vehicle_cabin`, `wheel` |

- The other three kinds stay normal on every module, as decided.
- **A drone** is weak to energy.
- **The core is ordinary on purpose.** As electronic, any energy weapon would be
  the best way to kill, and the matrix (`balance-matrix.md`) already finds the
  other targets too little worth aiming at.
- So energy takes weapons, joints and wheels off a machine without digging
  through its armour. Energy does nothing else: it does not stun and does not
  switch modules off.

**What the player sees.** Weak: arcs run over the module. Resists: the light
slides off and fades. Normal: a scorch mark. These effects come with the pulse
cannon, the first weapon that shows them. Until then the damage kinds step tells
the three apart by the size of today's sparks.

## 4. Drones

### The module that makes them

A **drone bay** is a module like any other: cubes, mass, a place on the machine.
It takes a gun slot or the front slot of the workshop
([`first-ten-minutes-design.md`](first-ten-minutes-design.md)), so a machine with
drones gives up a gun or its ram.

- It makes drones by itself during a fight, from its own stock.
- **If the bay stops working, comes off or is destroyed, its drones fall** after
  2 s, their lights blinking. Shooting the bay is the answer everybody has. It
  follows the module states: an incapacitated bay has stopped.
- A drone that is shot down or has done its job is spent. It leaves no scrap.

### The three programmes

Chosen in the workshop, one for each bay:

| Programme | What it does | Rate | In flight | Stock per wave |
|---|---|---|---|---|
| **Attack** | circles its target at 8 m and shoots: 3 damage, shots, twice a second | one every 6 s | 3 | 10 |
| **Suicide** | flies at its target at 12 m/s and bursts: 25 damage, all of it blast, round, 1.5 m | one every 8 s | 2 | 6 |
| **Repair** | hovers over your machine and gives one cube back every 2 s, up to 6, then is spent | one every 12 s | 1 | 3 |

- Attack drones in full number deal 18 damage a second, against the turret gun's
  50 (worked out from `vehicle_gun.tres`). They support a gun, they do not
  replace it.
- **A suicide drone warns first:** for one second it stops, its light turns red
  and it whines, then it dives in a straight line. Shot down, it bursts where it
  is.
- **A repair drone** works on the mounted module with the smallest share of cubes
  left, so it can bring an incapacitated weapon back to work. It does not bring
  back a module that came off. When repair in the field exists
  (`chains-and-materials-design.md`), each cube costs the same material as there.
- A drone has 20 health (two hits of the turret gun) and is one body, not cubes.
- **The workshop refills the stock** free after every wave, as it does the
  standard ammunition.

### Programmed and pointed

- **In the workshop** the player picks the programme and what the drones go for
  when nothing is marked: the nearest enemy, the enemy aiming at you, or enemy
  drones.
- **In a fight** the player marks what is under the crosshair with a key (the
  middle mouse button, free today). Up to **3 marks**; a fourth replaces the
  oldest, and marking the same thing again removes it.
- **A mark is on a module,** if one is under the crosshair: attack drones shoot
  that module, so they can take a turret ring off while you fight something else.
- **A mark can be on a building piece.** Only suicide drones take it: a column
  marked is a column hit, and the collapse does the rest.
- Repair drones ignore marks.

### Enemies with drones

- They use the same bays with the same numbers, stock included. When the stock is
  over, the enemy has no more: waiting behind cover is a way to win.
- The bay opens and lights up one second before each launch.
- Which enemy carries them, and in which wave, is a design of its own.

### What the player sees

- Yours have white lights, theirs red, and the shape of the body says the
  programme: two barrels, a round charge, an arm. Never colour alone.
- Beside the ammunition counter: the bay's programme, drones in flight and stock
  left, such as `DRONES 2 · 7`.
- A mark is a numbered bracket on the thing marked.

## 5. The defences

Three modules, each strong against one thing:

| | Net | Defence gun | Jammer |
|---|---|---|---|
| Stops | suicide drones | single drones, any programme | groups |
| How | by itself, at the nearest diving drone within 10 m: the net takes it down and it does not burst | by itself, at the nearest drone within 15 m: 5 damage, shots, 5 a second | a key: for 5 s, drones of both sides within 12 m lose their target and drift on |
| Limit | one net every 4 s, 6 a wave | one target at a time, in an arc of 180° | 12 s before it works again |
| Weak against | attack drones, which do not come close | several drones at once | a suicide drone already diving, which goes on in a straight line |
| Family, role | control, defence | ballistic, defence | control, defence |

- **The jammer stops your own drones too.** A bay and a jammer on one machine is
  a poor pair, and the card says so.
- Each takes the same slots as the drone bay, so a defence costs a weapon.
- None does anything to a robot on the ground. The defence gun shoots at drones
  only.
- With none of the three, a player still has the guns, cover, and the enemy's
  bay to shoot at.

## 6. Where it sits in the code order

| Step | What this design adds |
|---|---|
| Explosive shell (#243) | nothing; the round footprint is what it builds |
| Damage kinds | energy: its column, the module classes, the size of the hit effect. No weapon deals it yet, as with blades |
| Chains, then ammunition | nothing. The footprint moves to the ammunition type with the ammunition |
| **Drones and defences** (new, owner) | the bay with its programmes, the marks, the three defences, one enemy that carries a bay, and the pulse cannon W03 with energy's own hit effect, so that energy has a weapon when its best target arrives |
| Speeds, the proving city, materials and pickup | nothing |
| Weapons batch (`m2-machines-design.md`, stage 7) | the wide and the deep footprint, each with its first weapon; the card with family, role and shape |

The drones step is large, so its plan splits it: the bay with the attack
programme and the defence gun first, playable on its own; then suicide drones and
nets; then repair, the jammer and the enemy that carries a bay.

## 7. What the owner approved with it

Three choices were put to the owner with a recommendation, and approved with the
design:

1. **The wide and the deep footprint arrive with the first weapon that uses
   each,** not right after the explosive shell.
2. **One drone programme for each bay,** chosen in the workshop. No key changes
   it during a fight.
3. **The pulse cannon comes with the drones,** so energy has a weapon as soon as
   its best target exists.

## 8. Checks for the later plans

- **Footprints.** With width and depth equal and a pass of 0.5, every cube takes
  the same damage as from the shell of #243, with #337's rule for brick. In a
  brick wall four cubes thick the wide shot opens more across than deep, and the
  deep one the opposite. A robot behind a one-cube wall takes the same share
  from every footprint at the same reach. Two buildings built in opposite orders
  lose the same cubes.
- **Energy.** One hit on `glacis` takes half its damage, on the core the whole,
  on a drone bay twice. No other kind changes on any module. Plan 1b's cut times
  stay the same.
- **Drones.** Never more in flight or made than the bay's numbers. With the bay
  incapacitated, its drones are on the ground within 3 s. A marked turret ring is
  what attack drones hit. A suicide drone never dives without its second of
  warning.
- **Defences.** A net takes a diving drone down and nothing takes damage. The
  jammer acts on both sides. The defence gun never fires at a robot.
- **Frame time.** Two bays a side in full number, against the target of 16.7 ms
  at p95.
- **Play test.** Can the player tell the three programmes apart at 20 m? Did they
  ever shoot at the enemy's bay? Did a defence feel worth a gun?

## Not in this design

- Drones that carry, scout or lay mines. The owner's "etc." leaves room for them;
  three programmes are enough to learn whether drones are fun.
- Damage and intervals of the other concepts.
- The cubes, health and mass of the four new modules, set with their concepts.
- The look of the four new modules and of the drones.
- Prices. How the parts are unlocked follows the rules of #255.
