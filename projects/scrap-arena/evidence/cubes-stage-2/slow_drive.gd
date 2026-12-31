extends SceneTree
## The scale bench's drive with every frame held up, as on a slower machine
## (issue #206). DELAY is the time added to each frame, in milliseconds, FRAMES
## how many frames it drives, both environment variables. Headless, from the
## game's folder:
##
##   godot --headless --path . -s ../evidence/cubes-stage-2/slow_drive.gd
##
## It slows the frames, not the processor: a piece costs what it costs here.


class Slow extends Node:
	var ms := 0


	func _process(_delta: float) -> void:
		OS.delay_msec(ms)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bench := ScaleBench.new()
	root.add_child(bench)
	bench.build()
	var slow := Slow.new()
	slow.ms = OS.get_environment("DELAY").to_int()
	root.add_child(slow)
	for i in 5:
		await process_frame
	var result: Dictionary = await bench.run_phase(&"drive", maxi(OS.get_environment("FRAMES").to_int(), 1))
	var frame_ms: PackedFloat32Array = result["frame_ms"]
	var field_us: PackedFloat32Array = result["field_us"]
	var total := 0.0
	for ms in frame_ms:
		total += ms
	var work := 0.0
	var most := 0.0
	for us in field_us:
		work += us
		most = maxf(most, us)
	var sorted := frame_ms.duplicate()
	sorted.sort()
	print("delay %d ms: frames %d, mean %.2f ms, p95 %.2f, %.0f m | within %d frames, nearest %.1f m | field mean %.2f ms, max %.1f | left %d" % [
		slow.ms, frame_ms.size(), total / frame_ms.size(), sorted[int(sorted.size() * 0.95)], total / 1000.0 * ScaleBench.DRIVE_SPEED,
		result["within_frames"], result["nearest_stand_in"], work / field_us.size() / 1000.0, most / 1000.0, bench.field.stand_ins.size()])
	quit()
