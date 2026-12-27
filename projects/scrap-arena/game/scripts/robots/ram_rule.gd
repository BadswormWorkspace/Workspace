class_name RamRule
extends RefCounted

## How a robot on wheels rams what it drives into: computed, not simulated, by
## the same kind of rule as a falling piece's crush (see FallingPiece). The
## closing speed is the speed along the contact's normal at which the two meet,
## relative to a robot that moves. From MIN_RAM_SPEED up, the blow is the
## vehicle's mass times that speed times DAMAGE_PER_MASS_SPEED; slower, nothing
## happens.
##
## A robot or a standing building piece takes the blow through take_hit, and
## the vehicle's cubes where it touched take SELF_SHARE of it, RAM_SHARE where
## they are a ram's (ModuleType.ram). A light prop (PieceType.light) gives way
## instead: it is knocked over whole (Building.knock_over), the blow on it is
## LIGHT_SHARE of a ram's, and the vehicle drives on through it, losing only
## the speed the prop takes off it (speed_kept), until the prop has settled
## clear of it (PlayerRobot._let_go_of_settled). Anything else that stands, a
## wall or settled debris, gives the vehicle its share and takes nothing; loose
## bodies, such as salvage, crates and pieces still falling, are not rammed.
## A thing struck is rammed once per COOLDOWN, however long the vehicle stays
## pressed against it. Pure rules: PlayerRobot applies them after each move.

## Slower than this, in metres per second, a contact is no ram.
const MIN_RAM_SPEED := 4.0
## Damage per unit of mass and metre per second of closing speed: the
## vehicle's 320 at its top speed of 14 m/s strike for 56, about two thirds of
## a kit wall's health.
const DAMAGE_PER_MASS_SPEED := 0.0125
## The share of a blow the vehicle's cubes where it touched take, and the
## smaller share they take where they are a ram's.
const SELF_SHARE := 0.5
const RAM_SHARE := 0.15
## The share of a ram's blow that knocking a light prop over is.
const LIGHT_SHARE := 0.25
## A light prop knocked over leaves at this many times the vehicle's speed
## after the blow, the way the vehicle drove: thrown clear ahead of it.
const KNOCK_SPEED := 1.5
## The same collider is rammed again only after this long, in seconds.
const COOLDOWN := 0.5


## The blow of a vehicle of that mass meeting something at that closing speed:
## 0 below MIN_RAM_SPEED.
static func damage(mass: float, closing_speed: float) -> float:
	if closing_speed < MIN_RAM_SPEED:
		return 0.0
	return mass * closing_speed * DAMAGE_PER_MASS_SPEED


## The share of its speed a vehicle of that mass keeps when it knocks over a
## light prop of prop_mass, which leaves at KNOCK_SPEED times the vehicle's
## speed after: what the two carried before, they share after.
static func speed_kept(mass: float, prop_mass: float) -> float:
	return mass / (mass + prop_mass * KNOCK_SPEED)
