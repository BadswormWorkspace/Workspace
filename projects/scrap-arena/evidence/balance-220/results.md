## modules

| id | kind | base | cubes | cube HP | HP | mass | HP/mass | special |
|---|---|---|---|---|---|---|---|---|
| core | CORE | yes | 8 | 10 | 80 | 10 | 8.0 |  |
| engine_deck | STRUCTURE | yes | 26 | 5 | 130 | 26 | 5.0 |  |
| glacis | STRUCTURE |  | 16 | 8.75 | 140 | 28 | 5.0 | shields |
| heavy_cannon | WEAPON |  | 12 | 60 | 720 | 120 | 6.0 |  |
| hull | STRUCTURE | yes | 112 | 6.25 | 700 | 126 | 5.6 |  |
| track | LOCOMOTION | yes | 48 | 30 | 1440 | 42 | 34.3 |  |
| turret | STRUCTURE |  | 66 | 7.5 | 495 | 82.5 | 6.0 |  |
| turret_ring | JOINT |  | 12 | 11.25 | 135 | 18 | 7.5 |  |
| vehicle_cabin | STRUCTURE | yes | 48 | 7.5 | 360 | 60 | 6.0 |  |
| vehicle_chassis | STRUCTURE | yes | 160 | 6.25 | 1000 | 180 | 5.6 |  |
| vehicle_gun | WEAPON |  | 12 | 60 | 720 | 7.5 | 96.0 |  |
| vehicle_ram | STRUCTURE |  | 12 | 8.75 | 105 | 21 | 5.0 | ram, shields |
| vehicle_turret | JOINT |  | 16 | 11.25 | 180 | 24 | 7.5 |  |
| wheel | LOCOMOTION | yes | 5 | 30 | 150 | 4.38 | 34.3 |  |

## weapons

| id | level | damage | of it blast | blast m | interval s | DPS | DPS paired | arc deg | pitch deg | shot m/s |
|---|---|---|---|---|---|---|---|---|---|---|
| heavy_cannon | 1 | 45 | 22.5 | 2 | 1.5 | 30.0 | 36.0 | 16 | -10..20 | 90 |
| heavy_cannon | 2 | 54 | 27 | 2 | 1.5 | 36.0 | 43.2 | 16 | -10..20 | 90 |
| heavy_cannon | 3 | 63 | 31.5 | 2 | 1.5 | 42.0 | 50.4 | 16 | -10..20 | 90 |
| vehicle_gun | 1 | 10 | 0 | 0 | 0.2 | 50.0 | 60.0 | 120 | -30..85 | 70 |
| vehicle_gun | 2 | 12 | 0 | 0 | 0.2 | 60.0 | 72.0 | 120 | -30..85 | 70 |
| vehicle_gun | 3 | 14 | 0 | 0 | 0.2 | 70.0 | 84.0 | 120 | -30..85 | 70 |

## loadouts

| loadout | modules | mass | thrust | thrust - mass | top m/s | accel m/s2 | handling | DPS | HP | core HP |
|---|---|---|---|---|---|---|---|---|---|---|
| vehicle | 10 | 320 | 360 | 40 | 14.0 | 7.0 | CAR | 50.0 | 3045 | 80 |
| tank | 9 | 494.5 | 600 | 105.5 | 7.0 | 12.0 | TRACKS | 30.0 | 5280 | 80 |
| leader | 9 | 494.5 | 840 | 345.5 | 7.0 | 12.0 | TRACKS | 42.0 | 7920 | 120 |
| vehicle+cannon | 11 | 440 | 360 | -80 | 11.5 | 5.7 | CAR | 96.0 | 3765 | 80 |
| vehicle+2 cannons | 12 | 560 | 360 | -200 | 9.0 | 4.5 | CAR | 132.0 | 4485 | 80 |
| vehicle+glacis | 11 | 348 | 360 | 12 | 14.0 | 7.0 | CAR | 50.0 | 3185 | 80 |
| vehicle+track | 11 | 362 | 660 | 298 | 7.0 | 12.0 | TRACKS | 50.0 | 4485 | 80 |
| vehicle+hull | 11 | 446 | 360 | -86 | 11.3 | 5.7 | CAR | 50.0 | 3745 | 80 |
| tank+cannon | 10 | 614.5 | 600 | -14.5 | 6.8 | 11.7 | TRACKS | 72.0 | 6000 | 80 |
| tank+2 cannons | 11 | 734.5 | 600 | -134.5 | 5.7 | 9.8 | TRACKS | 108.0 | 6720 | 80 |
| tank+glacis | 10 | 522.5 | 600 | 77.5 | 7.0 | 12.0 | TRACKS | 30.0 | 5420 | 80 |
| vehicle L3 | 10 | 320 | 504 | 184 | 14.0 | 7.0 | CAR | 70.0 | 4567.5 | 120 |
| tank L3 | 9 | 494.5 | 840 | 345.5 | 7.0 | 12.0 | TRACKS | 42.0 | 7920 | 120 |
| vehicle+cannon L3 | 11 | 440 | 504 | 64 | 14.0 | 7.0 | CAR | 134.4 | 5647.5 | 120 |
| vehicle+2 cannons L3 | 12 | 560 | 504 | -56 | 12.6 | 6.3 | CAR | 184.8 | 6727.5 | 120 |
| vehicle+glacis L3 | 11 | 348 | 504 | 156 | 14.0 | 7.0 | CAR | 70.0 | 4777.5 | 120 |
| vehicle+track L3 | 11 | 362 | 924 | 562 | 7.0 | 12.0 | TRACKS | 70.0 | 6727.5 | 120 |
| vehicle+hull L3 | 11 | 446 | 504 | 58 | 14.0 | 7.0 | CAR | 70.0 | 5617.5 | 120 |
| tank+cannon L3 | 10 | 614.5 | 840 | 225.5 | 7.0 | 12.0 | TRACKS | 100.8 | 9000 | 120 |
| tank+2 cannons L3 | 11 | 734.5 | 840 | 105.5 | 7.0 | 12.0 | TRACKS | 151.2 | 10080 | 120 |
| tank+glacis L3 | 10 | 522.5 | 840 | 317.5 | 7.0 | 12.0 | TRACKS | 42.0 | 8130 | 120 |

## links and bonuses

- **vehicle**: wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram -> vehicle_chassis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun; vehicle_gun (on joint) -> vehicle_turret
- **tank**: track [shielded] -> glacis, hull, engine_deck; track [shielded] -> hull, glacis, engine_deck; hull [shielded] -> track, glacis, engine_deck, core, turret_ring, track; glacis -> track, hull, track; engine_deck -> hull, track, turret_ring, track; core -> hull, turret_ring; turret_ring -> turret, hull, core, engine_deck; turret (on joint) -> turret_ring, heavy_cannon; heavy_cannon (on joint) -> turret
- **leader**: track [shielded] -> glacis, hull, engine_deck; track [shielded] -> hull, glacis, engine_deck; hull [shielded] -> track, glacis, engine_deck, core, turret_ring, track; glacis -> track, hull, track; engine_deck -> hull, track, turret_ring, track; core -> hull, turret_ring; turret_ring -> turret, hull, core, engine_deck; turret (on joint) -> turret_ring, heavy_cannon; heavy_cannon (on joint) -> turret
- **vehicle+cannon**: wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram -> vehicle_chassis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun, heavy_cannon; vehicle_gun (on joint) [paired] -> vehicle_turret, heavy_cannon; heavy_cannon (on joint) [paired] -> vehicle_gun, vehicle_turret
- **vehicle+2 cannons**: wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram -> vehicle_chassis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun, heavy_cannon, heavy_cannon; vehicle_gun (on joint) [paired] -> vehicle_turret, heavy_cannon; heavy_cannon (on joint) [paired] -> vehicle_gun, vehicle_turret, heavy_cannon; heavy_cannon (on joint) [paired] -> heavy_cannon, vehicle_turret
- **vehicle+glacis**: wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram [shielded] -> vehicle_chassis, glacis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun; vehicle_gun (on joint) -> vehicle_turret; glacis [shielded] -> vehicle_ram
- **vehicle+track**: wheel -> track, vehicle_chassis; wheel -> track, vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> track, wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram -> track, vehicle_chassis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun; vehicle_gun (on joint) -> vehicle_turret; track [shielded] -> wheel, vehicle_ram, vehicle_chassis, wheel
- **vehicle+hull**: wheel -> hull, vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; wheel -> vehicle_chassis; vehicle_chassis [shielded] -> hull, wheel, vehicle_ram, wheel, vehicle_cabin, core, wheel, wheel; vehicle_ram -> hull, vehicle_chassis; vehicle_cabin -> vehicle_chassis, vehicle_turret, core; core -> vehicle_chassis, vehicle_cabin; vehicle_turret -> vehicle_cabin, vehicle_gun; vehicle_gun (on joint) -> vehicle_turret; hull [shielded] -> vehicle_ram, vehicle_chassis, wheel
- **tank+cannon**: track [shielded] -> glacis, hull, engine_deck; track [shielded] -> hull, glacis, engine_deck; hull [shielded] -> track, glacis, engine_deck, core, turret_ring, track; glacis -> track, hull, track; engine_deck -> hull, track, turret_ring, track; core -> hull, turret_ring; turret_ring -> turret, hull, core, engine_deck; turret (on joint) -> turret_ring, heavy_cannon; heavy_cannon (on joint) [paired] -> heavy_cannon, turret; heavy_cannon (on joint) [paired] -> heavy_cannon
- **tank+2 cannons**: track [shielded] -> glacis, hull, engine_deck; track [shielded] -> hull, glacis, engine_deck; hull [shielded] -> track, glacis, engine_deck, core, turret_ring, track; glacis -> track, hull, track; engine_deck -> hull, track, turret_ring, track; core -> hull, turret_ring; turret_ring -> turret, hull, core, engine_deck; turret (on joint) -> turret_ring, heavy_cannon; heavy_cannon (on joint) [paired] -> heavy_cannon, turret; heavy_cannon (on joint) [paired] -> heavy_cannon, heavy_cannon; heavy_cannon (on joint) [paired] -> heavy_cannon
- **tank+glacis**: track [shielded] -> glacis, hull, engine_deck; track [shielded] -> hull, glacis, glacis, engine_deck; hull [shielded] -> track, glacis, engine_deck, core, turret_ring, track; glacis [shielded] -> track, hull, glacis, track; engine_deck -> hull, track, turret_ring, track; core -> hull, turret_ring; turret_ring -> turret, hull, core, engine_deck; turret (on joint) -> turret_ring, heavy_cannon; heavy_cannon (on joint) -> turret; glacis [shielded] -> glacis, track

## shots to destroy the core, aimed at the core (seconds of steady fire)

| target | side | gun L1 | gun L3 | cannon L1 | cannon L3 |
|---|---|---|---|---|---|
| vehicle | front | 29 (5.6 s) | 23 (4.4 s) | 11 (15.0 s) | 6 (7.5 s) |
| vehicle | side | 15 (2.8 s) | 11 (2.0 s) | 4 (4.5 s) | 4 (4.5 s) |
| vehicle | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| tank | front | 29 (5.6 s) | 24 (4.6 s) | 9 (12.0 s) | 7 (9.0 s) |
| tank | side | 31 (6.0 s) | 23 (4.4 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank | rear | 19 (3.6 s) | 15 (2.8 s) | 6 (7.5 s) | 6 (7.5 s) |
| leader | front | 45 (8.8 s) | 33 (6.4 s) | 13 (18.0 s) | 11 (15.0 s) |
| leader | side | 47 (9.2 s) | 33 (6.4 s) | 13 (18.0 s) | 9 (12.0 s) |
| leader | rear | 30 (5.8 s) | 23 (4.4 s) | 9 (12.0 s) | 6 (7.5 s) |
| vehicle+cannon | front | 29 (5.6 s) | 23 (4.4 s) | 11 (15.0 s) | 6 (7.5 s) |
| vehicle+cannon | side | 15 (2.8 s) | 11 (2.0 s) | 4 (4.5 s) | 4 (4.5 s) |
| vehicle+cannon | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| vehicle+2 cannons | front | 29 (5.6 s) | 23 (4.4 s) | 11 (15.0 s) | 6 (7.5 s) |
| vehicle+2 cannons | side | 15 (2.8 s) | 11 (2.0 s) | 4 (4.5 s) | 4 (4.5 s) |
| vehicle+2 cannons | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| vehicle+glacis | front | 35 (6.8 s) | 27 (5.2 s) | 10 (13.5 s) | 8 (10.5 s) |
| vehicle+glacis | side | 15 (2.8 s) | 11 (2.0 s) | 4 (4.5 s) | 4 (4.5 s) |
| vehicle+glacis | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| vehicle+track | front | 29 (5.6 s) | 23 (4.4 s) | 11 (15.0 s) | 6 (7.5 s) |
| vehicle+track | side | 31 (6.0 s) | 23 (4.4 s) | 9 (12.0 s) | 7 (9.0 s) |
| vehicle+track | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| vehicle+hull | front | 29 (5.6 s) | 23 (4.4 s) | 11 (15.0 s) | 6 (7.5 s) |
| vehicle+hull | side | 29 (5.6 s) | 22 (4.2 s) | 11 (15.0 s) | 9 (12.0 s) |
| vehicle+hull | rear | 27 (5.2 s) | 19 (3.6 s) | 7 (9.0 s) | 7 (9.0 s) |
| tank+cannon | front | 29 (5.6 s) | 25 (4.8 s) | 9 (12.0 s) | 8 (10.5 s) |
| tank+cannon | side | 31 (6.0 s) | 23 (4.4 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank+cannon | rear | 19 (3.6 s) | 15 (2.8 s) | 6 (7.5 s) | 6 (7.5 s) |
| tank+2 cannons | front | 89 (17.6 s) | 69 (13.6 s) | 17 (24.0 s) | 14 (19.5 s) |
| tank+2 cannons | side | 31 (6.0 s) | 23 (4.4 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank+2 cannons | rear | 19 (3.6 s) | 15 (2.8 s) | 6 (7.5 s) | 6 (7.5 s) |
| tank+glacis | front | 34 (6.6 s) | 26 (5.0 s) | 12 (16.5 s) | 8 (10.5 s) |
| tank+glacis | side | 31 (6.0 s) | 23 (4.4 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank+glacis | rear | 19 (3.6 s) | 15 (2.8 s) | 6 (7.5 s) | 6 (7.5 s) |
| vehicle L3 | front | 43 (8.4 s) | 31 (6.0 s) | 11 (15.0 s) | 11 (15.0 s) |
| vehicle L3 | side | 22 (4.2 s) | 15 (2.8 s) | 6 (7.5 s) | 5 (6.0 s) |
| vehicle L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| tank L3 | front | 45 (8.8 s) | 33 (6.4 s) | 13 (18.0 s) | 11 (15.0 s) |
| tank L3 | side | 47 (9.2 s) | 33 (6.4 s) | 13 (18.0 s) | 9 (12.0 s) |
| tank L3 | rear | 30 (5.8 s) | 23 (4.4 s) | 9 (12.0 s) | 6 (7.5 s) |
| vehicle+cannon L3 | front | 43 (8.4 s) | 31 (6.0 s) | 11 (15.0 s) | 11 (15.0 s) |
| vehicle+cannon L3 | side | 22 (4.2 s) | 15 (2.8 s) | 6 (7.5 s) | 5 (6.0 s) |
| vehicle+cannon L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| vehicle+2 cannons L3 | front | 43 (8.4 s) | 31 (6.0 s) | 11 (15.0 s) | 11 (15.0 s) |
| vehicle+2 cannons L3 | side | 22 (4.2 s) | 15 (2.8 s) | 6 (7.5 s) | 5 (6.0 s) |
| vehicle+2 cannons L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| vehicle+glacis L3 | front | 51 (10.0 s) | 37 (7.2 s) | 12 (16.5 s) | 13 (18.0 s) |
| vehicle+glacis L3 | side | 22 (4.2 s) | 15 (2.8 s) | 6 (7.5 s) | 5 (6.0 s) |
| vehicle+glacis L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| vehicle+track L3 | front | 43 (8.4 s) | 31 (6.0 s) | 11 (15.0 s) | 11 (15.0 s) |
| vehicle+track L3 | side | 46 (9.0 s) | 33 (6.4 s) | 11 (15.0 s) | 9 (12.0 s) |
| vehicle+track L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| vehicle+hull L3 | front | 43 (8.4 s) | 31 (6.0 s) | 11 (15.0 s) | 11 (15.0 s) |
| vehicle+hull L3 | side | 42 (8.2 s) | 31 (6.0 s) | 13 (18.0 s) | 11 (15.0 s) |
| vehicle+hull L3 | rear | 38 (7.4 s) | 27 (5.2 s) | 10 (13.5 s) | 9 (12.0 s) |
| tank+cannon L3 | front | 45 (8.8 s) | 33 (6.4 s) | 14 (19.5 s) | 10 (13.5 s) |
| tank+cannon L3 | side | 47 (9.2 s) | 33 (6.4 s) | 13 (18.0 s) | 9 (12.0 s) |
| tank+cannon L3 | rear | 30 (5.8 s) | 23 (4.4 s) | 9 (12.0 s) | 6 (7.5 s) |
| tank+2 cannons L3 | front | 135 (26.8 s) | 98 (19.4 s) | 34 (49.5 s) | 19 (27.0 s) |
| tank+2 cannons L3 | side | 47 (9.2 s) | 33 (6.4 s) | 13 (18.0 s) | 9 (12.0 s) |
| tank+2 cannons L3 | rear | 30 (5.8 s) | 23 (4.4 s) | 9 (12.0 s) | 6 (7.5 s) |
| tank+glacis L3 | front | 49 (9.6 s) | 37 (7.2 s) | 15 (21.0 s) | 10 (13.5 s) |
| tank+glacis L3 | side | 47 (9.2 s) | 33 (6.4 s) | 13 (18.0 s) | 9 (12.0 s) |
| tank+glacis L3 | rear | 30 (5.8 s) | 23 (4.4 s) | 9 (12.0 s) | 6 (7.5 s) |

## shots to silence every weapon, or to stop the robot, aimed at a module

| target | aim | side | gun L1 | gun L3 | cannon L1 | cannon L3 |
|---|---|---|---|---|---|---|
| vehicle | weapons | front | 60 (11.8 s) | 44 (8.6 s) | 14 (19.5 s) | 10 (13.5 s) |
| vehicle | weapons | side | 60 (11.8 s) | 46 (9.0 s) | 15 (21.0 s) | 10 (13.5 s) |
| vehicle | weapons | rear | 60 (11.8 s) | 44 (8.6 s) | 14 (19.5 s) | 10 (13.5 s) |
| vehicle | joint | front | 17 (3.2 s) whole: vehicle_gun | 13 (2.4 s) whole: vehicle_gun | 5 (6.0 s) whole: vehicle_gun | 4 (4.5 s) whole: vehicle_gun |
| vehicle | joint | side | 17 (3.2 s) whole: vehicle_gun | 13 (2.4 s) whole: vehicle_gun | 5 (6.0 s) whole: vehicle_gun | 5 (6.0 s) whole: vehicle_gun |
| vehicle | joint | rear | 17 (3.2 s) whole: vehicle_gun | 13 (2.4 s) whole: vehicle_gun | 5 (6.0 s) whole: vehicle_gun | 4 (4.5 s) whole: vehicle_gun |
| vehicle | locomotion | front | 24 (4.6 s) | 18 (3.4 s) | 8 (10.5 s) | 7 (9.0 s) |
| vehicle | locomotion | side | 16 (3.0 s) | 14 (2.6 s) | 6 (7.5 s) | 6 (7.5 s) |
| vehicle | locomotion | rear | 22 (4.2 s) | 16 (3.0 s) | 6 (7.5 s) | 6 (7.5 s) |
| tank | weapons | front | 60 (11.8 s) | 44 (8.6 s) | 14 (19.5 s) | 10 (13.5 s) |
| tank | weapons | side | 60 (11.8 s) | 46 (9.0 s) | 15 (21.0 s) | 10 (13.5 s) |
| tank | weapons | rear | 70 (13.8 s) | 51 (10.0 s) | 18 (25.5 s) | 14 (19.5 s) |
| tank | joint | front | 14 (2.6 s) whole: turret, heavy_cannon | 10 (1.8 s) whole: turret, heavy_cannon | 5 (6.0 s) whole: turret, heavy_cannon | 3 (3.0 s) whole: turret, heavy_cannon |
| tank | joint | side | 14 (2.6 s) whole: turret, heavy_cannon | 10 (1.8 s) whole: turret, heavy_cannon | 4 (4.5 s) whole: turret, heavy_cannon | 3 (3.0 s) whole: turret, heavy_cannon |
| tank | joint | rear | 20 (3.8 s) whole: turret, heavy_cannon | 16 (3.0 s) whole: turret, heavy_cannon | 6 (7.5 s) whole: turret, heavy_cannon | 7 (9.0 s) whole: turret, heavy_cannon |
| tank | locomotion | front | 32 (6.2 s) | 24 (4.6 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank | locomotion | side | 197 (39.2 s) | 149 (29.6 s) | 54 (79.5 s) | 30 (43.5 s) (core) |
| tank | locomotion | rear | 32 (6.2 s) | 24 (4.6 s) | 8 (10.5 s) | 8 (10.5 s) |
| leader | weapons | front | 90 (17.8 s) | 66 (13.0 s) | 20 (28.5 s) | 16 (22.5 s) |
| leader | weapons | side | 90 (17.8 s) | 66 (13.0 s) | 20 (28.5 s) | 16 (22.5 s) |
| leader | weapons | rear | 104 (20.6 s) | 75 (14.8 s) | 26 (37.5 s) | 21 (30.0 s) |
| leader | joint | front | 20 (3.8 s) whole: turret, heavy_cannon | 14 (2.6 s) whole: turret, heavy_cannon | 5 (6.0 s) whole: turret, heavy_cannon | 5 (6.0 s) whole: turret, heavy_cannon |
| leader | joint | side | 20 (3.8 s) whole: turret, heavy_cannon | 14 (2.6 s) whole: turret, heavy_cannon | 5 (6.0 s) whole: turret, heavy_cannon | 5 (6.0 s) whole: turret, heavy_cannon |
| leader | joint | rear | 30 (5.8 s) whole: turret, heavy_cannon | 22 (4.2 s) whole: turret, heavy_cannon | 9 (12.0 s) whole: turret, heavy_cannon | 8 (10.5 s) whole: turret, heavy_cannon |
| leader | locomotion | front | 48 (9.4 s) | 40 (7.8 s) | 16 (22.5 s) | 8 (10.5 s) |
| leader | locomotion | side | 291 (58.0 s) | 227 (45.2 s) | 90 (133.5 s) | 54 (79.5 s) |
| leader | locomotion | rear | 48 (9.4 s) | 40 (7.8 s) | 16 (22.5 s) | 8 (10.5 s) |
| tank+2 cannons | weapons | front | 180 (35.8 s) | 131 (26.0 s) | 41 (60.0 s) | 30 (43.5 s) |
| tank+2 cannons | weapons | side | 156 (31.0 s) | 121 (24.0 s) | 43 (63.0 s) | 26 (37.5 s) |
| tank+2 cannons | weapons | rear | 118 (23.4 s) | 88 (17.4 s) | 19 (27.0 s) | 15 (21.0 s) |
| tank+2 cannons | joint | front | 74 (14.6 s) whole: heavy_cannon, turret, heavy_cannon | 54 (10.6 s) whole: heavy_cannon, turret, heavy_cannon | 19 (27.0 s) whole: heavy_cannon, turret, heavy_cannon | 13 (18.0 s) whole: heavy_cannon, turret, heavy_cannon |
| tank+2 cannons | joint | side | 14 (2.6 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 10 (1.8 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 4 (4.5 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 3 (3.0 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon |
| tank+2 cannons | joint | rear | 20 (3.8 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 16 (3.0 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 6 (7.5 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon | 7 (9.0 s) whole: turret, heavy_cannon, heavy_cannon, heavy_cannon |
| tank+2 cannons | locomotion | front | 32 (6.2 s) | 24 (4.6 s) | 8 (10.5 s) | 8 (10.5 s) |
| tank+2 cannons | locomotion | side | 197 (39.2 s) | 149 (29.6 s) | 54 (79.5 s) | 30 (43.5 s) (core) |
| tank+2 cannons | locomotion | rear | 32 (6.2 s) | 24 (4.6 s) | 8 (10.5 s) | 8 (10.5 s) |
| vehicle+cannon | weapons | front | 120 (23.8 s) | 88 (17.4 s) | 28 (40.5 s) | 20 (28.5 s) |
| vehicle+cannon | weapons | side | 120 (23.8 s) | 89 (17.6 s) | 29 (42.0 s) | 20 (28.5 s) |
| vehicle+cannon | weapons | rear | 120 (23.8 s) | 87 (17.2 s) | 28 (40.5 s) | 20 (28.5 s) |
| vehicle+cannon | joint | front | 17 (3.2 s) whole: vehicle_gun, heavy_cannon | 13 (2.4 s) whole: vehicle_gun, heavy_cannon | 5 (6.0 s) whole: vehicle_gun, heavy_cannon | 5 (6.0 s) whole: vehicle_gun, heavy_cannon |
| vehicle+cannon | joint | side | 17 (3.2 s) whole: vehicle_gun, heavy_cannon | 13 (2.4 s) whole: vehicle_gun, heavy_cannon | 5 (6.0 s) whole: vehicle_gun, heavy_cannon | 4 (4.5 s) whole: vehicle_gun, heavy_cannon |
| vehicle+cannon | joint | rear | 17 (3.2 s) whole: vehicle_gun, heavy_cannon | 13 (2.4 s) whole: vehicle_gun, heavy_cannon | 5 (6.0 s) whole: vehicle_gun, heavy_cannon | 5 (6.0 s) whole: vehicle_gun, heavy_cannon |
| vehicle+cannon | locomotion | front | 24 (4.6 s) | 18 (3.4 s) | 8 (10.5 s) | 7 (9.0 s) |
| vehicle+cannon | locomotion | side | 16 (3.0 s) | 14 (2.6 s) | 6 (7.5 s) | 6 (7.5 s) |
| vehicle+cannon | locomotion | rear | 22 (4.2 s) | 16 (3.0 s) | 6 (7.5 s) | 6 (7.5 s) |

## salvage from a core kill (cannon L1 from the front)

| target | modules left whole | scrap if all are scrapped | scrap cubes on the floor |
|---|---|---|---|
| tank (front) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |
| tank (side) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |
| tank (rear) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |
| leader (front) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |
| leader (side) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |
| leader (rear) | track, glacis, hull, engine_deck, track, turret_ring, turret, heavy_cannon | 170 | 1 |

| design | modules | scrap to take every module to L3 |
|---|---|---|
| vehicle | 10 | 720 |
| tank | 9 | 648 |

## what one enemy deals while it attacks

| enemy | damage per shot | shots per attack | seconds per attack cycle | damage per second |
|---|---|---|---|---|
| siege_tank | 45 | 1 | 4.7 | 9.6 |
| tank_leader | 63 | 2 | 5 | 25.2 |
