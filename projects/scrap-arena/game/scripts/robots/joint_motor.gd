class_name JointMotor
extends RefCounted

## The simplified motor of a moving joint, a rotor or a hinge, from the mount
## bench. The joint feels its load through the load's moment of inertia about
## the joint's axis (load_inertia), so the same mass farther out turns more
## slowly. The motor is a torque-limited servo with damping: it pushes towards
## its target with a torque that grows with the error and shrinks with the
## speed, never more than its type's motor_torque either way, and its bearing
## adds a little friction. A hinge stops dead at its end stops; a rigid plate,
## and a joint a brace bridges, do not move at all. A hit on the load pushes
## the joint with its torque about the joint's axis (impact_torque).
##
## Nothing in play uses it yet: RobotBody.aim_joints_at still turns rotors at
## a constant rate, with no inertia. Pure functions on RobotModule, so tests
## need no scene.

## How long a hit takes to deliver its impulse, in seconds: its force is the
## impulse over this. A model value, provisional like the breaking threshold
## that the force's torque is compared with.
const IMPACT_SECONDS := 0.05
## A cube's own moment of inertia about an axis through its centre, per unit
## of mass: for a solid cube, its side squared over 6.
const CUBE_INERTIA := RobotModule.CELL_SIZE * RobotModule.CELL_SIZE / 6.0
## The least inertia a step divides by, so a joint carrying almost nothing
## still steps stably.
const MIN_INERTIA := 0.01


## How far a joint turns each way from its design pose, in radians: INF for a
## rotor that turns all the way round, 0 for a rigid plate.
static func limit(joint: RobotModule) -> float:
	match joint.type.joint_kind:
		ModuleType.JointKind.PLATE:
			return 0.0
		ModuleType.JointKind.ROTOR:
			if joint.type.yaw_limit_degrees >= 180.0:
				return INF
	return deg_to_rad(joint.type.yaw_limit_degrees)


## The moment of inertia about a joint's axis of the modules it carries, in
## kilogram square metres: for each standing cube, its mass times its squared
## distance from the axis, plus its own inertia about its centre. Measured in
## the design pose; turning about the axis does not change it.
static func load_inertia(joint: RobotModule, carried: Array[RobotModule]) -> float:
	var axis := joint.joint_axis()
	var pivot := joint.footprint_center()
	var inertia := 0.0
	for module in carried:
		for cube in module.cubes:
			var offset := RobotModule.cell_center(cube.cell) - pivot
			var across := offset - axis * offset.dot(axis)
			inertia += module.type.cube_mass * (across.length_squared() + CUBE_INERTIA)
	return inertia


## Moves a joint one physics step towards a target angle about its axis, in
## radians, with what it carries of the given inertia and an outside torque
## about the axis on it, such as a hit's. A locked joint, or a plate, stays
## where it is. Returns the torque the motor applied.
static func step(joint: RobotModule, target: float, inertia: float, delta: float,
		external_torque := 0.0, locked := false) -> float:
	var stop := limit(joint)
	if locked or stop == 0.0:
		joint.joint_speed = 0.0
		return 0.0
	var type := joint.type
	var error := angle_difference(joint.yaw, target) if is_inf(stop) else clampf(target, -stop, stop) - joint.yaw
	var torque := clampf(type.motor_stiffness * error - type.motor_damping * joint.joint_speed,
		-type.motor_torque, type.motor_torque)
	var net := torque - type.bearing_friction * joint.joint_speed + external_torque
	joint.joint_speed += net / maxf(inertia, MIN_INERTIA) * delta
	var turned := joint.yaw + joint.joint_speed * delta
	if is_inf(stop):
		turned = wrapf(turned, -PI, PI)
	elif absf(turned) >= stop:
		# The end stop takes the blow, with no bounce.
		turned = signf(turned) * stop
		joint.joint_speed = 0.0
	joint.yaw = turned
	return torque


## The torque about a joint's axis of a hit on what it carries, at a point and
## with an impulse in robot space: the hit's force, its impulse over
## IMPACT_SECONDS, times its lever arm about the axis. Positive the way the
## joint's angle grows.
static func impact_torque(joint: RobotModule, point: Vector3, impulse: Vector3) -> float:
	return (point - joint.footprint_center()).cross(impulse / IMPACT_SECONDS).dot(joint.joint_axis())


## The direction a point on what a joint carries moves as the joint's angle
## grows, in robot space: square to the axis and to the lever arm. Zero for a
## point on the axis.
static func tangent(joint: RobotModule, point: Vector3) -> Vector3:
	var axis := joint.joint_axis()
	return axis.cross(point - joint.footprint_center()).normalized()
