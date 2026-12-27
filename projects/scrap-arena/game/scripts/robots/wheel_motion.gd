class_name WheelMotion
extends RefCounted

## Moves the wheels of a robot that drives like a car, as drawn: each rolls with
## the robot's speed, those ahead of its centre of mass steer, and each rides
## its suspension over the ground below it, within TRAVEL up or down. The body
## leans on them too: the outer wheels take the load in a turn and the rear
## ones as it speeds up. Only the wheels' meshes move (see ModuleView.motion);
## their colliders, and so how the robot stands and is hit, stay as built.
## One per robot, as it remembers the last speed.

## How far a wheel's suspension lets it ride up or drop, in metres.
const TRAVEL := 0.15
## How fast a wheel follows the ground and the load, per second.
const FOLLOW := 12.0
## How far the load moves a wheel for each m/s² across and along the robot.
const ROLL_PER_ACCELERATION := 0.008
const PITCH_PER_ACCELERATION := 0.005

var _last_speed := 0.0
# How far each wheel rides up now, by its instance id.
var _rises := {}


## The wheels of a robot: its locomotion that drives like a car and rolls.
static func wheels_of(robot: RobotBody) -> Array[RobotModule]:
	var wheels: Array[RobotModule] = []
	for module in robot.get_modules():
		if module.type.is_locomotion() and module.type.handling == ModuleType.Handling.CAR and module.type.wheel_radius > 0.0:
			wheels.append(module)
	return wheels


## The robot's centre of mass in robot space, in the design pose.
static func center_of_mass(robot: RobotBody) -> Vector3:
	var modules := robot.get_modules()
	for module in modules:
		if module.mass() > 0.0:
			return center_of_mass_of(modules)
	return robot.get_bounds().get_center()


## The centre of mass of modules in robot space and in their design pose, cube
## by cube: the middle of the cells of their standing cubes, each weighed by
## its mass. The zero vector when they have none. The robot's and the debug
## hangar's stats come from here.
static func center_of_mass_of(modules: Array[RobotModule]) -> Vector3:
	var sum := Vector3.ZERO
	var mass := 0.0
	for module in modules:
		for cube in module.cubes:
			sum += RobotModule.cell_center(cube.cell) * module.type.cube_mass
			mass += module.type.cube_mass
	return sum / mass if mass > 0.0 else Vector3.ZERO


## True while a wheel ahead of the robot's centre of mass is left: the wheels
## that steer. Without one the robot goes straight.
static func has_steering_wheels(robot: RobotBody) -> bool:
	var center := center_of_mass(robot).z
	for wheel in wheels_of(robot):
		if wheel.footprint_center().z < center:
			return true
	return false


## From the front wheels to the rear ones along the robot, in metres; when it
## lacks wheels at one end, a share of its length.
static func wheelbase(robot: RobotBody) -> float:
	var center := center_of_mass(robot).z
	var front := PackedFloat32Array()
	var rear := PackedFloat32Array()
	for wheel in wheels_of(robot):
		var z := wheel.footprint_center().z
		(front if z < center else rear).append(z)
	if front.is_empty() or rear.is_empty():
		return robot.get_bounds().size.z * 0.6
	return _mean(rear) - _mean(front)


## Moves each wheel for one physics step: steer_angle is how far the front
## wheels are steered and forward_speed the robot's speed along its heading.
func update(robot: RobotBody, steer_angle: float, forward_speed: float, delta: float) -> void:
	var wheels := wheels_of(robot)
	var forward_acceleration := (forward_speed - _last_speed) / delta if delta > 0.0 else 0.0
	_last_speed = forward_speed
	if wheels.is_empty():
		return
	var base := wheelbase(robot)
	var center := center_of_mass(robot)
	# Towards the left of the robot, positive turning left going forwards.
	var side_acceleration := forward_speed * forward_speed * tan(steer_angle) / maxf(base, CarHandling.MIN_WHEELBASE)
	var space := robot.get_world_3d().direct_space_state if robot.is_inside_tree() else null
	for wheel in wheels:
		var hub := wheel.footprint_center()
		var radius := wheel.type.wheel_radius
		wheel.spin = wrapf(wheel.spin + forward_speed / radius * delta, -PI, PI)
		wheel.steer = steer_angle if hub.z < center.z else 0.0
		var ground := _ground_offset(robot, space, hub, radius)
		var load := ROLL_PER_ACCELERATION * side_acceleration * signf(hub.x - center.x) \
			+ PITCH_PER_ACCELERATION * forward_acceleration * signf(hub.z - center.z)
		var target := clampf(ground + load, -TRAVEL, TRAVEL)
		var rise := lerpf(_rises.get(wheel.get_instance_id(), 0.0), target, 1.0 - exp(-FOLLOW * delta))
		_rises[wheel.get_instance_id()] = rise
		var steer := Transform3D(Basis(Vector3.UP, wheel.steer), hub - Basis(Vector3.UP, wheel.steer) * hub)
		var roll := Transform3D(Basis(Vector3.RIGHT, -wheel.spin), hub - Basis(Vector3.RIGHT, -wheel.spin) * hub)
		wheel.view.motion = Transform3D(Basis.IDENTITY, Vector3(0.0, rise, 0.0)) * steer * roll
		wheel.view.place()


## How far the ground under a wheel's hub lifts it from where it was built, in
## metres: positive over a bump, negative over a dip, down to -TRAVEL when
## nothing is in reach.
static func _ground_offset(robot: RobotBody, space: PhysicsDirectSpaceState3D, hub: Vector3, radius: float) -> float:
	if space == null:
		return 0.0
	var center := robot.to_global(hub)
	var up := robot.global_basis.y
	var query := PhysicsRayQueryParameters3D.create(center + up * TRAVEL, center - up * (radius + TRAVEL),
		Layers.WORLD | Layers.PROPS, [robot.get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return -TRAVEL
	var depth: float = (center - hit["position"]).dot(up)
	return clampf(radius - depth, -TRAVEL, TRAVEL)


static func _mean(values: PackedFloat32Array) -> float:
	var sum := 0.0
	for value in values:
		sum += value
	return sum / values.size()
