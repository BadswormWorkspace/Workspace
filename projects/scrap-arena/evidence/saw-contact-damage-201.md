# Limbs, balance and cutting times (#201)

What `docs/scrap-arena/saw-contact-damage-design.md` takes from the models and
the data. Nothing was run in the game: no machine with legs is in it yet.

Command, from the repository root:

```
python projects/scrap-arena/evidence/saw-contact-damage-201/limbs.py
```

- **Balance:** the centre of mass of what is left, against the convex outline
  of the ground cells of the legs left. The masses are the planned ones
  (`bases-into-game-plan.md`, D4; `mech-m31-design.md`). The spider walker has
  none planned, so its body takes the cabin's: its margins are an estimate.
  Of its combinations without three legs, only those that fall are printed.
- **Slices:** the cubes in each slice across a limb, from its layout.
- **Times:** lower bounds, every hit on target and the damage normal. The
  saw's 10 damage every 0.1 s, and the limbs' 60 and 30, are the design's first
  values. The way to a core counts the armour cube in front and seven of the
  core's eight cubes, which destroy it.

Output, on the layouts at `16b466e`:

```
m04: legs l, r
  without nothing                  centre x +0.00 z +0.07  margin +0.93 m  stands
  without l                        centre x +0.10 z +0.04  margin -0.40 m  FALLS
  without r                        centre x -0.10 z +0.04  margin -0.40 m  FALLS
  m04_thigh_l        cubes  3  cubes in each slice across y: [2, 1]
  m04_shin_l         cubes  4  cubes in each slice across y: [1, 2, 1]
  m04_thigh_r        cubes  3  cubes in each slice across y: [2, 1]
  m04_shin_r         cubes  4  cubes in each slice across y: [1, 2, 1]

m31: legs l, r
  without nothing                  centre x +0.16 z -0.13  margin +0.87 m  stands
  without l                        centre x +0.26 z -0.14  margin -0.24 m  FALLS
  without r                        centre x +0.08 z -0.14  margin -0.58 m  FALLS
  m31_thigh_l        cubes  3  cubes in each slice across y: [2, 1]
  m31_shin_l         cubes  7  cubes in each slice across y: [2, 4, 1]
  m31_upperarm_l     cubes  3  cubes in each slice across y: [1, 2]
  m31_forearm_l      cubes  4  cubes in each slice across z: [1, 1, 1, 1]
  m31_thigh_r        cubes  3  cubes in each slice across y: [2, 1]
  m31_shin_r         cubes  7  cubes in each slice across y: [2, 4, 1]
  m31_upperarm_r     cubes  3  cubes in each slice across y: [1, 2]
  m31_forearm_r      cubes  4  cubes in each slice across z: [1, 1, 1, 1]

spider_walker: legs front_l, front_r, mid_l, mid_r, rear_l, rear_r
  without nothing                  centre x +0.00 z -0.05  margin +2.95 m  stands
  without front_l                  centre x +0.09 z +0.04  margin +1.77 m  stands
  without front_r                  centre x -0.08 z -0.14  margin +1.86 m  stands
  without mid_l                    centre x +0.13 z -0.05  margin +2.87 m  stands
  without mid_r                    centre x -0.12 z -0.05  margin +2.88 m  stands
  without rear_l                   centre x +0.09 z -0.14  margin +1.86 m  stands
  without rear_r                   centre x -0.08 z +0.04  margin +1.76 m  stands
  without front_l + front_r        centre x +0.00 z -0.05  margin +1.65 m  stands
  without front_l + mid_l          centre x +0.23 z +0.04  margin +0.72 m  stands
  without front_l + mid_r          centre x -0.04 z +0.04  margin +1.72 m  stands
  without front_l + rear_l         centre x +0.19 z -0.05  margin +1.73 m  stands
  without front_l + rear_r         centre x +0.00 z +0.13  margin +0.63 m  stands
  without front_r + mid_l          centre x +0.05 z -0.15  margin +1.81 m  stands
  without front_r + mid_r          centre x -0.22 z -0.15  margin +0.80 m  stands
  without front_r + rear_l         centre x +0.00 z -0.24  margin +0.74 m  stands
  without front_r + rear_r         centre x -0.18 z -0.05  margin +1.72 m  stands
  without mid_l + mid_r            centre x +0.00 z -0.06  margin +2.94 m  stands
  without mid_l + rear_l           centre x +0.23 z -0.15  margin +0.80 m  stands
  without mid_l + rear_r           centre x +0.05 z +0.04  margin +1.71 m  stands
  without mid_r + rear_l           centre x -0.04 z -0.15  margin +1.82 m  stands
  without mid_r + rear_r           centre x -0.22 z +0.04  margin +0.72 m  stands
  without rear_l + rear_r          centre x +0.00 z -0.05  margin +1.65 m  stands
  without front_l + mid_l + rear_l centre x +0.34 z -0.06  margin -2.16 m  FALLS
  without front_l + mid_l + rear_r centre x +0.14 z +0.14  margin -0.39 m  FALLS
  without front_l + mid_r + rear_r centre x -0.14 z +0.14  margin -0.40 m  FALLS
  without front_r + mid_l + rear_l centre x +0.14 z -0.25  margin -0.29 m  FALLS
  without front_r + mid_r + rear_l centre x -0.14 z -0.25  margin -0.29 m  FALLS
  without front_r + mid_r + rear_r centre x -0.33 z -0.06  margin -2.17 m  FALLS
  spider_leg_front   cubes 12  cubes in each slice across x: [3, 4, 3, 2]
  spider_leg_mid     cubes 16  cubes in each slice across x: [8, 2, 4, 2]
  spider_leg_rear    cubes 12  cubes in each slice across x: [3, 4, 3, 2]

Seconds from the first hit to the last, every hit on target, damage normal
  leg, slice of one cube      60.00  saw  6 hits 0.5 s   gun  6 hits 1.0 s   cannon  2 hits 1.5 s
  leg, slice of two cubes    120.00  saw 12 hits 1.1 s   gun 12 hits 2.2 s   cannon  3 hits 3.0 s
  arm, slice of one cube      30.00  saw  3 hits 0.2 s   gun  3 hits 0.4 s   cannon  1 hits 0.0 s
  steel_column                40.00  saw  4 hits 0.3 s   gun  4 hits 0.6 s   cannon  1 hits 0.0 s
  concrete_pillar            100.00  saw 10 hits 0.9 s   gun 10 hits 1.8 s   cannon  3 hits 3.0 s
  water_tower_leg            160.00  saw 16 hits 1.5 s   gun 16 hits 3.0 s   cannon  4 hits 4.5 s
  M31's core from the front   76.25  saw  8 hits 0.7 s   gun  8 hits 1.4 s   cannon  2 hits 1.5 s
  M04's core from the front   77.50  saw  8 hits 0.7 s   gun  8 hits 1.4 s   cannon  2 hits 1.5 s
```
