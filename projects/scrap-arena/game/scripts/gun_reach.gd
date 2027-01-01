class_name GunReach
extends RefCounted

## Whether a robot's guns can reach a point, for what the crosshair says
## (docs/scrap-arena/gun-reach-design.md). It reads the arc the fire code reads
## (WeaponArc, RobotBody.fire_weapons_at) and changes nothing. A gun on a turret
## that has still to turn counts as reaching.

enum Reach { OK, LOW, HIGH, SIDE }

const WORDS := {
	Reach.LOW: "Too low for your gun",
	Reach.HIGH: "Too high for your gun",
	Reach.SIDE: "Your gun cannot turn that far",
}


## OK when any gun would fire at the point, and with no gun left; otherwise why
## the first one would not.
static func of(robot: RobotBody, point: Vector3) -> Reach:
	var why := Reach.OK
	for weapon in robot.get_weapons():
		var reach := _of_weapon(robot, weapon, point)
		if reach == Reach.OK:
			return Reach.OK
		if why == Reach.OK:
			why = reach
	return why


static func words(reach: Reach) -> String:
	return WORDS.get(reach, "")


static func _of_weapon(robot: RobotBody, weapon: RobotModule, point: Vector3) -> Reach:
	var pose := _pose_turned(robot, weapon.mount, point)
	var tilt := weapon.elevation_towards(pose.affine_inverse() * robot.to_local(point))
	var muzzle := robot.to_global(pose * weapon.elevated(tilt) * weapon.muzzle_local())
	var direction := pose.basis.inverse() * (robot.global_basis.inverse() * muzzle.direction_to(point))
	if WeaponArc.contains(weapon, direction):
		return Reach.OK
	var pitch := rad_to_deg(asin(clampf(direction.normalized().y, -1.0, 1.0)))
	if pitch < weapon.type.min_pitch_degrees:
		return Reach.LOW
	if pitch > weapon.type.max_pitch_degrees:
		return Reach.HIGH
	return Reach.SIDE


## The pose a gun's turret gives it once it has turned towards the point, as far
## as it turns (see RobotBody.aim_joints_at); as it is now for a turret that
## does not turn, and none on the hull.
static func _pose_turned(robot: RobotBody, joint: RobotModule, point: Vector3) -> Transform3D:
	if joint == null:
		return Transform3D.IDENTITY
	if joint.type.joint_kind != ModuleType.JointKind.ROTOR or joint.type.joint_axis != Vector3i.ZERO \
			or robot.has_given_way(joint) or not joint.works():
		return joint.joint_transform()
	var pivot := joint.footprint_center()
	var to_point := robot.global_basis.inverse() * (point - robot.to_global(pivot))
	var limit := deg_to_rad(joint.type.yaw_limit_degrees)
	var turn := Basis(Vector3.UP, clampf(atan2(-to_point.x, -to_point.z), -limit, limit))
	return Transform3D(turn, pivot - turn * pivot)
