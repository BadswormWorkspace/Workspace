class_name RobotBlock
extends RefCounted

## One placed block at runtime: its type, cell and facing, its current health
## and weapon cooldown, and the nodes that draw and collide it.

const CELL_SIZE := 1.0
const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
## How far past its face a weapon's barrel reaches; shots start there.
const MUZZLE_REACH := 0.45

var type: BlockType
## Lowest corner cell of the footprint.
var cell: Vector3i
## Direction the block faces in robot space (a unit axis).
var facing: Vector3i
var health: float
var cooldown := 0.0

var mesh: MeshInstance3D
var collider: CollisionShape3D
var material: StandardMaterial3D


func _init(block_type: BlockType, at_cell: Vector3i, facing_dir := Vector3i(0, 0, -1)) -> void:
	type = block_type
	cell = at_cell
	facing = facing_dir
	health = block_type.max_health


## Every cell the block occupies.
func occupied_cells() -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for x in type.size.x:
		for y in type.size.y:
			for z in type.size.z:
				cells.append(cell + Vector3i(x, y, z))
	return cells


## Centre of the footprint in robot space; the robot's origin is the floor
## level under cell (0, 0, 0).
func center_local() -> Vector3:
	var size := Vector3(type.size) * CELL_SIZE
	return Vector3(cell) * CELL_SIZE + Vector3(0.0, CELL_SIZE * 0.5, 0.0) + (size - Vector3.ONE * CELL_SIZE) * 0.5


func size_local() -> Vector3:
	return Vector3(type.size) * CELL_SIZE


## Where a weapon's shots start, in robot space.
func muzzle_local() -> Vector3:
	return center_local() + Vector3(facing) * (size_local().dot(Vector3(facing).abs()) * 0.5 + MUZZLE_REACH)


## True when the given robot-space direction can attach to a neighbour.
func is_face_open(direction: Vector3i) -> bool:
	var basis := facing_basis(facing)
	for face in type.blocked_faces:
		if Vector3i((basis * Vector3(face)).round()) == direction:
			return false
	return true


func health_ratio() -> float:
	return clampf(health / type.max_health, 0.0, 1.0)


## Rotation that turns block space (facing -Z) into robot space.
static func facing_basis(facing_dir: Vector3i) -> Basis:
	if facing_dir == UP:
		return Basis(Vector3.RIGHT, PI * 0.5)
	if facing_dir == DOWN:
		return Basis(Vector3.RIGHT, -PI * 0.5)
	return Basis(Vector3.UP, atan2(-float(facing_dir.x), -float(facing_dir.z)))
