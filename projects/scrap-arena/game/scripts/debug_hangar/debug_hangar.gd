class_name DebugHangar
extends Node

## The debug hangar, a development tool: the player normally has no way in.
## Run scenes/debug_hangar.tscn, or start the game with -- --debug-hangar (see
## DevRunOptions). The arena adds it in its "debug_hangar" level (see
## DebugHangarLevel). It owns the editor, a Workshop in sandbox mode on the
## hangar's platform, and the copy of the design in the yard, which is the
## arena's player.
##
## While editing, the copy drives the preview loop (see PreviewLoop) by itself,
## through the loop's controls, not the keys (the editor's orbit camera reads
## the same WASD keys). When the loop ends the copy, if it is as whole as a new
## one would be, is put back at the yard start; otherwise it is built again
## there. After an edit it is built again with the edit, in the next frame:
## the editor builds its own robot in the edit's frame, and two robots built
## in one frame make a visible hitch. Either way the loop starts again, the
## yard is cleared of what the copy left and its targets are built again
## whole; when a driven test ends, the hangar's walls are too. R and the
## design keys do nothing in the hangar, so no edit is lost to a reload.
## T starts a driven test: the copy is built again at the yard start,
## the player drives it with the arena's camera rig, and the editor stops and
## hides its panel. T again ends it: the copy is built again from the design,
## so whatever it lost in the test is back, and the editor comes back as it
## was left. Enter in the editor saves the design and starts the district with
## it, the test match.
##
## The design starts from the save, or from the vehicle when there is no save
## or it does not build (a module type the catalogue lacks, an empty or
## corrupt file); Enter then saves over it.

## The hangar's save. Checks point save_path at a file of their own.
const SAVE_PATH := "user://debug_hangar_design.tres"
static var save_path := SAVE_PATH
## The design started from when the save is missing or does not build.
const FALLBACK_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"

var arena: Arena
## The design the editor edits, in place. Every copy is built from a deep
## duplicate of it.
var design: RobotDesign
## Where the design came from: the save's path, or the fallback's.
var design_source := ""
var workshop: Workshop
## True during a driven test.
var testing := false
## What drives the copy while the developer edits.
var loop := PreviewLoop.new()
## How many times the loop has started again with a copy at the yard start,
## built again or put back.
var restarts := 0
## The process frame of an edit whose copy is still to be built, or -1.
var _edited_in_frame := -1


func _init(hangar_arena: Arena) -> void:
	name = "DebugHangar"
	arena = hangar_arena
	design_source = save_path
	design = load_design()
	if design == null:
		design_source = FALLBACK_DESIGN
		design = (load(FALLBACK_DESIGN) as RobotDesign).duplicate(true)


func _ready() -> void:
	workshop = Workshop.new(design, Inventory.new(), DebugHangarLevel.PLATFORM)
	workshop.sandbox = true
	workshop.finished.connect(_on_finished)
	workshop.design_changed.connect(_on_design_changed)
	add_child(workshop)
	Look.add_outlines(workshop.camera)
	# The workshop moves its orbit camera in _process; left interpolated, the
	# physics interpolation warns of it. The M1 workshop keeps its own.
	workshop.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# At each physics tick, before the nodes' own physics: an edit's copy is
	# built in the first tick of a later frame than the edit's.
	get_tree().physics_frame.connect(_build_edited_copy)
	arena.player.controls = loop.controls
	_set_editing(true)
	print("Debug hangar: editing %s from %s, saved to %s on Enter" % [design.display_name, design_source, save_path])


## While editing, the loop drives the copy; at its end the copy, put back or
## built again, starts it again.
func _physics_process(delta: float) -> void:
	if testing:
		return
	if loop.step(delta):
		if arena.player.is_whole() and _edited_in_frame < 0:
			put_back_copy()
		else:
			respawn_copy()
		return
	if loop.controls.aiming:
		loop.controls.aim_point = nearest_target()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.TEST_DRIVE):
		get_viewport().set_input_as_handled()
		if testing:
			end_test()
		else:
			start_test()


## The saved design, a copy of its own, or null when there is no save or it
## does not build; then a warning says why.
static func load_design() -> RobotDesign:
	if not FileAccess.file_exists(save_path):
		return null
	var saved: RobotDesign
	if FileAccess.get_file_as_bytes(save_path).size() > 0:
		saved = ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE) as RobotDesign
	if not builds(saved):
		push_warning("The debug hangar's save %s does not build; starting from %s" % [save_path, FALLBACK_DESIGN])
		return null
	return saved.duplicate(true)


## True when a robot can be built from the design: it has modules, each of a
## type the catalogue knows, none overlapping another, and a core.
static func builds(robot_design: RobotDesign) -> bool:
	if robot_design == null or robot_design.modules.is_empty():
		return false
	for entry: Dictionary in robot_design.modules:
		if not entry.has("type") or not entry.has("cell") or not ModuleCatalog.has_type(entry["type"]):
			return false
	var modules := DesignRules.modules_of(robot_design.modules)
	return not modules.has(null) and modules.any(func(module: RobotModule) -> bool: return module.type.is_core())


## Puts the player behind the wheel of a new copy at the yard start.
func start_test() -> void:
	if testing:
		return
	testing = true
	respawn_copy()
	_set_editing(false)


## Brings the player back to the editor, as it was left, and a new copy whole,
## in a yard whose breakable structures, the hangar's walls among them, are
## built again whole: R does nothing here, so nothing else would mend them.
func end_test() -> void:
	if not testing:
		return
	testing = false
	_rebuild_hangar()
	respawn_copy()
	_set_editing(true)


## A new copy of the design at the yard start, in place of the old one, in a
## yard cleared of what the old one left: its debris, the fragments and fallen
## pieces flying about, its shots in flight and the impact effects still
## showing. The yard's targets are built again whole; the hangar's walls only
## when a test ends (end_test). The copy takes the keys during a test, and
## otherwise the loop's controls, the loop starting again.
func respawn_copy() -> void:
	_clear_yard()
	arena.replace_player(design.duplicate(true), DebugHangarLevel.COPY_START)
	_edited_in_frame = -1
	_start_loop()


## The copy put back at the yard start as it was built, the same robot, in a
## yard cleared and with its targets whole as respawn_copy leaves it, and the
## loop starting again. For a copy that is whole (RobotBody.is_whole): putting
## it back costs a fraction of building it again.
func put_back_copy() -> void:
	arena.player.put_back(DebugHangarLevel.COPY_START)
	_clear_yard()
	_start_loop()


## The yard cleared of what a copy left, and its targets built again whole.
func _clear_yard() -> void:
	arena.salvage.clear()
	for child in arena.get_children():
		if child is Debris or child is CubeFragment or child is FallingPiece or child is SalvageMarker \
				or child.is_in_group(DebugHangarLevel.TARGETS_GROUP):
			arena.remove_child(child)
			child.free()
	for target in DebugHangarLevel.build_targets(arena):
		_watch(target)
	arena.projectiles.clear()
	arena.effects.clear()


func _start_loop() -> void:
	loop.restart()
	arena.player.controls = null if testing else loop.controls
	restarts += 1


## A copy due after an edit, built once the edit's frame is over.
func _build_edited_copy() -> void:
	if _edited_in_frame >= 0 and not testing and Engine.get_process_frames() > _edited_in_frame:
		respawn_copy()


## The hangar's walls built again whole in place of the old ones, with what
## fell of them.
func _rebuild_hangar() -> void:
	var old := arena.get_node_or_null("Hangar")
	if old:
		arena.remove_child(old)
		old.free()
	var hangar := DebugHangarLevel.build_hangar(arena)
	_watch(hangar)
	arena.layout.largest_building = hangar


## A building made again during play: its pieces' places reach the physics
## server at once, not at the next flush of moved nodes, so a copy spawned in
## the same tick does not meet them at the origin, where they were made; and
## the arena's effects show its breaks and its reactor's blasts reach it, as
## for the level's own buildings.
func _watch(building: Building) -> void:
	for piece in building.get_pieces():
		piece.force_update_transform()
	building.piece_broken.connect(arena.effects.on_piece_broken)
	building.pieces_fell.connect(arena.effects.on_pieces_fell)
	arena.reactor.watch_building(building)


## The middle of the standing target piece nearest the copy across the floor,
## or a point ahead of it when none stands.
func nearest_target() -> Vector3:
	var from := arena.player.global_position
	var best := from - arena.player.global_basis.z * 20.0
	var best_distance := INF
	for child in arena.get_children():
		var target := child as Building
		if target == null or not target.is_in_group(DebugHangarLevel.TARGETS_GROUP):
			continue
		for piece in target.get_pieces():
			var offset := piece.global_position - from
			var distance := Vector2(offset.x, offset.z).length_squared()
			if distance < best_distance:
				best_distance = distance
				best = piece.global_position
	return best


## The editor, its camera, panel and the visible mouse; or the arena's camera
## rig and fight HUD, and the mouse captured for aiming as in a fight.
func _set_editing(editing: bool) -> void:
	workshop.process_mode = Node.PROCESS_MODE_INHERIT if editing else Node.PROCESS_MODE_DISABLED
	(workshop.get_node("WorkshopHUD") as CanvasLayer).visible = editing
	arena.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED if editing else Node.PROCESS_MODE_INHERIT
	arena._set_fight_hud(not editing)
	if editing:
		workshop.camera.current = true
	else:
		arena.camera_rig.camera.current = true
	if DisplayServer.get_name() == "headless":
		return
	if editing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif arena.camera_rig.capture_mouse_on_start:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## An edit: the copy in the yard is built again with it, in a later frame.
func _on_design_changed(_edited: RobotDesign) -> void:
	if not testing:
		_edited_in_frame = Engine.get_process_frames()


## Enter in the editor: the design is saved and the district starts with it.
func _on_finished(edited: RobotDesign) -> void:
	var saved: RobotDesign = edited.duplicate(true)
	var error := ResourceSaver.save(saved, save_path)
	if error != OK:
		push_error("The debug hangar could not save %s (error %d)" % [save_path, error])
		return
	# A design loaded from this path before is cached: the district must get this one.
	saved.take_over_path(save_path)
	Arena.player_design_path = save_path
	# Deferred: the change takes the hangar out of the tree at once, and the
	# workshop is still handling the key.
	get_tree().change_scene_to_file.call_deferred(DISTRICT_SCENE)
