class_name ModuleType
extends Resource

## One kind of robot module, defined as data in res://data/modules/*.tres.
## A module is several cubes with one function. Building and editing work on
## whole modules; damage works on cubes. A module without a model is drawn as
## its cubes; one with a model draws one piece of it per cube, so the cubes
## stay its damage zones.

enum Kind { STRUCTURE, CORE, LOCOMOTION, WEAPON, JOINT }
## How a robot moving on this locomotion steers.
enum Handling {
	## Moves in any direction relative to the camera (legs).
	FREE,
	## Drives forward and back along the hull and turns on the spot (tracks).
	TRACKS,
	## Drives like a car (wheels): the front wheels steer, it has momentum and
	## slides a little, and it cannot turn on the spot (see CarHandling).
	CAR,
}
## How a joint moves what it carries. The mount defines where pieces connect;
## the joint defines how they move. Every joint in play is a rotor; the hinge
## and the plate come from the mount bench (see JointMotor and MountBay).
enum JointKind {
	## Turns what it carries about its axis, yaw_limit_degrees each way, or all
	## the way round at 180 or more.
	ROTOR,
	## Turns what it carries about its axis between two end stops,
	## yaw_limit_degrees each way.
	HINGE,
	## A rigid plate: holds what it carries in position and orientation. It
	## never turns.
	PLATE,
}

## Unique key used by robot designs.
@export var id: StringName
@export var display_name := ""
## What it is for, in a few words, for the player choosing one to unlock.
@export var purpose := ""
@export var kind: Kind = Kind.STRUCTURE
## The module's cubes in module space, where the module faces -Z. The cube at
## (0, 0, 0) is where a design places the module.
@export var cubes: Array[Vector3i] = [Vector3i.ZERO]
@export var cube_health := 30.0
@export var cube_mass := 6.0
@export var color := Color(0.5, 0.5, 0.5)
## A model cut into one piece per cube: a scene whose meshes are named
## "cell_x_y_z" after the cube's cell in module space and centred on it. Cubes
## without a piece are drawn as boxes.
@export var model: PackedScene
## Faces that cannot attach to a neighbour, in module space. A weapon blocks its
## muzzle face.
@export var blocked_faces: Array[Vector3i] = []
## A ram, at the front of a vehicle, made to strike what it drives into.
@export var ram := false
## A brace: a rigid link that may join a module on a joint to one that is not,
## bridging the joint, which then can no longer move (see RobotGraph). No
## module in play is one; the mount bench has one.
@export var braces := false
## A part of a base: what a machine is built on rather than what is mounted on
## it. The debug hangar locks it in place (see DesignRules.check_place), and
## offers none of it to mount (see DebugHangarCatalog).
@export var base_part := false

@export_group("Bonuses")
## A module linked to this one takes less damage while both give bonuses
## (see BonusRules).
@export var shields_neighbours := false
## Starts a fire-control circuit: weapons it reaches through intact modules
## fire faster (see BonusRules).
@export var leads_fire_control := false

@export_group("States")
## Share of cubes left at which the module is still working; below it, it stops.
@export_range(0.0, 1.0) var working_threshold := 0.6
## Share of cubes left below which the module is destroyed.
@export_range(0.0, 1.0) var damaged_threshold := 0.25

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
## For a wheel: its radius in metres, from its axle, which runs along x through
## the middle of its cubes, to the ground under its lowest cube.
@export var wheel_radius := 0.0
## For a track: the wheels its links run round, in module space, in the order
## a link passes them as its upper side runs towards the facing. Each is its
## axle's z, its y, and how far from it the middle of the links runs. Empty
## when its links do not move (see TrackLoop).
@export var tread_wheels: Array[Vector3] = []
## From one link to the next along the loop, in metres.
@export var tread_pitch := 0.0
## How far along the loop the first gap between two links is, as a share of the
## pitch, measured as TrackLoop.locate does.
@export_range(0.0, 1.0) var tread_gap := 0.0
## How the module breaks apart, in module space. Each 1 marks an axis whose
## coordinate identifies a section: the cubes that share it form one. Once
## every cube of some section is gone the module breaks at once, whatever its
## state (see RobotModule.is_cut). Zero: it breaks by its states only. A track
## is (0, 0, 1), its slices across its width and height; a wheel is (0, 1, 1),
## each of its cubes a section across its width.
@export var section_axes := Vector3i.ZERO

@export_group("Joint")
## How fast a rotating joint turns what it carries, in degrees per second.
@export var joint_turn_rate_degrees := 90.0
## How far it turns each way, about its axis, from where the design points it.
## 180 or more turns a rotor all the way round.
@export var yaw_limit_degrees := 180.0
@export var joint_kind: JointKind = JointKind.ROTOR
## The axis it turns about, in module space, through the middle of its cubes.
## Zero means vertical in robot space whichever way the module faces, as for
## every joint in play.
@export var joint_axis := Vector3i.ZERO
## Its simplified motor (see JointMotor). Every joint in play has none and
## turns at joint_turn_rate_degrees, with no inertia (see RobotBody).
## The most torque it applies either way, in newton metres.
@export var motor_torque := 0.0
## Torque per radian between where it is and its target.
@export var motor_stiffness := 0.0
## Torque per radian per second of its speed that it brakes with, within its
## most torque.
@export var motor_damping := 0.0
## Friction in its bearing, as torque per radian per second, on top of the
## motor's.
@export var bearing_friction := 0.0

@export_group("Weapon")
## The cube that shots leave from, in module space.
@export var muzzle_cube := Vector3i.ZERO
## From the centre of the muzzle cube to the barrel's axis, in metres and in
## module space, for a barrel wider than one cube.
@export var muzzle_offset := Vector3.ZERO
@export var fire_interval := 0.5
@export var projectile_speed := 50.0
@export var damage := 10.0
## The share of the damage its shots deal as a blast where they land, the rest
## being their hit; how far the blast reaches, in metres; and the speed it
## gives a loose body at its centre, in metres per second. A share of 0 is a
## weapon whose shots do not explode.
@export_range(0.0, 1.0) var blast_share := 0.0
@export var blast_radius := 0.0
@export var blast_push := 0.0
## Horizontal width of the firing arc, centred on the facing. A weapon facing
## up covers any horizontal direction, limited only by pitch.
@export var arc_degrees := 150.0
@export var min_pitch_degrees := -30.0
@export var max_pitch_degrees := 45.0

@export_group("Appearance")
## How much dirt covers the module low down in the district's cel-shaded look:
## 0 none, 1 the dirt's colour where it reaches. Its only wear; the M1 arena
## draws none.
@export_range(0.0, 1.0) var grime := 0.0


func is_weapon() -> bool:
	return kind == Kind.WEAPON


## A wheel: it carries the robot as a car's does.
func is_wheel() -> bool:
	return is_locomotion() and handling == Handling.CAR and wheel_radius > 0.0


func is_core() -> bool:
	return kind == Kind.CORE


func is_locomotion() -> bool:
	return kind == Kind.LOCOMOTION


func is_joint() -> bool:
	return kind == Kind.JOINT
