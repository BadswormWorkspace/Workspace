class_name ModuleType
extends Resource

## One kind of robot module, defined as data in res://data/modules/*.tres.
## A module is several cubes with one function. Building and editing work on
## whole modules; damage works on cubes. Today the cubes are drawn as cubes;
## later they can become a realistic technological or biological model with
## damage zones, without changing the system.

enum Kind { STRUCTURE, CORE, LOCOMOTION, WEAPON, JOINT }
## How a robot moving on this locomotion steers.
enum Handling {
	## Moves in any direction relative to the camera (legs).
	FREE,
	## Drives forward and back along the hull and turns on the spot (tracks).
	TRACKS,
}

## Unique key used by robot designs.
@export var id: StringName
@export var display_name := ""
@export var kind: Kind = Kind.STRUCTURE
## The module's cubes in module space, where the module faces -Z. The cube at
## (0, 0, 0) is where a design places the module.
@export var cubes: Array[Vector3i] = [Vector3i.ZERO]
@export var cube_health := 30.0
@export var cube_mass := 6.0
@export var color := Color(0.5, 0.5, 0.5)
## Faces that cannot attach to a neighbour, in module space. A weapon blocks its
## muzzle face.
@export var blocked_faces: Array[Vector3i] = []

@export_group("States")
## Share of cubes left at which the module is still working rather than damaged.
@export_range(0.0, 1.0) var working_threshold := 0.6
## Share of cubes left below which the module is destroyed.
@export_range(0.0, 1.0) var damaged_threshold := 0.25
## Share of its function a damaged module keeps.
@export_range(0.0, 1.0) var damaged_function := 0.5

@export_group("Locomotion")
## Thrust that moves this much mass at full speed.
@export var thrust := 0.0
@export var handling: Handling = Handling.FREE
## Metres per second at full mobility.
@export var top_speed := 9.0
## Metres per second gained or lost each second.
@export var acceleration := 40.0
## How fast tracks turn the hull, in degrees per second at full mobility.
@export var turn_rate_degrees := 60.0

@export_group("Joint")
## How fast a rotating joint turns what it carries, in degrees per second.
@export var joint_turn_rate_degrees := 90.0
## How far it turns each way from where the design points it. 180 or more
## turns all the way round.
@export var yaw_limit_degrees := 180.0

@export_group("Weapon")
## The cube that shots leave from, in module space.
@export var muzzle_cube := Vector3i.ZERO
@export var fire_interval := 0.5
@export var projectile_speed := 50.0
@export var damage := 10.0
## Horizontal width of the firing arc, centred on the facing. A weapon facing
## up covers any horizontal direction, limited only by pitch.
@export var arc_degrees := 150.0
@export var min_pitch_degrees := -30.0
@export var max_pitch_degrees := 45.0


func is_weapon() -> bool:
	return kind == Kind.WEAPON


func is_core() -> bool:
	return kind == Kind.CORE


func is_locomotion() -> bool:
	return kind == Kind.LOCOMOTION


func is_joint() -> bool:
	return kind == Kind.JOINT
