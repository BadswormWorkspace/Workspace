extends SceneTree

## Frame-time bench of the debug hangar while editing with the preview loop
## running, for the evidence of Task 6 of the debug hangar plan. The real scene
## runs with its editor and its loop; the hangar starts from the vehicle (the
## save is pointed at a file that does not exist). Edits come EDIT_SECONDS
## apart, EDITS_IN_A_ROW of them, then a pause of PAUSE_SECONDS in which a
## loop runs to its end and starts again by itself, and so on. An edit mounts
## a turret gun on top, the next takes it off again, so the copy is built
## again and the loop and its targets start again; all along, the editor's
## ghost is shown over the vehicle. Frame times are taken
## as DevRunOptions' benches take them: vsync off, the time between rendered
## frames after WARMUP_FRAMES, mean, p50, p95 and max. Run from the game
## folder with a window, at the size the frame-time constraint names:
##   godot --path . --resolution 1600x900 -s res://tests/bench_debug_hangar_loop.gd
## It is not part of the test suite. Prints the machine, the numbers and how
## many edits and loop starts the bench saw.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const NO_SAVE := "user://bench_debug_hangar_loop_missing.tres"
const WARMUP_FRAMES := 120
## How long the bench measures, and how often it edits, in seconds.
const MEASURE_SECONDS := 45.0
const EDIT_SECONDS := 3.0
const EDITS_IN_A_ROW := 3
const PAUSE_SECONDS := 12.0
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]

var _arena: Arena
var _frames := 0
var _last_usec := 0
var _started_usec := 0
var _next_edit := EDIT_SECONDS
var _mounted := false
var _edits := 0
var _loop_starts := 0
var _copy: PlayerRobot
var _times := PackedFloat64Array()
## When each measured frame ended, in seconds from the start of the measure.
var _ends := PackedFloat64Array()


func _initialize() -> void:
	InputActions.ensure()
	Arena.enemies_enabled = false
	DebugHangar.save_path = NO_SAVE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_arena = load(HANGAR_SCENE).instantiate()
	root.add_child(_arena)
	current_scene = _arena


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	_frames += 1
	if _frames <= WARMUP_FRAMES:
		_last_usec = now
		return false
	if _started_usec == 0:
		_started_usec = now
		_copy = _arena.player
	else:
		_times.append((now - _last_usec) / 1000.0)
		_ends.append((now - _started_usec) / 1e6)
	_last_usec = now
	var workshop := _arena.debug_hangar.workshop
	if _times.is_empty():
		workshop.select(&"vehicle_gun", 1)
	# The ghost over the vehicle, as when the developer points at it.
	workshop.hover_screen(workshop.camera.unproject_position(workshop.place.origin + Vector3.UP * 2.0))
	var seconds := (now - _started_usec) / 1e6
	if seconds >= _next_edit:
		_edit(workshop)
		_next_edit += PAUSE_SECONDS if _edits % EDITS_IN_A_ROW == 0 else EDIT_SECONDS
	if _arena.player != _copy:
		_copy = _arena.player
		_loop_starts += 1
	if seconds >= MEASURE_SECONDS:
		_report()
		DebugHangar.save_path = DebugHangar.SAVE_PATH
		return true
	return false


## Mounts a turret gun on the highest face where it fits, or takes the last
## one mounted off again.
func _edit(workshop: Workshop) -> void:
	if _mounted:
		var last: Dictionary = workshop.design.modules[-1]
		workshop.hover_face(last["cell"], Vector3i(0, 1, 0))
		if workshop.remove_hovered() == DesignRules.OK:
			_mounted = false
			_edits += 1
		return
	var cells: Array[Vector3i] = []
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			cells.append_array(module.footprint)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, a.z, a.x] < [-b.y, b.z, b.x])
	for normal in NORMALS:
		for cell in cells:
			workshop.hover_face(cell, normal)
			if not workshop.candidate.is_empty() and workshop.candidate_reason == DesignRules.OK:
				if workshop.place_selected() == DesignRules.OK:
					_mounted = true
					_edits += 1
				return


func _report() -> void:
	print("bench: debug hangar, editing with the preview loop running, %d warm-up frames, %.0f s measured, edits %.0f s apart, %d in a row, then %.0f s without" % [
		WARMUP_FRAMES, MEASURE_SECONDS, EDIT_SECONDS, EDITS_IN_A_ROW, PAUSE_SECONDS])
	print("cpu: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	print("renderer: %s | adapter: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	print("window: %s | vsync: disabled | physics ticks: %d/s" % [str(root.get_visible_rect().size), Engine.physics_ticks_per_second])
	print("frame time ms (%d frames): %s" % [_times.size(), DevRunOptions._stats(_times)])
	print("edits: %d | new copies (edits and loop ends): %d" % [_edits, _loop_starts])
	var order := range(_times.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _times[a] > _times[b])
	var slowest := PackedStringArray()
	for i in order.slice(0, 5):
		slowest.append("%.1f ms at %.2f s" % [_times[i], _ends[i]])
	print("slowest frames: %s" % ", ".join(slowest))
