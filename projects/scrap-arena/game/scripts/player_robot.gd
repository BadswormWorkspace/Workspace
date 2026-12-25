class_name PlayerRobot
extends RobotBody

## The player's robot. It drives relative to the camera, turns towards the view
## direction and fires every weapon whose arc covers the crosshair.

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
	drive(Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y), delta)
	if alive:
		rotation.y = lerp_angle(rotation.y, view_yaw, 1.0 - exp(-turn_rate * delta))
	if alive and camera_rig and camera_rig.is_aim_active() and Input.is_action_pressed(InputActions.FIRE):
		fire_weapons_at(_aim_point(), Layers.PLAYER_SHOTS)


## Fires every weapon covering the crosshair once, ignoring cooldowns.
func fire_once() -> void:
	if camera_rig:
		fire_weapons_at(_aim_point(), Layers.PLAYER_SHOTS, true)


## One-line state for the HUD.
func get_status_text() -> String:
	if not alive:
		return "Core destroyed - press R to restart"
	var core := get_core()
	var states := count_states()
	return "Core %d/%d | Weapons %d | Mobility %d%% | Modules: %d intact, %d working, %d damaged" % [
		ceili(core.cubes[0].health), int(core.type.cube_health), get_weapons().size(),
		roundi(get_mobility() * 100.0), states.get(RobotModule.State.INTACT, 0),
		states.get(RobotModule.State.WORKING, 0), states.get(RobotModule.State.DAMAGED, 0)]


func _aim_point() -> Vector3:
	var exclude: Array[RID] = [get_rid()]
	return camera_rig.get_aim_point(exclude)
