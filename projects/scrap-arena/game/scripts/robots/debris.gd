class_name Debris
extends RigidBody3D

## Pieces that came off a robot. Whole modules keep their types so stage 5 can
## turn them into salvage; the remaining cubes of a destroyed module come off
## with no type, as scrap.
##
## While it lies on a live robot, its own or another, it is on
## Layers.ON_ROBOTS, as a falling piece is: the robot carries it and pushes it,
## but the robot's own moves do not meet it. On Layers.PROPS, a load falling on
## it pressed it into the robot, whose moves then gave way downwards, into the
## floor, and stopped against it (#285).

## How far up the push of a robot under it points, at least, for it to lie on
## that robot rather than against its side: the upward part of a unit vector.
const LIES_ON := 0.5
## Its friction while it lies on a robot, against 1 otherwise: little enough to
## slide off, with what lies on it, as the robot drives away. Measured with a
## siege tank and its own turret: at 0.1 the turret stayed on it in some runs.
const RIDING_FRICTION := 0.05
## How long it must have touched no live robot before robots meet it again, in
## seconds: long enough for a bounce.
const LEFT_SECONDS := 0.25
## How many contacts it looks through for a robot: a turret flat on the floor
## alone fills 8.
const CONTACTS := 32

var module_types: Array[ModuleType] = []
## The upgrade level of each module in module_types.
var module_levels: Array[int] = []
## The scrap it gives when collected.
var scrap := 0
## The middle of its pieces, in its own space, where it was when it came off.
var local_center := Vector3.ZERO
## How far its pieces reach from that middle, in metres.
var radius := 0.5
## Where each of its cubes is, in its own space.
var cube_points := PackedVector3Array()
## Set by the arena when the pieces can be collected (see Salvage).
var salvage := false

## How long it has touched no live robot, in seconds, while on
## Layers.ON_ROBOTS.
var _apart := 0.0


func _init() -> void:
	contact_monitor = true
	max_contacts_reported = CONTACTS
	physics_material_override = PhysicsMaterial.new()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var touches := false
	var lies := false
	for i in state.get_contact_count():
		var robot := state.get_contact_collider_object(i) as RobotBody
		if robot and robot.alive:
			touches = true
			lies = lies or state.get_contact_local_normal(i).y >= LIES_ON
	if lies:
		_ride(true)
	elif collision_layer == Layers.ON_ROBOTS and not touches:
		_apart += state.step
		if _apart >= LEFT_SECONDS:
			_ride(false)
	if touches:
		_apart = 0.0


## Puts it on the layer of what lies on robots, or back among the loose props.
## Riding, it slides easily, and stays awake to notice when the robot is gone.
func _ride(on_robot: bool) -> void:
	_apart = 0.0
	can_sleep = not on_robot
	physics_material_override.friction = RIDING_FRICTION if on_robot else 1.0
	collision_layer = Layers.ON_ROBOTS if on_robot else Layers.PROPS


## The middle of its pieces in the world.
func center_global() -> Vector3:
	return global_transform * local_center


## The cube nearest a world point across the floor, in the world.
func nearest_cube_global(point: Vector3) -> Vector3:
	var best := center_global()
	var best_distance := INF
	for local in cube_points:
		var at := global_transform * local
		var distance := Vector2(at.x - point.x, at.z - point.z).length_squared()
		if distance < best_distance:
			best = at
			best_distance = distance
	return best
