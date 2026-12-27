extends SceneTree

## Native captures of the debug hangar's preview loop, for the evidence of
## Task 6 of the debug hangar plan: the copy driving the loop in the yard, seen
## from the editor through the hangar's door, at moments of the loop, and a new
## copy at the start after an edit. The real scene runs with its own camera,
## panel and loop; the hangar starts from the vehicle (the save is pointed at a
## file that does not exist, so the user's own save is neither read nor
## written) and the orbit camera is turned behind the vehicle, as in the door
## capture of Task 5. Run from the game folder with a window (rendering needs
## one), the folder where the PNGs go first:
##   godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_loop.gd -- <folder>
## Saves, in the folder, debug-hangar-stage-6-<moment>.png for each of MOMENTS
## (seconds into the loop), then debug-hangar-stage-6-after-edit.png, a
## turret gun mounted on top and EDIT_SECONDS of the new loop run. It is not
## part of the test suite and prints where each capture went.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const NO_SAVE := "user://capture_debug_hangar_loop_missing.tres"
## The moments captured, by name, in seconds from the loop's start.
const MOMENTS := {"ramp": 2.3, "turn": 4.4, "fire": 7.6}
const EDIT_SECONDS := 0.6
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]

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
	var workshop := hangar.workshop
	# Behind the vehicle, low, a little to its left: the door and the yard ahead.
	workshop._yaw = deg_to_rad(-15.0)
	workshop._pitch = deg_to_rad(-16.0)
	workshop._distance = 11.0
	await process_frame
	hangar.respawn_copy()
	for moment: String in MOMENTS:
		while hangar.loop.time < float(MOMENTS[moment]):
			_point_at_nothing(workshop)
			await physics_frame
		await _capture(args[0], moment, workshop)
		print("  copy at %s, loop step %s, %.2f s" % [arena.player.global_position, hangar.loop.current()["name"], hangar.loop.time])
	_mount_on_top(workshop)
	while hangar.loop.time < EDIT_SECONDS:
		_point_at_nothing(workshop)
		await physics_frame
	await _capture(args[0], "after-edit", workshop)
	print("  copy at %s with %d modules, loop %.2f s" % [arena.player.global_position, arena.player.get_modules().size(), hangar.loop.time])
	DebugHangar.save_path = DebugHangar.SAVE_PATH
	quit(_failures)


## The desktop's mouse over the window would otherwise show a ghost wherever
## it happens to be.
func _point_at_nothing(workshop: Workshop) -> void:
	workshop._mouse = Vector2(-1.0, -1.0)
	workshop._point_at_nothing()


func _mount_on_top(workshop: Workshop) -> void:
	workshop.select(&"vehicle_gun", 1)
	var cells: Array[Vector3i] = []
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			cells.append_array(module.footprint)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, a.z, a.x] < [-b.y, b.z, b.x])
	for normal in NORMALS:
		for cell in cells:
			workshop.hover_face(cell, normal)
			if not workshop.candidate.is_empty() and workshop.candidate_reason == DesignRules.OK:
				print("mounted: %s" % workshop.place_selected())
				return
	_failures += 1


func _capture(folder: String, name: String, workshop: Workshop) -> void:
	_point_at_nothing(workshop)
	await RenderingServer.frame_post_draw
	var path := "%s/debug-hangar-stage-6-%s.png" % [folder, name]
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		_failures += 1
	print("%s: %s" % [path, "saved" if error == OK else "error %d" % error])
