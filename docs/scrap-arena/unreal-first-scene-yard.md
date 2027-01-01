# Scrap Arena in Unreal: the yard of the first scene

Issue #485, level and encounter designer (rex), 2027-01-02.
**A proposal, not a rule. A plan on paper: nothing was run, built or seen.**

It places the minute of `unreal-first-scene.md` (dante, PR #487, read at
`fd6d2fdd`) on the ground: where things stand, where the player goes, what the
camera holds. That page says what happens; this one changes none of it.

The starting point is the yard of the Unreal trial (`unreal-lab`, PR #471, read
at `59bc1b44`, not merged): flat ground, outer walls, the tank in the middle, the
building. Its plain blocks go, and a few pieces of the kit take their place.
Every place below is new or changed only where the table says so.

## The plan

Metres, on the trial's axes: **ahead** is up on the map (Unreal X), **right** is
right (Unreal Y). The tank is at 0, 0. One column is 2 m, one line 5 m. The far
wall, at ahead +80, is off the top of the map.

```
     |                                                 |
  40 |   BBBBBBBBBB                                    |
     |   BBBBBBBBBB                                    |
  30 |   BBBBBBBBBB                                    |
     |                                                 |
  20 |                                                 |
     |                                                 |
  10 |                                                 |
     |                                                 |
   0 |                        T                        |
     |              ::::             ::::              |
 -10 |               :::::         ::::: W             |
     |               P:::::::::::::::::  W             |
 -20 |                    :::::::::      W             |
     |                                                 |
 -30 |               P                                 |
     |                                                 |
 -40 |                    G       G                    |
     |               P                                 |
 -50 |                                                 |
     |                                                 |
 -60 |               P                                 |
     |                                                 |
 -70 |                        V                        |
     |                        c                        |
 -80 |=================================================|
       -50                     0                     +50
```

| Mark | What | Where (ahead, right) | Size | From |
|---|---|---|---|---|
| `V` | the player's vehicle with the cannon, facing ahead | -70, 0 | 3 m wide, 6.5 m long, 3.5 m high | trial, moved back 10 m |
| `c` | the camera at the start | about 7 m behind the vehicle, 6.7 m up | | trial |
| `T` | the tank, facing the player, turned 15° to the player's right | 0, 0 | 4 m wide, 7.5 m with its gun, 3 m high | trial |
| `:` | where to fire from (no mark on the ground) | 14 to 22 m from the tank, its near side | | new, computed |
| `G` | two concrete pillars, a gateway | -40, -8 and +8 | 1 × 4.5 × 1 m each | new |
| `P` | a row of single pillars | -60, -45, -30, -15, at right -18 | as above | new, for the trial's posts |
| `W` | three pieces of brick wall in a line | -20 to -8, at right +22 | 4 m each | new |
| `B` | the building, standing | 30 to 40, right -45 to -25 | 20 × 10 m, about 10 m high | trial |
| `\|` `=` | outer walls | right -50 and +50, ahead -80 and +80 | 3 m high | trial |

Gone from the trial's yard: the posts, the blocks the size of containers, the
far gate and the workshop's square. The lines painted every 10 m go with the new
ground.

## Where the player goes, and what the camera holds

Seconds are the aims of the scene's page, not measures.

| Seconds | The player | The camera holds |
|---|---|---|
| 0 to 10 | looks round at `V`, sets off | the vehicle from behind; ahead the two pillars with the tank small between them; the row of pillars on the left, the brick wall on the right, the building behind on the left |
| 10 to 25 | drives straight, through `G` | the tank grows; the pillars pass by and give the speed |
| 25 to 45 | fires from `:` at the ring under the turret | the tank in the middle against the ground, the turret coming off |
| 45 to 60 | drives to the part, within 2.5 m of it | the turret on the ground with its name, then the HUD's line |

The way is the straight line: no turn is asked of a person who plays it for the
first time. The tank is in view from the first second.

## Rules the layout keeps

- **Nothing within 15 m of the tank.** The turret may fall on any side, and the
  vehicle has to get to it.
- **Nothing within 30 m beyond the tank.** A shot aimed at the ring from `:`
  comes down and hits the ground before that. The building is farther, and to one
  side: no building falls in this scene, and none should be in the way of a shell.
- **Nothing overhead.** The camera is higher than a pillar: a beam across the
  gateway would pull it in.
- **Wide ways:** 15 m between the gateway's pillars for a vehicle 3 m wide.
- **Nothing is required of the building.** If it costs too much to draw, it goes
  and the minute stays the same.

## Three things found while placing

1. **Too close, the cannon cannot reach the ring.** It points down at most 10°
   from about 3.25 m, and the ring is 1.5 to 2 m high: closer than about 12 m
   between the two machines, no shot at it leaves. This is where the
   out-of-reach crosshair of the HUD is needed, and it is why `:` starts at 14 m.
2. **The ring is small on screen.** At 1600 × 900 it is about 12 to 16 pixels
   high from `:`, and the tank about 25 pixels high at the start. The red turret
   is seen against the ground, not the sky: the ground has to be far from red.
3. **The minute may be much shorter than a minute.** The drive to `:` is about
   50 m: under 10 s at 6 m/s. And the heavy cannon takes off 45 a shot against
   cubes of the ring that hold 11.25: the turret may come off in very few shots,
   not in 20 s. The yard has no room to start much farther back. **Proposed:**
   let the scene be as long as it turns out, and judge it when played.

## How this was worked out, and not checked

Places, sizes, camera and gun come from the trial's source and data at the commit
above; pixels, distances and times are arithmetic on them. Not checked: the top
speed with the cannon, how many shots the ring takes, where the turret ends up,
whether the tank's own gun hides the ring (from straight ahead the sums say it
does not, as the tank is turned; from the right of `:` it was not worked out),
what the building costs, and everything only the eye can say.
