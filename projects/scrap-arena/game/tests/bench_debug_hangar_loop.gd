extends SceneTree

## Frame-time bench of the debug hangar while editing with the preview loop
## running, for the evidence of Task 6 of the debug hangar plan. The real scene
## runs with its editor and its loop; the hangar starts from the vehicle (the
## save is pointed at a file that does not exist). Edits come EDIT_SECONDS
## apart, EDITS_IN_A_ROW of them, then a pause of PAUSE_SECONDS in which a
## loop runs to its end and starts again by itself, and so on. An edit mounts
## a turret gun on top, the next takes it off again, so the copy is built
## again and the loop and its targets start again; all along, the editor's
## ghost is shown over the vehicle. Frame times are the time between rendered
## frames (RenderingServer.frame_post_draw), vsync off, after WARMUP_FRAMES,
## with DevRunOptions' mean, p50, p95 and max. Each edit and each start of
## the loop again is an event; the bench prints, for each, the frames around
## it (WINDOW_BEFORE before, WINDOW_AFTER after, the event's own marked with
## *) and their worst, so a hitch the p95 hides shows. Run from the game folder
## with a window, at the size the frame-time constraint names:
##   godot --path . --resolution 1600x900 -s res://tests/bench_debug_hangar_loop.gd
## It is not part of the test suite. Prints the machine, the numbers, the
## events and how many edits and loop starts the bench saw.

const HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const NO_SAVE := "user://bench_debug_hangar_loop_missing.tres"
const WARMUP_FRAMES := 120
## How long the bench measures, and how often it edits, in seconds.
const MEASURE_SECONDS := 45.0
const EDIT_SECONDS := 3.0
const EDITS_IN_A_ROW := 3
const PAUSE_SECONDS := 12.0
## The frames shown around an event.
const WINDOW_BEFORE := 1
const WINDOW_AFTER := 2
## A loop start this many frames or fewer after an edit is that edit's.
const EDIT_FRAMES := 3
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]

var _arena: Arena
var _drawn := 0
var _last_usec := 0
var _started_usec := 0
var _next_edit := EDIT_SECONDS
var _mounted := false
var _edits := 0
var _loop_starts := 0
var _copy: PlayerRobot
var _restarts := 0
var _times := PackedFloat64Array()
## When each measured frame ended, in seconds from the start of the measure.
var _ends := PackedFloat64Array()
## Each edit and loop start: {"kind", "frame"}, the frame the one being made
## when it happened.
var _events: Array[Dictionary] = []
var _last_edit_frame := -1000
var _done := false


func _initialize() -> void:
	InputActions.ensure()
	Arena.enemies_enabled = false
	DebugHangar.save_path = NO_SAVE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_arena = load(HANGAR_SCENE).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	RenderingServer.frame_post_draw.connect(_on_drawn)


func _on_drawn() -> void:
	var now := Time.get_ticks_usec()
	_drawn += 1
	if _drawn <= WARMUP_FRAMES:
		_last_usec = now
		return
	if _started_usec == 0:
		_started_usec = now
	else:
		_times.append((now - _last_usec) / 1000.0)
		_ends.append((now - _started_usec) / 1e6)
	_last_usec = now


func _process(_delta: float) -> bool:
	if _done:
		return true
	if _started_usec == 0:
		_copy = _arena.player
		_restarts = _restart_count()
		return false
	var frame := _times.size()
	var hangar := _arena.debug_hangar
	# A loop start since the last frame, in the physics of this one: a new copy,
	# or the copy put back at the start.
	if _arena.player != _copy or _restart_count() != _restarts:
		var rebuilt := _arena.player != _copy
		_copy = _arena.player
		_restarts = _restart_count()
		_loop_starts += 1
		var kind := "edit's copy" if frame - _last_edit_frame <= EDIT_FRAMES else "loop end"
		_events.append({"kind": "%s (%s)" % [kind, "built again" if rebuilt else "reset"], "frame": frame})
	var workshop := hangar.workshop
	if _times.is_empty():
		workshop.select(&"vehicle_gun", 1)
	# The ghost over the vehicle, as when the developer points at it.
	workshop.hover_screen(workshop.camera.unproject_position(workshop.place.origin + Vector3.UP * 2.0))
	var seconds := (Time.get_ticks_usec() - _started_usec) / 1e6
	if seconds >= _next_edit:
		if _edit(workshop):
			_last_edit_frame = frame
			_events.append({"kind": "edit", "frame": frame})
		_next_edit += PAUSE_SECONDS if _edits % EDITS_IN_A_ROW == 0 else EDIT_SECONDS
	if seconds >= MEASURE_SECONDS:
		_report()
		DebugHangar.save_path = DebugHangar.SAVE_PATH
		_done = true
	return false


## How many times the hangar has started its loop again, where it counts them.
func _restart_count() -> int:
	var hangar := _arena.debug_hangar
	return hangar.get("restarts") if "restarts" in hangar else 0


## Mounts a turret gun on the highest face where it fits, or takes the last
## one mounted off again; answers whether the design changed.
func _edit(workshop: Workshop) -> bool:
	if _mounted:
		var last: Dictionary = workshop.design.modules[-1]
		workshop.hover_face(last["cell"], Vector3i(0, 1, 0))
		if workshop.remove_hovered() == DesignRules.OK:
			_mounted = false
			_edits += 1
			return true
		return false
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
					return true
				return false
	return false


func _report() -> void:
	print("bench: debug hangar, editing with the preview loop running, %d warm-up frames, %.0f s measured, edits %.0f s apart, %d in a row, then %.0f s without" % [
		WARMUP_FRAMES, MEASURE_SECONDS, EDIT_SECONDS, EDITS_IN_A_ROW, PAUSE_SECONDS])
	print("cpu: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	print("renderer: %s | adapter: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	print("window: %s | vsync: disabled | physics ticks: %d/s" % [str(root.get_visible_rect().size), Engine.physics_ticks_per_second])
	print("frame time ms (%d frames, between rendered frames): %s" % [_times.size(), DevRunOptions._stats(_times)])
	print("edits: %d | loop starts (edits and loop ends): %d" % [_edits, _loop_starts])
	var order := range(_times.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _times[a] > _times[b])
	var slowest := PackedStringArray()
	for i in order.slice(0, 5):
		slowest.append("%.1f ms at %.2f s" % [_times[i], _ends[i]])
	print("slowest frames: %s" % ", ".join(slowest))
	var worst := {}
	print("events (frame times in ms, from %d before to %d after, * the event's frame):" % [WINDOW_BEFORE, WINDOW_AFTER])
	for event in _events:
		var frame: int = event["frame"]
		var shown := PackedStringArray()
		var most := 0.0
		for i in range(frame - WINDOW_BEFORE, frame + WINDOW_AFTER + 1):
			if i < 0 or i >= _times.size():
				continue
			shown.append("%s%.1f" % ["*" if i == frame else "", _times[i]])
			most = maxf(most, _times[i])
		var kind: String = event["kind"]
		var group := kind.get_slice(" (", 0)
		worst[group] = maxf(worst.get(group, 0.0), most)
		print("  %-30s at %6.2f s: %s | max %.1f" % [kind, _ends[mini(frame, _ends.size() - 1)], " ".join(shown), most])
	for group: String in worst:
		print("worst frame around a %s: %.1f ms" % [group, worst[group]])
