class_name RobotModule
extends RefCounted

## One placed module at runtime: its type, where it sits and faces, the cubes
## still standing, and its weapon cooldown. Its state follows the share of
## cubes left, with thresholds from its type:
##   intact     all cubes      full function, all bonuses
##   working    >= working     full function, own and neighbour bonuses
##   damaged    >= damaged     reduced function, no bonuses, still links
##   destroyed  below damaged  no function; the remaining cubes fall off

enum State { INTACT, WORKING, DAMAGED, DESTROYED }

const CELL_SIZE := 1.0
const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
## How far past its cube a weapon's barrel reaches; shots start there.
const MUZZLE_REACH := 0.45


## One cube of a module.
class Cube:
	var cell: Vector3i
	var health: float
	var mesh: MeshInstance3D
	var collider: CollisionShape3D
	var material: StandardMaterial3D
	## Where the mesh sits from the cell centre, to leave gaps to other modules.
	var mesh_offset := Vector3.ZERO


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
## For a rotating joint: how far it has turned what it carries, in radians,
## counter-clockwise seen from above.
var yaw := 0.0


func _init(module_type: ModuleType, at_cell: Vector3i, facing_dir := Vector3i(0, 0, -1)) -> void:
	type = module_type
	origin = at_cell
	facing = facing_dir
	var basis := facing_basis(facing_dir)
	for offset in module_type.cubes:
		var cube := Cube.new()
		cube.cell = at_cell + Vector3i((basis * Vector3(offset)).round())
		cube.health = module_type.cube_health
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


## Share of its function the module delivers in its current state.
func function_factor() -> float:
	match state():
		State.INTACT, State.WORKING:
			return 1.0
		State.DAMAGED:
			return type.damaged_function
	return 0.0


## True while the module gives and receives its own and neighbour bonuses.
func gives_bonuses() -> bool:
	return state() == State.INTACT or state() == State.WORKING


## True while the module counts towards circuit (set) bonuses.
func counts_for_circuits() -> bool:
	return state() == State.INTACT


## Seconds between shots in the current state: a damaged weapon fires more
## slowly. Pass a base interval to scale another rhythm, such as a volley.
func fire_interval(base := -1.0) -> float:
	return (type.fire_interval if base < 0.0 else base) / maxf(function_factor(), 0.01)


func mass() -> float:
	return cubes.size() * type.cube_mass


## The transform that carries this module from its design pose to where its
## joint has turned it, in robot space. Identity on the hull.
func pose() -> Transform3D:
	return mount.joint_transform() if mount else Transform3D.IDENTITY


## For a rotating joint: the turn it applies to what it carries, about the
## vertical axis through its first cube.
func joint_transform() -> Transform3D:
	var pivot := cell_center(origin)
	var turn := Basis(Vector3.UP, yaw)
	return Transform3D(turn, pivot - turn * pivot)


## Centre of a cell in robot space; the robot's origin is the floor level under
## cell (0, 0, 0).
static func cell_center(cell: Vector3i) -> Vector3:
	return Vector3(cell) * CELL_SIZE + Vector3(0.0, CELL_SIZE * 0.5, 0.0)


## The robot-space cell of the cube shots leave from.
func muzzle_cell() -> Vector3i:
	return origin + Vector3i((facing_basis(facing) * Vector3(type.muzzle_cube)).round())


## Where a weapon's shots start, in robot space. When the muzzle cube is gone,
## shots leave from the standing cube furthest along the facing.
func muzzle_local() -> Vector3:
	var cell := muzzle_cell()
	if cube_at(cell) == null and not cubes.is_empty():
		cell = cubes[0].cell
		for cube in cubes:
			if Vector3(cube.cell - cell).dot(Vector3(facing)) > 0.0:
				cell = cube.cell
	return cell_center(cell) + Vector3(facing) * (CELL_SIZE * 0.5 + MUZZLE_REACH)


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
