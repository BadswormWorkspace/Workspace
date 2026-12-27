extends SceneTree

## Native captures of the debug hangar scene, for the evidence of Task 5 of the
## debug hangar plan: the editor on the hangar's platform, the view through the
## hangar's door to the yard and the copy waiting there, and the driven test.
## The real scene runs with its own cameras, panel and HUD; the hangar starts
## from the vehicle (the save is pointed at a file that does not exist, so the
## user's own save is neither read nor written), the orbit camera is turned
## through its own angles, and the test is driven by the W key's action. Run
## from the game folder with a window (rendering needs one), the folder where
## the PNGs go first:
##   godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_scene.gd -- <folder>
## Saves, in the folder:
##   debug-hangar-stage-5-editor.png     the editor: the vehicle on the platform, the panel
##   debug-hangar-stage-5-door.png       the orbit camera behind the vehicle, through the door to the yard
##   debug-hangar-stage-5-test-drive.png the driven test: the copy driven up the ramp, the fight HUD
##   debug-hangar-stage-5-back.png       T again: the editor as it was left
## It is not part of the test suite and prints where each capture went.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const NO_SAVE := "user://capture_debug_hangar_scene_missing.tres"
const SETTLE_FRAMES := 30
## How long W is held before the test-drive capture, in physics frames.
const DRIVE_FRAMES := 130

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <folder for the PNGs>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	InputActions.ensure()
	Arena.enemies_enabled = false
	DebugHangar.save_path = NO_SAVE
	var arena: Arena = load(HANGAR_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	var hangar := arena.debug_hangar
	await _capture(args[0], "editor", SETTLE_FRAMES, hangar.workshop)

	# Behind the vehicle, low, a little to its left: the door and the yard ahead.
	hangar.workshop._yaw = deg_to_rad(-15.0)
	hangar.workshop._pitch = deg_to_rad(-16.0)
	hangar.workshop._distance = 11.0
	await _capture(args[0], "door", SETTLE_FRAMES, hangar.workshop)

	hangar.start_test()
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in DRIVE_FRAMES:
		await physics_frame
	await _capture(args[0], "test-drive", 0)
	Input.action_release(InputActions.MOVE_FORWARD)

	hangar.end_test()
	await _capture(args[0], "back", SETTLE_FRAMES, hangar.workshop)
	DebugHangar.save_path = DebugHangar.SAVE_PATH
	quit(_failures)


## With the workshop given, it points at nothing first: the desktop's mouse over
## the window would otherwise show a ghost wherever it happens to be.
func _capture(folder: String, name: String, settle := SETTLE_FRAMES, workshop: Workshop = null) -> void:
	for i in settle:
		if workshop:
			workshop._mouse = Vector2(-1.0, -1.0)
			workshop._point_at_nothing()
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/debug-hangar-stage-5-%s.png" % [folder, name]
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		_failures += 1
		push_error("could not save %s (%d)" % [path, error])
	else:
		print("saved %s" % path)
