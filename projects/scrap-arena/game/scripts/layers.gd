class_name Layers
extends RefCounted

## Physics layer bits shared by every system.

const WORLD := 1 ## Floor, walls and static structures.
const PLAYER := 2 ## The player's robot.
const PROPS := 4 ## Loose physics objects such as crates.
const ENEMIES := 8 ## Enemy robots (from stage 4).
## Small rubble at rest: the fragments of a broken piece under
## FallingPiece.SMALL_DEBRIS once they settle. Only falling pieces and
## fragments meet it, so robots drive and walk through it and shots and the
## aim pass it (from M2 stage 4).
const DEBRIS := 16
## The fragments of a broken piece while they fall. They meet the world,
## debris, each other and pieces on robots (ON_ROBOTS), and the big ones meet
## robots too; falling whole pieces pass through them, so the fragments of a
## broken support never hold up what it carried (from M2 stage 4). A fragment
## lying on a robot stays here, as robots' moves pass it already. A whole piece
## on ON_ROBOTS is not falling free, but it may be moving, and it meets
## fragments both ways: those that fall on it rest on it, and it rests on
## those under it, which can be the fragments of what held it up before it
## came down on the robot (from M2 stage 7).
const FRAGMENTS := 32
## Whole falling pieces found lying on a live robot, or on a piece lying so,
## from then until they freeze: while they rest on it, slide or fall off it,
## or lie against it (see FallingPiece._ride_robots; from M2 stage 7). No
## robot's moves meet them, the player's included, so a robot drives out from
## under one, or through one, pushing it, rather than stopping against it;
## the piece still rests on the robot and is pushed by it, through its own
## mask. Shots and the aim stop on them, falling pieces and fragments meet
## them, and a robot's respawn makes room for them, as for loose props.
const ON_ROBOTS := 64

## What the crosshair can point at.
const AIMABLE := WORLD | PROPS | ENEMIES | ON_ROBOTS
## What the player's projectiles can hit.
const PLAYER_SHOTS := WORLD | PROPS | ENEMIES | ON_ROBOTS
## What enemy projectiles can hit.
const ENEMY_SHOTS := WORLD | PROPS | PLAYER | ON_ROBOTS
