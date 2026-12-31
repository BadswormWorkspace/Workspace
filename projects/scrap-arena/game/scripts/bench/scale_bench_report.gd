class_name ScaleBenchReport
extends RefCounted

## The scale bench's report (ScaleBench): the load's line, a line for each
## phase it ran and the memory in use, kept apart from the city it builds and the phases it
## runs.


## A phase's line of the report: the mean, median, 95th percentile and
## slowest of its frame times, with the slowest frame's index, the 95th
## percentile of its draw calls, the most falling parts at once in any frame
## and the most of them and of fragments together,
## the mean and slowest of its rebuilds, and what its phase adds: the
## collapse's cut, the dig's cubes owed beside those of each kind it removed,
## the bursts' times and the support passes'. Then what it gives of the
## stand-ins (_field_counts).
static func line(phase: StringName, result: Dictionary) -> String:
	var frames: PackedFloat32Array = result.frame_ms
	var sorted := frames.duplicate()
	sorted.sort()
	var draws: PackedInt32Array = result.draw_calls
	var sorted_draws := draws.duplicate()
	sorted_draws.sort()
	var text := "%s: frame ms (%d frames) mean %.3f | p50 %.3f | p95 %.3f | max %.3f (frame %d) | draw calls p95 %d | falling parts at most %d, %d with fragments | piece rebuild us %s | chunk rebuild us %s" % [
		phase, frames.size(), mean(frames), percentile(sorted, 0.5), percentile(sorted, 0.95), sorted[sorted.size() - 1],
		int(result.get("slowest_frame", -1)), sorted_draws[int(sorted_draws.size() * 0.95)], int(result.get("falling_peak", 0)), int(result.get("loose_peak", 0)),
		rebuilds(result.piece_rebuild_us), rebuilds(result.chunk_rebuild_us)]
	if result.has("cut_us"):
		text += " | cut us %.0f (%d cubes of %d pieces, in one batch)" % [result.cut_us, result.cut_cubes, result.cut_pieces]
	text += _dig_counts(result)
	if result.has("burst_us"):
		text += " | bursts us %s" % rebuilds(result.burst_us)
	if result.has("support_pass_us"):
		text += " | support pass us %s" % rebuilds(result.support_pass_us)
	return text + _field_counts(result)


## The load's line of the report (plan 1c, D10): the seconds from the start
## to the first frame drawn, with those before the build, the build's and the
## first frame's, the rest; then the build by its parts, from ScaleBench's
## load_us (in microseconds): the look, the lots' placements, the piece types with their meshes and
## cube arrays, the ground, the stand-ins, one for each lot, and the real
## buildings, those near the drive's first camera, with their contacts beside,
## those between pieces and those on the ground.
static func load_line(load_seconds: float, before_seconds: float, parts: Dictionary) -> String:
	var build: float = parts.build / 1e6
	return ("load: %.2f s from start to the first frame drawn (before the build %.2f s, build %.2f s, first frame %.2f s)"
		+ " | build: look %.2f s, placements %.2f s, types %.2f s (meshes %.2f s, cube arrays %.2f s), ground %.2f s, stand-ins %.2f s, buildings %.2f s"
		+ " (contacts %.2f s: between pieces %.2f s, on the ground %.2f s)") % [
		load_seconds, before_seconds, build, load_seconds - before_seconds - build, parts.look / 1e6, parts.placements / 1e6, parts.types / 1e6,
		parts.meshes / 1e6, parts.cube_arrays / 1e6, parts.ground / 1e6, parts.stand_ins / 1e6, parts.buildings / 1e6, parts.contacts / 1e6,
		parts.contacts_between / 1e6, parts.contacts_ground / 1e6]


## What is wrong with a phase whose frames broke D3's rule (plan 1c), or ""
## when none did: a stand-in's box within the field's radius of the camera, in
## how many of its frames, and the nearest one's distance.
static func breaks_line(phase: StringName, result: Dictionary) -> String:
	if int(result.get("within_frames", 0)) == 0:
		return ""
	return "%s: a stand-in within the field's radius, %.1f m, of the camera in %d of %d frames, the nearest at %.1f m (plan 1c, D3)" % [
		phase, result.field_radius, result.within_frames, (result.frame_ms as PackedFloat32Array).size(), result.nearest_stand_in]


## The stand-ins' part of a phase's report line (plan 1c, D7): the time of the
## jump before its frames, with the buildings it made real; the real buildings
## at its end and those its frames made real; the field's work per frame, its
## mean, 95th percentile and slowest; and for the drive the frames with a
## stand-in within the field's radius of the camera and the nearest one's
## distance. Empty for a result without them.
static func _field_counts(result: Dictionary) -> String:
	if not result.has("field_us"):
		return ""
	var sorted: PackedFloat32Array = result.field_us.duplicate()
	sorted.sort()
	var text := " | jump us %.0f (%d made real) | real %d | made real %d | field us mean %.0f | p95 %.0f | max %.0f" % [
		result.jump_us, result.jump_made, result.real, result.made_real, mean(sorted), percentile(sorted, 0.95), sorted[sorted.size() - 1]]
	if result.has("within_frames"):
		text += " | stand-in within %.1f m in %d frames, nearest %.1f m" % [result.field_radius, result.within_frames, result.nearest_stand_in]
	return text


## The dig's part of its report line: the cubes it owed, DIG_PER_SECOND over
## its frames' time, beside the cubes of pieces and the cells of the ground it
## removed. Empty for the other phases.
static func _dig_counts(result: Dictionary) -> String:
	if not result.has("dig_expected"):
		return ""
	var seconds := 0.0
	for ms in result.frame_ms:
		seconds += ms / 1000.0
	return " | dig expected %.1f cubes (%d a second over %.2f s), removed %d cubes of pieces and %d cells of the ground" % [
		result.dig_expected, ScaleBench.DIG_PER_SECOND, seconds, result.dig_piece_cubes, result.dig_ground_cells]


## The field's work in its last frame, for the line of a slow frame
## (SlowFrameLog): its time, the pieces it added, and the slowest of them, its
## time, its building and name, and its type.
static func field_work(field: StandInField) -> String:
	var text := "field's work %d us, pieces added %d" % [field.last_frame_us, field.last_frame_pieces]
	if field.last_frame_pieces > 0:
		text += ", the slowest %d us: %s's %s (%s)" % [field.slowest_piece_us, field.slowest_piece_building, field.slowest_piece["name"],
			(field.slowest_piece["type"] as PieceType).id]
	return text


## The line of the switch's two captures (SwitchPair.capture): the building,
## its distance, where on the drive's loop it is seen from and what it covers
## of the screen, by its pieces' boxes; what differs between the frame before
## the switch and the frame of it; beside it, what differs between the two
## frames before the switch, where nothing should; and the other buildings made
## real in the same frame, whose change would be in the difference too.
static func switch_line(result: Dictionary) -> String:
	return "switch pair: %s, %d pieces, %.1f m from the camera, %d m along the drive's loop, %d pixels of the screen's %d (%.4f %%), %.0f %% of those its pieces' boxes cover, the rest hidden by other buildings, in %s | before and after the switch: %s | the two frames before it: %s | also made real in that frame: %s" % [
		result.name, result.pieces, result.distance, result.along, result.shown, result.screen, 100.0 * result.shown / result.screen,
		100.0 * result.shown / result.covered, _pixels(result.rect), _difference(result.differ), _difference(result.noise),
		", ".join(result.also_real) if not result.also_real.is_empty() else "none"]


## What differs between two images (SwitchPair.compare), in words.
static func _difference(differ: Dictionary) -> String:
	if differ.pixels == 0:
		return "0 pixels differ"
	return "%d pixels differ, by %d of 255 at most, in %s" % [differ.pixels, differ.most, _pixels(differ.box)]


## The first and last column and row of a rectangle of pixels.
static func _pixels(rect: Rect2i) -> String:
	return "x %d to %d, y %d to %d" % [rect.position.x, rect.end.x - 1, rect.position.y, rect.end.y - 1]


## The static memory and the video memory in use.
static func memory() -> String:
	return "static %.1f MB, video %.1f MB (textures %.1f MB, buffers %.1f MB)" % [OS.get_static_memory_usage() / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0]


static func mean(values: PackedFloat32Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / values.size() if not values.is_empty() else 0.0


static func percentile(sorted: PackedFloat32Array, share: float) -> float:
	return sorted[mini(int(sorted.size() * share), sorted.size() - 1)]


## The mean and the slowest of times, with how many there were.
static func rebuilds(times: PackedFloat32Array) -> String:
	if times.is_empty():
		return "none"
	var slowest := 0.0
	for time in times:
		slowest = maxf(slowest, time)
	return "mean %.0f | max %.0f (%d)" % [mean(times), slowest, times.size()]
