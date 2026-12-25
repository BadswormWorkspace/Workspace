class_name WeaponArc
extends RefCounted

## Firing arcs. A weapon fires only at directions inside its arc, which is
## centred on the direction it faces; that facing comes from where it is mounted.


## True when the robot-space direction lies inside the weapon's arc.
static func contains(block: RobotBlock, direction: Vector3) -> bool:
	return contains_direction(block.facing, block.type.arc_degrees,
		block.type.min_pitch_degrees, block.type.max_pitch_degrees, direction)


static func contains_direction(facing: Vector3i, arc_degrees: float,
		min_pitch_degrees: float, max_pitch_degrees: float, direction: Vector3) -> bool:
	if direction.is_zero_approx():
		return false
	var dir := direction.normalized()
	var flat := Vector2(dir.x, dir.z)
	var pitch := rad_to_deg(atan2(dir.y, flat.length()))
	if pitch < min_pitch_degrees or pitch > max_pitch_degrees:
		return false
	if facing == RobotBlock.UP:
		return true # A turret covers every horizontal direction.
	if flat.is_zero_approx():
		return false
	var forward := Vector2(facing.x, facing.z)
	return rad_to_deg(absf(forward.angle_to(flat))) <= arc_degrees * 0.5
