# Scrap Arena: realistic top speeds

Status: approved by the owner on 2026-12-28 ("procedi"), short design. When it
was approved, it came first of three pieces of work the owner ordered: speeds,
then the proving city (`proving-city-design.md`), then the technological and
electrical materials. Since 2026-12-29 speeds come after cube structures, the
damage kinds, chains on cubes and the ammunition, by the owner's order of
2026-12-29, which `projects/scrap-arena/direction.md` records under "The code
order" (pull request #40, merged on 2026-12-29).

## Intent

The owner, on seeing the city's size question: "dobbiamo aumentare la velocita'
massima. cerca le velocita' realistiche". Today wheels top out at 14 m/s
(`data/modules/wheel.tres`, about 50 km/h) and tracks at 7 m/s
(`data/modules/track.tres`, about 25 km/h). That is too slow to test speed, and
too slow for the 1 km city. Asked about acceleration, the owner chose "Più
rapida del vero": real top speeds, reached in a few seconds so the game stays
lively.

## Goals

**Top speeds, from the real vehicles each machine resembles.** These were
researched on 2026-12-28; the sources are listed at the end.

| Machine | Resembles | Real top speed | Game top speed |
|---|---|---|---|
| Vehicle (armoured 4x4) | HMMWV, M-ATV | 89–113 km/h | 105 km/h (29.2 m/s) |
| Tank | Leopard 2, M1 Abrams | 67–72 km/h road; 31–40 km/h reverse | 70 km/h (19.4 m/s); reverse 35 km/h |
| Siege tank (enemy) | an older, heavier tank | | 50 km/h (13.9 m/s) |
| R03 (light raider) | desert buggies; trophy trucks reach 220–250 km/h | | 140 km/h (38.9 m/s) |
| R07 (6x6 truck) | Oshkosh MTVR, Kia KMTV | 85–110 km/h | 100 km/h (27.8 m/s) |
| M04 (biped walker) | no real vehicle | | 30 km/h (8.3 m/s), to be judged in play |

R03, R07 and M04 are not in the game yet. Their values are recorded here so the
later game-side plans use them.

**Acceleration faster than real.** The owner chose this over real figures,
under which a loaded HMMWV takes 26 s from 0 to 80 km/h. *Agent's call,
tuned in play:* wheeled machines reach top speed in about 6 s, tracked ones in
about 8 s, and the walker in about 2 s.

**The game stays controllable and fair at those speeds:**
- **No tunnelling.** At 30–40 m/s a robot must never pass through a wall, a
  thin prop or another robot. Fast bodies use Jolt's continuous collision
  where it is needed.
- **Steering stays stable.** At speed the steering angle narrows with speed
  (agent's call), so a full turn at 105 km/h does not flip the vehicle or
  spin it. At low speed it is as today.
- **Ramming follows speed.** `RamRule` already scales damage with closing
  speed, so a ram at 105 km/h hits about twice as hard as one at 50. That is
  intended: speed is a weapon. The rammer's own share (`SELF_SHARE`) keeps it
  costly. The owner judges the numbers in play; this design retunes nothing up
  front.
- **The camera keeps up.** The third-person rig follows at the new speeds
  without lagging behind or clipping into buildings. A small widening of the
  view at speed is the agent's call.
- **Enemies cope.** Siege tanks drive at their new speed, and their look-ahead
  and turning still keep them out of walls.

## Non-goals

- **Projectile speeds stay as they are** (70 and 90 m/s). Slow, visible shots
  are part of the game's readable combat, and they stay faster than every
  machine.
- **No gears, engine sound or fuel.**
- **R03, R07 and M04 are not made drivable here.** That is the game side of
  the bases, in later plans.

## Anti-goals

- **Speed that only shows on paper:** top speed reached too late, or a vehicle
  that cannot hold a straight line.
- **New ways to break the world:** a robot that passes through things, gets
  launched, or gets stuck at speed.

## Approaches

- **Data only:** change `top_speed` in the module data and nothing else. This
  is the cheapest, but it leaves tunnelling, steering and the camera as they
  are, and the anti-goals would happen. Rejected.
- **Data plus the handling, collision and camera fixes speed needs.** This is
  the chosen approach (the agent's call, as the only one that meets the goals).
  It touches `car_handling.gd`, the module data, the robot body's collision
  settings, the camera rig and the enemy driving.
- **A full vehicle simulation** (engine curve, gears, tyre grip). That is more
  than the owner asked for. Rejected.

## Constraints

- **Order.** It is built after the chains plan (`docs/scrap-arena/chains-plan.md`),
  which changes `player_robot.gd` (`_ram`) and the robot code at the same
  time. The owner ordered this on 2026-12-28.
- **Engine.** Godot 4.8, GDScript, Jolt.
- **Tests.** Tests that assume today's speeds or timings are updated to the new
  values. None is disabled.
- **Proof.** It is checked with the driven fight bench (`--bench-drive`) and the
  district's ram scenarios. The p95 frame time must stay under 16.7 ms.

## Left to the builder

- the exact acceleration figures and the steering curve, within the goals;
- where continuous collision is switched on;
- the camera's numbers;
- how tests are retimed.

## Sources

- Global Military, fastest main battle tanks: https://www.globalmilitary.net/rankings/fastest-tanks/
- auto motor und sport, tanks in reverse: https://www.auto-motor-und-sport.de/verkehr/rueckzug-im-kampfpanzer-das-sind-die-schnellsten-rueckwaertsfahrer/
- Army Recognition, M1A2 SEPv3 and Leopard 2A8: https://www.armyrecognition.com/focus-analysis-conflicts/army/analysis-defense-and-security-industry/u-s-m1a2-sepv3-vs-leopard-2a8-tanks-comparison-shows-how-us-and-nato-tanks-differ-in-modern-warfare
- AM General HMMWV specifications: https://ia802504.us.archive.org/23/items/0000-00-00-00-us-military-vehicle-manuals-unclassified-and-or-declassified/AM%20General%20HMMWV%20Specifications%20%26%20Performance%20Data_483423.pdf
- Global Military, HMMWV and M-ATV: https://www.globalmilitary.net/compare/vehicles/m-atv-vs-hmmwv
- Wikipedia, trophy truck: https://en.wikipedia.org/wiki/Trophy_truck
- Las Vegas Sun, inside a trophy truck: https://lasvegassun.com/news/2014/jun/22/look-inside-trophy-truck/
- Oshkosh Defense, MTVR: https://oshkoshdefense.com/vehicles/medium-tactical-vehicles/mtvr/
- Kia, 6x6 cargo truck: https://special.kia.com/en/kia/subpage/models-new5/Cargo-Truck.do
