extends SceneTree

## Cube structures 1a, task 5, 1b, task 6, and 1c, tasks 1 and 4: the scale
## bench, its build timed by parts (D10), its far buildings stand-ins
## (StandInField). A ScaleBench
## lays a cube ground over a square city, puts a district building on each lot
## and a tower on the lot at the centre, and runs four phases on the cube
## rules: a drive along the streets, the tower's collapse by cutting its
## ground storey's cubes from the middle layer down, a dig through damage_cell and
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
## The field's radius and lead in the small city, in metres: with the game's,
## every lot would be real from the start. Of the four lots, the first camera
## of the drive, (-54, -54), has one within their sum; the drive comes within
## it of a second (74.2 m at its start); the collapse's camera has the tower
## within it (55 m) and not the fourth lot (73.2 m); the dig's has them all.
const RADIUS := 45.0
const LEAD := 27.0
## The frames a second the drive is held to, so its FRAMES take it far enough,
## however fast the machine: about 45 m, on which the second lot, left a
## stand-in, would come within RADIUS (after 32 m, and to 37 m away at the
## end). So the check of D3's rule fails when the field does not make it real,
## or not in time. The field has some 30 m of the way to do it.
const DRIVE_FPS := 24
## How far, in metres, a building's box may be from centred on its lot.
const TOLERANCE := 1e-3
## How far, in metres, the drive's camera may be from where its frames' times
## put it, which are kept as 32-bit floats.
const DRIVE_TOLERANCE := 0.01
## How far the build's parts may add up from the build's own time, as a share
## of it (plan 1c, Task 1).
const PARTS_SHARE := 0.01
## How many check lines the file prints when every check runs to its end.
const EXPECTED_CHECKS := 68

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bench := ScaleBench.new()
	bench.city_size = CITY_SIZE
	bench.real_radius_override = RADIUS
	bench.lead_override = LEAD
	root.add_child(bench)
	bench.build()
	_check_the_load(bench)
	_check_the_city(bench)
	_check_the_stand_ins(bench)
	await _check_the_drive(bench)
	await _check_the_collapse(bench)
	await _check_the_dig(bench)
	await _check_the_burst(bench)
	_check_the_breaks()
	_check_the_report()
	_check_the_slow_frame_log()
	bench.free()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("scale bench: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# Plan 1c, D10: build() times each part of the build. The look and the
# camera, and every lot's placements, are set up before the parts; then the
# piece types, their meshes and
# their cube arrays, are loaded; then the ground; then the stand-ins, one for
# each lot; then the real buildings, those near the drive's first camera,
# with the time of their contacts (CubeContacts) beside it. These add up to
# the build's own time, within PARTS_SHARE of it.
func _check_the_load(bench: ScaleBench) -> void:
	var parts: Dictionary = bench.load_us
	var keys := ["build", "look", "placements", "types", "meshes", "cube_arrays", "ground", "stand_ins", "buildings", "contacts", "contacts_between",
		"contacts_ground"]
	var missing := keys.filter(func(key: String) -> bool: return not parts.has(key) or float(parts[key]) <= 0.0)
	_expect(missing.is_empty(), "build() gives a time over zero for the build and each of its parts (%s; missing or zero: %s)" % [
		_parts_text(parts), ", ".join(missing)])
	if not missing.is_empty():
		for i in 3:
			_expect(false, "the load's parts cannot be checked without their times")
		return
	var summed: float = parts.look + parts.placements + parts.types + parts.ground + parts.stand_ins + parts.buildings
	_expect(absf(summed - parts.build) <= PARTS_SHARE * parts.build and absf(parts.meshes + parts.cube_arrays - parts.types) <= PARTS_SHARE * parts.types,
		"the look, the placements, the types, the ground, the stand-ins and the buildings add up to the build's time within %.0f %% (%.0f us of %.0f us), and the types' meshes and cube arrays to the types' (%.0f us of %.0f us)" % [
			PARTS_SHARE * 100.0, summed, parts.build, parts.meshes + parts.cube_arrays, parts.types])
	_expect(is_equal_approx(parts.contacts_between + parts.contacts_ground, parts.contacts) and parts.contacts < parts.buildings
		and not Building.timing_contacts,
		"the contacts' time, between pieces and on the ground, lies within the buildings' time, and their timing is off after the build (%.0f us of %.0f us)" % [
			parts.contacts, parts.buildings])
	var line := ScaleBenchReport.load_line(17.02, 1.74, {"build": 14.82e6, "look": 0.01e6, "placements": 0.05e6, "types": 1.21e6, "meshes": 0.43e6, "cube_arrays": 0.78e6,
		"ground": 0.35e6, "stand_ins": 0.62e6, "buildings": 12.63e6, "contacts": 6.2e6, "contacts_between": 5.71e6, "contacts_ground": 0.49e6})
	_expect(line == "load: 17.02 s from start to the first frame drawn (before the build 1.74 s, build 14.82 s, first frame 0.46 s)"
		+ " | build: look 0.01 s, placements 0.05 s, types 1.21 s (meshes 0.43 s, cube arrays 0.78 s), ground 0.35 s, stand-ins 0.62 s, buildings 12.63 s (contacts 6.20 s: between pieces 5.71 s, on the ground 0.49 s)",
		"the load line gives the load, what ran before the build, the build and the first frame, then each part of the build (%s)" % line)


func _parts_text(parts: Dictionary) -> String:
	var text := PackedStringArray()
	for key in parts:
		text.append("%s %.0f us" % [key, float(parts[key])])
	return ", ".join(text)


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

	# Each lot's box, a stand-in's or a real building's, by its name.
	var boxes := {}
	for building in bench.buildings:
		boxes[String(building.name)] = ScaleBench.box_of(building)
	for stand_in in bench.field.stand_ins:
		boxes[String(stand_in.name)] = stand_in.box()
	_expect(bench.buildings.size() + bench.field.stand_ins.size() == LOTS and boxes.size() == LOTS,
		"one building, real or a stand-in, on each of the %d lots (%d real, %d stand-ins)" % [LOTS, bench.buildings.size(), bench.field.stand_ins.size()])
	var off := PackedStringArray()
	for lot_name: String in boxes:
		var box: AABB = boxes[lot_name]
		var centre := Vector2(box.get_center().x, box.get_center().z)
		var nearest := Vector2(_nearest_lot_centre(centre.x), _nearest_lot_centre(centre.y))
		if centre.distance_to(nearest) > TOLERANCE or box.position.y < -TOLERANCE:
			off.append("%s at %s" % [lot_name, centre])
	_expect(off.is_empty(), "every building's bounds centre on its lot, standing on the ground (off: %s)" % ", ".join(off))
	var wrong := 0
	for building in bench.buildings:
		for piece in building.get_pieces():
			if piece.cubes == null:
				wrong += 1
	for stand_in in bench.field.stand_ins:
		for placement in stand_in.placements:
			if (placement["type"] as PieceType).cube_pieces().is_empty():
				wrong += 1
	_expect(wrong == 0, "every piece of the city is drawn from its cubes (%d not)" % wrong)


# D3, D7: after build() the lots within the field's radius and lead of the
# drive's first camera are real, and the others, the tower among them, are
# stand-ins.
func _check_the_stand_ins(bench: ScaleBench) -> void:
	var start := Vector3(_street_centre(0), 2.0, _street_centre(0))
	_expect(bench.camera.global_position.is_equal_approx(start) and bench.field.player == bench.camera and bench.field.is_inside_tree(),
		"build() leaves the camera where the drive starts, %s, and the field makes real for it (at %s)" % [start, bench.camera.global_position])
	var misplaced := PackedStringArray()
	for building in bench.buildings:
		if _plan_distance(ScaleBench.box_of(building), start) > RADIUS + LEAD:
			misplaced.append("%s real" % building.name)
	for stand_in in bench.field.stand_ins:
		if _plan_distance(stand_in.box(), start) <= RADIUS + LEAD:
			misplaced.append("%s a stand-in" % stand_in.name)
	_expect(not bench.buildings.is_empty() and not bench.field.stand_ins.is_empty() and misplaced.is_empty(),
		"after build() the city has real buildings, those within the field's radius and lead of the camera, and stand-ins, the others (%d and %d; wrong: %s)" % [
			bench.buildings.size(), bench.field.stand_ins.size(), ", ".join(misplaced)])
	_expect(bench.tower == null and bench.field.stand_ins.any(func(stand_in: StandIn) -> bool: return stand_in.name == &"Tower"),
		"the tower, far from the drive's start, is a stand-in like any lot, and tower is not set yet")
	_expect(is_equal_approx(ScaleBench.DRIVE_SPEED, 38.9), "the drive is at R03's 140 km/h, 38.9 m/s (%.1f)" % ScaleBench.DRIVE_SPEED)


# The tower once it is real: where it stands and what it is made of.
func _check_the_tower(bench: ScaleBench) -> void:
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
	var wrong := bench.tower.get_pieces().filter(func(piece: BuildingPiece) -> bool: return piece.cubes == null)
	_expect(wrong.is_empty(), "every piece of the tower is drawn from its cubes (%d not)" % wrong.size())


func _check_the_drive(bench: ScaleBench) -> void:
	# What is about to be drawn in each frame, after the field's work.
	var seen := {"frames": 0, "nearest": INF, "least_left": LOTS}
	var within := PackedStringArray()
	var probe := Probe.new(func() -> void:
		seen.frames += 1
		seen.least_left = mini(seen.least_left, bench.field.stand_ins.size())
		for stand_in in bench.field.stand_ins:
			var distance := _plan_distance(stand_in.box(), bench.camera.global_position)
			seen.nearest = minf(seen.nearest, distance)
			if distance <= RADIUS:
				within.append("%s at %.1f m" % [stand_in.name, distance]))
	root.add_child(probe)
	# When each frame ended, noted before run_phase notes it, and the field's
	# work in between, noted when it is over, for the slow frames' lines.
	var ends := PackedInt64Array()
	var note_end := func() -> void: ends.append(Time.get_ticks_usec())
	process_frame.connect(note_end)
	var works := []
	var note_work := Probe.new(func() -> void:
		var field := bench.field
		works.append({"at": Time.get_ticks_usec(), "pieces": field.last_frame_pieces, "text": "%d us, pieces added %d" % [field.last_frame_us, field.last_frame_pieces] + (
			"" if field.last_frame_pieces == 0 else ", the slowest %d us: %s's %s (%s)" % [field.slowest_piece_us,
				field.slowest_piece_building, field.slowest_piece["name"], (field.slowest_piece["type"] as PieceType).id])}))
	root.add_child(note_work)
	bench.log_slow_frames = true
	var max_fps := Engine.max_fps
	Engine.max_fps = DRIVE_FPS
	var real_before := bench.buildings.size()
	var result: Dictionary = await bench.run_phase(&"drive", FRAMES)
	Engine.max_fps = max_fps
	bench.log_slow_frames = false
	process_frame.disconnect(note_end)
	note_work.free()
	probe.free()
	_check_the_slow_frames_work(result, ends, works)
	_expect_frames(result, "drive")
	_expect_field(bench, result, "drive", real_before)
	_expect(within.is_empty() and seen.frames >= FRAMES - 1 and seen.least_left > 0,
		"in every frame of the drive no stand-in's box is within the field's radius, %.0f m, of the camera (%d frames, %d stand-ins left at least, the nearest at %.1f m; within: %s)" % [
			RADIUS, seen.frames, seen.least_left, seen.nearest, "; ".join(within)])
	_expect(int(result.get("made_real", 0)) > 0, "a building becomes real on the way (%d)" % int(result.get("made_real", 0)))
	_expect(int(result.get("within_frames", -1)) == 0 and absf(float(result.get("nearest_stand_in", INF)) - seen.nearest) < DRIVE_TOLERANCE
		and is_equal_approx(float(result.get("field_radius", 0.0)), RADIUS),
		"the drive's result gives no frame with a stand-in within the field's radius, and the nearest one's distance (%d frames, %.2f m, seen %.2f m)" % [
			int(result.get("within_frames", -1)), float(result.get("nearest_stand_in", INF)), seen.nearest])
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


# A slow frame's line names the field's work inside the frame's time: a
# frame's time runs from the end of the one before to its own, so that is the
# work done after the one before was noted. The drive is held to DRIVE_FPS, so
# nearly every frame of it is slow. works has the field's own notes of each,
# with when it was over; ends, when each frame ended.
func _check_the_slow_frames_work(result: Dictionary, ends: PackedInt64Array, works: Array) -> void:
	var lines: PackedStringArray = result.slow_frames
	var slow := Array(result.frame_ms).filter(func(ms: float) -> bool: return ms > ScaleBench.SLOW_FRAME_MS)
	var wrong := PackedStringArray()
	var with_pieces := 0
	var sample := ""
	for line in lines:
		var frame := int(line.trim_prefix("slow frame ").get_slice(" ", 0))
		var from := ends[frame - 1] if frame > 0 else 0
		var inside := works.filter(func(work: Dictionary) -> bool: return work.at > from and work.at <= ends[frame])
		var expected: String = inside[0].text if inside.size() == 1 else "0 us, pieces added 0"
		if inside.size() > 1 or not line.ends_with(" | field's work " + expected):
			wrong.append("%s, expected %s" % [line, expected])
		elif not inside.is_empty() and inside[0].pieces > 0:
			with_pieces += 1
			sample = line
	_expect(lines.size() == slow.size() and with_pieces > 0 and wrong.is_empty(),
		"with log_slow_frames each frame over %.0f ms has a line, which ends with the field's work inside that frame's time: its time, the pieces added and the slowest of them (%d lines, %d with pieces, as: %s; wrong: %s)" % [
			ScaleBench.SLOW_FRAME_MS, lines.size(), with_pieces, sample, "; ".join(wrong)])


# The collapse takes the middle layer of every ground-storey piece's cubes and
# every layer below it, in one batch at its first frame: nothing of the
# ground storey is left on the ground, so what remains of each piece, its
# cubes above the cut, falls with what rests on it, and the tower falls into
# its lot. A piece one layer high loses every cube.
# The tower is a stand-in until the jump before that frame makes it real.
func _check_the_collapse(bench: ScaleBench) -> void:
	# Kept in a dictionary, as a lambda changes only its own copy of a number.
	var tower := {"built": 0, "real_in": -1}
	var ground_ids := {}
	var ground_types := {}
	# By the origin_id of each ground-storey piece: the process frame a body of
	# it first fell in, and every body of it that fell; the process frame each
	# piece of the tower broke in, by name.
	var fell_in := {}
	var bodies_of := {}
	var note_fall := func(bodies: Array[FallingPiece]) -> void:
		for body in bodies:
			if ground_ids.has(body.origin_id):
				if not fell_in.has(body.origin_id):
					fell_in[body.origin_id] = Engine.get_process_frames()
				bodies_of[body.origin_id] = bodies_of.get(body.origin_id, []) + [body]
	var broke_in := {}
	var note_break := func(piece: BuildingPiece) -> void: broke_in[String(piece.name)] = Engine.get_process_frames()
	var note_real := func(building: Building) -> void:
		if building.name != &"Tower":
			return
		tower.real_in = Engine.get_process_frames()
		tower.built = building.get_pieces().size()
		_check_the_tower(bench)
		for piece in building.ground_pieces():
			ground_ids[piece.piece_id] = String(piece.name)
			ground_types[piece.piece_id] = piece.type
		building.piece_broken.connect(note_break)
		building.pieces_fell.connect(note_fall)
	bench.field.became_real.connect(note_real)
	var was_stand_in := bench.tower == null
	var real_before := bench.buildings.size()
	var first_frame := Engine.get_process_frames() + 1
	var started := Time.get_ticks_usec()
	var result: Dictionary = await bench.run_phase(&"collapse", FRAMES)
	var elapsed := Time.get_ticks_usec() - started
	bench.field.became_real.disconnect(note_real)
	_expect(was_stand_in and bench.tower != null and tower.real_in == first_frame - 1,
		"the tower, a stand-in until then, is real at the collapse's first frame, made so by the jump before it (in frame %d, the first %d)" % [tower.real_in, first_frame])
	if bench.tower == null:
		return
	bench.tower.piece_broken.disconnect(note_break)
	bench.tower.pieces_fell.disconnect(note_fall)
	_expect_frames(result, "collapse")
	_expect_field(bench, result, "collapse", real_before)
	var frames_us := 0.0
	for ms in result.frame_ms:
		frames_us += ms * 1000.0
	_expect(int(result.get("jump_made", 0)) > 0 and frames_us + float(result.get("jump_us", INF)) <= elapsed,
		"the jump's time, %.0f us, is outside the phase's frames, %.0f us in all, of the %d us the phase took" % [
			float(result.get("jump_us", INF)), frames_us, elapsed])
	# A piece more than one layer high keeps its cubes above the cut and falls
	# at the first frame; one a single layer high loses every cube, and breaks.
	var late := []
	for id: int in ground_ids:
		var type: PieceType = ground_types[id]
		var single := type.cube_cells()[0].y == type.cube_cells()[type.cube_cells().size() - 1].y
		var on_time: bool = broke_in.get(ground_ids[id], -1) == first_frame if single \
			else fell_in.get(id, -1) == first_frame and not broke_in.has(ground_ids[id])
		if not on_time:
			late.append(ground_ids[id])
	_expect(not ground_ids.is_empty() and late.is_empty(),
		"at the collapse's first frame every piece of the tower's ground storey falls, what is left of it, or breaks if one layer high (%d pieces; not then: %s)" % [
			ground_ids.size(), ", ".join(late)])
	# No ground-storey piece, standing or fallen, nor any part of one, keeps a
	# cube at its middle layer or below: a cut that leaves stubs on the ground
	# fails here.
	var kept := []
	for piece in bench.tower.get_pieces():
		if ground_ids.has(piece.origin_id):
			for cell in piece.cubes.standing_cells():
				if cell.y <= _middle_layer(piece.type):
					kept.append("%s %s" % [piece.name, cell])
	# Untyped: a body freed since, its last cube destroyed, cannot be
	# assigned to a typed variable.
	for id: int in bodies_of:
		for key in bodies_of[id]:
			if not is_instance_valid(key):
				continue
			var body: FallingPiece = key
			if body.cubes:
				for cell in body.cubes.standing_cells():
					if cell.y <= _middle_layer(ground_types[id]):
						kept.append("%s %s" % [body.name, cell])
	_expect(kept.is_empty(),
		"after the collapse no piece of the tower's ground storey, standing or falling, has a cube standing at its middle layer or below (kept: %s)" % ", ".join(kept))
	_expect(bench.tower.ground_pieces().is_empty(),
		"after the collapse no piece of the tower stands on the ground (%d do)" % bench.tower.ground_pieces().size())
	var falling_of := bodies_of.keys().filter(func(id: int) -> bool:
		return (bodies_of[id] as Array).any(func(body) -> bool: return is_instance_valid(body) and (body as FallingPiece).origin_id == id))
	var multi_layer := ground_ids.keys().filter(func(id: int) -> bool:
		var cells: Array[Vector3i] = (ground_types[id] as PieceType).cube_cells()
		return cells[0].y != cells[cells.size() - 1].y)
	_expect(not multi_layer.is_empty() and falling_of.size() == multi_layer.size(),
		"after the collapse the tower has falling bodies whose origin_id is a ground-storey piece's, for each of them more than one layer high (%d of %d)" % [
			falling_of.size(), multi_layer.size()])
	var distance := Vector2(bench.camera.global_position.x, bench.camera.global_position.z).distance_to(
		Vector2(_lot_centre(1), _lot_centre(1)))
	_expect(is_equal_approx(distance, 60.0), "during the collapse the camera is 60 m from the tower (%.2f m)" % distance)
	_expect(bench.tower.get_falling().size() > 0 and bench.tower.get_pieces().size() < tower.built and int(result.falling_peak) >= bench.tower.get_falling().size(),
		"after the collapse the tower has falling pieces, which the phase's peak of falling parts counts (%d falling, peak %d, %d of %d standing)" % [
			bench.tower.get_falling().size(), int(result.falling_peak), bench.tower.get_pieces().size(), tower.built])
	_expect(int(result.loose_peak) > int(result.falling_peak),
		"the collapse counts the fragments with its falling parts (%d with them, %d without)" % [int(result.loose_peak), int(result.falling_peak)])


func _check_the_dig(bench: ScaleBench) -> void:
	# The standing cells of every piece outside the tower, whose collapse may
	# still crush its own, and the fragments thrown during the dig: the rules
	# (damage_cell) throw a destroyed cube as one, a bare hide_cell does not.
	var before := {}
	var thrown := {}
	var note_fragment := func(node: Node) -> void:
		if node is CubeFragment:
			thrown[(node as CubeFragment).view.mesh] = true
	# Thrown beside the buildings, under the field.
	bench.field.child_entered_tree.connect(note_fragment)
	var splits := [0]
	var note_split := func(_piece: BuildingPiece, _parts: Array[BuildingPiece]) -> void: splits[0] += 1
	# Those real now, and those the jump before the dig makes real.
	var note_building := func(building: Building) -> void:
		building.piece_split.connect(note_split)
		if building != bench.tower:
			for piece in building.get_pieces():
				before[piece] = piece.cubes.standing_cells()
	for building in bench.buildings:
		note_building.call(building)
	bench.field.became_real.connect(note_building)
	var real_before := bench.buildings.size()
	var result: Dictionary = await bench.run_phase(&"dig", FRAMES)
	bench.field.became_real.disconnect(note_building)
	bench.field.child_entered_tree.disconnect(note_fragment)
	for building in bench.buildings:
		building.piece_split.disconnect(note_split)
	_expect_frames(result, "dig")
	_expect_field(bench, result, "dig", real_before)
	var dug := 0
	var lost_thrown := 0
	# Untyped: a piece freed since, crushed or dug away, cannot be assigned to
	# a typed variable.
	for key in before:
		if not is_instance_valid(key) or (key as Node).is_queued_for_deletion():
			dug += 1
			continue
		var piece: BuildingPiece = key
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
# piece whose middle is within BURST_RADIUS of the camera's crossing, in plan
# view (the camera stands over it), loses BURST_CUBES
# cubes in one batch: one redraw of its mesh for them all.
func _check_the_burst(bench: ScaleBench) -> void:
	var real_before := bench.buildings.size()
	var result: Dictionary = await bench.run_phase(&"burst", FRAMES)
	_expect_frames(result, "burst")
	_expect_field(bench, result, "burst", real_before)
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
		"each burst takes %d cubes of one piece whose middle is within %.0f m of the camera in plan view, which loses them in one batch, one redraw (%d bursts, %d pieces looked at; wrong: %s)" % [
			ScaleBench.BURST_CUBES, ScaleBench.BURST_RADIUS, bursts.size(), checked, ", ".join(wrong)])


# D3: the frames in which a stand-in's box is within the radius of the camera,
# and the nearest distance, read from where the camera was in each frame and
# the frame each stand-in became real in.
func _check_the_breaks() -> void:
	var points := PackedVector3Array([Vector3.ZERO, Vector3(10.0, 2.0, 0.0), Vector3(20.0, 2.0, 0.0), Vector3(30.0, 2.0, 0.0)])
	var boxes := {"Near": AABB(Vector3(50.0, 0.0, -5.0), Vector3(10.0, 90.0, 10.0)), "Far": AABB(Vector3(95.0, 0.0, -5.0), Vector3(10.0, 5.0, 10.0))}
	# Near is 50, 40, 30 and 20 m away, Far 95, 85, 75 and 65.
	var never := ScaleBench.breaks_of(points, boxes, {}, 30.0)
	var in_time := ScaleBench.breaks_of(points, boxes, {"Near": 2}, 30.0)
	var late := ScaleBench.breaks_of(points, boxes, {"Near": 3}, 30.0)
	var none := ScaleBench.breaks_of(points, {}, {}, 30.0)
	_expect(never.frames == 2 and is_equal_approx(never.nearest, 20.0) and in_time.frames == 0 and is_equal_approx(in_time.nearest, 40.0)
		and late.frames == 1 and is_equal_approx(late.nearest, 30.0) and none.frames == 0 and none.nearest == INF,
		"a stand-in within the radius breaks D3's rule in each frame before the one it becomes real in (never real %s, real in time %s, one frame late %s, no stand-in %s)" % [
			never, in_time, late, none])
	var broken := ScaleBenchReport.breaks_line(&"drive", {"frame_ms": PackedFloat32Array([1.0, 1.0]), "within_frames": 1, "nearest_stand_in": 29.5, "field_radius": 30.0})
	_expect(broken == "drive: a stand-in within the field's radius, 30.0 m, of the camera in 1 of 2 frames, the nearest at 29.5 m (plan 1c, D3)"
		and ScaleBenchReport.breaks_line(&"drive", {"frame_ms": PackedFloat32Array([1.0]), "within_frames": 0, "nearest_stand_in": 31.0, "field_radius": 30.0}) == ""
		and ScaleBenchReport.breaks_line(&"dig", {"frame_ms": PackedFloat32Array([1.0])}) == "",
		"the report has an error line for a break of D3's rule, and none without one (%s)" % broken)


# The report's line for a phase gives its peak of falling parts and the index
# of its slowest frame, and for the burst its bursts' mean and slowest time.
func _check_the_report() -> void:
	var frame_ms := PackedFloat32Array([5.0, 9.0, 31.5, 7.0])
	var result := {"frame_ms": frame_ms, "draw_calls": PackedInt32Array([1, 2, 3, 4]), "piece_rebuild_us": PackedFloat32Array(),
		"chunk_rebuild_us": PackedFloat32Array(), "falling_peak": 7, "loose_peak": 9, "slowest_frame": 2, "burst_us": PackedFloat32Array([100.0, 300.0]),
		"bursts": [{}, {}]}
	var line := ScaleBenchReport.line(&"burst", result)
	result.merge({"jump_us": 1500.0, "jump_made": 3, "real": 12, "made_real": 2, "field_us": PackedFloat32Array([100.0, 500.0, 300.0, 300.0]),
		"within_frames": 0, "nearest_stand_in": 384.46, "field_radius": 325.5})
	var with_field := ScaleBenchReport.line(&"burst", result)
	_expect(with_field == line + " | jump us 1500 (3 made real) | real 12 | made real 2 | field us mean 300 | p95 500 | max 500"
		+ " | stand-in within 325.5 m in 0 frames, nearest 384.5 m",
		"a phase's report line gives its jump's time, the real buildings, those made real and the field's work per frame, and the drive's the nearest stand-in (%s)" % with_field)
	_expect(line.begins_with("burst: frame ms (4 frames)") and line.contains("max 31.500 (frame 2)") and line.contains("falling parts at most 7, 9 with fragments")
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
	var bare := RegEx.create_from_string("specialization \\d+$")
	_expect(bare.search(line) != null, "a line ends with the pipelines compiled when nothing else is given, as --bench-collapse's do (%s)" % line)
	slow_log.note(5, 0.3, ScaleBench.SLOW_FRAME_MS + 1.0, "field's work 5 us")
	var also := slow_log.lines[slow_log.lines.size() - 1]
	_expect(bare.search(also.trim_suffix(" | field's work 5 us")) != null and also.ends_with(" | field's work 5 us"),
		"what a bench gives beside ends the line (%s)" % also)


# D7, D8: what every phase gives of the field: its jump's time, the real
# buildings at its end, those its frames made real, and the field's work in
# each frame.
func _expect_field(bench: ScaleBench, result: Dictionary, phase: String, real_before: int) -> void:
	var work: PackedFloat32Array = result.get("field_us", PackedFloat32Array())
	_expect(float(result.get("jump_us", 0.0)) > 0.0 and int(result.get("real", -1)) == bench.buildings.size()
		and real_before + int(result.get("jump_made", -1)) + int(result.get("made_real", -1)) == bench.buildings.size()
		and work.size() == FRAMES and ScaleBenchReport.mean(work) > 0.0,
		"%s returns its jump's time, the real buildings, those made real and the field's work in each frame (jump %.0f us, %d made; %d real, %d made in its frames; %d frames of work, mean %.0f us)" % [
			phase, float(result.get("jump_us", 0.0)), int(result.get("jump_made", -1)), int(result.get("real", -1)), int(result.get("made_real", -1)),
			work.size(), ScaleBenchReport.mean(work)])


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


# How far a box is from a point in plan view, 0 over it.
static func _plan_distance(box: AABB, point: Vector3) -> float:
	var x := maxf(maxf(box.position.x - point.x, point.x - box.end.x), 0.0)
	var z := maxf(maxf(box.position.z - point.z, point.z - box.end.z), 0.0)
	return Vector2(x, z).length()


static func _nearest_lot_centre(along: float) -> float:
	var first := _lot_centre(0)
	var index := roundi((along - first) / (ScaleBench.LOT + ScaleBench.STREET))
	return _lot_centre(index)


# Runs a callable in each frame after the field's work, on what is about to
# be drawn.
class Probe:
	extends Node

	var _look: Callable

	func _init(look: Callable) -> void:
		_look = look
		process_priority = 1000

	func _process(_delta: float) -> void:
		_look.call()


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
