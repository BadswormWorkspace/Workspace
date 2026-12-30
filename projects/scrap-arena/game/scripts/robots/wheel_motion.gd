class_name WheelMotion
extends RefCounted

## Moves the wheels of a robot that drives like a car, as drawn: each rolls with
## the robot's speed, those ahead of its centre of mass steer, and each rides
## its suspension over the ground below it, within TRAVEL up or down. The body
## leans on them too: the outer wheels take the load in a turn and the rear
## ones as it speeds up. The body also leans to the corners that have no wheel
## left, by LOST_DROP at most. Only meshes move (see ModuleView.motion and
## lean); the colliders, and so how the robot stands, aims and is hit, stay as
## built. With no wheel left it does not lean: its colliders lie on the ground.
## One per robot, as it remembers the last speed.

## How far a wheel's suspension lets it ride up or drop, in metres.
const TRAVEL := 0.15
## How fast a wheel follows the ground and the load, per second.
const FOLLOW := 12.0
## How far the load moves a wheel for each m/s² across and along the robot.
const ROLL_PER_ACCELERATION := 0.008
const PITCH_PER_ACCELERATION := 0.005
## How far the drawn body drops at most at a corner with no wheel, in metres:
## half a cube, so a shot still strikes the cube it is seen to strike.
const LOST_DROP := 0.25
## A wheel no further than this from the middle holds up both sides, in metres.
const MIDDLE := 0.25

var _last_speed := 0.0
# How far each wheel rides up now, by its instance id.
var _rises := {}
# How the body leans now, as lean_of gives it.
var _lean := Vector3.ZERO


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
	_lean_body(robot, wheels, delta)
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


## Leans the drawn body a step further to where its lost wheels let it down.
func _lean_body(robot: RobotBody, wheels: Array[RobotModule], delta: float) -> void:
	var target := lean_of(robot)
	if _lean == target:
		return
	_lean = _lean.lerp(target, 1.0 - exp(-FOLLOW * delta))
	if wheels.is_empty() or _lean.is_equal_approx(target):
		_lean = target
	var lean := lean_transform(_lean)
	for module in robot.get_modules():
		if not wheels.has(module):
			module.view.lean = lean
			module.view.place()


## How a robot's body leans to the corners it has no wheel at: how far it
## drops at the robot's origin, in metres, and how much more for each metre to
## the right and to the rear. Zero with a wheel at each corner, and with none
## at all. The corners are those of the hull, and as for the steering, a wheel
## ahead of the centre of mass is a front one.
static func lean_of(robot: RobotBody) -> Vector3:
	var wheels := wheels_of(robot)
	if wheels.is_empty():
		return Vector3.ZERO
	var center := center_of_mass(robot)
	var held := {}
	for wheel in wheels:
		var hub := wheel.footprint_center()
		for side: float in ([-1.0, 1.0] if absf(hub.x - center.x) <= MIDDLE else [signf(hub.x - center.x)]):
			held[Vector2(side, -1.0 if hub.z < center.z else 1.0)] = true
	if held.size() == 4:
		return Vector3.ZERO
	# The flat plane nearest to all four corners, those with no wheel LOST_DROP
	# down, then moved so that none rises and none drops further. A stiff body
	# held at three corners could not lean at all, so corners that keep a wheel
	# give too, by about half of LOST_DROP at most: less than TRAVEL.
	var drop := 0.0
	var across := 0.0
	var along := 0.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not held.has(corner):
			drop += LOST_DROP / 4.0
			across += corner.x * LOST_DROP / 4.0
			along += corner.y * LOST_DROP / 4.0
	var reach := absf(across) + absf(along)
	drop = clampf(drop, reach, LOST_DROP - reach)
	var hull := _hull_of(robot)
	var middle := hull.get_center()
	across /= hull.size.x * 0.5
	along /= hull.size.z * 0.5
	return Vector3(drop - across * middle.x - along * middle.z, across, along)


## The transform, in robot space, that leans a body as lean_of says.
static func lean_transform(lean: Vector3) -> Transform3D:
	if lean == Vector3.ZERO:
		return Transform3D.IDENTITY
	var up := Vector3(lean.y, 1.0, lean.z).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, up)), Vector3(0.0, -lean.x, 0.0))


## The box round the cubes that no joint carries, wheels included, in robot
## space.
static func _hull_of(robot: RobotBody) -> AABB:
	var box := AABB()
	for module in robot.get_modules():
		if module.mount:
			continue
		for cube in module.cubes:
			var cell := AABB(Vector3(cube.cell) * RobotModule.CELL_SIZE, Vector3.ONE * RobotModule.CELL_SIZE)
			box = cell if box.size == Vector3.ZERO else box.merge(cell)
	return box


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
