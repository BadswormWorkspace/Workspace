# Scrap Arena: balance matrix of the modules

Issue #220, 2026-12-31, by iris (balance and systems designer). It changes no
game code. Of the proposals, the owner approved P1 to P3 on 2026-12-31 and left
P4 open; P2 is in the game since #256 and P3 since #257 (see "Proposals").

Each number is marked **data** (read from the game), **measured** (run on the
game's own code, with the command), **worked out** (arithmetic on data) or
**proposal**.

All numbers are at `229573b` of `concept/scrap-arena`, Godot 4.8, headless, run
for #344, except the times of whole runs and of the idle bot: those come from
their own evidence, taken before the explosive shell. The full tables are in
`projects/scrap-arena/evidence/balance-220/results.md`, printed by
`balance_matrix.gd` beside it:

```
godot --headless --fixed-fps 60 --path projects/scrap-arena/game \
  -s <absolute path>/projects/scrap-arena/evidence/balance-220/balance_matrix.gd
```

The simulation is seeded: consecutive runs print the same output. Since #344 the
script fires the cannon as the game does, a hit and then the blast. Before that
change it printed at `229573b` the same tables as before, because it did not see
the shell.

The waves are today's test, and the game may not have them (owner,
`direction.md`, 2026-12-31). So since #319 income is counted in siege tanks
salvaged, not in waves.

## What the matrix says

1. **The joint is the quickest way to disarm, and nothing tells the player.**
   From the front or the side, shooting an enemy's turret ring silences it in
   about half the shots a core kill takes, and drops turret and cannon whole. A
   disarmed enemy then charges and rams (#183); one that cannot move either
   counts as defeated. Shooting the weapon itself is the worst choice: it takes
   more shots than killing the core, and destroys the part wanted.
2. **Stacking salvaged cannons now costs speed, and is still strong.** It
   multiplies firepower and, from the front, the tank's survival. Since #256 the
   vehicle pays with 14 to 9 m/s for two, the tank with 7 to 5.7.
3. **The heavy cannon is weaker than the turret gun,** its shell included: against
   robots, the concrete pillar and the catwalk leg. It equals it on the water
   tower leg, wins on the one-cube steel column, and weighs 16 times as much.
4. **Upgrades take several enemies.** Since #257, every module at level 3 takes
   five siege tanks for the vehicle and four for the tank, salvaged whole and
   scrapped. The salvage rule designed in #255, not built, raises that to between
   seven and twelve (see "Pressure, salvage, upgrades").
5. **Some choices are traps or worth nothing:** one salvaged track, a wheel
   upgrade, and the fire-control bonus, which no module can start.

## The modules (data)

| Module | Role | HP | Mass | HP per kg | Function | In a run the player gets it from | A level adds |
|---|---|---|---|---|---|---|---|
| `core` | life | 80 | 10 | 8 | losing it loses the robot | cannot be mounted | HP |
| `vehicle_chassis` | structure | 1000 | 180 | 5.6 | base | own vehicle | HP |
| `hull` | structure | 700 | 126 | 5.6 | base | tanks | HP |
| `turret` | structure | 495 | 82.5 | 6 | carries the tank's cannon | tanks | HP |
| `vehicle_cabin` | structure | 360 | 60 | 6 | base | own vehicle | HP |
| `glacis` | armour | 140 | 28 | 5 | shields neighbours | tanks | HP |
| `vehicle_ram` | armour, ram | 105 | 21 | 5 | shields neighbours, rams | own vehicle | HP |
| `engine_deck` | structure | 130 | 26 | 5 | base | tanks | HP |
| `turret_ring` | joint | 135 | 18 | 7.5 | turns what it carries | tanks | HP, turn rate |
| `vehicle_turret` | joint | 180 | 24 | 7.5 | turns what it carries | own vehicle | HP, turn rate |
| `track` | locomotion | 1440 | 42 | 34 | thrust 300, 7 m/s, turns on the spot | tanks | HP, thrust |
| `wheel` | locomotion | 150 | 4.4 | 34 | thrust 90, 14 m/s, car handling | own vehicle; a lost one is bought back for 12 scrap | HP, thrust |
| `heavy_cannon` | weapon | 720 | 120 | 6 | 45 every 1.5 s, half of it a 2 m blast, arc 16°, pitch -10° to 20°, 90 m/s | tanks | HP, damage |
| `vehicle_gun` | weapon | 720 | 7.5 | 96 | 10 every 0.2 s, arc 120°, pitch -30° to 85°, 70 m/s | own vehicle | HP, damage |

**The turret gun is the best armour there is:** 96 HP per kilogram, against 5
for the glacis. The cannon held 48 before #256 and holds 6 now. The 60 HP of a
gun cube is the owner's ruling ("guns too fragile", `direction.md`,
2026-12-28); this matrix does not ask to undo it, only to keep in mind what it
does when weapons stack.

**Bonuses in the shipped designs (measured).** The vehicle's chassis is
shielded by its ram; the tank's hull and tracks by its glacis. No design starts
with a paired weapon. No module in the game leads fire control, so that bonus
cannot happen.

## Three archetypes

Firepower is damage per second, standing still (measured).

| | Raider: the vehicle | Bastion: the tank | Gun stack: either, plus salvaged cannons |
|---|---|---|---|
| Parts | as shipped | as shipped | +2 `heavy_cannon` on the joint |
| Mass, thrust | 320, 360 | 494.5, 600 | vehicle 560, 360; tank 734.5, 600 |
| Top speed | 14 m/s | 7 m/s | vehicle 9 m/s; tank 5.7 m/s |
| Firepower | 50 | 30 | vehicle 132; tank 108 |
| HP | 3045 | 5280 | vehicle 4485; tank 6720 |
| Gets | speed, a wide arc, the ram | HP, turning on the spot | firepower, and on the tank a thicker front |
| Pays | a weak side, and no turning on the spot | speed, rate of fire, a 16° arc carried by the joint | speed |
| Weak to | a hit from the side | a hit from the rear | the same weak sides as its base |

The third column now pays for its firepower. Whether it pays enough the duels
cannot say, since nothing in them moves: that is for T3 and T4. Each siege tank
destroyed gives one cannon today, so two tanks are enough for it (worked out);
under the salvage rule of #255 the cannon has to come off before the core. A tank
with its cannon that loses a track drops to about 4.6 m/s, against 6 before #256
(worked out).

**In whole runs** the two shipped designs do differ (measured, before the
disarmed enemy's charge, by pip-playtester's bot in the three waves of today's
test, five seeds for the sweeping aim, `evidence/playtest-172.md`). Sweeping its aim over the enemy while
circling, it clears one wave at most with the vehicle and one or two with the
tank. Aiming at the core while circling or dodging it wins with both, the tank
faster when circling and the vehicle when dodging; standing still it wins only
with the vehicle. So the tank forgives poor aim, and neither is clearly ahead
with good aim. Those times include waits on disarmed enemies, and the bot buys
nothing, so no loadout has been played this way.

**Traps (measured):**

| Mounted on the vehicle | What happens |
|---|---|
| one `track` | the strongest locomotion decides the handling: it steers like a tank, at 7 m/s instead of 14 |
| wheel upgrades | no speed while thrust already exceeds mass; only the wheel's HP, at 24 and 48 scrap |

**Another trade-off (measured):** a `hull` on the vehicle's side.
The vehicle carries 446 kg on 360 of thrust, so it drops from 14 to 11.3 m/s,
and from that side it takes about twice the gun shots and nearly three times the
cannon shots to kill.

## Duels (measured)

A robot stands still; every shot goes at the same aim from the same side, from
30 m. It is a lower bound for comparing loadouts, not a fight length. A few
shots of difference come from where cubes happen to stand; read ratios, not
single shots.

**Shots to destroy the core, level 1**, as turret gun / heavy cannon:

| Target | Front | Side | Rear |
|---|---|---|---|
| vehicle | 29 / 11 | 15 / 4 | 27 / 7 |
| tank | 29 / 9 | 31 / 8 | 19 / 6 |
| leader (level 3 tank) | 45 / 13 | 47 / 13 | 30 / 9 |
| vehicle + hull | 29 / 11 | 29 / 11 | 27 / 7 |
| vehicle + 2 cannons | 29 / 11 | 15 / 4 | 27 / 7 |
| tank + 2 cannons | 89 / 17 | 31 / 8 | 19 / 6 |

In seconds of steady fire, the cannon takes 1.6 to 2.7 times as long as the gun
on the vehicle, the tank and the leader, and longer in every other case
measured.

**Where to aim, from the front**, as shots to kill at the core / shots to
silence at the weapon / shots to silence at the joint:

| Target | Turret gun | Heavy cannon |
|---|---|---|
| vehicle | 29 / 60 / 17 | 11 / 14 / 5 |
| tank | 29 / 60 / 14 | 9 / 14 / 5 |
| leader | 45 / 90 / 20 | 13 / 20 / 5 |
| tank + 2 cannons | 89 / 180 / 74 | 17 / 41 / 19 |

At the joint the weapons come off whole: the tank's turret with its cannon, the
vehicle's gun. Stacked cannons shield the ring from the front only: from the
side the tank with two more still loses it in 14 gun shots or 4 cannon shots,
and drops all three cannons.

A tank's track takes about six times the shots of its core from the side: there
it is not a target. A vehicle's wheels are within reach: with the gun, stopping
it takes 24 shots from the front against 29 to kill it, and 16 against 15 from
the side.

**Cutting a column**, measured by the game's own check
(`godot --headless --fixed-fps 60 --path projects/scrap-arena/game -s res://tests/test_cubes_split.gd`):

| Column | Turret gun | Heavy cannon | Ram |
|---|---|---|---|
| `concrete_pillar` | 1.8 s | 3.0 s | 0.5 s |
| `water_tower_leg` | 3.0 s | 3.0 s | 1.0 s |
| `catwalk_leg` | 3.8 s | 6.0 s | 3.0 s |
| `steel_column` | 0.6 s | first shot | first blow |

## What the shell changed (measured, #344)

Nothing changes for the turret gun, for the vehicle as shipped, for the
loadouts' stats or for the salvage from a core kill. What does, in cannon shots,
before and with the shell:

| Case | Level 1 | Level 3 |
|---|---|---|
| Core kill, rear: tank, and with one cannon, two cannons or a glacis added | 7 → 6 | 5 → 6 |
| Core kill, front: tank; vehicle + glacis | same | 8 → 7; 9 → 8 |
| Core kill, front: tank + cannon; + 2 cannons; + glacis | same | 7 → 8; 13 → 14; 6 → 8 |
| Joint: tank and tank + 2 cannons, side; rear | 5 → 4; 8 → 6 | same |
| Weapons: leader, rear; tank + 2 cannons, rear | same | 20 → 21; 23 → 15 |
| Column: `water_tower_leg` | 4.5 s → 3.0 s | |

Some cases take fewer shots and some more. Why was not measured.

## Pressure, salvage, upgrades

| What | Value | Kind |
|---|---|---|
| A siege tank while it attacks | 45 every 4.7 s, 9.6 damage per second | worked out |
| The leader | 2 x 63 every 5 s, 25.2 damage per second | worked out |
| A disarmed enemy's charge | its mass x the closing speed x 0.0125, after a warning; nothing under 4 m/s | data |
| A core kill of a siege tank, from any side | all its modules but the core come off as salvage | measured |
| Scrap if they are all scrapped | 170 | measured |
| The same, with both tracks cut before the core kill | up to 210: a cut track leaves 44 scrap, a whole one gives 24 (`progression-measurement-plan.md`) | worked out |
| Scrap to raise every module to level 3 | vehicle 720, tank 648; before #257, 360 and 324 | measured |
| A lost wheel bought back | 12 scrap; all the scrap there is for a vehicle with no wheel that cannot pay. The owner kept 12 when #257 doubled level 2, to be decided again after a play test (#257) | data |

**Siege tanks to salvage and scrap to pay for every upgrade** (worked out:
cost over the scrap of one tank, rounded up). The first two rows are the game as
it is. The others apply the salvage rule designed in #255 and not built (#320):
`salvage-rule-design.md`, whose scrap values are the game designer's first ones
and upper bounds, so the tanks are at least these.

| How each tank ends | Scrap | Vehicle, 720 | Tank, 648 |
|---|---|---|---|
| Today: at the core, all salvage scrapped | 170 | 5 | 4 |
| Today: both tracks cut first | 210 | 4 | 4 |
| Designed: at the core | 84 | 9 | 8 |
| Designed: turret ring first, turret and cannon scrapped too | 102 | 8 | 7 |
| Designed: turret ring first, turret and cannon kept | 63 | 12 | 11 |

Salvage keeps a module's type and level, not its cubes: a battered module comes
back whole. The owner's rules for what a block gives by its state, below, are
not built.

**How far to trust the duels.** The district's idle bot, which stands still
against one siege tank, was lost at 41.8 s in the vehicle and 51.3 s in the
tank (measured before the shell, `evidence/145-opening-waves.md`). The duels'
shot counts and the tank's attack cycle give 18 to 51 s for the vehicle and 27 to
41 s for the tank, by side. The tank's measured time is outside that range, so the
duels compare loadouts and do not predict a fight.

## Not in the numbers above (theoretical)

Each of these changes the matrix once it is in the game and measured.

| What | State | What to check then |
|---|---|---|
| Damage kinds (shots, blades, impacts) | approved, planned (`damage-kinds-plan.md`); robots take every kind normally at first | the column table |
| A shell opens about 2.5 m in brick and 1 m in sheet metal | decided by the owner (`direction.md`, 2027-01-01), in review (#337) | brick and sheet metal have no row here yet; it may be the job the cannon wins |
| Ammunition: 480 rounds; 60 solid and 8 explosive shots; incendiaries | planned (`ammunition-plan.md`) | a full stock is 4800 damage for the gun and 3060 for the cannon (worked out, direct damage) |
| What an enemy's block gives, by its state: still working, recovered and unlocked; not working but not destroyed, unlocked only; destroyed, half its scrap or less | decided by the owner (`direction.md`, 2026-12-31), designed (`salvage-rule-design.md`), not built (#320) | the scrap per tank, in the table of "Pressure, salvage, upgrades" |
| After a core kill, blocks still attached leave scrap and the player picks **one** of them to unlock; blocks taken off before all unlock (P1) | decided by the owner (`direction.md`, 2026-12-31), not built (#320) | parts to use at once come from shooting them off; a core kill alone gives one unlock |
| Three enemy factions | decided by the owner (`direction.md`, 2026-12-31), no game data | each faction's weapons need rows here |
| Chain bounty, rubble, metal | decided in part, not built | the scrap economy |
| W09, W17, W37 and the module catalogue | concepts and models, no game data | each needs its row here before its values are set |

## Indicators and ranges to verify (proposals)

| Indicator | Today | Proposed range |
|---|---|---|
| Time to kill, cannon over gun, same target and side | 1.6 to 2.7 | 0.8 to 1.25, or a named job the cannon wins |
| Firepower gained by one added weapon | x1.9 on the vehicle for 2.5 m/s, x2.4 on the tank for 0.2 m/s | at most x1.5, or paid for in speed |
| Shots to kill, a loadout over its base, front | up to x3.1 (tank + 2 cannons, for 1.3 m/s) | at most x1.5 without a stat paid |
| Shots to kill the vehicle, side over front, cannon | 0.36 | 0.5 to 1 |
| Shots to silence at the joint over shots to kill, front, shipped designs | 0.4 to 0.6 | 0.6 to 1; play-test whether the charge already makes it a real choice |
| Siege tanks to salvage and scrap to max a design | 5 (vehicle), 4 (tank); with tracks cut, 4 and 4. Designed (#320): 8 to 12 and 7 to 11 (worked out). Before #257, 3 and 2 | 5 to 7 |

The range of the last row is the one proposed before, 0.4 to 0.7 of the cost from
three tanks, restated per tank. The designed rule would put a maxed design at or
above its top. Whether that is too slow is not known: part of the pay is then in
the parts kept, as the design says. E1 and the play test are to say it; no value
is proposed.

## Proposals

Asked about the four in iris's chat, 2026-12-31, the owner answered: "si a
tutto, ma la cadenza del cannone non ne sono sicuro". So **P1, P2 and P3 are
approved and P4 is open**. P2 is applied (#256) and P3 too (#257). P1 is
designed (#255, nora-game-designer) and not built (#320).

**P1 was confirmed with one addition** (`direction.md`, 2026-12-31, "After a
core kill"): what a core kill leaves is scrap, and also unlocks. The same day the
owner limited the unlock to one block for each core kill, picked by the player
("A core kill unlocks one block").

**On P4,** the shell is in the game (#254), the owner has tried it
(`direction.md`, 2027-01-01) and the matrix has been run with it (#344). On
direct hits it changes little: against robots the cannon still takes 1.6 to 2.7
times as long as the gun, above the 0.8 to 1.25 proposed below. P4 would bring
that to about 1.0 to 1.6 (worked out). What the blast adds, on a miss, beside the
target and on buildings, is not in the duels. My recommendation is to ask after
#337: a wide hole in brick may be the named job the cannon wins, and then its
rate need not change. Until then a salvaged cannon costs speed while it still
kills robots more slowly than the gun, so expect it to be mounted less.

| # | Proposal | Effect (worked out) | Where | Owner |
|---|---|---|---|---|
| P1 | A module is salvage whole only if it came off while the core still stood; what a core kill leaves is scrap | parts are earned by shooting them off: the joint gives turret and cannon, the core gives scrap. It needs the joint to be readable | code, and the core readout | approved |
| P2 | `heavy_cannon.cube_mass` 1.25 → 10, so a cannon weighs 120 kg | one salvaged cannon takes the vehicle from 14 to 11.5 m/s, two to 9; on the tank, one takes it from 7 to 6.8, two to 5.7. The shipped tanks got heavier and kept their speed. A disarmed enemy's charge did not change: it has no cannon left | data | applied, #256 |
| P3 | Upgrade costs 12 and 24 → 24 and 48 | a maxed design takes five siege tanks (vehicle) and four (tank) instead of three and two; the wheel price, 12 by #164 because a level 2 cost that, stays 12 until a play test | code | applied, #257 |
| P4 | `heavy_cannon.fire_interval` 1.5 → 0.9, after P2 | the cannon over gun ratio goes to about 1.0 to 1.6. Enemy attacks do not use this field, so their pressure is unchanged | data | open |

## Test plan

| # | Test | How | Passes when |
|---|---|---|---|
| T1 | The matrix after any change of module data or damage rules | run `balance_matrix.gd`, compare with `results.md` | every changed number is expected |
| T2 | Column cuts | `test_cubes_split.gd`, above | each weapon stays in its band (`cube-structures-plan-1b.md`, D11) |
| T3 | Loadouts in a fight | the bot of `evidence/opening-145/`, extended to take a loadout, several seeds | no loadout wins faster than every other on every seed |
| T4 | Play test, by pip-playtester or the owner | ask: did a mount ever cost you something you wanted? did you ever aim at something other than the core, and did you find the turret ring? which of vehicle and tank, and why? | the answers are recorded on the issue |

T3 needs the bot extended: today it takes only the vehicle or the tank.
Progression and resources have their own plan, with the tests from T5:
[`progression-measurement-plan.md`](progression-measurement-plan.md).

## What this matrix does not measure

Movement, aim error, shells that miss and burst beside (6.5 damage at 1 m from
the vehicle's side, `evidence/explosive-shell.md`), arcs during a fight, two
enemies at once, loadouts placed differently (the script picks one place for each
mounted module), and the debug hangar, where nothing is scarce.
