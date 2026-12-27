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
## aim pass it (from M2 stage 4). A piece held at rest on a live robot lies on
## it too, and stays there while it slides off, so that robot drives out from
## under it (see FallingPiece._lie_on_robots; from M2 stage 7).
const DEBRIS := 16
## The fragments of a broken piece while they fall. They meet the world,
## debris and each other, and the big ones meet robots too; falling whole
## pieces pass through them, so the fragments of a broken support never hold
## up what it carried (from M2 stage 4).
const FRAGMENTS := 32

## What the crosshair can point at.
const AIMABLE := WORLD | PROPS | ENEMIES
## What the player's projectiles can hit.
const PLAYER_SHOTS := WORLD | PROPS | ENEMIES
## What enemy projectiles can hit.
const ENEMY_SHOTS := WORLD | PROPS | PLAYER
