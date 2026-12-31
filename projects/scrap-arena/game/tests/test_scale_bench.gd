extends SceneTree

## Cube structures 1a, task 5: the scale bench. A ScaleBench lays a cube
## ground over a square city, puts a district building on each lot and a
## tower on the lot at the centre, and runs three phases: a drive along the
## streets, the tower's collapse and a dig. This checks a small city of the
## bench over a few frames of each phase; the bench itself, run as its scene,
## measures the city at full size. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_scale_bench.gd
## Prints one line per check and exits with code 0 only when all pass.

## A city of four lots, two along each side.
const CITY_SIZE := 120.0
const LOTS := 4
const FRAMES := 30
## How far, in metres, a building's box may be from centred on its lot.
const TOLERANCE := 1e-3
## How far, in metres, the drive's camera may be from where its frames' times
## put it, which are kept as 32-bit floats.
const DRIVE_TOLERANCE := 0.01

var _failures := 0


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
	bench.free()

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


func _check_the_collapse(bench: ScaleBench) -> void:
	var built := bench.tower.get_pieces().size()
	# The names of the ground storey's pieces: a broken piece is freed.
	var ground_storey: Array[String] = []
	for piece in bench.tower.ground_pieces():
		ground_storey.append(String(piece.name))
	# The process frame each piece of the tower broke in, by name.
	var broke_in := {}
	var note_break := func(piece: BuildingPiece) -> void: broke_in[String(piece.name)] = Engine.get_process_frames()
	bench.tower.piece_broken.connect(note_break)
	var first_frame := Engine.get_process_frames() + 1
	var result: Dictionary = await bench.run_phase(&"collapse", FRAMES)
	bench.tower.piece_broken.disconnect(note_break)
	_expect_frames(result, "collapse")
	var broke_first := ground_storey.filter(func(piece_name: String) -> bool: return broke_in.get(piece_name, -1) == first_frame)
	_expect(not ground_storey.is_empty() and broke_first.size() == ground_storey.size() and bench.tower.ground_pieces().is_empty(),
		"every piece of the tower's ground storey breaks at the collapse's first frame, and none stands on the ground after (%d of %d broke then, %d stand on it)" % [
			broke_first.size(), ground_storey.size(), bench.tower.ground_pieces().size()])
	var distance := Vector2(bench.camera.global_position.x, bench.camera.global_position.z).distance_to(
		Vector2(_lot_centre(1), _lot_centre(1)))
	_expect(is_equal_approx(distance, 60.0), "during the collapse the camera is 60 m from the tower (%.2f m)" % distance)
	_expect(result.falling_peak >= bench.tower.get_falling().size() and result.loose_peak > result.falling_peak,
		"the collapse counts its falling parts (%d at most) and the fragments with them (%d)" % [result.falling_peak, result.loose_peak])
	_expect(bench.tower.get_falling().size() > 0 and bench.tower.get_pieces().size() < built,
		"after the collapse the tower has falling pieces (%d falling, %d of %d standing)" % [
			bench.tower.get_falling().size(), bench.tower.get_pieces().size(), built])


func _check_the_dig(bench: ScaleBench) -> void:
	var result: Dictionary = await bench.run_phase(&"dig", FRAMES)
	_expect_frames(result, "dig")
	var dug := 0
	for building in bench.buildings:
		for piece in building.get_pieces():
			if piece.cubes.standing_count() < piece.type.cube_cells().size():
				dug += 1
	_expect(dug > 0, "after the dig some piece has fewer standing cubes than its type (%d pieces)" % dug)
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


func _expect_frames(result: Dictionary, phase: String) -> void:
	var frames: PackedFloat32Array = result.get("frame_ms", PackedFloat32Array())
	var draws: PackedInt32Array = result.get("draw_calls", PackedInt32Array())
	_expect(frames.size() == FRAMES and draws.size() == FRAMES and Array(frames).all(func(ms: float) -> bool: return ms > 0.0),
		"%s returns a time and a count of draw calls for each of its %d frames (%d and %d)" % [phase, FRAMES, frames.size(), draws.size()])
	_expect(result.has("piece_rebuild_us") and result.has("chunk_rebuild_us"), "%s returns its rebuild times" % phase)


## The centre, along x or z, of the lot at an index.
static func _lot_centre(index: int) -> float:
	return -CITY_SIZE / 2.0 + ScaleBench.STREET + index * (ScaleBench.LOT + ScaleBench.STREET) + ScaleBench.LOT / 2.0


## The middle of the street at an index, along x or z.
static func _street_centre(index: int) -> float:
	return -CITY_SIZE / 2.0 + ScaleBench.STREET / 2.0 + index * (ScaleBench.LOT + ScaleBench.STREET)


static func _nearest_lot_centre(along: float) -> float:
	var first := _lot_centre(0)
	var index := roundi((along - first) / (ScaleBench.LOT + ScaleBench.STREET))
	return _lot_centre(index)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
