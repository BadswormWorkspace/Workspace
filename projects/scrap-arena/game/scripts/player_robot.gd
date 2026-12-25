class_name PlayerRobot
extends RobotBody

## The player's robot. Every weapon whose arc covers the crosshair fires, and
## rotating joints turn towards it. How it moves depends on its locomotion:
## - legs: it moves relative to the camera. Without a joint it turns to the
##   view; with one it faces where it walks, or walks backwards when that is
##   nearer the view, and turns to the view only when the joint cannot reach.
## - tracks: forward and back move along the hull, left and right turn it on
##   the spot.

const DESIGN_PATH := "res://data/robots/player_starter.tres"

@export var turn_rate := 8.0

var camera_rig: CameraRig


func _ready() -> void:
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.PROPS | Layers.ENEMIES
	if design == null:
		design = load(DESIGN_PATH)
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var input := Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var view_yaw := camera_rig.yaw if camera_rig else rotation.y
	if get_handling() == ModuleType.Handling.TRACKS:
		_drive_tracks(input, delta)
	else:
		_drive_free(input, view_yaw, delta)
	if alive and camera_rig and camera_rig.is_aim_active():
		var point := _aim_point()
		aim_joints_at(point, delta)
		if Input.is_action_pressed(InputActions.FIRE):
			fire_weapons_at(point, Layers.PLAYER_SHOTS)


func _drive_free(input: Vector2, view_yaw: float, delta: float) -> void:
	var wish := Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	drive(wish, delta)
	if not alive:
		return
	var heading := view_yaw if get_joints().is_empty() else _heading_with_joint(wish, view_yaw)
	rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-turn_rate * delta))


## Where a robot on legs with a rotating joint faces.
func _heading_with_joint(wish: Vector3, view_yaw: float) -> float:
	if wish.length_squared() > 0.01:
		var walk_yaw := atan2(-wish.x, -wish.z)
		if absf(angle_difference(view_yaw, walk_yaw)) > PI * 0.5 + 0.01:
			walk_yaw = wrapf(walk_yaw + PI, -PI, PI) # walk backwards
		return walk_yaw
	var reach := PI
	for joint in get_joints():
		reach = minf(reach, deg_to_rad(joint.type.yaw_limit_degrees))
	if absf(angle_difference(rotation.y, view_yaw)) > reach - deg_to_rad(15.0):
		return view_yaw
	return rotation.y


func _drive_tracks(input: Vector2, delta: float) -> void:
	if alive:
		var turn := -input.x * deg_to_rad(get_hull_turn_rate_degrees()) * get_mobility() * delta
		rotation.y = wrapf(rotation.y + turn, -PI, PI)
	drive(-global_basis.z * -input.y, delta)


## Fires every weapon covering the crosshair once, ignoring cooldowns.
func fire_once() -> void:
	if camera_rig:
		fire_weapons_at(_aim_point(), Layers.PLAYER_SHOTS, true)


## One-line state for the HUD.
func get_status_text() -> String:
	if not alive:
		return "Core destroyed - press R to restart"
	var core := get_core()
	var core_health := 0.0
	for cube in core.cubes:
		core_health += cube.health
	var states := count_states()
	return "%s | Core %d/%d | Weapons %d | Mobility %d%% | Modules: %d intact, %d working, %d damaged" % [
		design.display_name, ceili(core_health), roundi(core.type.cube_health * core.type.cubes.size()), get_weapons().size(),
		roundi(get_mobility() * 100.0), states.get(RobotModule.State.INTACT, 0),
		states.get(RobotModule.State.WORKING, 0), states.get(RobotModule.State.DAMAGED, 0)]


func _aim_point() -> Vector3:
	var exclude: Array[RID] = [get_rid()]
	return camera_rig.get_aim_point(exclude)
