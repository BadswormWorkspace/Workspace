# Fixed base with slots: how it would be built

> **Status: nothing built**, and not to be built while new Godot features are
> frozen (#399). The owner made the choices it needed on 2027-01-01; the plan as a
> whole is not approved yet. The design is "Workshop" in
> [`first-ten-minutes-design.md`](first-ten-minutes-design.md) (#217).

**In short.** Today the player can place a part on any free face of the machine.
The approved design gives each machine a fixed frame and a few slots, each for
one kind of part. Building it takes **four pull requests**, and the game can be
played after each one. The owner has settled three cases that the design left
open. The most important: **the tank's turret does not fit in the place of the
vehicle's**, and gives scrap there.

## What is already decided

| Decision | Source |
|---|---|
| The base is fixed, and the machine's modules can be changed: "la torretta di un carro. l'arto di un mecH" | the owner, 2026-12-31, lena's chat |
| Wheels, tracks and legs take only their own kind | the owner, the same day ("si.") |
| One press mounts, and Undo reverses it | the owner, 2027-01-01, lena's chat ("A", #384) |
| The machine is changed only between one fight and the next, never during one: "A" | the owner, 2027-01-01, vera-partner's chat (#414) |
| Two parts that are not mounted can be compared | the owner, 2027-01-01, Discord ("la B", #384) |
| Every place is fixed, and the base has slots for extra weapons: "A ma ci sono dei slot sulla base per armi extra" | the owner, 2027-01-01, Discord (question `e5ac54c1`; below) |
| The tank's turret, taken by who drives the vehicle, gives scrap and stays unlocked for the tank: "A" | the owner, 2027-01-01, ilan-gameplay-programmer's chat (choice 1 below) |
| A destroyed part the machine started with can be bought back with scrap, in every slot: "A e ripararli con i rottami" | the owner, 2027-01-01, Discord (question `f4acf35a`; choice 2 below) |
| Battered parts that are not destroyed still come back whole in the workshop, free: "A direi" | the owner, 2027-01-01, Discord (question `1c762f47`) |
| The frame comes back whole in the workshop, free: "A per la parte del mezzo base" | the owner, 2027-01-01, Discord (question `f41a64e2`; choice 3 below) |
| Reinforcements will open new mount points on the frame, chosen among designed ones for now | the owner, 2027-01-01, Discord (#378, its design still to write) |

The question of `e5ac54c1` was: A) fixed places for everything, and freedom comes
back later with the reinforcements (recommended); B) fixed places only for turret,
wheels and tracks, with weapons and armour placed anywhere, as today. The owner
took A and added the slots for extra weapons. That they are there from the start,
not opened by a reinforcement, is how ilan-gameplay-programmer reads it.

**Since then** the owner has chosen the number of extra places, what fits where and
the prices, as values to start the playtest from (#445): they are in
[`garage-rules-design.md`](garage-rules-design.md), which replaces what is open
below on those points.

Proposed by the design and, when this was written, **not confirmed**: a part fits by its kind, whichever
machine it comes from; and a part with no slot on the current machine becomes
scrap, which the owner has answered for the tank's turret only. This plan assumes
both, with the exceptions below.

## The slots, with the parts in the game

| Machine | Frame, always there | Slots |
|---|---|---|
| Vehicle | chassis, cabin, core | turret, gun, front, four wheels |
| Tank | hull, engine deck, core | turret ring, turret, gun, front, two tracks |

The ring is not in the design's table. It is listed here because the tank's
turret and cannon hang from it, and it is what the first prey teaches to break.

**Extra weapon slots** come on top of these, on the frame of both machines. How
many, where, and whether they start empty is for nora-game-designer. They have no
joint under them, so a gun there does not turn: it fires within its own arc, 120°
for the turret gun and 16° for the heavy cannon. No place for them has been
checked yet.

Which part goes in the other machine's slot, checked with the game's own rules
(`DesignRules.check_place`):

| Swap | Fits | The machine after it |
|---|---|---|
| Heavy cannon in the vehicle's gun slot | yes, same cubes | 320 to 433 kg, 14.0 to 11.7 m/s, centre of mass 1.59 to 2.02 m high |
| Turret gun in the tank's gun slot | yes, same cubes | 495 to 382 kg, same speed |
| Glacis plate on the vehicle's front | yes, in a place of its own | 320 to 327 kg, same speed |
| Ram on the tank's front | yes, but it holds only to the tracks: with both lost it has nothing to hold to | 495 to 488 kg, same speed |
| Tank's ring in the place of the vehicle's turret, and the other way round | yes, both are joints | vehicle 320 to 314 kg, tank 495 to 501 kg |
| **Tank's turret in the place of the vehicle's** | **no**: the vehicle's is the joint that turns the gun, the tank's is armour that sits on such a joint | the gun has nothing to mount on |
| Tank's turret on top of the vehicle's | only with the gun moved four cubes forward | 320 to 403 kg, 14.0 to 12.5 m/s, centre of mass 1.98 m high |

Of what a siege tank drops, the vehicle could then mount the cannon, the glacis
plate and a ring that comes off whole. Turret, tracks, hull and engine deck would
be scrap.

## The three cases, as the owner settled them

**1. The tank's turret, taken by who drives the vehicle. Answered: A**, 2027-01-01.

- **A (recommended for now, chosen).** It has no slot on the vehicle and gives
  scrap, 33, what scrapping it pays today. It stays unlocked for the tank.
- **B.** The vehicle gets a second place on top of its turret, and the gun moves
  forward when it is used. More armour, more weight, and how it looks has to be
  judged. It can be added later without redoing the rest.

What A costs: the first prey (#304) teaches to break the neck to get cannon and
turret, and on the vehicle only the cannon would be mounted.

**2. A slot left empty because its part was destroyed. Answered: A**, 2027-01-01,
with "e ripararli con i rottami" added. Asked whether that also means paying to
repair parts that are only battered, the owner chose that they stay free, as
today ("A direi"). Today only wheels can be bought back. A gun needs its turret
or ring under it. Today a vehicle that lost its turret can still put a gun on the
cabin; with slots it could not, and **it could stay without a weapon for the rest
of the run**. The extra weapon slots make this rarer, since a gun can go there
without a turret, but only for who has a spare gun.

- **A (recommended, chosen).** The part the machine started with can be bought
  back with scrap in every slot, as wheels are today. Prices are for
  nora-game-designer. Proposed, and not in the question the owner answered: as
  with the last wheel, who cannot pay for a turret and a gun gets them anyway.
- **B.** The turret and the ring count as frame and come back free; the other
  slots stay empty until a part is found.

**3. Frame parts destroyed in a fight. Answered: A**, 2027-01-01, read as the
frame of both machines. Today they stay lost, and salvage can put some back by
hand. With a fixed frame they cannot be mounted. A vehicle that loses its chassis
keeps only the core, cabin, turret and gun.

- **A (recommended, chosen).** The frame comes back whole in the workshop, free.
- **B.** It comes back for scrap. Who cannot pay goes on with a broken machine.

## The four pull requests

Sizes are relative to each other, not times.

| | What | What the player notices | Who | Size |
|---|---|---|---|---|
| 1 | **Slots as data.** Each machine lists its slots, each part says its kind, and the rules say what fits, what a swap does and what a slot is waiting for | nothing | ilan | S |
| 2 | **Nothing stays broken for good.** The frame comes back (choice 3), and an empty slot offers its part (choice 2), with the see-through shape that lost wheels have | parts to buy back beside the wheels, in today's workshop | ilan | M |
| 3 | **The workshop by slots.** Pick a slot, then a part; a part with no slot becomes scrap, and the panel at the end of the wave says so; the unlock choice leaves out what no machine can mount | the new workshop | lena the screen, ilan the rules | L |
| 4 | **Compare, pin and undo**, as chosen in #384 | the full comparison, and a way back | lena the screen, ilan the undo | M |

The order matters. 2 comes before 3 because 3 takes away free placing, which
today is the way out when a turret is lost. In 3, free placing and salvage change
together: apart, the player would lose parts that could still be mounted.

### 1. Slots as data

- `RobotDesign` gets a list of slots: name, kind, cell, facing and the joint it
  hangs from. A design without slots works as it does now.
- A slot can give a kind of part its own cell: the glacis plate and the ram do
  not start at the same cube.
- The extra weapon slots are entries like the others, without a joint. This step
  waits for nora-game-designer to say how many and where.
- `ModuleType` gets the kind of slot it goes in. Empty for frame parts.
- `DesignRules.design_of` keeps the slots when it reads a machine after a fight.
- Checks: every part of a machine is either frame or in one slot; every part
  allowed in a slot passes `check_place` there, for every machine, so that a new
  part that does not fit is found by the suite; a machine with slots and the same
  one without have the same mass, speed and links.

### 2. Nothing stays broken for good

- `DesignRules.lost_wheels`, `wheel_price` and the see-through wheels of the
  workshop become the same thing for any slot. Wheels keep their price and rules.
- Checks: `test_buy_wheel.gd` and `test_lost_wheels.gd` pass unchanged; for each
  part that can be lost with the core alive, the workshop gives a machine that
  drives and fires, even with no scrap.

### 3. The workshop by slots

- The player's workshop gets a class of its own. Today's `Workshop` stays for the
  debug hangar, which places parts freely and is a developer's tool.
- The player loses no preview on the way: pointing at a part already shows "now →
  with it", as today's workshop does. The full comparison comes in 4.
- The arc of a weapon is drawn on the robot, as the debug hangar does.
- Text is at least 16 px at 900 lines, grows with the window and has a dark
  backing, as in the fight.
- There is no Undo until 4. A swap can be reversed by hand, since the part taken
  out stays in the list; scrap that was spent does not come back, as today.
- Salvage with no slot goes to scrap when it is taken, for what X pays today.
- `UnlockPick` offers only what some machine can mount: of the siege tank's
  seven, hull and engine deck go, as `first-prey-design.md` expected. What is
  already unlocked on disk stays there and is ignored.
- Checks: the first wave, the swap and the second wave with the mouse only; U4
  and U8 of the design; the amount of scrap is the same as taking and scrapping
  by hand.

### 4. Compare, pin and undo

- Undo gives back design, inventory and scrap together, or it would double parts.
  How far back it goes is asked in #373 and is not repeated here.
- Checks: any run of mount, upgrade, scrap and buy back, undone, gives exactly
  what there was before.

## What it may break

| Risk | How it is contained |
|---|---|
| **Less freedom.** A second gun goes only in an extra weapon slot, and armour only on the front. The README's hook is "what you shoot off an enemy you can mount on yourself" | The owner was asked and chose it, with the extra weapon slots. The reinforcements of #378 can open more places |
| **Two or more guns on every machine** raise the damage a second, which the waves were not measured with | It is possible today too, by placing them. The number of slots is chosen with `balance_matrix.gd` |
| **The debug hangar**, which uses the same workshop class | It keeps the class; `test_debug_hangar_*.gd` pass unchanged |
| **Tests that place parts freely** in the player's workshop: `test_stage5.gd`, `test_m2_stage2.gd`, `test_m2_stage3c.gd`, `test_buy_wheel.gd`. Some use old prototype machines, which have no slots | The rules they check stay in `DesignRules`; the steps in the workshop are rewritten for slots in 3, each named in the pull request |
| **The automatic runs** (`autoplay_waves.gd`, the workshop scenarios of `dev_run_options.gd`) point at faces | Changed in 3, with the workshop |
| **Bonuses between neighbours** depend on where parts sit. With fixed places they no longer are a choice | They keep working. Whether they are still worth having is for nora-game-designer |
| **The vehicle with the heavy cannon** is slower and its weight is higher up | It can be built today too; the comparison shows it before mounting |
| **Balance**: free frame and bought parts make a damaged machine recover more than today | Prices from nora-game-designer, and `balance_matrix.gd` and the wave runs again after 2 |
| **Conflicts in `arena.gd`** with #390, #362 and other open pull requests | 1 touches none of it; 2 starts when they are merged |

## Not in this plan

- **The vehicle's armour points**, which the design lists among its slots as "to
  define". They stay open, for nora-game-designer: no part in the game is made for
  them. Once defined they are more entries in the list of slots of 1.
- Choosing the starting machine from what is unlocked (#368). It can use the
  slots and the screen of 3, so it is better built after it.
- The reinforcements (#378). The slots are data of the machine, so a
  reinforcement can add one; what it costs and weighs is its own design.
- The mech and its limbs, which are not in the game yet.
- Saving a run.

## Where the numbers come from

Fits, mass, speed and height were worked out on 2027-01-01 by a throwaway script
with `DesignRules.check_place` and `DesignStats.of` on `data/robots/vehicle.tres`
and `data/robots/tank.tres`. That script needs the engine and is not in the repository. On
2027-01-02 `projects/scrap-arena/evidence/445/garage_numbers.py` worked them out
again from the same data, with those rules rewritten in Python, and every figure
agreed (`results.txt` beside it). They are not play tests: nobody has driven these
machines, and nothing was looked at on screen.
