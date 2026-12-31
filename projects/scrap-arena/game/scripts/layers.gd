class_name Layers
extends RefCounted

## Physics layer bits shared by every system.

const WORLD := 1 ## Floor, walls and static structures.
const PLAYER := 2 ## The player's robot.
const PROPS := 4 ## Loose physics objects such as crates.
const ENEMIES := 8 ## Enemy robots (from stage 4).
## Small debris at rest: falling pieces and parts under
## FallingPiece.SMALL_DEBRIS once they settle. Only falling pieces meet it,
## so robots drive and walk through it and shots and the aim pass it (from M2
## stage 4). Bit 32 was the layer of the pre-cut fragments, retired in cube
## structures 1b, task 5.
const DEBRIS := 16
## Falling pieces found lying on a live robot, or on a piece lying so,
## from then until they freeze: while they rest on it, slide or fall off it,
## or lie against it (see FallingPiece._ride_robots; from M2 stage 7). No
## robot's moves meet them, the player's included, so a robot drives out from
## under one, or through one, pushing it, rather than stopping against it;
## the piece still rests on the robot and is pushed by it, through its own
## mask. Shots and the aim stop on them, falling pieces meet them, and a
## robot's respawn makes room for them, as for loose props. What came off a
## robot is here too while it lies on a live one (see Debris).
const ON_ROBOTS := 64

## What the crosshair can point at.
const AIMABLE := WORLD | PROPS | ENEMIES | ON_ROBOTS
## What the player's projectiles can hit.
const PLAYER_SHOTS := WORLD | PROPS | ENEMIES | ON_ROBOTS
## What enemy projectiles can hit.
const ENEMY_SHOTS := WORLD | PROPS | PLAYER | ON_ROBOTS
