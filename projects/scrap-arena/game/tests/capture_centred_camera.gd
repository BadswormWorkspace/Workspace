extends SceneTree

## Stills of the centred camera for the evidence of #326: every design the
## player can choose at the starting pitch, with its turret ahead and turned;
## looking round with the aim point in view and behind; and under the workshop's
## deck. Run from the game folder with a window (rendering needs one):
##   godot --path . --resolution 1280x720 -s res://tests/capture_centred_camera.gd -- <folder>
## It is not part of the test suite.

const DISTRICT := "res://scenes/district.tscn"
const M1 := "res://scenes/arena.tscn"
const PLACE := Vector3(0.0, 0.05, 24.0)
## Under the upper floor of the workshop, 4.5 m up.
const UNDER_DECK := Vector3(-21.0, 0.05, -37.0)

var _folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	for path: String in DistrictLevel.PLAYER_DESIGNS:
		await _stills_of(DISTRICT, path)
	for path: String in M1Level.PLAYER_DESIGNS.slice(0, 2):
		await _stills_of(M1, path)
	quit()


func _stills_of(scene: String, path: String) -> void:
	Arena.player_design_path = path
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	current_scene = arena
	# So that the mouse neither turns the view nor fires.
	arena.camera_rig.capture_mouse_on_start = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if arena.dummy:
		arena.dummy.fire_enabled = false
	var rig := arena.camera_rig
	rig.force_aim = true
	var what := path.get_file().get_basename()
	if scene == DISTRICT:
		arena.teleport_player(PLACE, 0.0)
	await _seconds(2.0)
	await _still("%s-ahead" % what)
	arena.player.rotation.y = deg_to_rad(50.0)
	arena.player.reset_physics_interpolation()
	await _seconds(3.0)
	await _still("%s-hull-turned" % what)
	if scene == DISTRICT:
		_right_button(true)
		rig.turn_by(Vector2(deg_to_rad(25.0) / rig.mouse_sensitivity, 0.0))
		await _seconds(0.5)
		await _still("%s-looking-round" % what)
		rig.turn_by(Vector2(deg_to_rad(110.0) / rig.mouse_sensitivity, 0.0))
		await _seconds(0.5)
		await _still("%s-point-behind" % what)
		_right_button(false)
		await _seconds(0.5)
		await _still("%s-released" % what)
		arena.teleport_player(UNDER_DECK, 0.0)
		await _seconds(2.0)
		await _still("%s-under-deck" % what)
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
