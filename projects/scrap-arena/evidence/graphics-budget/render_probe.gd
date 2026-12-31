extends SceneTree

## Runs one of Scrap Arena's bench scenes unchanged and writes, for every
## frame, what the bench's own report does not give: where the time goes (CPU
## or GPU), what is drawn and the memory in use. No game file is changed: start
## it as Godot's main loop, from the game folder:
##
##   godot --path . --resolution 1600x900 -s <path>/render_probe.gd -- \
##       --probe-scene=res://scenes/scale_bench.tscn --probe-out=<path>.csv
##
## The other arguments after "--" reach the scene as they do without the probe.
##
## Measuring the render time costs something itself, so a probe run's frame
## times are read beside the plain runs of the same bench, not in their place.
## process_max_ms and physics_max_ms are Godot's monitors, which hold the worst
## of the last second, not the frame's own time.

const HEADER := "frame,delta_ms,render_cpu_ms,render_gpu_ms,process_max_ms,physics_max_ms,draw_calls,primitives,objects,video_mb,texture_mb,buffer_mb,static_mb"
const MB := 1048576.0

var _out := ""
var _viewport: RID
var _rows := PackedStringArray()
var _last := 0


func _initialize() -> void:
	var scene_path := "res://scenes/scale_bench.tscn"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-scene="):
			scene_path = argument.trim_prefix("--probe-scene=")
		elif argument.begins_with("--probe-out="):
			_out = argument.trim_prefix("--probe-out=")
	var packed := load(scene_path) as PackedScene
	if _out.is_empty() or packed == null:
		printerr("probe: give --probe-out=<file.csv> and a --probe-scene that loads")
		quit(2)
		return
	_viewport = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	process_frame.connect(_sample)
	# The scene becomes ready after this function, so it finds itself the
	# current scene, which is what starts the scale bench.
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_rows.append("%d,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%d,%.1f,%.1f,%.1f,%.1f" % [
			_rows.size(), (now - _last) / 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(_viewport) + RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_gpu(_viewport),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB,
			OS.get_static_memory_usage() / MB])
	_last = now


func _finalize() -> void:
	if _out.is_empty():
		return
	var file := FileAccess.open(_out, FileAccess.WRITE)
	if file == null:
		printerr("probe: %s not written (%s)" % [_out, error_string(FileAccess.get_open_error())])
		return
	file.store_line(HEADER)
	for row in _rows:
		file.store_line(row)
	print("probe: %d frames written to %s" % [_rows.size(), _out])
