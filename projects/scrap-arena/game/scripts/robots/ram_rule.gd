class_name RamRule
extends RefCounted

## How a robot rams what it drives into: computed, not simulated, by
## the same kind of rule as a falling piece's crush (see FallingPiece). The
## closing speed is the speed at which the two meet, relative to a robot that
## moves, along the side of the contact (side_of): the normal's horizontal
## part, since both move level. A contact on a face straight above or below,
## as the vehicle's top under a hull's overhang, has no side: with a robot it
## is taken along the level line between the two, and with anything else it
## is no ram and does not count as blocking. From MIN_RAM_SPEED up, the blow is
## the vehicle's mass times that speed times DAMAGE_PER_MASS_SPEED; slower,
## nothing happens.
##
## A robot or a standing building piece takes the blow through take_hit, and
## the vehicle's cubes where it touched take SELF_SHARE of it, RAM_SHARE where
## they are a ram's (ModuleType.ram). A light prop (PieceType.light) gives way
## instead: it is knocked over whole (Building.knock_over), the blow on it is
## LIGHT_SHARE of a ram's, and the vehicle drives on through it, losing only
## the speed the prop takes off it (speed_kept), until the prop has settled
## clear of it (PlayerRobot._let_go_of_settled). So does a settled part of a
## building that stands loose, light and upright, as a wall cut along its foot
## (gives_way); but one that something standing holds up, as a panel wider than
## the gap behind it, cannot go over, and the vehicle breaks the cubes it meets
## instead, at the same price, paid once (PlayerRobot._break_through). Any other
## settled part takes the blow in its cubes; loose
## bodies, such as salvage, crates and pieces still falling, are not rammed.
## A thing struck is rammed once per COOLDOWN, however long the vehicle stays
## pressed against it. Pure rules: PlayerRobot applies them after each move on
## wheels; RamAttack, for an enemy with no weapon left, to its target alone.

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
## A settled part standing loose gives way as a light prop does when it weighs
## at most this share of the vehicle, and stands more than UPRIGHT times as
## high as its thinner side is wide (see gives_way; #284).
const LOOSE_SHARE := 0.25
const UPRIGHT := 2.0
## A loose part is held up by what stands within this far ahead of it, in
## metres (FallingPiece.is_held_from).
const HOLD_REACH := 0.5
## A light prop knocked over leaves at this many times the vehicle's speed
## after the blow, the way the vehicle drove: thrown clear ahead of it.
const KNOCK_SPEED := 1.5
## The same collider is rammed again only after this long, in seconds.
const COOLDOWN := 0.5
## A direction leaning less than this from straight up or down, as the sine
## of the angle, has no side (see side_of).
const MIN_SIDE := 0.1


## The blow of a vehicle of that mass meeting something at that closing speed:
## 0 below MIN_RAM_SPEED.
static func damage(mass: float, closing_speed: float) -> float:
	if closing_speed < MIN_RAM_SPEED:
		return 0.0
	return mass * closing_speed * DAMAGE_PER_MASS_SPEED


## Whether a settled part of part_mass gives way to a vehicle of that mass, as
## a light prop does: height is how high it stands, thickness its thinner side.
static func gives_way(mass: float, part_mass: float, height: float, thickness: float) -> bool:
	return part_mass <= mass * LOOSE_SHARE and height > thickness * UPRIGHT


## The level direction of length 1 a direction leans to: its horizontal part,
## or zero when it leans less than MIN_SIDE from straight up or down.
static func side_of(direction: Vector3) -> Vector3:
	var level := Vector3(direction.x, 0.0, direction.z)
	if level.is_zero_approx() or level.length() < MIN_SIDE * direction.length():
		return Vector3.ZERO
	return level.normalized()


## The share of its speed a vehicle of that mass keeps when it knocks over a
## light prop of prop_mass, which leaves at KNOCK_SPEED times the vehicle's
## speed after: what the two carried before, they share after.
static func speed_kept(mass: float, prop_mass: float) -> float:
	return mass / (mass + prop_mass * KNOCK_SPEED)
