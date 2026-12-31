extends SceneTree

## Debug hangar scene and driven test: scenes/debug_hangar.tscn is an Arena in
## the "debug_hangar" level, with no waves, enemies or dummy, where a
## DebugHangar owns the sandbox workshop on the hangar's platform and the copy,
## the arena's player, standing in the yard. T (start_test, end_test) hands the
## player the copy and brings them back: the copy is built again from the
## design each time, so damage in a test never reaches the design. The hangar
## starts from its save, or from the vehicle when the save is missing or does
## not build, and Enter saves the design there and starts the district with
## it. Nothing in the district or the M1 arena leads to the hangar; the
## command-line option -- --debug-hangar does. The checks point the save at a
## file of their own and delete it afterwards. Run headless from the game
## folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_scene.gd
## Prints one line per check and exits with code 0 only when all pass.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const M1_SCENE := "res://scenes/arena.tscn"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
## How long W is held in the driven test, and what the copy covers from rest
## in that time, at least.
const SECONDS := 1.0
const MIN_DISTANCE := 2.0
## What the line a hangar prints when it starts begins with.
const START_LINE := "Debug hangar: editing"

var _failures := 0

## The save the checks use in place of the hangar's own: this process's alone,
## as every working copy on the PC shares user:// (#251).
var _test_save := "user://test_debug_hangar_scene_design_%d.tres" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	DebugHangar.save_path = _test_save
	_delete_save()
	_check_the_action()
	await _check_the_scene()
	await _check_the_driven_test()
	await _check_damage_stays_in_the_test()
	await _check_the_save_is_used()
	await _check_a_broken_save()
	await _check_enter_saves_and_starts_the_district()
	await _check_no_hangar_elsewhere()
	_check_the_command_line_option()
	_release_keys()
	_delete_save()
	DebugHangar.save_path = DebugHangar.SAVE_PATH
	Arena.player_design_path = STARTER_DESIGN

	print("debug hangar scene: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## T is the test drive's key, and the save's default is the hangar's own file.
func _check_the_action() -> void:
	var keys := PackedStringArray()
	var events: Array[InputEvent] = []
	if InputMap.has_action(&"test_drive"):
		events = InputMap.action_get_events(&"test_drive")
	for event in events:
		if event is InputEventKey:
			keys.append(OS.get_keycode_string((event as InputEventKey).physical_keycode))
	_expect(InputActions.TEST_DRIVE == &"test_drive" and keys == PackedStringArray(["T"]),
		"the test_drive action is bound to T (keys: %s)" % [keys])
	_expect(DebugHangar.SAVE_PATH == "user://debug_hangar_design.tres",
		"the hangar's save is user://debug_hangar_design.tres (%s)" % DebugHangar.SAVE_PATH)


## The scene is an arena in the hangar level: a DebugHangar with a sandbox
## workshop whose camera is current, on the platform inside the hangar, and the
## copy in the yard outside its door, built from its own copy of the same
## design and driven by the preview loop's controls. No wave, enemy, dummy or
## end screen; the yard has its ramp and its light props.
func _check_the_scene() -> void:
	_delete_save()
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	_expect(arena.level == "debug_hangar" and hangar is DebugHangar and hangar.get_parent() == arena,
		"scenes/debug_hangar.tscn is an arena in the debug_hangar level with a DebugHangar (%s)" % [hangar])
	if hangar == null:
		arena.free()
		return
	var workshop := hangar.workshop
	var copy := arena.player
	_expect(workshop != null and workshop.sandbox and workshop.camera.current and not hangar.testing,
		"the hangar has a sandbox workshop whose camera is current, not testing")
	_expect(copy != null and copy.design != workshop.design and copy.design.modules == workshop.design.modules
		and workshop.design.modules == (load(VEHICLE_DESIGN) as RobotDesign).modules,
		"with no save the copy and the workshop have the vehicle's design, each its own (%d modules)" % workshop.design.modules.size())
	_expect(copy.controls != null and copy.controls == hangar.loop.controls
		and arena.camera_rig.process_mode == Node.PROCESS_MODE_DISABLED and not arena.camera_rig.camera.current,
		"while editing the copy has the preview loop's controls and the arena's camera rig is off and not current")
	_expect(workshop.place.is_equal_approx(DebugHangarLevel.PLATFORM) and copy.global_position.distance_to(DebugHangarLevel.COPY_START.origin) < 0.2,
		"the workshop stands on the platform (%s) and the copy at the yard start (%s)" % [workshop.place.origin, copy.global_position])
	_expect(DebugHangarLevel.HANGAR.has_point(workshop.place.origin + Vector3.UP) and not DebugHangarLevel.HANGAR.has_point(copy.global_position + Vector3.UP),
		"the platform is inside the hangar and the yard start outside it")
	_expect(not arena.enemies_on and arena.get_enemies().is_empty() and arena.dummy == null and not arena.layout.has_dummy
		and arena.layout.waves.is_empty() and not arena.end_screen.visible and not arena.get_node("HUD/WaveBanner").visible,
		"no waves, no enemies, no dummy, no wave banner and no end screen")
	var light := 0
	for child in arena.get_children():
		var building := child as Building
		if building:
			for piece in building.get_pieces():
				if piece.type.light:
					light += 1
	_expect(arena.has_node("Ramp") and light > 0, "the yard has its ramp and breakable light props (%d light pieces)" % light)
	# W held while editing turns the orbit camera, not the copy: the copy keeps
	# the loop's controls, which move it as the loop's step says (the loop's
	# own checks, tests/test_debug_hangar_loop.gd, hold A against its sprint).
	# The half on the copy's move is weak: W is forward, and so is the sprint
	# the loop starts with, so W reaching the copy would move it the same way.
	# The check that tells the keys from the loop is the A one in
	# tests/test_debug_hangar_loop.gd (_check_the_editor_keys).
	var keys_reached := false
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in int(SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		keys_reached = keys_reached or copy.controls != hangar.loop.controls \
			or copy.controls.move != hangar.loop.current()["move"]
	_release_keys()
	_expect(not keys_reached, "while editing, W held for %.0f s leaves the copy to the loop's controls" % SECONDS)
	arena.free()
	await _physics_frames(2)


## start_test hands the copy to the player: the arena's camera is current, the
## workshop is off and its HUD hidden, and W moves the copy. end_test brings the
## editor back with a new copy at the start.
func _check_the_driven_test() -> void:
	_delete_save()
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var workshop := hangar.workshop
	hangar.start_test()
	await _physics_frames(2)
	var copy := arena.player
	_expect(hangar.testing and arena.camera_rig.camera.current and copy.controls == null
		and arena.camera_rig.process_mode != Node.PROCESS_MODE_DISABLED and arena.camera_rig.target == copy,
		"start_test: testing, the arena's camera is current and follows the copy, which has no controls")
	_expect(workshop.process_mode == Node.PROCESS_MODE_DISABLED and not (workshop.get_node("WorkshopHUD") as CanvasLayer).visible,
		"start_test: the workshop stops processing and hides its HUD")
	var start := copy.global_position
	var forward := -copy.global_basis.z
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	_release_keys()
	var ahead := (copy.global_position - start).dot(forward)
	_expect(ahead > MIN_DISTANCE, "in the test W held for %.0f s drives the copy %.2f m ahead (more than %.1f)" % [SECONDS, ahead, MIN_DISTANCE])
	hangar.end_test()
	await _physics_frames(2)
	var again := arena.player
	_expect(not hangar.testing and workshop.camera.current and not arena.camera_rig.camera.current
		and workshop.process_mode != Node.PROCESS_MODE_DISABLED and (workshop.get_node("WorkshopHUD") as CanvasLayer).visible,
		"end_test: the workshop's camera is current again, it processes and shows its HUD")
	_expect(again != copy and again.controls == hangar.loop.controls and again.global_position.distance_to(DebugHangarLevel.COPY_START.origin) < 0.2,
		"end_test: a new copy stands at the yard start with the loop's controls (%s)" % again.global_position)
	# T toggles the two.
	await _press_key(KEY_T)
	var by_key := hangar.testing
	await _press_key(KEY_T)
	_expect(by_key and not hangar.testing, "T starts the test and T again ends it")
	arena.free()
	await _physics_frames(2)


## Review Focus 3: a module the copy loses in a test is back on the editor's
## design and on the next copy.
func _check_damage_stays_in_the_test() -> void:
	_delete_save()
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var whole := hangar.workshop.design.modules.duplicate(true)
	hangar.start_test()
	await _physics_frames(2)
	var copy := arena.player
	var gun: RobotModule
	for module in copy.get_modules():
		if module.type.id == &"vehicle_gun":
			gun = module
	if gun:
		copy.destroy_module(gun)
	await _physics_frames(5)
	var lost := whole.size() - copy.get_modules().size()
	hangar.end_test()
	await _physics_frames(2)
	_expect(gun != null and lost > 0, "in the test the copy loses its gun (%d modules gone)" % lost)
	_expect(hangar.workshop.design.modules == whole and hangar.workshop.preview.get_modules().size() == whole.size(),
		"after end_test the workshop's design and the robot it shows have every module (%d of %d)" % [
			hangar.workshop.preview.get_modules().size(), whole.size()])
	_expect(arena.player.get_modules().size() == whole.size() and arena.player.design.modules == whole,
		"and so does the new copy (%d of %d)" % [arena.player.get_modules().size(), whole.size()])
	arena.free()
	await _physics_frames(2)


## A save that builds is where the hangar starts: the vehicle without its gun.
func _check_the_save_is_used() -> void:
	var saved: RobotDesign = (load(VEHICLE_DESIGN) as RobotDesign).duplicate(true)
	saved.modules = saved.modules.filter(func(entry: Dictionary) -> bool: return entry["type"] != &"vehicle_gun")
	ResourceSaver.save(saved, _test_save)
	var arena := await _hangar()
	_expect(arena.debug_hangar.workshop.design.modules == saved.modules and arena.player.design.modules == saved.modules,
		"with a save that builds, the workshop and the copy start from it (%d modules)" % saved.modules.size())
	arena.free()
	await _physics_frames(2)


## Review Focus 4: a save naming a module type the catalogue lacks, and an
## empty save, start the hangar from the vehicle.
func _check_a_broken_save() -> void:
	var vehicle := (load(VEHICLE_DESIGN) as RobotDesign).modules
	var unknown: RobotDesign = (load(VEHICLE_DESIGN) as RobotDesign).duplicate(true)
	unknown.modules.append({"type": &"no_such_module", "cell": Vector3i(0, 8, 0), "facing": Vector3i(0, 0, -1)})
	ResourceSaver.save(unknown, _test_save)
	var arena := await _hangar()
	_expect(arena.debug_hangar.workshop.design.modules == vehicle and arena.player.design.modules == vehicle,
		"with a save naming an unknown module type, the hangar starts from the vehicle")
	arena.free()
	await _physics_frames(2)
	FileAccess.open(_test_save, FileAccess.WRITE).close()
	arena = await _hangar()
	_expect(FileAccess.file_exists(_test_save) and arena.debug_hangar.workshop.design.modules == vehicle
		and arena.player.design.modules == vehicle, "with an empty save file, the hangar starts from the vehicle")
	arena.free()
	await _physics_frames(2)


## Enter saves the design, edited, and starts the district with the save as the
## player's design: its player has the saved modules.
func _check_enter_saves_and_starts_the_district() -> void:
	_delete_save()
	var arena := await _hangar()
	current_scene = arena
	var workshop := arena.debug_hangar.workshop
	var gun := -1
	for i in workshop.design.modules.size():
		if workshop.design.modules[i]["type"] == &"vehicle_gun":
			gun = i
	if gun >= 0:
		workshop.hover_face(workshop.design.modules[gun]["cell"], Vector3i(0, 1, 0))
	var removed := workshop.remove_hovered()
	await _physics_frames(2)
	var edited := workshop.design.modules.duplicate(true)
	_expect(removed == DesignRules.OK and arena.player.design.modules == edited,
		"the gun comes off in the editor (%s) and the copy in the yard is built again without it" % removed)
	await _press_key(KEY_ENTER)
	await _physics_frames(10)
	var saved := ResourceLoader.load(_test_save, "", ResourceLoader.CACHE_MODE_IGNORE) as RobotDesign
	_expect(saved != null and saved.modules == edited, "Enter writes the edited design to the save (%d modules)" % [
		saved.modules.size() if saved else -1])
	var district := current_scene as Arena
	_expect(district != null and district.level == "district" and Arena.player_design_path == _test_save
		and not is_instance_valid(arena), "and starts the district with the save as the player's design (%s)" % Arena.player_design_path)
	if district and district.player:
		_expect(_signature(DesignRules.design_of(district.player).modules) == _signature(edited),
			"the district's player has the saved design's modules (%d)" % district.player.get_modules().size())
	if district:
		district.free()
	current_scene = null
	Arena.player_design_path = ""
	await _physics_frames(2)


## The district and the M1 arena build no DebugHangar, and pressing every
## action of the game in the district brings none: R and the design keys
## start the district again, and that one has none either.
func _check_no_hangar_elsewhere() -> void:
	for path: String in [DISTRICT_SCENE, M1_SCENE]:
		Arena.player_design_path = ""
		var arena: Arena = load(path).instantiate()
		root.add_child(arena)
		current_scene = arena
		await _physics_frames(5)
		_expect(arena.debug_hangar == null and _hangars(root) == 0, "%s builds no DebugHangar" % path)
		if path == DISTRICT_SCENE:
			var pressed := PackedStringArray()
			for action in InputMap.get_actions():
				if String(action).begins_with("ui_"):
					continue
				pressed.append(String(action))
				for down: bool in [true, false]:
					var event := InputEventAction.new()
					event.action = action
					event.pressed = down
					Input.parse_input_event(event)
					await process_frame
			await _physics_frames(5)
			var now := current_scene as Arena
			_expect(_hangars(root) == 0 and now != null and now.level == "district" and InputActions.TEST_DRIVE in InputMap.get_actions(),
				"pressing every action in the district, T's included, brings no DebugHangar and leaves the district running (%s)" % ", ".join(pressed))
		if current_scene:
			current_scene.free()
		current_scene = null
		await _physics_frames(2)


## The game started with -- --debug-hangar runs the debug hangar; without it,
## the district, and no hangar starts.
func _check_the_command_line_option() -> void:
	var with_option := _run_game(["--", "--debug-hangar"])
	var without := _run_game([])
	_expect(START_LINE in with_option, "the game started with -- --debug-hangar starts the debug hangar (%s)" % _line_of(with_option))
	_expect(not START_LINE in without, "the game started without it does not")


func _run_game(extra: Array) -> String:
	var output := []
	var arguments: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--quit-after", "120"]
	arguments.append_array(extra)
	OS.execute(OS.get_executable_path(), arguments, output, true)
	return "\n".join(output)


static func _line_of(output: String) -> String:
	for line in output.split("\n"):
		if line.begins_with(START_LINE):
			return line
	return "no start line"


func _hangars(node: Node) -> int:
	var count := 1 if node is DebugHangar else 0
	for child in node.get_children():
		count += _hangars(child)
	return count


## The modules of design entries, as text that does not depend on their order
## or on which keys they spell out.
static func _signature(entries: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	for entry: Dictionary in entries:
		lines.append("%s %s %s L%d" % [entry["type"], entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING), entry.get("level", 1)])
	lines.sort()
	return lines


func _hangar() -> Arena:
	var arena: Arena = load(HANGAR_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	return arena


func _press_key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await process_frame


func _delete_save() -> void:
	if FileAccess.file_exists(_test_save):
		DirAccess.remove_absolute(_test_save)


func _release_keys() -> void:
	for action: StringName in [InputActions.MOVE_FORWARD, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.FIRE]:
		Input.action_release(action)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
