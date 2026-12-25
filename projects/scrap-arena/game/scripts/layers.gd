class_name Layers
extends RefCounted

## Physics layer bits shared by every system.

const WORLD := 1 ## Floor, walls and static structures.
const PLAYER := 2 ## The player's robot.
const PROPS := 4 ## Loose physics objects such as crates.
const ENEMIES := 8 ## Enemy robots (from stage 4).

## What the crosshair can point at.
const AIMABLE := WORLD | PROPS | ENEMIES
## What the player's projectiles can hit.
const PLAYER_SHOTS := WORLD | PROPS | ENEMIES
## What enemy projectiles can hit.
const ENEMY_SHOTS := WORLD | PROPS | PLAYER
