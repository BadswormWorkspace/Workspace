extends SceneTree

## Cube structures 1a, task 5, and 1b, task 6: the scale bench. A ScaleBench
## lays a cube ground over a square city, puts a district building on each lot
## and a tower on the lot at the centre, and runs four phases on the cube
## rules: a drive along the streets, the tower's collapse by cutting the
## middle layer of its ground storey's cubes, a dig through damage_cell and
## bursts of many cubes from one piece in one batch. This checks a small city
## of the bench over a few frames of each phase; the bench itself, run as its
## scene, measures the city at full size. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_scale_bench.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran: a check stopped by a script error before its line
## fails the file.

## A city of four lots, two along each side.
const CITY_SIZE := 120.0
const LOTS := 4
const FRAMES := 30
## How far, in metres, a building's box may be from centred on its lot.
const TOLERANCE := 1e-3
## How far, in metres, the drive's camera may be from where its frames' times
## put it, which are kept as 32-bit floats.
const DRIVE_TOLERANCE := 0.01
## How many check lines the file prints when every check runs to its end.
const EXPECTED_CHECKS := 42

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bench := ScaleBench.new()
	bench.city_size = CITY_SIZE
	root.add_child(bench)
	bench.build()
	_check_the_city(bench)
	await _check_the_drive(bench)
	await _check_the_collapse(bench)
	await _check_the_dig(bench)
	await _check_the_burst(bench)
	_check_the_report()
	_check_the_slow_frame_log()
	bench.free()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("scale bench: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_city(bench: ScaleBench) -> void:
	var columns := roundi(CITY_SIZE / GroundGrid.CELL)
	_expect(bench.ground != null and bench.ground.is_inside_tree() and bench.ground.removed_count() == 0,
		"the city has a ground grid, in the tree, with no cell removed")
	_expect(bench.ground.position.is_equal_approx(Vector3(-CITY_SIZE / 2.0, 0.0, -CITY_SIZE / 2.0)),
		"the ground's corner is at (-city_size / 2, 0, -city_size / 2), so the city is centred on the origin (at %s)" % bench.ground.position)
	_expect(bench.ground.is_solid(Vector3i(columns - 1, -1, columns - 1)) and not bench.ground.is_solid(Vector3i(columns, -1, 0)),
		"the ground spans the city's %d columns along each side" % columns)
	var per_side := ceili(float(columns) / GroundGrid.CHUNK)
	_expect(bench.ground.chunk_count() == per_side * per_side,
		"the ground is %d chunks, %d along each side (%d)" % [per_side * per_side, per_side, bench.ground.chunk_count()])
	var least := ScaleBench.LOT + 2.0 * ScaleBench.STREET
	_expect(ScaleBench.size_problem(CITY_SIZE) == "" and ScaleBench.size_problem(least) == "",
		"a city of %.0f m, or of the least side with a lot, %.0f m, can be built" % [CITY_SIZE, least])
	_expect(ScaleBench.size_problem(least - 1.0) != "" and ScaleBench.size_problem(ScaleBench.STREET + ScaleBench.LOT) != "",
		"a city too small for a lot between two streets is reported (%s)" % ScaleBench.size_problem(least - 1.0))
	var under := ScaleBench.STREET + ScaleBench.LOT - 1.0
	_expect(ScaleBench.size_problem(under) != "", "a city under STREET + LOT, %.0f m, is refused (%s)" % [under, ScaleBench.size_problem(under)])
	var street := bench.ground.cell_at(Vector3(-CITY_SIZE / 2.0 + ScaleBench.STREET / 2.0, -0.25, 0.0))
	var lot := bench.ground.cell_at(Vector3(_lot_centre(0), -0.25, _lot_centre(0)))
	_expect(bench.ground.material_at(street) == &"asphalt" and bench.ground.material_at(lot) == &"concrete",
		"the street along the city's west edge is asphalt and the lots are concrete")

	_expect(bench.buildings.size() == LOTS, "one building on each of the %d lots (%d built)" % [LOTS, bench.buildings.size()])
	var off := PackedStringArray()
	for building in bench.buildings:
		var box := ScaleBench.box_of(building)
		var centre := Vector2(box.get_center().x, box.get_center().z)
		var nearest := Vector2(_nearest_lot_centre(centre.x), _nearest_lot_centre(centre.y))
		if centre.distance_to(nearest) > TOLERANCE or box.position.y < -TOLERANCE:
			off.append("%s at %s" % [building.name, centre])
	_expect(off.is_empty(), "every building's bounds centre on its lot, standing on the ground (off: %s)" % ", ".join(off))

	_expect(bench.tower != null and bench.tower in bench.buildings, "the tower is one of the city's buildings")
	var tower_box := ScaleBench.box_of(bench.tower)
	# The lots' centres are at -28 and 24 m: (24, 24) is the nearest to the origin.
	var tower_centre := Vector2(tower_box.get_center().x, tower_box.get_center().z)
	_expect(tower_centre.distance_to(Vector2(_lot_centre(1), _lot_centre(1))) < TOLERANCE,
		"the tower stands on the lot nearest the origin (at %s)" % tower_centre)
	var placements := bench.tower_placements(ScaleBench.TOWER_STOREYS)
	var storey := DistrictBuildings.PILLAR.size.y + DistrictBuildings.SLAB.size.y
	_expect(bench.tower.get_pieces().size() == placements.size() and tower_box.end.y > ScaleBench.TOWER_STOREYS * storey,
		"the tower is its %d placements, %d storeys of %.1f m and a roof (%d pieces, %.1f m high)" % [
			placements.size(), ScaleBench.TOWER_STOREYS, storey, bench.tower.get_pieces().size(), tower_box.end.y])
	_expect(bench.tower.ground_pieces().size() > 0 and bench.tower.get_pieces().all(
		func(piece: BuildingPiece) -> bool: return bench.tower.ground_pieces().has(piece) or not bench.tower.rests_on(piece).is_empty()),
		"every piece of the tower stands on the ground or rests on another")
	var wrong := 0
	for building in bench.buildings:
		for piece in building.get_pieces():
			if piece.cubes == null:
				wrong += 1
	_expect(wrong == 0, "every piece of the city is drawn from its cubes (%d not)" % wrong)


func _check_the_drive(bench: ScaleBench) -> void:
	var result: Dictionary = await bench.run_phase(&"drive", FRAMES)
	_expect_frames(result, "drive")
	var cell := bench.ground.cell_at(bench.camera.global_position * Vector3(1.0, 0.0, 1.0) + Vector3.DOWN * 0.25)
	_expect(is_equal_approx(bench.camera.global_position.y, 2.0) and bench.ground.material_at(cell) == &"asphalt",
		"during the drive the camera is 2 m above a street (at %s)" % bench.camera.global_position)
	# The loop is the square of the streets at -54 and 50 m, run east from its
	# north west corner.
	var travelled := 0.0
	for ms in result.frame_ms:
		travelled += ms / 1000.0 * ScaleBench.DRIVE_SPEED
	var expected := Vector3(_street_centre(0) + travelled, 2.0, _street_centre(0))
	_expect(travelled < _street_centre(2) - _street_centre(0) and bench.camera.global_position.distance_to(expected) < DRIVE_TOLERANCE,
		"the drive moves east along the loop's north side at DRIVE_SPEED over the frames' time (%.2f m, at %s, expected %s)" % [
			travelled, bench.camera.global_position, expected])


# The collapse cuts the middle layer of every ground-storey piece's cubes in
# one batch at its first frame: each splits there, keeping its cubes below
# the cut, and its cubes above become a part, which falls with what rests on
# it.
func _check_the_collapse(bench: ScaleBench) -> void:
	var built := bench.tower.get_pieces().size()
	var ground_ids := {}
	for piece in bench.tower.ground_pieces():
		ground_ids[piece.piece_id] = String(piece.name)
	# By the piece_id of each ground-storey piece that split: the process frame
	# it split in, and whether its cut was its middle layer, with only cubes
	# below it kept and only cubes above it in its parts.
	var split_in := {}
	var cut_right := {}
	var parts_of_origin := {}
	var note_split := func(piece: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		if not ground_ids.has(piece.piece_id) or split_in.has(piece.piece_id):
			return
		split_in[piece.piece_id] = Engine.get_process_frames()
		var middle := _middle_layer(piece.type)
		var right := not parts.is_empty()
		for cell in piece.cubes.standing_cells():
			right = right and cell.y < middle
		for part in parts:
			right = right and part.origin_id == piece.piece_id
			for cell in part.cubes.standing_cells():
				right = right and cell.y > middle
		cut_right[piece.piece_id] = right
	# The process frame each piece of the tower broke in, by name.
	var broke_in := {}
	var note_break := func(piece: BuildingPiece) -> void: broke_in[String(piece.name)] = Engine.get_process_frames()
	var note_fall := func(bodies: Array[FallingPiece]) -> void:
		for body in bodies:
			if ground_ids.has(body.origin_id) and body.name != ground_ids[body.origin_id]:
				parts_of_origin[body.origin_id] = parts_of_origin.get(body.origin_id, 0) + 1
	bench.tower.piece_split.connect(note_split)
	bench.tower.piece_broken.connect(note_break)
	bench.tower.pieces_fell.connect(note_fall)
	var first_frame := Engine.get_process_frames() + 1
	var result: Dictionary = await bench.run_phase(&"collapse", FRAMES)
	bench.tower.piece_split.disconnect(note_split)
	bench.tower.piece_broken.disconnect(note_break)
	bench.tower.pieces_fell.disconnect(note_fall)
	_expect_frames(result, "collapse")
	var at_first := split_in.keys().filter(func(id: int) -> bool: return split_in[id] == first_frame)
	var broke_first := broke_in.keys().filter(func(piece_name: String) -> bool: return broke_in[piece_name] == first_frame)
	_expect(not ground_ids.is_empty() and at_first.size() == ground_ids.size() and broke_first.is_empty(),
		"every piece of the tower's ground storey splits at the collapse's first frame, and none breaks then (%d of %d split then; broke: %s)" % [
			at_first.size(), ground_ids.size(), ", ".join(broke_first)])
	var wrong := ground_ids.keys().filter(func(id: int) -> bool: return not cut_right.get(id, false))
	_expect(wrong.is_empty(), "each is cut at its middle layer of cubes: it keeps only cubes below it, and its parts, of its origin_id, only cubes above (wrong: %s)" % [
		", ".join(wrong.map(func(id: int) -> String: return ground_ids[id]))])
	_expect(parts_of_origin.size() == ground_ids.size(),
		"after the collapse the tower has falling parts whose origin_id is a ground-storey piece's, for each of them (%d of %d)" % [
			parts_of_origin.size(), ground_ids.size()])
	var distance := Vector2(bench.camera.global_position.x, bench.camera.global_position.z).distance_to(
		Vector2(_lot_centre(1), _lot_centre(1)))
	_expect(is_equal_approx(distance, 60.0), "during the collapse the camera is 60 m from the tower (%.2f m)" % distance)
	_expect(bench.tower.get_falling().size() > 0 and bench.tower.get_pieces().size() < built and int(result.falling_peak) >= bench.tower.get_falling().size(),
		"after the collapse the tower has falling pieces, which the phase's peak of falling parts counts (%d falling, peak %d, %d of %d standing)" % [
			bench.tower.get_falling().size(), int(result.falling_peak), bench.tower.get_pieces().size(), built])


func _check_the_dig(bench: ScaleBench) -> void:
	# The standing cells of every piece outside the tower, whose collapse may
	# still crush its own, and the fragments thrown during the dig: the rules
	# (damage_cell) throw a destroyed cube as one, a bare hide_cell does not.
	var before := {}
	for building in bench.buildings:
		if building != bench.tower:
			for piece in building.get_pieces():
				before[piece] = piece.cubes.standing_cells()
	var thrown := {}
	var note_fragment := func(node: Node) -> void:
		if node is CubeFragment:
			thrown[(node as CubeFragment).view.mesh] = true
	bench.child_entered_tree.connect(note_fragment)
	var splits := [0]
	var note_split := func(_piece: BuildingPiece, _parts: Array[BuildingPiece]) -> void: splits[0] += 1
	for building in bench.buildings:
		building.piece_split.connect(note_split)
	var result: Dictionary = await bench.run_phase(&"dig", FRAMES)
	bench.child_entered_tree.disconnect(note_fragment)
	for building in bench.buildings:
		building.piece_split.disconnect(note_split)
	_expect_frames(result, "dig")
	var dug := 0
	var lost_thrown := 0
	for piece: BuildingPiece in before:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion():
			dug += 1
			continue
		var lost := false
		for cell: Vector3i in before[piece]:
			if not piece.cubes.is_standing(cell):
				lost = true
				if thrown.has(piece.type.cube_pieces()[cell]):
					lost_thrown += 1
		if lost:
			dug += 1
	_expect(dug > 0 and lost_thrown > 0,
		"after the dig some piece outside the tower has lost cubes through damage_cell, thrown as fragments (%d pieces dug, %d lost cubes thrown, %d splits)" % [
			dug, lost_thrown, splits[0]])
	_expect(bench.ground.removed_count() > 0, "after the dig the ground has removed cells (%d)" % bench.ground.removed_count())
	_expect(not (result.piece_rebuild_us as PackedFloat32Array).is_empty() and not (result.chunk_rebuild_us as PackedFloat32Array).is_empty(),
		"the dig times its piece rebuilds and its chunk rebuilds (%d and %d)" % [
			(result.piece_rebuild_us as PackedFloat32Array).size(), (result.chunk_rebuild_us as PackedFloat32Array).size()])
	# The cubes the dig owes, DIG_PER_SECOND over its frames' time, go a cube of
	# a piece and a cell of the ground in turn: half of them each.
	var seconds := 0.0
	for ms in result.frame_ms:
		seconds += ms / 1000.0
	var half := ScaleBench.DIG_PER_SECOND * seconds / 2.0
	var cubes: int = result.dig_piece_cubes
	var cells: int = result.dig_ground_cells
	_expect(absf(cubes - half) <= 1.0 and absf(cells - half) <= 1.0 and absf(result.dig_expected - half * 2.0) < 0.01
		and (result.piece_rebuild_us as PackedFloat32Array).size() == cubes and (result.chunk_rebuild_us as PackedFloat32Array).size() == cells
		and bench.ground.removed_count() == cells,
		"the dig removes %d a second over its %.3f s, within a cube of half each of the %.1f owed (%d cubes of pieces, %d cells of the ground)" % [
			ScaleBench.DIG_PER_SECOND, seconds, half * 2.0, cubes, cells])


# Every BURST_INTERVAL of the phase's time, from its first frame, a standing
# piece whose middle is within BURST_RADIUS of the camera loses BURST_CUBES
# cubes in one batch: one redraw of its mesh for them all.
func _check_the_burst(bench: ScaleBench) -> void:
	var result: Dictionary = await bench.run_phase(&"burst", FRAMES)
	_expect_frames(result, "burst")
	var bursts: Array = result.get("bursts", [])
	var seconds := 0.0
	var due := 0
	for ms in result.frame_ms:
		seconds += ms / 1000.0
		if seconds >= due * ScaleBench.BURST_INTERVAL:
			due += 1
	var times: PackedFloat32Array = result.get("burst_us", PackedFloat32Array())
	_expect(not bursts.is_empty() and bursts.size() == due and times.size() == bursts.size(),
		"a burst at the phase's first frame and one each %.1f s after, each timed (%d bursts over %.3f s, %d due, %d timed)" % [
			ScaleBench.BURST_INTERVAL, bursts.size(), seconds, due, times.size()])
	var checked := 0
	var wrong := PackedStringArray()
	for burst: Dictionary in bursts:
		var piece: Variant = burst.piece
		var cells: Array = burst.cells
		var near: bool = _flat_distance(burst.middle, bench.camera.global_position) <= ScaleBench.BURST_RADIUS
		var ok: bool = cells.size() == ScaleBench.BURST_CUBES and int(burst.redraws_after) - int(burst.redraws_before) == 1 and near \
			and int(burst.standing_before) > ScaleBench.BURST_CUBES
		if is_instance_valid(piece) and not (piece as Node).is_queued_for_deletion():
			for cell: Vector3i in cells:
				ok = ok and not (piece as BuildingPiece).cubes.is_standing(cell)
			checked += 1
		if not ok:
			wrong.append(str(burst.name))
	_expect(checked > 0 and wrong.is_empty(),
		"each burst takes %d cubes of one piece within %.0f m of the camera, which loses them in one batch, one redraw (%d bursts, %d pieces looked at; wrong: %s)" % [
			ScaleBench.BURST_CUBES, ScaleBench.BURST_RADIUS, bursts.size(), checked, ", ".join(wrong)])


# The report's line for a phase gives its peak of falling parts and the index
# of its slowest frame, and for the burst its bursts' mean and slowest time.
func _check_the_report() -> void:
	var frame_ms := PackedFloat32Array([5.0, 9.0, 31.5, 7.0])
	var result := {"frame_ms": frame_ms, "draw_calls": PackedInt32Array([1, 2, 3, 4]), "piece_rebuild_us": PackedFloat32Array(),
		"chunk_rebuild_us": PackedFloat32Array(), "falling_peak": 7, "slowest_frame": 2, "burst_us": PackedFloat32Array([100.0, 300.0]),
		"bursts": [{}, {}]}
	var line := ScaleBenchReport.line(&"burst", result)
	_expect(line.begins_with("burst: frame ms (4 frames)") and line.contains("max 31.500 (frame 2)") and line.contains("falling parts at most 7")
		and line.contains("bursts us mean 200 | max 300 (2)"),
		"a phase's report line gives its slowest frame's index, its peak of falling parts and its bursts' times (%s)" % line)


# With the option on, a frame over SLOW_FRAME_MS is logged with its counters,
# and a frame under it is not.
func _check_the_slow_frame_log() -> void:
	var slow_log := SlowFrameLog.new(root)
	slow_log.note(3, 0.25, ScaleBench.SLOW_FRAME_MS + 5.0)
	slow_log.note(4, 0.27, ScaleBench.SLOW_FRAME_MS - 5.0)
	var line := slow_log.lines[0] if slow_log.lines.size() == 1 else ""
	_expect(ScaleBench.SLOW_FRAME_MS == 25.0 and slow_log.lines.size() == 1 and line.begins_with("slow frame 3 at 0.25 s: 30.0 ms")
		and line.contains("process ") and line.contains("physics process ") and line.contains("physics steps ")
		and line.contains("render cpu ") and line.contains("gpu ") and line.contains("pipelines compiled "),
		"a frame over %.0f ms is logged with its index, its time, the process and physics times, the physics steps, the render times and the pipeline compilations, and one under it is not (%s)" % [
			ScaleBench.SLOW_FRAME_MS, line])


func _expect_frames(result: Dictionary, phase: String) -> void:
	var frames: PackedFloat32Array = result.get("frame_ms", PackedFloat32Array())
	var draws: PackedInt32Array = result.get("draw_calls", PackedInt32Array())
	_expect(frames.size() == FRAMES and draws.size() == FRAMES and Array(frames).all(func(ms: float) -> bool: return ms > 0.0),
		"%s returns a time and a count of draw calls for each of its %d frames (%d and %d)" % [phase, FRAMES, frames.size(), draws.size()])
	_expect(result.has("piece_rebuild_us") and result.has("chunk_rebuild_us"), "%s returns its rebuild times" % phase)
	var slowest := 0
	for i in frames.size():
		if frames[i] > frames[slowest]:
			slowest = i
	_expect(int(result.get("slowest_frame", -1)) == slowest and int(result.get("falling_peak", -1)) >= 0,
		"%s returns the index of its slowest frame (%d, expected %d) and its peak of falling parts (%d)" % [
			phase, int(result.get("slowest_frame", -1)), slowest, int(result.get("falling_peak", -1))])


## The centre, along x or z, of the lot at an index.
static func _lot_centre(index: int) -> float:
	return -CITY_SIZE / 2.0 + ScaleBench.STREET + index * (ScaleBench.LOT + ScaleBench.STREET) + ScaleBench.LOT / 2.0


## The middle of the street at an index, along x or z.
static func _street_centre(index: int) -> float:
	return -CITY_SIZE / 2.0 + ScaleBench.STREET / 2.0 + index * (ScaleBench.LOT + ScaleBench.STREET)


## The middle layer of a type's cubes: the y halfway between its lowest and
## highest cells, rounded down.
static func _middle_layer(type: PieceType) -> int:
	var low := 1 << 30
	var high := -(1 << 30)
	for cell in type.cube_cells():
		low = mini(low, cell.y)
		high = maxi(high, cell.y)
	return (low + high) / 2


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


static func _nearest_lot_centre(along: float) -> float:
	var first := _lot_centre(0)
	var index := roundi((along - first) / (ScaleBench.LOT + ScaleBench.STREET))
	return _lot_centre(index)


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
