class_name RobotModule
extends RefCounted

## One placed module at runtime: its type, where it sits and faces, the cubes
## still standing, and its weapon cooldown. Its state follows the share of
## cubes left, with thresholds from its type:
##   intact     all cubes      full function, all bonuses
##   working    >= working     full function, own and neighbour bonuses
##   damaged    >= damaged     stopped: no function, no bonuses, still links;
##                             the design calls it incapacitated
##   destroyed  below damaged  no function; the remaining cubes fall off
## A module that breaks by sections is destroyed as well once its cubes no
## longer cover every section (see is_cut).

enum State { INTACT, WORKING, DAMAGED, DESTROYED }

## Bonuses a module can hold, as bits of RobotModule.bonuses (see BonusRules).
const SHIELDED := 1
const PAIRED := 2
const FIRE_CONTROL := 4
## The highest upgrade level, and what each level above the first adds: to the
## health of every cube, and to the module's function (a weapon's damage,
## locomotion's thrust, a joint's turn rate).
const MAX_LEVEL := 3
const HEALTH_PER_LEVEL := 0.25
const FUNCTION_PER_LEVEL := 0.2

const CELL_SIZE := 0.5
const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
## How far past its cube a weapon's barrel reaches; shots start there.
const MUZZLE_REACH := 0.45


## One cube of a module.
class Cube:
	var cell: Vector3i
	## The cube's cell in module space, where a model names its piece.
	var offset: Vector3i
	var health: float
	## Its number in the module's mesh (see ModuleView).
	var index := 0
	## The colour its material is multiplied by: for a box, its colour.
	var color := Color.WHITE
	## For a cube drawn as a box: its size and where it sits from the cell
	## centre, leaving gaps to other modules.
	var box_size := Vector3.ONE * CELL_SIZE
	var box_offset := Vector3.ZERO


var type: ModuleType
## Robot-space cell of the module's (0, 0, 0) cube.
var origin: Vector3i
## Direction the module faces in robot space (a unit axis).
var facing: Vector3i
## Every cell the module was built with. It keeps linking its neighbours
## through all of them until it is destroyed.
var footprint: Array[Vector3i] = []
## The cubes still standing.
var cubes: Array[Cube] = []
var cooldown := 0.0
## The rotating joint this module is mounted on, or null on the hull.
var mount: RobotModule
## Its mesh and colliders while it is part of a robot.
var view: ModuleView
## For a gun: how far it is tilted up from its design pose, in radians.
var elevation := 0.0
## For a joint: how far it has turned what it carries about its axis, in
## radians; for a rotor about the vertical, counter-clockwise seen from above.
var yaw := 0.0
## For a joint its motor drives (see JointMotor): how fast it turns, in
## radians per second, positive as yaw grows. 0 for anything else.
var joint_speed := 0.0
## For a wheel: how far it has rolled, as an angle in radians within half a
## turn either way, growing as it rolls forward. 0 for anything else.
var spin := 0.0
## For a wheel: how far it is steered, in radians, positive to the left. 0 for
## anything else, and for a wheel that does not steer.
var steer := 0.0
## Upgrade level, from 1 to MAX_LEVEL.
var level := 1
## The bonuses it holds now, as SHIELDED, PAIRED and FIRE_CONTROL bits; the
## robot recomputes them whenever a module changes state.
var bonuses := 0


func _init(module_type: ModuleType, at_cell: Vector3i, facing_dir := Vector3i(0, 0, -1), upgrade_level := 1) -> void:
	type = module_type
	origin = at_cell
	facing = facing_dir
	level = clampi(upgrade_level, 1, MAX_LEVEL)
	var basis := facing_basis(facing_dir)
	for offset in module_type.cubes:
		var cube := Cube.new()
		cube.cell = at_cell + Vector3i((basis * Vector3(offset)).round())
		cube.offset = offset
		cube.health = max_cube_health()
		footprint.append(cube.cell)
		cubes.append(cube)


func cube_at(cell: Vector3i) -> Cube:
	for cube in cubes:
		if cube.cell == cell:
			return cube
	return null


func share_left() -> float:
	return float(cubes.size()) / footprint.size()


func state() -> State:
	if cubes.size() == footprint.size():
		return State.INTACT
	var share := share_left()
	if share >= type.working_threshold:
		return State.WORKING
	if share >= type.damaged_threshold and not cubes.is_empty():
		return State.DAMAGED
	return State.DESTROYED


## True when the module breaks by sections and every cube of some section is
## gone, whatever share of its cubes is left. A section is the cubes of the
## type that share their coordinates on the type's section axes, in module
## space.
func is_cut() -> bool:
	if type.section_axes == Vector3i.ZERO:
		return false
	var standing := {}
	for cube in cubes:
		standing[cube.offset * type.section_axes] = true
	for offset in type.cubes:
		if not standing.has(offset * type.section_axes):
			return true
	return false


## Whether the module does what it is for: fires, drives or turns. Below its
## working threshold it has stopped.
func works() -> bool:
	return state() == State.INTACT or state() == State.WORKING


## Health of each of its cubes when whole, raised by its level.
func max_cube_health() -> float:
	return type.cube_health * (1.0 + HEALTH_PER_LEVEL * (level - 1))


## What its level multiplies its function by.
func level_factor() -> float:
	return 1.0 + FUNCTION_PER_LEVEL * (level - 1)


func has_bonus(bonus: int) -> bool:
	return bonuses & bonus != 0


## Damage of each of its shots: the type's, raised by its level and by being
## paired with another weapon.
func damage() -> float:
	return type.damage * level_factor() * (BonusRules.PAIRED_DAMAGE if has_bonus(PAIRED) else 1.0)


## The part of its shots' damage that is their hit: all of it, unless they
## explode.
func hit_damage() -> float:
	return damage() * (1.0 - type.blast_share)


## The blast its shots go off with, or null when they do not explode.
func blast() -> Reaction:
	if type.blast_share <= 0.0:
		return null
	var made := Reaction.new()
	made.blast_radius = type.blast_radius
	made.blast_damage = damage() * type.blast_share
	made.blast_push = type.blast_push
	return made


## Share of a hit's damage it takes: less when shielded by a neighbour.
func damage_taken_factor() -> float:
	return BonusRules.SHIELDED_DAMAGE if has_bonus(SHIELDED) else 1.0


## True while the module gives and receives its own and neighbour bonuses.
func gives_bonuses() -> bool:
	return works()


## True while the module counts towards circuit (set) bonuses.
func counts_for_circuits() -> bool:
	return state() == State.INTACT


## Seconds between shots: fewer in a fire-control circuit. Pass a base interval
## to scale another rhythm, such as a volley.
func fire_interval(base := -1.0) -> float:
	var interval := type.fire_interval if base < 0.0 else base
	return interval * (BonusRules.FIRE_CONTROL_INTERVAL if has_bonus(FIRE_CONTROL) else 1.0)


func mass() -> float:
	return cubes.size() * type.cube_mass


## The transform that carries this module from its design pose to where its
## joint has turned it and, for a gun, tilted up or down, in robot space.
func pose() -> Transform3D:
	return mount_pose() * elevated(elevation)


## The pose the module's mount alone gives it: identity on the hull. A gun's
## firing arc is measured in it, so tilting the gun does not move the arc.
func mount_pose() -> Transform3D:
	return mount.joint_transform() if mount else Transform3D.IDENTITY


## For a gun that faces level: the turn that tilts it up by an angle in radians,
## about its trunnion.
func elevated(angle: float) -> Transform3D:
	if angle == 0.0:
		return Transform3D.IDENTITY
	var pivot := trunnion()
	var turn := Basis((facing_basis(facing) * Vector3.RIGHT).normalized(), angle)
	return Transform3D(turn, pivot - turn * pivot)


## The point of a gun's barrel axis it tilts about, in the design pose: its
## type's trunnion ahead of the back end.
func trunnion() -> Vector3:
	var along := Vector3(facing)
	var axis := cell_center(muzzle_cell()) + facing_basis(facing) * type.muzzle_offset
	var back := INF
	for cell in footprint:
		back = minf(back, cell_center(cell).dot(along))
	return axis + along * (back - CELL_SIZE * 0.5 + type.trunnion - axis.dot(along))


## How far a gun tilts, in radians, to point at a place given in its mount's
## space, within what it shoots; none for one that faces up or down.
func elevation_towards(point: Vector3) -> float:
	if facing.y != 0:
		return 0.0
	var to_point := point - trunnion()
	var wanted := atan2(to_point.y, Vector2(to_point.x, to_point.z).length())
	return clampf(wanted, deg_to_rad(type.min_pitch_degrees), deg_to_rad(type.max_pitch_degrees))


## For a joint: the turn it applies to what it carries, about its axis through
## the middle of the joint.
func joint_transform() -> Transform3D:
	var pivot := footprint_center()
	var turn := Basis(joint_axis(), yaw)
	return Transform3D(turn, pivot - turn * pivot)


## For a joint: the axis it turns about, in robot space. Vertical, unless its
## type names an axis, which then turns with the module's facing.
func joint_axis() -> Vector3:
	if type.joint_axis == Vector3i.ZERO:
		return Vector3.UP
	return (facing_basis(facing) * Vector3(type.joint_axis)).normalized()


## The middle of the box around every cell the module was built with, in robot
## space and in its design pose.
func footprint_center() -> Vector3:
	var low := Vector3(footprint[0])
	var high := low
	for cell in footprint:
		low = low.min(Vector3(cell))
		high = high.max(Vector3(cell))
	return cell_center(Vector3i.ZERO) + (low + high) * 0.5 * CELL_SIZE


## Centre of a cell in robot space. The robot's origin is on the floor, at the
## corner shared by cells (0, 0, 0), (-1, 0, 0), (0, 0, -1) and (-1, 0, -1), so a
## design an even number of cells wide is centred on it.
static func cell_center(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3.ONE * 0.5) * CELL_SIZE


## The cell holding a point in robot space.
static func cell_at(point: Vector3) -> Vector3i:
	return Vector3i((point / CELL_SIZE).floor())


## The robot-space cell of the cube shots leave from.
func muzzle_cell() -> Vector3i:
	return origin + Vector3i((facing_basis(facing) * Vector3(type.muzzle_cube)).round())


## Where a weapon's shots start, in robot space: past the muzzle cube, moved by
## the type's muzzle offset onto the barrel's axis. When the muzzle cube is
## gone, shots leave from the standing cube furthest along the facing.
func muzzle_local() -> Vector3:
	var cell := muzzle_cell()
	var offset := facing_basis(facing) * type.muzzle_offset
	if cube_at(cell) == null and not cubes.is_empty():
		offset = Vector3.ZERO
		cell = cubes[0].cell
		for cube in cubes:
			if Vector3(cube.cell - cell).dot(Vector3(facing)) > 0.0:
				cell = cube.cell
	return cell_center(cell) + offset + Vector3(facing) * (CELL_SIZE * 0.5 + MUZZLE_REACH)


## True when the given robot-space direction can attach to a neighbour.
func is_face_open(direction: Vector3i) -> bool:
	var basis := facing_basis(facing)
	for face in type.blocked_faces:
		if Vector3i((basis * Vector3(face)).round()) == direction:
			return false
	return true


## Rotation that turns module space (facing -Z) into robot space.
static func facing_basis(facing_dir: Vector3i) -> Basis:
	if facing_dir == UP:
		return Basis(Vector3.RIGHT, PI * 0.5)
	if facing_dir == DOWN:
		return Basis(Vector3.RIGHT, -PI * 0.5)
	return Basis(Vector3.UP, atan2(-float(facing_dir.x), -float(facing_dir.z)))
