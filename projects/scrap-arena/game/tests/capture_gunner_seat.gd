extends SceneTree

## Stills of the gunner's seat for the evidence of #338, with the vehicle and the
## tank: level, looking down, the hull turned under the aim, looking round, an
## enemy warning ahead with an arc of a hit, its own shot, and the turret lost.
## Run from the game folder with a window (rendering needs one):
##   godot --path . --resolution 1280x720 -s res://tests/capture_gunner_seat.gd -- <folder>
## It is not part of the test suite. It never changes the player's choice of view.

const DISTRICT := "res://scenes/district.tscn"
const PLACE := Vector3(0.0, 0.05, 24.0)

var _folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	BonusRules.enabled = false
	InputActions.ensure()
	ViewChoice.gunner_seat = true
	for path: String in DistrictLevel.PLAYER_DESIGNS:
		await _stills_of(path)
	quit()


func _stills_of(path: String) -> void:
	Arena.player_design_path = path
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	current_scene = arena
	# So that the mouse neither turns the view nor fires.
	arena.camera_rig.capture_mouse_on_start = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var rig := arena.camera_rig
	rig.force_aim = true
	var what := path.get_file().get_basename()
	var enemy := arena.keep_only_enemy(arena.enemies[0].enemy_type.id)
	arena.teleport_player(PLACE, 0.0)
	rig.pitch = 0.0
	await _seconds(2.0)
	await _still("%s-seat-level" % what)
	rig.pitch = deg_to_rad(-25.0)
	await _seconds(0.5)
	await _still("%s-seat-down" % what)
	rig.pitch = deg_to_rad(-8.0)
	arena.player.rotation.y = deg_to_rad(50.0)
	arena.player.reset_physics_interpolation()
	await _seconds(3.0)
	await _still("%s-seat-hull-turned" % what)
	_right_button(true)
	rig.turn_by(Vector2(deg_to_rad(30.0) / rig.mouse_sensitivity, 0.0))
	await _seconds(0.5)
	await _still("%s-seat-looking-round" % what)
	_right_button(false)
	arena.stage_enemy(enemy)
	enemy.set_physics_process(false)
	enemy.phase = EnemyRobot.Phase.TELEGRAPH
	enemy.telegraph_time = enemy.enemy_type.telegraph_seconds * 0.5
	await _seconds(2.0)
	arena.player.take_hit(0.1, arena.player.get_center_global(), Vector3(-30.0, 0.0, 0.0))
	await _seconds(0.1)
	await _still("%s-seat-enemy" % what)
	arena.player.fire_once()
	await _seconds(0.07)
	await _still("%s-seat-shot" % what)
	await _seconds(2.0)
	arena.player.destroy_module(arena.player.get_joints()[0])
	await _seconds(1.5)
	await _still("%s-seat-turret-lost" % what)
	arena.free()
	await process_frame


func _right_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _folder.path_join(name + ".png")
	print("%s: %s" % [name, error_string(root.get_texture().get_image().save_png(path))])


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame
