class_name DebugHangar
extends Node

## The debug hangar, a development tool: the player normally has no way in.
## Run scenes/debug_hangar.tscn, or start the game with -- --debug-hangar (see
## DevRunOptions). The arena adds it in its "debug_hangar" level (see
## DebugHangarLevel). It owns the editor, a Workshop in sandbox mode on the
## hangar's platform, and the copy of the design in the yard, which is the
## arena's player.
##
## While editing, the copy stands at the yard start held by idle controls (the
## editor's orbit camera reads the same WASD keys) and is built again after
## each edit. T starts a driven test: the copy is built again at the yard start,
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
	arena.player.controls = RobotControls.new()
	_set_editing(true)
	print("Debug hangar: editing %s from %s, saved to %s on Enter" % [design.display_name, design_source, save_path])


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


## Brings the player back to the editor, as it was left, and a new copy whole.
func end_test() -> void:
	if not testing:
		return
	testing = false
	respawn_copy()
	_set_editing(true)


## A new copy of the design at the yard start, in place of the old one, which
## goes with the salvage it dropped. It takes the keys during a test and idle
## controls otherwise.
func respawn_copy() -> void:
	for debris in arena.salvage:
		if is_instance_valid(debris):
			debris.queue_free()
	arena.salvage.clear()
	arena.replace_player(design.duplicate(true), DebugHangarLevel.COPY_START)
	arena.player.controls = null if testing else RobotControls.new()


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


## An edit: the copy in the yard is built again with it.
func _on_design_changed(_edited: RobotDesign) -> void:
	if not testing:
		respawn_copy()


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
