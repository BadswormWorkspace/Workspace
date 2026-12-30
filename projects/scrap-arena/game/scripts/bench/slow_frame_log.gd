class_name SlowFrameLog
extends RefCounted

## Logs the slow frames of a bench with what the engine counted for them, to
## tell a frame held up by the game's own work (process, physics, rendering,
## pipelines compiled) from one held up from outside. Note every frame, in
## order, so the counts that grow from frame to frame are read as each frame's
## own: a line is kept only for a frame over SLOW_FRAME_MS. A frame's time is
## measured from one process frame to the next, so it holds the end of the
## frame before (its process and its drawing) and the physics steps run
## before this one's process: its line gives the physics steps of this one
## and the render times last measured, those of the frame before or older for
## the GPU's. Performance.TIME_PROCESS and TIME_PHYSICS_PROCESS are not a
## frame's own: the engine sets each once a second to the most a frame's
## process, or a physics step with its physics process, took in the second
## before, so the line names them as that second's most.

## The frames slower than this, in milliseconds, are logged: low enough to
## catch the single slow frames of pip's play test (issue #19), 25.8 ms the
## least of them.
const SLOW_FRAME_MS := 25.0
## The renderer's counters of pipelines compiled, as the line names them.
const PIPELINES := {
	"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	"mesh": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"surface": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"draw": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"specialization": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION,
}

## One line for each slow frame noted, in order.
var lines := PackedStringArray()

var _viewport: RID
var _physics_frames := 0
var _pipelines := {}


## Starts the log for the frames a viewport draws, measuring its render times
## from now on.
func _init(viewport: Viewport) -> void:
	_viewport = viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	_physics_frames = Engine.get_physics_frames()
	_pipelines = _pipeline_counts()


## Notes a frame, by its index and its end in seconds into what is measured,
## and keeps a line for it if it took over SLOW_FRAME_MS: its time, the most
## process and physics process times of the last whole second
## (Performance.TIME_PROCESS and TIME_PHYSICS_PROCESS), the physics steps since
## the frame before, the viewport's CPU and GPU render times last measured and
## the pipelines compiled since the frame before, by kind. also, when not
## empty, ends the line: what a bench knows of the frame beside the engine's
## counters.
func note(index: int, seconds: float, frame_ms: float, also := "") -> void:
	var physics := Engine.get_physics_frames()
	var steps := physics - _physics_frames
	_physics_frames = physics
	var pipelines := _pipeline_counts()
	var compiled := PackedStringArray()
	for kind: String in PIPELINES:
		compiled.append("%s %d" % [kind, pipelines[kind] - _pipelines[kind]])
	_pipelines = pipelines
	if frame_ms <= SLOW_FRAME_MS:
		return
	lines.append("slow frame %d at %.2f s: %.1f ms | last second's most: process %.2f ms, physics process %.2f ms | physics steps %d | render cpu %.2f ms, gpu %.2f ms | pipelines compiled %s" % [
		index, seconds, frame_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, steps,
		RenderingServer.viewport_get_measured_render_time_cpu(_viewport), RenderingServer.viewport_get_measured_render_time_gpu(_viewport),
		", ".join(compiled)] + (" | " + also if not also.is_empty() else ""))


static func _pipeline_counts() -> Dictionary:
	var counts := {}
	for kind: String in PIPELINES:
		counts[kind] = RenderingServer.get_rendering_info(PIPELINES[kind])
	return counts
