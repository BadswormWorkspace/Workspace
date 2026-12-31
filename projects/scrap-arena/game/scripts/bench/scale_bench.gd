class_name ScaleBench
extends Node3D

## The scale bench: a square city of the proving city's size, its ground a
## GroundGrid of 0.5 m cubes and its buildings drawn from their cubes, and the
## three things part 1 of the destructible world must afford in it, measured
## frame by frame: a drive along its streets, the collapse of a tower and a
## dig. Run as its scene (res://scenes/scale_bench.tscn), it builds the city,
## runs the phases and prints a report; a check builds a smaller city by
## lowering city_size and runs the phases itself.
##
## The city is centred on the origin, north at -Z. Streets STREET wide run
## along x and z on a grid of LOT + STREET, the first one along the ground's
## west and north edges, and every square between them is a lot LOT wide: the
## streets are asphalt, the lots concrete. Each lot holds one of the
## district's building layouts, the tower the lot nearest the origin. It is
## lit and drawn in the district's cel look.

## The side of the city, in metres.
const CITY_SIZE := 1000.0
## The side of a lot, and the width of a street, in metres.
const LOT := 40.0
const STREET := 12.0
## The seed of the layouts' choice and of the dig.
const SEED := 2812
## How many storeys the tower has.
const TOWER_STOREYS := 10
## How fast the drive moves, in metres per second: the vehicle's 105 km/h
## (docs/scrap-arena/speeds-design.md).
const DRIVE_SPEED := 29.2
## How many cubes the dig removes a second.
const DIG_PER_SECOND := 60
## How many frames the scene runs each phase for.
const PHASE_FRAMES := 1200
## The phases the scene runs, in order.
const PHASES: Array[StringName] = [&"drive", &"collapse", &"dig"]

## The height of the camera above the ground at street level, in metres.
const EYE_HEIGHT := 2.0
## How far ahead along the streets the drive looks, in metres.
const LOOK_AHEAD := 20.0
## How far the collapse's camera is from the tower, in metres.
const COLLAPSE_DISTANCE := 60.0
## How far from the dig's camera the dig removes cubes, in metres.
const DIG_RADIUS := 40.0
## How many places the dig tries for a cube before it gives up on one.
const DIG_TRIES := 16

## The side of the city built, in metres; a check may lower it.
var city_size := CITY_SIZE
## The folder run_phase saves a capture of each phase's middle frame to, as
## cubes-stage-1-scale-<phase>.png; empty, the default, for none. Run as its
## scene, the bench takes it from a user argument, -- --capture-dir=<folder>.
var capture_dir := ""
## The city's ground, set by build().
var ground: GroundGrid
## Every building of the city, the tower among them, set by build().
var buildings: Array[Building] = []
## The tower on the lot nearest the origin, set by build().
var tower: Building
## The camera the phases move, set by build().
var camera: Camera3D

## How many lots each side of the city has.
var _lots_per_side := 0
## The cells of each type's cubes, by type, as PieceType.cube_cells gives them.
var _cells_by_type := {}


## Builds the city: its ground, a building on each lot and the tower, and the
## look and the camera.
func build() -> void:
	assert(size_problem(city_size) == "", size_problem(city_size))
	_lots_per_side = floori((city_size - STREET) / (LOT + STREET))
	_build_look()
	ground = GroundGrid.new()
	ground.name = "Ground"
	add_child(ground)
	ground.position = Vector3(-city_size / 2.0, 0.0, -city_size / 2.0)
	var columns := roundi(city_size / GroundGrid.CELL)
	ground.setup(Vector2i(columns, columns), _top_material)

	var layouts: Array = [DistrictBuildings.workshop(), DistrictBuildings.annex(), DistrictBuildings.catwalk(),
		DistrictBuildings.water_tower()]
	var tower_lot := _tower_lot()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for z in _lots_per_side:
		for x in _lots_per_side:
			var lot := Vector2i(x, z)
			var centre := Vector3(_lot_centre(x), 0.0, _lot_centre(z))
			var building := Building.new()
			add_child(building)
			if lot == tower_lot:
				building.name = "Tower"
				building.build_from(_centred(tower_placements(TOWER_STOREYS), centre))
				tower = building
			else:
				building.name = "Lot_%d_%d" % [x, z]
				building.build_from(_centred(layouts[rng.randi_range(0, layouts.size() - 1)], centre))
			buildings.append(building)


## The placements of the tower: the workshop's east bay (DistrictBuildings,
## its Bay1 pieces) stacked storeys high, where the workshop has it. Its
## ground storey is the bay's, each storey above is the bay's upper storey on
## the floor slab of the one below, and the bay's roof is on the top storey.
## A storey is as high as the kit's pillar and slab, Building.GROUND_STOREY;
## Building.UPPER_STOREY, the M1 house's, is lower than a kit pillar. Pieces
## are named after their storey, Storey0PillarBackLeft to Storey9WallBack1,
## the slabs Storey0Floor to Storey8Floor, and the roof RoofBeamLeft,
## RoofBack and so on.
static func tower_placements(storeys: int) -> Array[Dictionary]:
	assert(storeys >= 2, "a tower has a ground storey and an upper one at least")
	var pitch := DistrictBuildings.PILLAR.size.y + DistrictBuildings.SLAB.size.y
	var placements: Array[Dictionary] = []
	for placement in DistrictBuildings.workshop():
		var piece_name: String = placement["name"]
		if piece_name.begins_with("Bay1Ground"):
			placements.append(_raised(placement, "Storey0" + piece_name.trim_prefix("Bay1Ground"), 0.0))
		elif piece_name == "Bay1Floor":
			for storey in storeys - 1:
				placements.append(_raised(placement, "Storey%dFloor" % storey, storey * pitch))
		elif piece_name.begins_with("Bay1Upper"):
			for storey in range(1, storeys):
				placements.append(_raised(placement, "Storey%d%s" % [storey, piece_name.trim_prefix("Bay1Upper")], (storey - 1) * pitch))
		elif piece_name.begins_with("Bay1"):
			placements.append(_raised(placement, piece_name.trim_prefix("Bay1"), (storeys - 2) * pitch))
	return placements


## Runs a phase for a number of frames and returns what it measured:
## frame_ms, each frame's time in milliseconds; draw_calls, the draw calls of
## each frame; piece_rebuild_us and chunk_rebuild_us, the time of each piece
## rebuild (PieceView.hide_cell and rebuild_colliders) and each chunk rebuild
## (GroundGrid.remove_cell) the phase made, in microseconds; and for the dig,
## dig_expected, the cubes DIG_PER_SECOND owes over the frames' time, and
## dig_piece_cubes and dig_ground_cells, the cubes of pieces and the cells of
## the ground it removed. The phases:
##   - &"drive": the camera EYE_HEIGHT above the streets, moving round a loop
##     of them at DRIVE_SPEED, looking ahead along it;
##   - &"collapse": the camera COLLAPSE_DISTANCE south of the tower, level
##     with its middle; at the first frame every piece of its ground storey
##     breaks;
##   - &"dig": the camera EYE_HEIGHT above the street crossing nearest the
##     origin, looking north; DIG_PER_SECOND cubes go a second within
##     DIG_RADIUS of it, owed as the frames' time passes, picked by a random
##     number generator seeded with SEED, a cube of a piece and a cell of the
##     ground in turn. A cube the dig finds no place for in DIG_TRIES tries is
##     owed no more and is not counted as removed.
func run_phase(phase: StringName, frames: int) -> Dictionary:
	assert(phase in PHASES, "no phase %s" % phase)
	var frame_ms := PackedFloat32Array()
	var draw_calls := PackedInt32Array()
	var piece_rebuild_us := PackedFloat32Array()
	var chunk_rebuild_us := PackedFloat32Array()
	var dig := Dig.new()
	dig.rng.seed = SEED
	var falling_peak := 0
	var loose_peak := 0
	var travelled := 0.0
	var last := Time.get_ticks_usec()
	for frame in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		# What the bench itself does here counts in the next frame's time.
		var seconds := (now - last) / 1e6
		last = now
		frame_ms.append(seconds * 1000.0)
		draw_calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var falling := get_tree().get_node_count_in_group(FallingPiece.FALLING)
		falling_peak = maxi(falling_peak, falling)
		loose_peak = maxi(loose_peak, falling + CubeFragment.count_alive())
		match phase:
			&"drive":
				travelled += DRIVE_SPEED * seconds
				_place_on_loop(travelled)
			&"collapse":
				if frame == 0:
					_start_collapse()
			&"dig":
				if frame == 0:
					_start_dig(dig)
				dig.owed += DIG_PER_SECOND * seconds
				dig.expected += DIG_PER_SECOND * seconds
				_dig(dig, piece_rebuild_us, chunk_rebuild_us)
		if not capture_dir.is_empty() and frame == frames / 2:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(capture_dir.path_join("cubes-stage-1-scale-%s.png" % phase))
	var result := {"frame_ms": frame_ms, "draw_calls": draw_calls, "piece_rebuild_us": piece_rebuild_us,
		"chunk_rebuild_us": chunk_rebuild_us, "falling_peak": falling_peak, "loose_peak": loose_peak}
	if phase == &"dig":
		result["dig_expected"] = dig.expected
		result["dig_piece_cubes"] = dig.piece_cubes
		result["dig_ground_cells"] = dig.ground_cells
	return result


func _ready() -> void:
	if get_tree().current_scene == self:
		_run_as_scene.call_deferred()


## Builds the city, waits for its first frame to be drawn, runs every phase
## for PHASE_FRAMES and prints the report, then quits. The report gives the
## machine, the load time, the city's pieces, cubes and chunks, a line for
## each phase (see report_line) and the memory in use after each.
func _run_as_scene() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="):
			capture_dir = argument.trim_prefix("--capture-dir=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var started := Time.get_ticks_usec()
	build()
	var built := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var load_seconds := Time.get_ticks_msec() / 1000.0
	print("scale bench: a city of %d m, %d lots of %d m, streets %d m, seed %d" % [
		int(city_size), _lots_per_side * _lots_per_side, int(LOT), int(STREET), SEED])
	print("cpu: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	print("renderer: %s | adapter: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	print("window: %s | vsync: disabled | physics ticks: %d/s" % [str(get_viewport().get_visible_rect().size), Engine.physics_ticks_per_second])
	if not capture_dir.is_empty():
		print("captures: the middle frame of each phase, to %s (a capture run: its frame times are not the bench's)" % capture_dir)
	print("load: %.2f s from start to the first frame drawn (before the build %.2f s, build %.2f s, first frame %.2f s)" % [
		load_seconds, started / 1e6, (built - started) / 1e6, load_seconds - built / 1e6])
	print("city: %d pieces, %d cubes, %d chunks" % [_piece_count(), _cube_count(), _chunk_count()])
	for phase in PHASES:
		var result := await run_phase(phase, PHASE_FRAMES)
		print(report_line(phase, result))
		# The renderer counts its video memory a few frames on, not at the first.
		print("memory after the %s: %s" % [phase, _memory()])
	get_tree().quit(0)


## A phase's line of the report: the mean, median, 95th percentile and
## slowest of its frame times, the 95th percentile of its draw calls, the
## mean and slowest of its rebuilds, the most falling parts at once and the most
## of them and of fragments together, and for the dig the cubes it owed beside
## those of each kind it removed.
static func report_line(phase: StringName, result: Dictionary) -> String:
	var frames: PackedFloat32Array = result.frame_ms
	var sorted := frames.duplicate()
	sorted.sort()
	var draws: PackedInt32Array = result.draw_calls
	var sorted_draws := draws.duplicate()
	sorted_draws.sort()
	return "%s: frame ms (%d frames) mean %.3f | p50 %.3f | p95 %.3f | max %.3f | draw calls p95 %d | piece rebuild us %s | chunk rebuild us %s | at most %d falling at once, %d with fragments" % [
		phase, frames.size(), _mean(frames), _percentile(sorted, 0.5), _percentile(sorted, 0.95), sorted[sorted.size() - 1],
		sorted_draws[int(sorted_draws.size() * 0.95)], _rebuilds(result.piece_rebuild_us), _rebuilds(result.chunk_rebuild_us),
		result.falling_peak, result.loose_peak] + _dig_counts(result)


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
		result.dig_expected, DIG_PER_SECOND, seconds, result.dig_piece_cubes, result.dig_ground_cells]


## The static memory and the video memory in use.
static func _memory() -> String:
	return "static %.1f MB, video %.1f MB (textures %.1f MB, buffers %.1f MB)" % [OS.get_static_memory_usage() / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0]


## The sky, the haze, the sun and the camera with its outlines, as
## DistrictLevel.build_environment sets them for the district.
func _build_look() -> void:
	Look.set_cel_look(1.0)
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = Look.environment()
	add_child(world_environment)
	add_child(Look.sun())
	camera = Camera3D.new()
	camera.name = "Camera"
	# The phases move it every frame, not every physics tick.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.current = true
	Look.add_outlines(camera)


## The top material of a column of the ground: concrete on a lot, asphalt on
## a street.
func _top_material(x: int, z: int) -> StringName:
	return &"concrete" if _on_lot((x + 0.5) * GroundGrid.CELL) and _on_lot((z + 0.5) * GroundGrid.CELL) else &"asphalt"


## Whether a place along x or z, in metres from the ground's corner, is on a
## lot rather than a street.
func _on_lot(along: float) -> bool:
	var from_first := along - STREET
	if from_first < 0.0:
		return false
	var index := floori(from_first / (LOT + STREET))
	return index < _lots_per_side and from_first - index * (LOT + STREET) < LOT


## The centre of the lot at an index, along x or z, in the world.
func _lot_centre(index: int) -> float:
	return -city_size / 2.0 + STREET + index * (LOT + STREET) + LOT / 2.0


## The middle of the street at an index, along x or z, in the world: there
## is one more street than lots on each side.
func _street_centre(index: int) -> float:
	return -city_size / 2.0 + STREET / 2.0 + index * (LOT + STREET)


## The lot nearest the origin, the lowest index (by z, then x) on ties.
func _tower_lot() -> Vector2i:
	var best := Vector2i.ZERO
	var nearest := INF
	for z in _lots_per_side:
		for x in _lots_per_side:
			var distance := Vector2(_lot_centre(x), _lot_centre(z)).length()
			if distance < nearest - 1e-6:
				nearest = distance
				best = Vector2i(x, z)
	return best


## Placements moved, not turned, so the box round their pieces centres on a
## point of the floor.
static func _centred(placements: Array, centre: Vector3) -> Array[Dictionary]:
	var bounds := _bounds(placements)
	var offset := Vector3(centre.x - bounds.get_center().x, 0.0, centre.z - bounds.get_center().z)
	var moved: Array[Dictionary] = []
	for placement: Dictionary in placements:
		var copy := placement.duplicate()
		copy["center"] = placement["center"] + offset
		moved.append(copy)
	return moved


## The box round the pieces of placements, each its type's size turned by its
## quarter turns.
static func _bounds(placements: Array) -> AABB:
	var bounds := AABB()
	for i in placements.size():
		var placement: Dictionary = placements[i]
		var size: Vector3 = (placement["type"] as PieceType).size
		if int(placement.get("yaw_quarters", 0)) % 2 == 1:
			size = Vector3(size.z, size.y, size.x)
		var box := AABB(placement["center"] - size / 2.0, size)
		bounds = box if i == 0 else bounds.merge(box)
	return bounds


## A copy of a placement under another name, raised by a height.
static func _raised(placement: Dictionary, piece_name: String, height: float) -> Dictionary:
	var copy := placement.duplicate()
	copy["name"] = piece_name
	copy["center"] = placement["center"] + Vector3.UP * height
	return copy


## Puts the drive's camera a distance along its loop, looking LOOK_AHEAD
## further along it. The loop is the square of the streets nearest a quarter
## of the city from its centre, run west to east along its north side first.
func _place_on_loop(distance: float) -> void:
	var low := clampi(roundi((-city_size / 4.0 - _street_centre(0)) / (LOT + STREET)), 0, _lots_per_side)
	var high := clampi(roundi((city_size / 4.0 - _street_centre(0)) / (LOT + STREET)), 0, _lots_per_side)
	if high == low:
		high = mini(low + 1, _lots_per_side)
		low = high - 1
	var corners: Array[Vector3] = [
		Vector3(_street_centre(low), EYE_HEIGHT, _street_centre(low)), Vector3(_street_centre(high), EYE_HEIGHT, _street_centre(low)),
		Vector3(_street_centre(high), EYE_HEIGHT, _street_centre(high)), Vector3(_street_centre(low), EYE_HEIGHT, _street_centre(high)),
	]
	var side := _street_centre(high) - _street_centre(low)
	camera.global_position = _on_square(corners, side, distance)
	camera.look_at(_on_square(corners, side, distance + LOOK_AHEAD))


## The point a distance round a square of corners whose sides are side long.
static func _on_square(corners: Array[Vector3], side: float, distance: float) -> Vector3:
	var along := fposmod(distance, side * 4.0)
	var leg := mini(floori(along / side), 3)
	return corners[leg].lerp(corners[(leg + 1) % 4], (along - leg * side) / side)


## Puts the camera COLLAPSE_DISTANCE south of the tower's middle, looking at
## it, and breaks every piece of the tower that stands on the ground.
func _start_collapse() -> void:
	var middle := box_of(tower).get_center()
	camera.global_position = middle + Vector3.BACK * COLLAPSE_DISTANCE
	camera.look_at(middle)
	for piece in tower.ground_pieces():
		tower.break_piece(piece)


## Puts the camera EYE_HEIGHT above the street crossing nearest the origin,
## the lowest index (by z, then x) on ties, looking north, and gathers the
## standing pieces whose middle is within DIG_RADIUS of it.
func _start_dig(dig: Dig) -> void:
	var crossing := Vector3.ZERO
	var nearest := INF
	for z in _lots_per_side + 1:
		for x in _lots_per_side + 1:
			var point := Vector3(_street_centre(x), 0.0, _street_centre(z))
			if point.length() < nearest - 1e-6:
				nearest = point.length()
				crossing = point
	dig.centre = crossing
	camera.global_position = crossing + Vector3.UP * EYE_HEIGHT
	camera.look_at(camera.global_position + Vector3.FORWARD)
	for building in buildings:
		for piece in building.get_pieces():
			if piece.cubes and _flat_distance(piece.global_position, crossing) <= DIG_RADIUS:
				dig.pieces.append(piece)


## Removes the cubes the dig owes, one of a piece and one of the ground in
## turn, timing each piece rebuild and each chunk rebuild, and counts those it
## removed.
func _dig(dig: Dig, piece_times: PackedFloat32Array, chunk_times: PackedFloat32Array) -> void:
	while dig.owed >= 1.0:
		dig.owed -= 1.0
		var of_piece := dig.turns % 2 == 0
		dig.turns += 1
		if of_piece:
			if _dig_piece(dig, piece_times):
				dig.piece_cubes += 1
		elif _dig_ground(dig, chunk_times):
			dig.ground_cells += 1


## Hides a standing cube within DIG_RADIUS of the dig's centre, of a piece
## picked at random, and rebuilds that piece's colliders. Returns whether it
## found one in DIG_TRIES tries.
func _dig_piece(dig: Dig, times: PackedFloat32Array) -> bool:
	for attempt in DIG_TRIES:
		if dig.pieces.is_empty():
			return false
		var piece: BuildingPiece = dig.pieces[dig.rng.randi_range(0, dig.pieces.size() - 1)]
		if piece.cubes.standing_count() == 0:
			dig.pieces.erase(piece)
			continue
		var cells := _cells_of(piece.type)
		var cell: Vector3i = cells[dig.rng.randi_range(0, cells.size() - 1)]
		var at := piece.global_transform * PieceType.cell_center(cell, piece.type.size)
		if not piece.cubes.is_standing(cell) or _flat_distance(at, dig.centre) > DIG_RADIUS:
			continue
		var started := Time.get_ticks_usec()
		piece.cubes.hide_cell(cell)
		piece.cubes.rebuild_colliders()
		times.append(Time.get_ticks_usec() - started)
		return true
	return false


## Removes the top solid cell of a column of the ground within DIG_RADIUS of
## the dig's centre, picked at random. Returns whether it found one in
## DIG_TRIES tries.
func _dig_ground(dig: Dig, times: PackedFloat32Array) -> bool:
	for attempt in DIG_TRIES:
		var angle := dig.rng.randf() * TAU
		var reach := DIG_RADIUS * sqrt(dig.rng.randf())
		var column := ground.cell_at(dig.centre + Vector3(cos(angle), 0.0, sin(angle)) * reach + Vector3.DOWN * GroundGrid.CELL * 0.5)
		for y in range(-1, -GroundGrid.DEPTH - 1, -1):
			var cell := Vector3i(column.x, y, column.z)
			if ground.is_solid(cell):
				var started := Time.get_ticks_usec()
				ground.remove_cell(cell)
				times.append(Time.get_ticks_usec() - started)
				return true
	return false


## The cells of a type's cubes, read once per type.
func _cells_of(type: PieceType) -> Array[Vector3i]:
	if not _cells_by_type.has(type):
		_cells_by_type[type] = type.cube_cells()
	return _cells_by_type[type]


func _piece_count() -> int:
	var count := 0
	for building in buildings:
		count += building.get_pieces().size()
	return count


func _cube_count() -> int:
	var count := 0
	for building in buildings:
		for piece in building.get_pieces():
			if piece.cubes:
				count += piece.cubes.standing_count()
	return count


func _chunk_count() -> int:
	return ground.chunk_count()


## What is wrong with a city's side, in metres, or "" when nothing is: the city
## needs a lot, so a street, a lot and the street after it at least, and the
## tower stands on a lot.
static func size_problem(side: float) -> String:
	if floori((side - STREET) / (LOT + STREET)) >= 1:
		return ""
	return "a city %.1f m wide has no lot: it needs %.1f m at least (a lot between two streets)" % [side, LOT + 2.0 * STREET]


## The box round every standing piece of a building.
static func box_of(building: Building) -> AABB:
	var pieces := building.get_pieces()
	var box := pieces[0].box()
	for piece in pieces:
		box = box.merge(piece.box())
	return box


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


static func _mean(values: PackedFloat32Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / values.size() if not values.is_empty() else 0.0


static func _percentile(sorted: PackedFloat32Array, share: float) -> float:
	return sorted[mini(int(sorted.size() * share), sorted.size() - 1)]


## The mean and the slowest of rebuild times, with how many there were.
static func _rebuilds(times: PackedFloat32Array) -> String:
	if times.is_empty():
		return "none"
	var slowest := 0.0
	for time in times:
		slowest = maxf(slowest, time)
	return "mean %.0f | max %.0f (%d)" % [_mean(times), slowest, times.size()]


## What a dig keeps between frames: where it digs, the pieces it may dig
## into, its random numbers, the cubes it owes now and has owed in all, how
## many it has tried and how many of each kind it has removed.
class Dig:
	var centre := Vector3.ZERO
	var pieces: Array[BuildingPiece] = []
	var rng := RandomNumberGenerator.new()
	var owed := 0.0
	var expected := 0.0
	var turns := 0
	var piece_cubes := 0
	var ground_cells := 0
