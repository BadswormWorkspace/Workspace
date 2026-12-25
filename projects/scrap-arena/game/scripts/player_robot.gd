class_name PlayerRobot
extends CharacterBody3D

## Stage 1 player robot: a fixed shape made of cubes. It moves relative to the
## camera, turns towards the view direction and fires at the crosshair.
## Stage 2 replaces the fixed shape with blocks defined by data.

const BLOCK_SIZE := 1.0
## Fixed shape in block cells: x right, y up, z back (the robot faces -Z).
const SHAPE := [
	{"cell": Vector3i(-1, 0, -1), "kind": "frame"},
	{"cell": Vector3i(0, 0, -1), "kind": "frame"},
	{"cell": Vector3i(1, 0, -1), "kind": "frame"},
	{"cell": Vector3i(-1, 0, 0), "kind": "frame"},
	{"cell": Vector3i(0, 0, 0), "kind": "frame"},
	{"cell": Vector3i(1, 0, 0), "kind": "frame"},
	{"cell": Vector3i(0, 1, 0), "kind": "core"},
	{"cell": Vector3i(1, 1, -1), "kind": "weapon"},
]
const KIND_COLORS := {
	"frame": Color(0.45, 0.47, 0.5),
	"core": Color(0.95, 0.8, 0.25),
	"weapon": Color(0.85, 0.3, 0.25),
}

@export var move_speed := 9.0
@export var acceleration := 40.0
@export var turn_rate := 8.0
@export var fire_interval := 0.12
@export var projectile_speed := 70.0

var camera_rig: CameraRig
var projectiles: ProjectileSystem
var shots_fired := 0

var _cooldown := 0.0
var _muzzle: Marker3D


func _ready() -> void:
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.PROPS | Layers.ENEMIES
	_build_shape()


func _physics_process(delta: float) -> void:
	_move(delta)
	_update_fire(delta)


## Fires one projectile from the weapon's muzzle towards the crosshair.
func fire_once() -> void:
	if projectiles == null or camera_rig == null:
		return
	var from := _muzzle.global_position
	var exclude: Array[RID] = [get_rid()]
	var direction := from.direction_to(camera_rig.get_aim_point(exclude))
	if direction.is_zero_approx():
		direction = -global_basis.z
	if projectiles.spawn(from, direction * projectile_speed, Layers.PLAYER_SHOTS):
		shots_fired += 1


func get_muzzle_position() -> Vector3:
	return _muzzle.global_position


func _move(delta: float) -> void:
	var input := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var view_yaw := camera_rig.yaw if camera_rig else rotation.y
	var wish := Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish * move_speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, view_yaw, 1.0 - exp(-turn_rate * delta))


func _update_fire(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0 or camera_rig == null or not camera_rig.is_aim_active():
		return
	if Input.is_action_pressed(InputActions.FIRE):
		_cooldown = fire_interval
		fire_once()


func _build_shape() -> void:
	var low := Vector3(INF, INF, INF)
	var high := -low
	for block: Dictionary in SHAPE:
		var cell: Vector3i = block["cell"]
		var kind: String = block["kind"]
		var center := Vector3(cell) * BLOCK_SIZE + Vector3(0.0, BLOCK_SIZE * 0.5, 0.0)
		var mesh := Graybox.box_mesh_instance(Vector3.ONE * BLOCK_SIZE * 0.96, Graybox.make_material(KIND_COLORS[kind]))
		mesh.name = "%s_%d_%d_%d" % [kind, cell.x, cell.y, cell.z]
		mesh.position = center
		add_child(mesh)
		low = low.min(center - Vector3.ONE * BLOCK_SIZE * 0.5)
		high = high.max(center + Vector3.ONE * BLOCK_SIZE * 0.5)
		if kind == "weapon":
			_muzzle = Marker3D.new()
			_muzzle.name = "Muzzle"
			_muzzle.position = center + Vector3(0.0, 0.0, -BLOCK_SIZE * 0.7)
			add_child(_muzzle)
			var barrel := Graybox.box_mesh_instance(Vector3(0.25, 0.25, 0.6), Graybox.make_material(KIND_COLORS["weapon"]))
			barrel.name = "Barrel"
			barrel.position = center + Vector3(0.0, 0.0, -BLOCK_SIZE * 0.6)
			add_child(barrel)
	# One box collider around the whole shape for stage 1; stage 2 gives each
	# block its own collider.
	var collider := Graybox.box_collider(high - low)
	collider.position = (low + high) * 0.5
	add_child(collider)
