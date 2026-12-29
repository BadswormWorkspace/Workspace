extends SceneTree

## Debug hangar preview loop: while the developer edits, the copy of the design
## in the yard drives PreviewLoop by itself (sprint up the ramp, tight turn,
## brake, fire at the nearest target) through controls of its own, and the
## loop starts again at its end and after every edit, the yard cleared of
## what the old copy left and its targets whole. At the loop's end a copy as
## whole as a new one is put back at the start, any other is built again;
## after an edit it is built again in the next frame, not in the edit's. The
## editor's keys stay the editor's. R and the design keys do nothing in the
## hangar.
## The checks point the hangar's save at a file that does not exist, so they
## start from the vehicle. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_loop.gd
## Prints one line per check and exits with code 0 only when all pass.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const NO_SAVE := "user://test_debug_hangar_loop_missing.tres"
## What a full loop of the vehicle does, at least.
const MIN_DISTANCE := 10.0
const MIN_RAMP_HEIGHT := 0.5
## How long the loop may last, and how late after its end the next may start.
const MAX_LOOP_SECONDS := 15.0
const RESTART_TOLERANCE := 0.1
## How near the yard start a new copy stands, across the floor, in metres.
const START_TOLERANCE := 0.2
## How far the copy may turn while A is held in the editor during the sprint,
## in radians, and how far the editor's camera has to move for the check to
## mean something, in metres.
const TURN_TOLERANCE := 0.02
const CAMERA_MOVE := 0.5
const HOLD_SECONDS := 1.0
## The levels a heavy design's add-ons take.
const HEAVY_LEVEL := 3
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]

var _failures := 0
## The yard's targets as _follow_loop last saw them before a new copy came.
var _last_targets := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	DebugHangar.save_path = NO_SAVE
	_check_the_loop_itself()
	await _check_a_full_loop()
	await _check_a_whole_copy_is_reset()
	await _check_a_damaged_copy_is_built_again()
	await _check_the_editor_keys()
	await _check_an_edit_in_the_air()
	await _check_targets_are_whole_again()
	await _check_walls_are_whole_after_a_test()
	await _check_a_heavy_design()
	await _check_restart_keys_are_ignored()
	_release_keys()
	DebugHangar.save_path = DebugHangar.SAVE_PATH
	Arena.player_design_path = STARTER_DESIGN

	print("debug hangar loop: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The loop's steps, in order: a sprint forward, a turn on full lock, a brake,
## and fire standing, together at most MAX_LOOP_SECONDS; step answers true at
## the end, and restart starts it again.
func _check_the_loop_itself() -> void:
	var loop := PreviewLoop.new()
	var names: Array = PreviewLoop.STEPS.map(func(step: Dictionary) -> StringName: return step["name"])
	var steps := PreviewLoop.STEPS
	_expect(names == [&"sprint", &"turn", &"brake", &"fire"], "the loop's steps are sprint, turn, brake, fire (%s)" % [names])
	_expect(steps[0]["move"] == Vector2(0.0, -1.0) and not steps[0]["fire"]
		and absf((steps[1]["move"] as Vector2).x) == 1.0 and (steps[2]["move"] as Vector2).y > 0.0
		and steps[3]["move"] == Vector2.ZERO and steps[3]["fire"],
		"sprint is full throttle, the turn full lock, the brake backwards, the last step stands and fires")
	_expect(PreviewLoop.length() <= MAX_LOOP_SECONDS, "the loop lasts %.1f s, at most %.0f" % [PreviewLoop.length(), MAX_LOOP_SECONDS])
	var ticks := 0
	var tick := 1.0 / Engine.physics_ticks_per_second
	while not loop.step(tick) and ticks < 10000:
		ticks += 1
	var ended := (ticks + 1) * tick
	loop.restart()
	_expect(absf(ended - PreviewLoop.length()) <= tick * 1.5 and loop.controls.move == Vector2(0.0, -1.0) and not loop.controls.fire,
		"step answers true after %.2f s, and restart starts the sprint again" % ended)


## Review Focus: a whole loop of the vehicle. It goes more than MIN_DISTANCE
## from the start, higher than MIN_RAMP_HEIGHT on the ramp, and fires; the next
## loop starts within RESTART_TOLERANCE of the end, with a copy at the start.
func _check_a_full_loop() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var copy := arena.player
	_expect(copy.controls == hangar.loop.controls and not hangar.testing,
		"while editing the copy is driven by the preview loop's controls")
	var run := await _follow_loop(arena)
	_expect(run["distance"] > MIN_DISTANCE, "a full loop takes the copy %.1f m from the start (more than %.0f)" % [run["distance"], MIN_DISTANCE])
	_expect(run["ramp_height"] > MIN_RAMP_HEIGHT, "it reaches %.2f m up on the ramp (more than %.1f)" % [run["ramp_height"], MIN_RAMP_HEIGHT])
	_expect(run["shots"] > 0, "it fires at the targets (%d shots)" % run["shots"])
	_expect(run["restarted"] and absf(run["seconds"] - PreviewLoop.length()) <= RESTART_TOLERANCE,
		"the loop starts again %.2f s after it began (loop %.2f s, within %.1f s)" % [run["seconds"], PreviewLoop.length(), RESTART_TOLERANCE])
	_expect(run["restarted"] and _from_start(arena.player) < START_TOLERANCE
		and arena.player.controls == hangar.loop.controls,
		"with a copy at the yard start, driven by the loop (%s, %s)" % [arena.player.global_position,
			"built again" if run["rebuilt"] else "put back"])
	arena.free()
	await _physics_frames(2)


## At the loop's end a copy with every module and every cube whole is put back
## at the yard start, the same robot, not built again: its turret and wheels
## back as designed, the loop from the start, the yard cleared of what it left
## and the targets whole.
func _check_a_whole_copy_is_reset() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	hangar.respawn_copy()
	await _physics_frames(2)
	var copy := arena.player
	var whole := _targets(arena)
	# What a loop leaves on a copy: away from the start, turned, moving, its
	# turret turned, a target worn and a shot in flight.
	copy.global_position += Vector3(4.0, 0.0, -12.0)
	copy.rotation.y = 1.0
	copy.velocity = Vector3(0.0, 0.0, -8.0)
	copy.car.forward_speed = 8.0
	var turret := _turret(copy)
	turret.yaw = 1.2
	for target in _target_buildings(arena):
		for piece in target.get_pieces():
			if piece.type.light:
				piece.damage_cell(piece.cubes.standing_cells()[0], 1.0)
				break
	arena.projectiles.spawn(copy.global_position + Vector3.UP * 2.0, Vector3.FORWARD * 10.0, Layers.PLAYER_SHOTS, 1.0)
	var restarts := _restarts_seen(hangar)
	_end_the_loop(hangar)
	await _new_loop(hangar, restarts)
	_expect(arena.player == copy and is_instance_valid(copy) and copy.get_modules().size() == hangar.design.modules.size(),
		"a whole copy at the loop's end is the same robot after it (%s), with all its modules (%d)" % [
			arena.player == copy, copy.get_modules().size()])
	_expect(_from_start(copy) < START_TOLERANCE and absf(angle_difference(copy.rotation.y, DebugHangarLevel.COPY_START.basis.get_euler().y)) < TURN_TOLERANCE
		and copy.car.forward_speed < 1.0 and turret.yaw == 0.0,
		"put back at the yard start (%.2f m from it), facing as it starts, at rest (%.2f m/s) and its turret as designed (%.2f rad)" % [
			_from_start(copy), copy.car.forward_speed, turret.yaw])
	_expect(hangar.loop.current()["name"] == &"sprint" and hangar.loop.time < RESTART_TOLERANCE and copy.controls == hangar.loop.controls
		and arena.projectiles.count() == 0 and _targets(arena) == whole,
		"and the loop starts again from the sprint (%.2f s), no shot left and every target whole (%s)" % [hangar.loop.time, _targets(arena)])
	arena.free()
	await _physics_frames(2)


## At the loop's end a copy that lost a module, or with a cube worn, is built
## again from the design: a new robot, whole, at the start.
func _check_a_damaged_copy_is_built_again() -> void:
	for damage: String in ["a module lost", "a cube worn"]:
		var arena := await _hangar()
		var hangar := arena.debug_hangar
		hangar.respawn_copy()
		await _physics_frames(2)
		var copy := arena.player
		var ram: RobotModule
		for module in copy.get_modules():
			if module.type.id == &"vehicle_ram":
				ram = module
		if damage == "a module lost":
			copy.destroy_module(ram)
		else:
			copy.damage_cube(ram, ram.cubes[0], ram.max_cube_health() * 0.5)
		var modules := copy.get_modules().size()
		var restarts := _restarts_seen(hangar)
		_end_the_loop(hangar)
		await _new_loop(hangar, restarts)
		var again := arena.player
		_expect(ram != null and again != copy and again.get_modules().size() == hangar.design.modules.size()
			and again.get_modules().all(func(module: RobotModule) -> bool: return module.state() == RobotModule.State.INTACT)
			and _from_start(again) < START_TOLERANCE and hangar.loop.current()["name"] == &"sprint",
			"a copy with %s at the loop's end (%d modules) is built again, whole (%d of %d) at the start" % [
				damage, modules, again.get_modules().size(), hangar.design.modules.size()])
		arena.free()
		await _physics_frames(2)


## While the loop runs, A held in the editor turns the editor's orbit camera
## and not the copy, which keeps sprinting straight.
func _check_the_editor_keys() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	hangar.respawn_copy()
	await _physics_frames(2)
	var copy := arena.player
	var yaw := copy.rotation.y
	var camera := hangar.workshop.camera.global_position
	Input.action_press(InputActions.MOVE_LEFT)
	var steered := false
	for i in int(HOLD_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		steered = steered or copy.controls.move.x != 0.0
	_release_keys()
	var turned := absf(angle_difference(yaw, copy.rotation.y))
	var moved := hangar.workshop.camera.global_position.distance_to(camera)
	_expect(moved > CAMERA_MOVE, "A held for %.0f s while the loop runs turns the editor's camera (%.2f m)" % [HOLD_SECONDS, moved])
	_expect(not steered and turned < TURN_TOLERANCE and hangar.loop.current()["name"] == &"sprint",
		"and not the copy, which sprints straight on (turned %.4f rad)" % turned)
	arena.free()
	await _physics_frames(2)


## Review Focus 1: an edit while the copy is in the air off the ramp, with a
## shot in flight, fragments flying and debris down, leaves nothing of the
## old copy one frame later; the new copy has the new module and starts the
## loop from the start.
func _check_an_edit_in_the_air() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	hangar.respawn_copy()
	var copy := arena.player
	var airborne := false
	for i in int(PreviewLoop.length() * Engine.physics_ticks_per_second):
		await physics_frame
		if copy.global_position.y > MIN_RAMP_HEIGHT and not copy.is_on_floor():
			airborne = true
			break
	# What a copy leaves: a shot, fragments of a cube and the debris of a module.
	arena.projectiles.spawn(copy.global_position + Vector3.UP * 2.0, Vector3.FORWARD * 10.0, Layers.PLAYER_SHOTS, 1.0)
	var ram: RobotModule
	for module in copy.get_modules():
		if module.type.id == &"vehicle_ram":
			ram = module
	if ram:
		copy.destroy_module(ram)
	arena.effects.burst(&"sparks", copy.global_position, Vector3.UP)
	await physics_frame
	var left_before := _left_behind(arena)
	var modules := hangar.design.modules.size()
	var restarts := _restarts_seen(hangar)
	var edit_frame := Engine.get_process_frames()
	var mounted := _mount_somewhere(hangar.workshop, &"vehicle_gun", 1)
	var kept := arena.player == copy
	var waited := await _new_loop(hangar, restarts)
	var built_frame := Engine.get_process_frames()
	var loop_time := hangar.loop.time
	# The targets built again in this tick are where they stand for the
	# physics too: the new copy meets none of them at the origin, near the start.
	var placed := _from_start(arena.player)
	var after := _left_behind(arena)
	_expect(airborne and left_before["fragments"] + left_before["debris"] > 0 and left_before["projectiles"] > 0
		and left_before["effects"] > 0,
		"the copy is in the air off the ramp with what it left about it (%s)" % [left_before])
	_expect(mounted and kept and built_frame > edit_frame and waited <= 2,
		"the copy is not built again in the edit's frame (frame %d) but in a later one, %d physics frames on (frame %d)" % [
			edit_frame, waited, built_frame])
	_expect(mounted and after.values().all(func(count: int) -> bool: return count == 0),
		"once the copy is built again, nothing of the old copy is left (%s)" % [after])
	var copy_now := arena.player
	_expect(copy_now != copy and copy_now.get_modules().size() == modules + 1 and copy_now.design.modules == hangar.design.modules
		and placed < START_TOLERANCE and loop_time == 0.0 and hangar.loop.current()["name"] == &"sprint",
		"the new copy has the new module (%d of %d) and starts the loop from the start (%.2f m from the start, loop at %.2f s)" % [
			copy_now.get_modules().size(), modules + 1, placed, loop_time])
	arena.free()
	await _physics_frames(2)


## Review Focus 2: a target the loop damages is whole after the loop starts
## again, and after start_test. Since cube structures 1b, task 1, a shot
## damages a target's cubes and a target breaks only once all of them are
## gone, so damaged is a target broken, fallen, or worn in its cubes (before,
## the loop's shots broke a target whole).
func _check_targets_are_whole_again() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var whole := _targets(arena)
	await _follow_loop(arena, true)
	var damaged: Dictionary = _last_targets
	var again := _targets(arena)
	_expect(whole["worn"] == 0 and damaged != whole, "the loop damages a target (%s of %s)" % [damaged, whole])
	_expect(again == whole, "after the loop starts again every target is whole (%s)" % [again])
	# Again, up to the first target the loop damages, then the test starts.
	hangar.respawn_copy()
	var ticks := 0
	while _targets(arena) == whole and ticks < int(PreviewLoop.length() * Engine.physics_ticks_per_second) - 2:
		await physics_frame
		ticks += 1
	var before_test := _targets(arena)
	hangar.start_test()
	await physics_frame
	_expect(before_test != whole and _targets(arena) == whole
		and _left_behind(arena).values().all(func(count: int) -> bool: return count == 0),
		"a target damaged %.2f s into the loop is whole after start_test, the yard clear (%s, then %s)" % [
			float(ticks) / Engine.physics_ticks_per_second, before_test, _targets(arena)])
	hangar.end_test()
	arena.free()
	await _physics_frames(2)


## A hangar wall broken in a driven test stands whole again once end_test
## brings the editor back.
func _check_walls_are_whole_after_a_test() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var walls := _walls(arena)
	hangar.start_test()
	await physics_frame
	var building := arena.get_node("Hangar") as Building
	building.break_piece(building.find_piece("FrontWest"))
	await _physics_frames(30)
	var broken := _walls(arena)
	hangar.end_test()
	await physics_frame
	var after := _walls(arena)
	_expect(broken["pieces"] < walls["pieces"] and after == walls and arena.layout.largest_building == arena.get_node("Hangar")
		and _left_behind(arena).values().all(func(count: int) -> bool: return count == 0),
		"a hangar wall broken in a test is whole after end_test (%s, then %s, of %s)" % [broken, after, walls])
	arena.free()
	await _physics_frames(2)


## The hangar's wall pieces standing, how many have lost health (see _worn),
## and how many of them are falling.
func _walls(arena: Arena) -> Dictionary:
	var building := arena.get_node("Hangar") as Building
	var worn := 0
	for piece in building.get_pieces():
		if _worn(piece):
			worn += 1
	return {"pieces": building.get_pieces().size(), "worn": worn, "falling": building.get_falling().size()}


## Review Focus 5: the vehicle with every add-on of the catalogue mounted, and
## every add-on at level HEAVY_LEVEL, runs two loops with no errors and starts
## each again on time.
func _check_a_heavy_design() -> void:
	var arena := await _hangar()
	var hangar := arena.debug_hangar
	var workshop := hangar.workshop
	var mounted := PackedStringArray()
	for entry in DebugHangarCatalog.entries():
		if entry["level"] == HEAVY_LEVEL and _mount_somewhere(workshop, entry["type"], HEAVY_LEVEL):
			mounted.append(String(entry["type"]))
	for entry: Dictionary in hangar.design.modules:
		if not ModuleCatalog.get_type(entry["type"]).base_part and not ModuleCatalog.get_type(entry["type"]).is_core():
			entry["level"] = HEAVY_LEVEL
	var restarts := _restarts_seen(hangar)
	workshop.design_changed.emit(hangar.design)
	await _new_loop(hangar, restarts)
	var levels := arena.player.get_modules().filter(func(module: RobotModule) -> bool:
		return not module.type.base_part and not module.type.is_core()).map(func(module: RobotModule) -> int: return module.level)
	_expect(not mounted.is_empty() and levels.all(func(level: int) -> bool: return level == HEAVY_LEVEL),
		"the copy carries every add-on that fits at level %d (mounted %s; add-on levels %s)" % [HEAVY_LEVEL, ", ".join(mounted), levels])
	var on_time := true
	var times := PackedStringArray()
	for i in 2:
		var run := await _follow_loop(arena)
		times.append("%.2f s" % run["seconds"])
		on_time = on_time and run["restarted"] and absf(run["seconds"] - PreviewLoop.length()) <= RESTART_TOLERANCE
	_expect(on_time, "two loops of the heavy design start again on time (%s)" % ", ".join(times))
	arena.free()
	await _physics_frames(2)


## In the hangar R and the design keys neither start the scene again nor lose
## the edits, while editing and in a test; the test's HUD tells T goes back.
func _check_restart_keys_are_ignored() -> void:
	var arena := await _hangar()
	current_scene = arena
	var hangar := arena.debug_hangar
	_mount_somewhere(hangar.workshop, &"vehicle_gun", 1)
	var edited := hangar.design.modules.duplicate(true)
	var actions: Array[StringName] = [InputActions.RESTART]
	actions.append_array(InputActions.CHOOSE_DESIGN)
	for testing: bool in [false, true]:
		if testing:
			hangar.start_test()
		for action in actions:
			await _press_action(action)
		await _physics_frames(5)
		_expect(current_scene == arena and is_instance_valid(arena) and arena.debug_hangar == hangar
			and hangar.design.modules == edited and hangar.testing == testing,
			"%s: R and the design keys (%s) leave the hangar running with the edits" % [
				"in a test" if testing else "while editing", ", ".join(actions)])
	var hint: Label = arena._hint
	_expect(hint.visible and "T back to the editor" in hint.text and not "R restart" in hint.text,
		"the test's HUD says T goes back to the editor and offers no restart (%s)" % hint.text)
	hangar.end_test()
	current_scene = null
	arena.free()
	await _physics_frames(2)


## Follows the copy through the rest of the loop running, from the start when
## restart is true, until the loop starts again: how far from the start and
## how high on the ramp the copy went, the shots it fired, the seconds from
## its loop's start to the next, and whether the copy was built again or put
## back. The targets as they were just before the loop started again are left
## in _last_targets.
func _follow_loop(arena: Arena, restart := true) -> Dictionary:
	var hangar := arena.debug_hangar
	if restart:
		hangar.respawn_copy()
	var copy := arena.player
	var start := copy.global_position
	var farthest := 0.0
	var ramp_height := 0.0
	var shots := 0
	var ticks := 0
	var limit := int((PreviewLoop.length() + 2.0) * Engine.physics_ticks_per_second)
	var restarts := _restarts_seen(hangar)
	var ramp_south := DebugHangarLevel.RAMP_FOOT.z
	var ramp_north := ramp_south - DebugHangarLevel.RAMP_SIZE.z * cos(deg_to_rad(DebugHangarLevel.RAMP_DEGREES))
	while ticks < limit:
		_last_targets = _targets(arena)
		await physics_frame
		ticks += 1
		if _restarts_seen(hangar) != restarts:
			break
		var at := copy.global_position
		farthest = maxf(farthest, Vector2(at.x - start.x, at.z - start.z).length())
		if at.z <= ramp_south and at.z >= ramp_north and absf(at.x) <= DebugHangarLevel.RAMP_SIZE.x * 0.5:
			ramp_height = maxf(ramp_height, at.y)
		shots = copy.shots_fired
	return {"distance": farthest, "ramp_height": ramp_height, "shots": shots, "restarted": _restarts_seen(hangar) != restarts,
		"rebuilt": arena.player != copy, "seconds": float(ticks) / Engine.physics_ticks_per_second}


## How many times the hangar has started its loop again with a copy at the
## start, built again or put back.
static func _restarts_seen(hangar: DebugHangar) -> int:
	return hangar.restarts


## Waits until the hangar has started its loop again since it had seen
## restarts, for a few physics frames at most; answers how many it waited.
func _new_loop(hangar: DebugHangar, restarts: int) -> int:
	var waited := 0
	while _restarts_seen(hangar) == restarts and waited < 10:
		await physics_frame
		waited += 1
	return waited


## Takes the loop to just before its end: the hangar's next tick ends it.
static func _end_the_loop(hangar: DebugHangar) -> void:
	hangar.loop.step(PreviewLoop.length() - 0.5 / Engine.physics_ticks_per_second)


static func _turret(robot: RobotBody) -> RobotModule:
	for joint in robot.get_joints():
		return joint
	return null


static func _target_buildings(arena: Arena) -> Array[Building]:
	var found: Array[Building] = []
	for child in arena.get_children():
		if child is Building and child.is_in_group(DebugHangarLevel.TARGETS_GROUP):
			found.append(child)
	return found


## The light pieces of the yard's targets standing, and how many of them have
## lost health (see _worn).
func _targets(arena: Arena) -> Dictionary:
	var pieces := 0
	var worn := 0
	for child in arena.get_children():
		var building := child as Building
		if building == null or building.name == "Hangar":
			continue
		for piece in building.get_pieces():
			if piece.type.light:
				pieces += 1
				if _worn(piece):
					worn += 1
	return {"pieces": pieces, "worn": worn}


## Whether a piece has lost health: in its cubes, for a kit piece (cube
## structures 1b, task 1), or its whole health, for one without cubes.
static func _worn(piece: BuildingPiece) -> bool:
	if piece.cubes:
		return piece.cubes.health_share() < 1.0
	return piece.health < piece.max_health


## What a copy can leave in the yard: cube fragments and fallen pieces of the
## targets, debris, shots in flight and impact effects alive.
func _left_behind(arena: Arena) -> Dictionary:
	var fragments := 0
	var debris := 0
	for child in arena.get_children():
		if child is CubeFragment or child is FallingPiece:
			fragments += 1
		elif child is Debris:
			debris += 1
		elif child is Building and child.name != "Hangar":
			fragments += (child as Building).get_falling().size()
	return {"fragments": fragments, "debris": debris, "projectiles": arena.projectiles.count(),
		"effects": arena.effects.active_count()}


## Mounts a module of a type and level on the first face where it fits, the
## highest first; answers whether it went on.
func _mount_somewhere(workshop: Workshop, type_id: StringName, level: int) -> bool:
	workshop.select(type_id, level)
	var cells: Array[Vector3i] = []
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			cells.append_array(module.footprint)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, a.z, a.x] < [-b.y, b.z, b.x])
	for normal in NORMALS:
		for cell in cells:
			workshop.hover_face(cell, normal)
			if not workshop.candidate.is_empty() and workshop.candidate_reason == DesignRules.OK:
				return workshop.place_selected() == DesignRules.OK
	return false


## How far a robot stands from the yard start across the floor: a new copy
## settles on its wheels in its first ticks.
static func _from_start(robot: Node3D) -> float:
	var offset := robot.global_position - DebugHangarLevel.COPY_START.origin
	return Vector2(offset.x, offset.z).length()


func _hangar() -> Arena:
	var arena: Arena = load(HANGAR_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	return arena


func _press_action(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await process_frame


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
