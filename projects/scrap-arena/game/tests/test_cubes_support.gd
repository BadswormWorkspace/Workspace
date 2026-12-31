extends SceneTree

## Cube structures 1b, task 3: parts stand or fall, read on cubes. A piece's
## support is read by geometry on its cubes (CubeContacts): the faces of its
## bottom cubes against the top faces of the cubes below it, and against the
## level's static ground. A piece stands on a ground cell, or with its centre
## of mass (D7) inside the area its contacts with standing pieces span. This
## lets a part stand on a few cubes, lets pieces turn by any angle and lie
## sloped, and lets the ground lie at several heights; the district stands as
## the box graph of plan 1a had it. Each check but the district's builds its
## pieces in a bare world of its own: a 100 x 1 x 100 m floor on Layers.WORLD,
## its top at y = 0, with static blocks where a check needs higher ground. Run
## headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_support.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
## Every district piece's rests_on and on_ground as plan 1a's box graph had
## them, recorded before this task changed anything (its Step 0).
const DISTRICT_SUPPORT := "res://tests/fixtures/district_support.json"
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
## A cube health no crush in these checks comes near, for the copies whose
## cubes must only go when a check destroys them.
const HARD := 100000.0
## A free angle about the vertical, in degrees.
const FREE_ANGLE := 30.0
## How far a ray down onto a sloped top may land from the plane of the top
## face, in metres.
const ON_PLANE := 0.02
const SHOT_SPEED := 70.0
## How many physics frames a falling piece is given to leave its place.
const FALL_FRAMES := 30
const TOLERANCE := 1e-4
## The tilt of the slab and of the pillars under it, the other way, on
## ridges, in degrees: the faces meet at 60 degrees, and the gap between them
## grows 2 tan(30) = 1.155 m a metre, over 1.
const RIDGE_TILT := 30.0
## How far apart the two ridge pillars stand along z, in metres.
const RIDGE_SPAN := 6.0
## How near a box's edge must lie to the 0.5 m grid, or to a quarter metre
## off it, in metres.
const GRID_TOLERANCE := 1e-3
## How many slabs the check of pieces placed earlier builds before its
## pillar: CubeContacts.PIECES_UNDER of them, as many as a ray down passes
## through before it gives up on the ground.
const BLOCKERS := CubeContacts.PIECES_UNDER
## The turns about the vertical, in radians, at which the grids of two equal
## slabs, one on the other over the origin, bring some cells to meet at one
## corner in such a way that the loop before cube structures 1c's D5a gave the
## point as a contact. It depends on rounding: most places do not show it.
const CORNER_TURNS: Array[float] = [PI / 4.0, 0.4]
## A contact whose corners all lie this close together, in metres, is a point.
const POINT_SPAN := 1e-6
# How far apart two contacts' outlines may lie and be the same area, in metres.
const SAME_AREA := 0.0001

var _failures := 0
var _district: Arena


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	await _check_a_part_on_the_ground_stands()
	await _check_pieces_placed_earlier_are_not_met_at_the_origin()
	await _check_contacts_are_read_on_cubes()
	await _check_a_pillar_dug_at_its_top_drops_what_it_held()
	await _check_the_centre_of_mass_is_the_parts()
	await _check_a_piece_turned_by_a_free_angle()
	_check_faces_meet_far_from_the_origin_as_near_it()
	await _check_a_sloped_piece_on_two_supports()
	await _check_a_sloped_piece_collides_as_its_shape()
	_check_steep_faces_meet_on_an_edge()
	_check_a_point_has_no_width()
	await _check_faces_that_meet_at_a_corner_do_not_rest()
	await _check_a_slab_on_ridges_tilted_the_other_way()
	await _check_ground_at_several_heights()
	await _check_the_district_lies_on_the_grid()
	await _check_the_district_stands_as_before()
	_check_same_contacts_tells_areas_apart()
	await _check_the_kits_contacts_are_as_before()
	if _district:
		_district.free()
		await _physics_frames(2)

	print("cubes support: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# A concrete_pillar on the floor has ground cells; one lifted 1 m on a
# static box 1 m high has them too (the box's top is ground).
func _check_a_part_on_the_ground_stands() -> void:
	var world := _world()
	_block(world, Vector3(4.0, 1.0, 4.0), Vector3(10.0, 0.5, 0.0))
	var building := _building(world)
	var on_floor := building.add_piece(CONCRETE_PILLAR, "OnFloor", Vector3(0.0, CONCRETE_PILLAR.size.y / 2.0, 0.0), CONCRETE_PILLAR.size)
	var lifted := building.add_piece(CONCRETE_PILLAR, "Lifted", Vector3(10.0, 1.0 + CONCRETE_PILLAR.size.y / 2.0, 0.0), CONCRETE_PILLAR.size)
	var aloft := _building(world).add_piece(CONCRETE_PILLAR, "Aloft", Vector3(-10.0, 1.0 + CONCRETE_PILLAR.size.y / 2.0, 0.0), CONCRETE_PILLAR.size)
	var bottom := _bottom_cells(CONCRETE_PILLAR)
	var floor_cells := CubeContacts.ground_cells(on_floor)
	var block_cells := CubeContacts.ground_cells(lifted)
	var air_cells := CubeContacts.ground_cells(aloft)
	_expect(_same_cells(floor_cells, bottom) and _same_cells(block_cells, bottom) and air_cells.is_empty(),
		"a concrete pillar on the floor has its %d bottom cubes on the ground, %s; one on a static box 1 m high has them too, %s; one 1 m up in the air none, %s"
			% [bottom.size(), floor_cells, block_cells, air_cells])
	var ground := building.ground_pieces()
	_expect(ground.has(on_floor) and ground.has(lifted),
		"the building counts both among its ground pieces (%s)" % [ground.map(func(piece: BuildingPiece) -> String: return String(piece.name))])
	await _physics_frames(2)
	_expect(building.get_pieces().size() == 2 and building.get_falling().is_empty(), "both stand")
	world.free()
	await _physics_frames(1)


# A piece is placed before it enters the tree (Building.add_piece), so a
# ground query made later in the same frame does not meet it where it was
# before it was placed, its building's origin. The scale bench's tower stands
# on the origin of the 1 km city and is built after many buildings: their
# pieces, met there, hid the ground from it. Here BLOCKERS slabs, each of a
# building of its own, are placed away from the origin in the frame a pillar
# is built on it: the pillar has its bottom cubes on the ground.
func _check_pieces_placed_earlier_are_not_met_at_the_origin() -> void:
	var world := _world()
	await _physics_frames(1)
	for i in BLOCKERS:
		_building(world).add_piece(FLOOR_SLAB, "Slab%d" % i, Vector3(-40.0 + i * 11.0, FLOOR_SLAB.size.y / 2.0, 30.0), FLOOR_SLAB.size)
	var building := _building(world)
	var pillar := building.add_piece(CONCRETE_PILLAR, "AtOrigin", Vector3(0.0, CONCRETE_PILLAR.size.y / 2.0, 0.0), CONCRETE_PILLAR.size)
	var bottom := _bottom_cells(CONCRETE_PILLAR)
	var cells := CubeContacts.ground_cells(pillar)
	_expect(_same_cells(cells, bottom) and building.ground_pieces().has(pillar),
		"a pillar built on the origin after %d slabs placed away from it in the same frame has its %d bottom cubes on the ground (%s)" % [
			BLOCKERS, bottom.size(), cells])
	world.free()
	await _physics_frames(1)


# A floor_slab copy (10 x 0.5 x 10, cube_health high) on four
# concrete_pillar at (+-3, +-3) from its centre, 2 m in from its edges.
# Destroy the slab's 2 x 2 cubes over the pillar at (+3, +3): an inner hole,
# the slab still one part, its box unchanged. It no longer rests on that
# pillar (rests_on), and stands on the other three. Destroy those over
# (-3, -3): it stands on the two at opposite corners. Destroy those over
# (+3, -3): it falls. The box graph of plan 1a would have kept all four
# contacts.
func _check_contacts_are_read_on_cubes() -> void:
	var world := _world()
	var building := _building(world)
	var slab_type := _hard(FLOOR_SLAB)
	var top := CONCRETE_PILLAR.size.y
	var corners := {"PillarPP": Vector2(3.0, 3.0), "PillarMM": Vector2(-3.0, -3.0), "PillarPM": Vector2(3.0, -3.0), "PillarMP": Vector2(-3.0, 3.0)}
	for pillar_name: String in corners:
		var at: Vector2 = corners[pillar_name]
		building.add_piece(CONCRETE_PILLAR, pillar_name, Vector3(at.x, top / 2.0, at.y), CONCRETE_PILLAR.size)
	var slab := building.add_piece(slab_type, "Slab", Vector3(0.0, top + slab_type.size.y / 2.0, 0.0), slab_type.size)
	var box := slab.box()
	var splits := _record_splits(building)
	var fell := _record_falls(building)
	var all_four := building.rests_on(slab)
	_expect(all_four == ["PillarMM", "PillarMP", "PillarPM", "PillarPP"] and not building.ground_pieces().has(slab),
		"a floor slab on four pillars rests on all four (%s)" % [all_four])

	_destroy(slab, _cells_over(slab, corners["PillarPP"]))
	var three := building.rests_on(slab)
	_expect(splits.is_empty() and slab.box().is_equal_approx(box) and slab.cubes.groups().size() == 1
		and three == ["PillarMM", "PillarMP", "PillarPM"] and building.get_pieces().has(slab) and fell.is_empty(),
		"with its 2 x 2 cubes over the pillar at (+3, +3) destroyed, an inner hole, the slab is still one part with its box unchanged, rests on the other three (%s) and stands (the box graph would have kept all four)"
			% [three])

	_destroy(slab, _cells_over(slab, corners["PillarMM"]))
	var two := building.rests_on(slab)
	_expect(splits.is_empty() and two == ["PillarMP", "PillarPM"] and building.get_pieces().has(slab) and fell.is_empty(),
		"with those over (-3, -3) destroyed too, it stands on the two at opposite corners (%s)" % [two])

	_destroy(slab, _cells_over(slab, corners["PillarPM"]))
	_expect(splits.is_empty() and fell == ["Slab"] and building.find_piece("Slab") == null,
		"with those over (+3, -3) destroyed too, it falls, left on one pillar (fell: %s)" % [fell])
	world.free()
	await _physics_frames(1)


# The same slab on the same four pillars: destroy the top layer of cells of
# the pillar at (+3, +3), the cubes the slab rests on. The pillar loses the
# contacts of those cells from above (SupportGraph.drop_cells, the contacts
# of what rests on the cells, not those of the cells resting on something):
# the slab no longer rests on it (rests_on) and stands on the other three,
# and the pillar, its lower cubes still on the ground, stands.
func _check_a_pillar_dug_at_its_top_drops_what_it_held() -> void:
	var world := _world()
	var building := _building(world)
	var slab_type := _hard(FLOOR_SLAB)
	var top := CONCRETE_PILLAR.size.y
	var corners := {"PillarPP": Vector2(3.0, 3.0), "PillarMM": Vector2(-3.0, -3.0), "PillarPM": Vector2(3.0, -3.0), "PillarMP": Vector2(-3.0, 3.0)}
	for pillar_name: String in corners:
		var at: Vector2 = corners[pillar_name]
		building.add_piece(CONCRETE_PILLAR, pillar_name, Vector3(at.x, top / 2.0, at.y), CONCRETE_PILLAR.size)
	var slab := building.add_piece(slab_type, "Slab", Vector3(0.0, top + slab_type.size.y / 2.0, 0.0), slab_type.size)
	var pillar := building.find_piece("PillarPP")
	var fell := _record_falls(building)
	var all_four := building.rests_on(slab)
	var highest := 0
	for cell in CONCRETE_PILLAR.cube_cells():
		highest = maxi(highest, cell.y)
	var top_cells: Array[Vector3i] = []
	for cell in CONCRETE_PILLAR.cube_cells():
		if cell.y == highest:
			top_cells.append(cell)
	_destroy(pillar, top_cells)
	var three := building.rests_on(slab)
	_expect(all_four == ["PillarMM", "PillarMP", "PillarPM", "PillarPP"] and three == ["PillarMM", "PillarMP", "PillarPM"]
		and building.get_pieces().has(slab) and building.get_pieces().has(pillar) and building.ground_pieces().has(pillar)
		and fell.is_empty() and pillar.cubes.standing_count() == CONCRETE_PILLAR.cube_cells().size() - top_cells.size(),
		"a floor slab on four pillars (%s), the %d cubes of the top layer of the one at (+3, +3) destroyed, no longer rests on it and stands on the other three (%s); the pillar, on the ground, stands (fell: %s)"
			% [all_four, top_cells.size(), three, fell])
	world.free()
	await _physics_frames(1)


# A floor_slab copy on one concrete_pillar under its middle stands. Destroy
# its cubes whose centres lie at x > 0.5, except those along its +x edge and
# its +z edge, which keep the part's box as it was and stay joined to it:
# it falls, since its centre of mass lies over x < 0, off the pillar, while
# its box's centre is still over it (D7).
func _check_the_centre_of_mass_is_the_parts() -> void:
	var world := _world()
	var building := _building(world)
	var slab_type := _hard(FLOOR_SLAB)
	var top := CONCRETE_PILLAR.size.y
	building.add_piece(CONCRETE_PILLAR, "Pillar", Vector3(0.0, top / 2.0, 0.0), CONCRETE_PILLAR.size)
	var slab := building.add_piece(slab_type, "Slab", Vector3(0.0, top + slab_type.size.y / 2.0, 0.0), slab_type.size)
	var splits := _record_splits(building)
	var fell := _record_falls(building)
	var stood := building.rests_on(slab) == ["Pillar"] and building.get_pieces().has(slab)
	var edge := slab_type.size.x / 2.0 - PieceType.CELL / 2.0
	var gone: Array[Vector3i] = []
	var kept: Array[Vector3i] = []
	for cell in slab_type.cube_cells():
		var centre := PieceType.cell_center(cell, slab_type.size)
		var on_edge := is_equal_approx(centre.x, edge) or is_equal_approx(centre.z, edge)
		if centre.x > 0.5 and not on_edge:
			gone.append(cell)
		else:
			kept.append(cell)
	var kept_box := PieceView.Shared.cells_box(kept, slab_type.size)
	var mean := Vector3.ZERO
	for cell in kept:
		mean += PieceType.cell_center(cell, slab_type.size)
	mean /= kept.size()
	_destroy(slab, gone)
	_expect(stood and splits.is_empty() and fell == ["Slab"]
		and kept_box.is_equal_approx(AABB(-slab_type.size / 2.0, slab_type.size)) and mean.x < -0.5,
		"a slab on one pillar under its middle stands; with its cubes at x > 0.5 destroyed but for its +x and +z edges (%d gone, %d left, one part), it falls (fell: %s): its box is still the whole slab's, centred over the pillar, but its centre of mass is at x %.2f, z %.2f, off the pillar"
			% [gone.size(), kept.size(), fell, mean.x, mean.z])
	world.free()
	await _physics_frames(1)


# A brick_wall turned 30 degrees about the vertical (turn) on the floor
# stands; a floor_slab turned 30 degrees on four pillars turned with it
# stands; take two pillars of one side away and it falls. A shot at the
# turned wall destroys the cube under the hit point (Review Focus 3).
func _check_a_piece_turned_by_a_free_angle() -> void:
	var world := _world()
	var building := _building(world)
	var turn := Basis(Vector3.UP, deg_to_rad(FREE_ANGLE))
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size, 0, turn)
	var wall_ground := CubeContacts.ground_cells(wall)
	_expect(wall.global_basis.is_equal_approx(turn) and _same_cells(wall_ground, _bottom_cells(BRICK_WALL)) and building.ground_pieces().has(wall),
		"a brick wall turned %.0f degrees about the vertical stands on the floor on its %d bottom cubes" % [FREE_ANGLE, wall_ground.size()])

	var slab_type := _hard(FLOOR_SLAB)
	var middle := Vector3(20.0, CONCRETE_PILLAR.size.y + slab_type.size.y / 2.0, 0.0)
	var corners := {"PillarPP": Vector3(3.0, 0.0, 3.0), "PillarMM": Vector3(-3.0, 0.0, -3.0), "PillarPM": Vector3(3.0, 0.0, -3.0), "PillarMP": Vector3(-3.0, 0.0, 3.0)}
	for pillar_name: String in corners:
		var at := Vector3(middle.x, CONCRETE_PILLAR.size.y / 2.0, middle.z) + turn * (corners[pillar_name] as Vector3)
		building.add_piece(CONCRETE_PILLAR, pillar_name, at, CONCRETE_PILLAR.size, 0, turn)
	var slab := building.add_piece(slab_type, "Slab", middle, slab_type.size, 0, turn)
	var fell := _record_falls(building)
	var four := building.rests_on(slab)
	await _physics_frames(2)
	_expect(four == ["PillarMM", "PillarMP", "PillarPM", "PillarPP"] and building.get_pieces().has(slab) and fell.is_empty(),
		"a floor slab turned %.0f degrees on four pillars turned with it rests on all four (%s) and stands" % [FREE_ANGLE, four])
	building.break_piece(building.find_piece("PillarPP"))
	var on_three := building.get_pieces().has(slab) and fell.is_empty()
	building.break_piece(building.find_piece("PillarPM"))
	_expect(on_three and fell == ["Slab"],
		"with one pillar gone it stands on three; with the two of its +x side gone it falls (fell: %s)" % [fell])

	# Near the wall's end, where its own grid and an unturned one differ.
	var cell := Vector3i(7, 4, 0)
	var place := wall.global_transform * PieceType.cell_center(cell, BRICK_WALL.size)
	var along := wall.global_basis * Vector3.BACK
	var hit := place - along * (PieceType.CELL / 2.0)
	var unturned := PieceType.cell_at(hit + along * HoleRule.PROBE - wall.global_position, BRICK_WALL.size)
	var health := BRICK_WALL.cube_max_health(cell)
	wall.take_hit(health, hit, along * SHOT_SPEED)
	_expect(not wall.cubes.is_standing(cell) and wall.cubes.standing_count() == BRICK_WALL.cube_cells().size() - 1 and unturned != cell
		and building.get_pieces().has(wall),
		"a shot of %.0f at %s on the turned wall destroys the cube of its own grid there, %s, not the unturned grid's %s, and the wall stands"
			% [health, hit, cell, unturned])
	world.free()
	await _physics_frames(1)


# CubeContacts.face_contact on pairs of level 0.5 m faces turned by any angle:
# one half over the other meets it over half its area, and one 0.1 m beside it
# does not meet it, as far from the origin as FAR as at it (issue #107). The
# area may be wrong by 1 % of the half face, the same at every distance. What is
# left of the error is the corners' own rounding, before face_contact sees them:
# 0.25 mm at most on each axis at 8000 m, where 32-bit numbers lie 0.49 mm apart.
func _check_faces_meet_far_from_the_origin_as_near_it() -> void:
	const FAR: Array[float] = [0.0, 1000.0, 1500.0, 4000.0, 8000.0]
	const PAIRS := 2000
	const AREA_ERROR := 0.00125
	var half := PieceType.CELL * PieceType.CELL / 2.0
	for far in FAR:
		var random := RandomNumberGenerator.new()
		random.seed = 107
		var false_ones := 0
		var wrong_ones := 0
		var worst := 0.0
		for i in PAIRS:
			var turned := Basis(Vector3.UP, random.randf() * TAU)
			var place := Vector3(far, 3.0, -far)
			var face := _level_face(place, turned)
			var beside := CubeContacts.face_contact(face, _level_face(place + turned.x * (PieceType.CELL + 0.1), turned))
			if not beside.is_empty():
				false_ones += 1
			var over := CubeContacts.face_contact(face, _level_face(place + turned.x * PieceType.CELL / 2.0, turned))
			# Read round one of its points, as its area is as hard to work out there.
			var points := PackedVector2Array()
			for point in over:
				points.append(point - over[0])
			var error := absf(absf(CubeContacts._area(points)) / 2.0 - half)
			worst = maxf(worst, error)
			if over.is_empty() or error > AREA_ERROR:
				wrong_ones += 1
		_expect(false_ones == 0 and wrong_ones == 0,
			"%.0f m from the origin on each axis, of %d pairs of faces %d beside each other meet, and %d half over each other do not meet over half a face within %.5f square metres (worst %.6f)" % [
				far, PAIRS, false_ones, wrong_ones, AREA_ERROR, worst])


func _level_face(centre: Vector3, turned: Basis) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		corners.append(centre + turned * corner * PieceType.CELL / 2.0)
	return corners


# A floor_slab copy tilted (turn about x) so one end rests on a
# concrete_pillar standing on the floor and the other on a concrete_pillar
# standing on a static block 2 m high: it stands, on supports at two
# heights. Cut the higher pillar through and the slab falls.
func _check_a_sloped_piece_on_two_supports() -> void:
	var world := _world()
	var building := await _sloped(world)
	var slab := building.find_piece("Slab")
	var low := building.find_piece("Low")
	var high := building.find_piece("High")
	var fell := _record_falls(building)
	var supports := building.rests_on(slab)
	var heights := "%.2f and %.2f" % [low.box().end.y, high.box().end.y]
	_expect(supports == ["High", "Low"] and not building.ground_pieces().has(slab) and building.ground_pieces().has(low)
		and building.ground_pieces().has(high) and building.get_pieces().has(slab) and fell.is_empty(),
		"a floor slab tilted %.1f degrees about x rests on a pillar on the floor and one on a block 2 m high, their tops at %s (%s), and stands"
			% [rad_to_deg(_slope()), heights, supports])
	var layer: Array[Vector3i] = []
	for cell in CONCRETE_PILLAR.cube_cells():
		if cell.y == 4:
			layer.append(cell)
	_destroy(high, layer)
	fell.sort()
	_expect(fell == ["HighPart1", "Slab"] and building.get_pieces().has(low) and building.get_pieces().has(high),
		"cutting the higher pillar through drops its upper part and the slab (fell: %s)" % [fell])
	world.free()
	await _physics_frames(1)


# The same tilted slab: physics rays straight down onto its top, at points
# along its slope, hit within 0.02 m of the plane of its top face: it
# collides as a slope, not as stairs.
func _check_a_sloped_piece_collides_as_its_shape() -> void:
	var world := _world()
	var building := await _sloped(world)
	var slab := building.find_piece("Slab")
	var up := slab.global_basis.y.normalized()
	var on_top := slab.global_position + up * (FLOOR_SLAB.size.y / 2.0)
	var worst := 0.0
	var missed := PackedStringArray()
	var count := 0
	for z: float in [-4.5, -3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5, 4.5]:
		for x: float in [-2.3, 1.3]:
			var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20.0, z), Vector3(x, 0.5, z), Layers.WORLD)
			var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
			count += 1
			if hit.is_empty() or hit["collider"] != slab:
				missed.append("(%.1f, %.1f)" % [x, z])
				continue
			worst = maxf(worst, absf(up.dot((hit["position"] as Vector3) - on_top)))
	_expect(missed.is_empty() and worst <= ON_PLANE,
		"%d rays straight down onto the tilted slab hit it at most %.4f m from the plane of its top face (%.2f allowed): a slope, not stairs (missed: %s)"
			% [count, worst, ON_PLANE, missed])
	world.free()
	await _physics_frames(1)


# CubeContacts.face_contact on one 0.5 m cell face: a face tilted about x
# resting on the edge of a level face meets it along that edge, at any angle
# up to the limit where the tilted face itself is less than EPSILON across in
# plan view, 0.5 m cos(a) < EPSILON, past acos(0.02) = 88.85 degrees. The
# strip is EPSILON / tan(a) wide across the edge. Faces side by side, whose
# overlap in plan view is less than EPSILON across, still do not meet.
func _check_steep_faces_meet_on_an_edge() -> void:
	var cell := PieceType.CELL
	var level := PackedVector3Array([Vector3(0.0, 0.0, -cell), Vector3(cell, 0.0, -cell), Vector3(cell, 0.0, 0.0), Vector3.ZERO])
	var widths := PackedStringArray()
	var met := true
	for degrees in [60.0, 75.0, 88.0]:
		var points := CubeContacts.face_contact(_tilted_face(degrees), level)
		var span := _z_span(points)
		var expected := SupportGraph.EPSILON / tan(deg_to_rad(degrees))
		widths.append("%.0f: %.5f" % [degrees, span])
		met = met and points.size() >= 3 and absf(span - expected) < 1e-5 and _on_edge(points)
	var past := CubeContacts.face_contact(_tilted_face(89.0), level)
	var beside := CubeContacts.face_contact(PackedVector3Array([Vector3(cell - 0.005, 0.0, -cell), Vector3(2.0 * cell, 0.0, -cell),
		Vector3(2.0 * cell, 0.0, 0.0), Vector3(cell - 0.005, 0.0, 0.0)]), level)
	_expect(met and past.is_empty() and beside.is_empty(),
		"a 0.5 m face tilted 60, 75 and 88 degrees on the edge of a level one meets it along that edge, over EPSILON / tan(a) across (%s m); at 89 degrees, under EPSILON across in plan view, it does not (%d points), nor does a level face overlapping by 0.005 m beside it (%d points)"
			% [", ".join(widths), past.size(), beside.size()])


## A 0.5 m face rising from the edge z = 0 at y = 0 towards -z, tilted by
## degrees from level.
static func _tilted_face(degrees: float) -> PackedVector3Array:
	var a := deg_to_rad(degrees)
	var up := Vector3(0.0, sin(a), -cos(a)) * PieceType.CELL
	return PackedVector3Array([Vector3.ZERO, Vector3(PieceType.CELL, 0.0, 0.0), Vector3(PieceType.CELL, 0.0, 0.0) + up, up])


static func _z_span(points: PackedVector2Array) -> float:
	if points.is_empty():
		return 0.0
	var low := INF
	var high := -INF
	for point in points:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	return high - low


## Whether every point lies within EPSILON of the edge z = 0, 0 <= x <= 0.5.
static func _on_edge(points: PackedVector2Array) -> bool:
	for point in points:
		if absf(point.y) > SupportGraph.EPSILON or point.x < -TOLERANCE or point.x > PieceType.CELL + TOLERANCE:
			return false
	return true


# D5a: an overlap that is one point, whatever the rounding that leads to it,
# has no width, so it is no contact; it was as wide as INF before.
func _check_a_point_has_no_width() -> void:
	var at := Vector2(3.0, -2.0)
	var point := PackedVector2Array([at, at, at])
	_expect(CubeContacts._width(point) == 0.0 and _width_as_before(point) == INF,
		"an overlap of three equal corners is %s m wide, %s before" % [CubeContacts._width(point), _width_as_before(point)])


# Two floor slabs, one on the other, turned alike (CORNER_TURNS) over the
# origin: each cell rests on the one under it, and on no neighbour of that one.
# Some cells and a diagonal neighbour of the one under them, whose faces share
# one corner, were contacts before (D5a): _width gave INF for their overlap,
# the point. The faces of each such pair give no contact now (face_contact),
# nor do the slabs (between).
func _check_faces_that_meet_at_a_corner_do_not_rest() -> void:
	for angle in CORNER_TURNS:
		var world := _world()
		var building := _building(world)
		var turn := Basis(Vector3.UP, angle)
		var low := building.add_piece(FLOOR_SLAB, "Low", Vector3(0.0, 5.0, 0.0), FLOOR_SLAB.size, 0, turn)
		var top := building.add_piece(FLOOR_SLAB, "Top", Vector3(0.0, 5.0 + FLOOR_SLAB.size.y, 0.0), FLOOR_SLAB.size, 0, turn)
		var region := top.box().grow(SupportGraph.EPSILON)
		var lows := {}
		for face: Array in CubeContacts.faces(top, false, region):
			lows[face[0]] = face[1]
		var highs := {}
		for face: Array in CubeContacts.faces(low, true, region):
			highs[face[0]] = face[1]
		var corners := PackedStringArray()
		var still := PackedStringArray()
		for contact in _between_as_before(top, low):
			if _span(contact[2]) > POINT_SPAN:
				continue
			corners.append("%s on %s" % [contact[0], contact[1]])
			var points := CubeContacts.face_contact(lows[contact[0]], highs[contact[1]])
			if not points.is_empty():
				still.append("%s on %s at %s" % [contact[0], contact[1], points])
		_expect(not corners.is_empty() and still.is_empty(),
			"level cell faces turned %.1f degrees that meet at one corner, a contact before (%s), do not rest on each other (still: %s)"
				% [rad_to_deg(angle), ", ".join(corners) if not corners.is_empty() else "none", ", ".join(still) if not still.is_empty() else "none"])
		var wrong := PackedStringArray()
		var contacts := CubeContacts.between(top, low)
		for contact in contacts:
			if contact[0] != contact[1]:
				wrong.append("%s on %s" % [contact[0], contact[1]])
		_expect(contacts.size() == FLOOR_SLAB.cube_cells().size() and wrong.is_empty(),
			"a floor slab on another, both turned %.1f degrees, rests on it with each of its %d cubes on the one under it, and no other (%d contacts; other: %s)"
				% [rad_to_deg(angle), FLOOR_SLAB.cube_cells().size(), contacts.size(), ", ".join(wrong) if not wrong.is_empty() else "none"])
		world.free()
		await _physics_frames(1)


# A floor_slab copy tilted 30 degrees about x rests on the top edges, the
# ridges, of two concrete_pillars tilted 30 degrees the other way, each sunk
# in a static block so it stands on the ground. The faces meet at 60
# degrees, so each ridge's strip is EPSILON / (2 tan 30) wide, under EPSILON:
# the slab still rests on both and stands, after a support pass. Cut the
# higher pillar through and it falls.
func _check_a_slab_on_ridges_tilted_the_other_way() -> void:
	var world := _world()
	var tilt := deg_to_rad(RIDGE_TILT)
	var pillar_turn := Basis(Vector3.RIGHT, tilt)
	var half := CONCRETE_PILLAR.size / 2.0
	var rise := Vector3(0.0, RIDGE_SPAN * tan(tilt), RIDGE_SPAN)
	var low_centre := Vector3(0.0, 1.0, -RIDGE_SPAN / 2.0) + pillar_turn.y * half.y
	var ridges: Array[Vector3] = []
	for centre in [low_centre, low_centre + rise]:
		var bottom: Vector3 = centre - pillar_turn.y * half.y
		_block(world, Vector3(3.0, bottom.y + 0.5, 3.0), Vector3(bottom.x, (bottom.y + 0.5) / 2.0, bottom.z))
		ridges.append(centre + pillar_turn * Vector3(0.0, half.y, -half.z))
	var building := _building(world)
	var low := building.add_piece(CONCRETE_PILLAR, "RidgeLow", low_centre, CONCRETE_PILLAR.size, 0, pillar_turn)
	var high := building.add_piece(CONCRETE_PILLAR, "RidgeHigh", low_centre + rise, CONCRETE_PILLAR.size, 0, pillar_turn)
	var slab_type := _hard(FLOOR_SLAB)
	var slab_turn := Basis(Vector3.RIGHT, -tilt)
	var middle := (ridges[0] + ridges[1]) / 2.0
	var slab := building.add_piece(slab_type, "Slab", middle + slab_turn.y * (slab_type.size.y / 2.0), slab_type.size, 0, slab_turn)
	await _physics_frames(2)
	var fell := _record_falls(building)
	# A corner cube of the slab, far from both ridges, so a support pass runs.
	_destroy(slab, [Vector3i(0, 0, 0)])
	await _physics_frames(2)
	var stood := is_instance_valid(slab) and building.get_pieces().has(slab) and fell.is_empty()
	var strips := PackedStringArray()
	var supports: Array[String] = []
	if stood:
		for pillar in [low, high]:
			var span := 0.0
			for contact in CubeContacts.between(slab, pillar):
				span = maxf(span, _z_span(contact[2]))
			strips.append("%.5f" % span)
		supports = building.rests_on(slab)
	_expect(building.ground_pieces().has(low) and building.ground_pieces().has(high) and supports == ["RidgeHigh", "RidgeLow"] and stood,
		"a floor slab tilted %.0f degrees on the ridges of two pillars tilted %.0f degrees the other way, each on the ground in a block, rests on both (%s) over strips %s m across, EPSILON / (2 tan 30) = %.5f, and stands after a support pass (fell: %s)"
			% [RIDGE_TILT, RIDGE_TILT, supports, " and ".join(strips), SupportGraph.EPSILON / (2.0 * tan(tilt)), fell])
	var layer: Array[Vector3i] = []
	for cell in CONCRETE_PILLAR.cube_cells():
		if cell.y == 4:
			layer.append(cell)
	_destroy(high, layer)
	fell.sort()
	_expect(stood and fell.has("Slab") and building.get_pieces().has(low),
		"cutting the higher ridge pillar through drops the slab that stood (fell: %s)" % [fell])
	world.free()
	await _physics_frames(1)


# Two pillars, one on the floor and one on a static box 2 m high, each with
# a slab: both stand, each on its own ground.
func _check_ground_at_several_heights() -> void:
	var world := _world()
	_block(world, Vector3(4.0, 2.0, 4.0), Vector3(30.0, 1.0, 0.0))
	var building := _building(world)
	var slab_type := _hard(FLOOR_SLAB)
	var pillar_y := CONCRETE_PILLAR.size.y / 2.0
	var slab_y := CONCRETE_PILLAR.size.y + slab_type.size.y / 2.0
	var low := building.add_piece(CONCRETE_PILLAR, "LowPillar", Vector3(0.0, pillar_y, 0.0), CONCRETE_PILLAR.size)
	var high := building.add_piece(CONCRETE_PILLAR, "HighPillar", Vector3(30.0, 2.0 + pillar_y, 0.0), CONCRETE_PILLAR.size)
	var low_slab := building.add_piece(slab_type, "LowSlab", Vector3(0.0, slab_y, 0.0), slab_type.size)
	var high_slab := building.add_piece(slab_type, "HighSlab", Vector3(30.0, 2.0 + slab_y, 0.0), slab_type.size)
	var fell := _record_falls(building)
	# A corner cube of each slab, far from its pillar, so a support pass runs.
	_destroy(low_slab, [Vector3i(0, 0, 0)])
	_destroy(high_slab, [Vector3i(0, 0, 0)])
	await _physics_frames(2)
	var ground := building.ground_pieces()
	_expect(ground.size() == 2 and ground.has(low) and ground.has(high) and building.rests_on(low_slab) == ["LowPillar"]
		and building.rests_on(high_slab) == ["HighPillar"] and fell.is_empty() and building.get_pieces().size() == 4,
		"a pillar on the floor and one on a static box 2 m high, each under a slab, both stand on their own ground (bottoms at %.2f and %.2f) and so do their slabs, after a support pass"
			% [low.box().position.y, high.box().position.y])
	world.free()
	await _physics_frames(1)


# In the district, every container's box has its corners on the 0.5 m grid
# in x and z (the containers are what Step 5 moved, told by their type).
# Every other piece's box is on the grid too, or off it by exactly 0.25 m in
# x, in z, or in both, only on an axis on which the box is 0.5 m thick (the
# rule is per axis): a thin piece
# centred on a whole metre line, as the workshop's and the annex's walls, the
# roof beams, the fence panels and the barriers are by design, or a post thin
# on both axes centred on a whole metre point, as the light poles are
# (nora-game-designer's decision of 2026-12-29, the per-axis rule confirmed
# by her the same day: a piece's cubes live in its
# own grid, and support is read by geometry). A piece off in any other way
# fails: off by another amount on an axis, or off on an axis where it is not
# 0.5 m thick, so a wall or a slab off on both axes fails.
func _check_the_district_lies_on_the_grid() -> void:
	var arena := await _district_arena()
	var wrong := PackedStringArray()
	var thin := {}
	var containers := 0
	var count := 0
	for building: Building in arena.find_children("*", "Building", true, false):
		for piece in building.get_pieces():
			count += 1
			var box := piece.box()
			var off_x := _grid_offset(box.position.x, box.end.x)
			var off_z := _grid_offset(box.position.z, box.end.z)
			var label := "%s/%s %s" % [building.name, piece.name, box]
			if piece.type.id == &"container":
				containers += 1
				if off_x != 0.0 or off_z != 0.0:
					wrong.append("%s, a container off the grid" % label)
				continue
			if off_x == 0.0 and off_z == 0.0:
				continue
			var axes := PackedStringArray()
			var fits := true
			for axis: Array in [["x", off_x, box.size.x], ["z", off_z, box.size.z]]:
				if axis[1] == 0.0:
					continue
				axes.append(axis[0])
				fits = fits and axis[1] == PieceType.CELL / 2.0 and absf(axis[2] - PieceType.CELL) <= GRID_TOLERANCE
			if not fits:
				wrong.append(label)
				continue
			var key := "%s off on %s" % [piece.type.id, " and ".join(axes)]
			thin[key] = thin.get(key, 0) + 1
	var counts := PackedStringArray()
	var keys := thin.keys()
	keys.sort()
	for key: String in keys:
		counts.append("%s: %d" % [key, thin[key]])
	_expect(count > 0 and containers > 0 and wrong.is_empty(),
		"every one of the district's %d containers has its box's corners on the %.1f m grid in x and z, and every other piece is on it or, %.1f m thick, centred on a line 0.25 m off it, only on an axis where it is that thin (%s; wrong: %s)"
			% [containers, PieceType.CELL, PieceType.CELL, ", ".join(counts), ", ".join(wrong) if not wrong.is_empty() else "none"])


## How far a box's two edges on an axis lie off the 0.5 m grid: 0 when both
## are on it, 0.25 when both are a quarter metre off, -1 otherwise, each
## within GRID_TOLERANCE.
static func _grid_offset(low: float, high: float) -> float:
	var offsets: Array[float] = []
	for value in [low, high]:
		var off := absf(value - snappedf(value, PieceType.CELL))
		if off <= GRID_TOLERANCE:
			offsets.append(0.0)
		elif absf(off - PieceType.CELL / 2.0) <= GRID_TOLERANCE:
			offsets.append(PieceType.CELL / 2.0)
		else:
			offsets.append(-1.0)
	return offsets[0] if offsets[0] == offsets[1] else -1.0


# In the district, every piece's rests_on and on_ground, read on cubes, are
# those recorded from plan 1a's box graph in Step 0 (Review Focus 6).
func _check_the_district_stands_as_before() -> void:
	var arena := await _district_arena()
	var recorded := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(DISTRICT_SUPPORT)):
		recorded[entry["name"]] = entry
	var now := {}
	for building: Building in arena.find_children("*", "Building", true, false):
		var ground := building.ground_pieces()
		for piece in building.get_pieces():
			now["%s/%s" % [building.name, piece.name]] = {"rests_on": building.rests_on(piece), "on_ground": ground.has(piece)}
	var differ := PackedStringArray()
	for key: String in recorded:
		if not now.has(key):
			differ.append("%s missing" % key)
			continue
		var was: Dictionary = recorded[key]
		var is_now: Dictionary = now[key]
		var was_on: Array[String] = []
		was_on.assign(was["rests_on"])
		if is_now["rests_on"] != was_on or is_now["on_ground"] != was["on_ground"]:
			differ.append("%s: was %s %s, now %s %s" % [key, was_on, was["on_ground"], is_now["rests_on"], is_now["on_ground"]])
	for key: String in now:
		if not recorded.has(key):
			differ.append("%s not recorded" % key)
	_expect(not recorded.is_empty() and differ.is_empty(),
		"each of the district's %d pieces rests on the same pieces, and is on the ground or not, read on its cubes as the box graph had it (differ: %s)"
			% [recorded.size(), ", ".join(differ) if not differ.is_empty() else "none"])


# The comparison of _check_the_kits_contacts_are_as_before: a corner more on a
# straight side and a start from another corner are the same contact; the area
# 0.2 mm aside, half of it, another cube and a contact less are not.
func _check_same_contacts_tells_areas_apart() -> void:
	var square := PackedVector2Array([Vector2(40.0, 30.0), Vector2(40.5, 30.0), Vector2(40.5, 30.5), Vector2(40.0, 30.5)])
	var again := PackedVector2Array([square[1], square[2], square[3], square[0], Vector2(40.2, 30.0)])
	var aside := PackedVector2Array()
	for corner in square:
		aside.append(corner + Vector2(0.0002, 0.0))
	var half := PackedVector2Array([square[0], Vector2(40.25, 30.0), Vector2(40.25, 30.5), square[3]])
	var before := [[Vector3i.ZERO, Vector3i.ONE, square]]
	var others := {
		"0.2 mm aside": [[Vector3i.ZERO, Vector3i.ONE, aside]],
		"half the area": [[Vector3i.ZERO, Vector3i.ONE, half]],
		"another cube": [[Vector3i.ONE, Vector3i.ONE, square]],
		"no contact": [],
	}
	var taken := PackedStringArray()
	for other: String in others:
		if _same_contacts(others[other], before, Tally.new()):
			taken.append(other)
	var same := _same_contacts([[Vector3i.ZERO, Vector3i.ONE, again]], before, Tally.new())
	_expect(same and taken.is_empty(),
		"the comparison of contacts takes the same area with other corners for the same (%s), and not %s (taken: %s)" % [
			same, ", ".join(others.keys()), ", ".join(taken) if not taken.is_empty() else "none"])


# For every two pieces that touch in the kit's layouts, the contacts between
# them, both ways, are those the loop before D5a gave (_between_as_before), in
# the same order, except those that were a single point, which are gone: the
# same cubes, over the same area to SAME_AREA. Not the same numbers, since the
# contacts are worked out near the faces and the loop from the world's origin
# (issue #107): they round differently, and a corner may come or go on a
# straight side. SupportGraph reads only the hull of the corners. The
# layouts: DistrictBuildings' own and the scale bench's tower, as they are laid
# and turned whole about the origin by each of CORNER_TURNS, and every building
# of the district.
func _check_the_kits_contacts_are_as_before() -> void:
	var layouts := {"workshop": DistrictBuildings.workshop(), "annex": DistrictBuildings.annex(), "catwalk": DistrictBuildings.catwalk(),
		"water tower": DistrictBuildings.water_tower(), "bench tower": ScaleBench.tower_placements(ScaleBench.TOWER_STOREYS)}
	var without_roof := PackedStringArray()
	var points_as_laid := PackedStringArray()
	var points_turned := PackedStringArray()
	for angle: float in [0.0] + CORNER_TURNS:
		var turn := Basis(Vector3.UP, angle)
		var world := _world()
		var tally := Tally.new()
		for layout: String in layouts:
			var placements: Array[Dictionary] = []
			for placement: Dictionary in layouts[layout]:
				var turned := placement.duplicate()
				turned["center"] = turn * (placement["center"] as Vector3)
				turned["turn"] = turn
				placements.append(turned)
			var building := _building(world)
			building.build_from(placements)
			_compare_contacts(building, layout, tally)
			building.free()
		_expect_as_before(tally, "the kit's layouts, turned %.1f degrees" % rad_to_deg(angle))
		if not tally.pairs.has("water_tower_roof on water_tower_tank"):
			without_roof.append("%.1f" % rad_to_deg(angle))
		(points_as_laid if angle == 0.0 else points_turned).append_array(tally.points)
		world.free()
		await _physics_frames(1)
	_expect(without_roof.is_empty() and points_as_laid.is_empty() and not points_turned.is_empty(),
		"the water tower's roof on its tank is among them at every turn (not at: %s); no contact was a single point as the layouts are laid (%s), and some were turned (%s)" % [
			", ".join(without_roof) if not without_roof.is_empty() else "none",
			", ".join(points_as_laid) if not points_as_laid.is_empty() else "none", ", ".join(points_turned)])
	var arena := await _district_arena()
	var tally := Tally.new()
	for building: Building in arena.find_children("*", "Building", true, false):
		_compare_contacts(building, building.name, tally)
	_expect_as_before(tally, "the district's buildings")


## What a comparison of contacts found: contacts, how many the loop before D5a
## gave; pairs, the types that rest on each other, as a set; points, the
## contacts of it that were a single point; differ, the pieces whose contacts
## are not the others, in their order; and farthest, how far at most a corner
## of a contact lies from the other's outline, in metres.
class Tally:
	var contacts := 0
	var pairs := {}
	var points := PackedStringArray()
	var differ := PackedStringArray()
	var farthest := 0.0


func _expect_as_before(tally: Tally, where: String) -> void:
	var pairs := tally.pairs.keys()
	pairs.sort()
	_expect(tally.contacts > 0 and tally.differ.is_empty(),
		"in %s, every piece has the contacts it had, in the same order, but for the single points: %d contacts before, %d of them points, no corner over %.6f m off (%s; differ: %s)"
			% [where, tally.contacts, tally.points.size(), tally.farthest, ", ".join(pairs), ", ".join(tally.differ) if not tally.differ.is_empty() else "none"])


## Compares the contacts between a building's pieces with those the loop
## before D5a gave, and adds what it finds to tally.
func _compare_contacts(building: Building, label: String, tally: Tally) -> void:
	var pieces := building.get_pieces()
	for top in pieces:
		var near := top.box().grow(SupportGraph.EPSILON)
		for below in pieces:
			if top == below or not near.intersects(below.box()):
				continue
			var kept := []
			for contact in _between_as_before(top, below):
				tally.contacts += 1
				if _span(contact[2]) > POINT_SPAN:
					kept.append(contact)
				else:
					tally.points.append("%s: %s %s on %s %s" % [label, top.name, contact[0], below.name, contact[1]])
			if not kept.is_empty():
				tally.pairs["%s on %s" % [top.type.id, below.type.id]] = true
			if not _same_contacts(CubeContacts.between(top, below), kept, tally):
				tally.differ.append("%s: %s on %s" % [label, top.name, below.name])


## Whether two lists of contacts are of the same cubes in the same order, over
## the same areas: every corner of each within SAME_AREA of the other's outline.
static func _same_contacts(now: Array, before: Array, tally: Tally) -> bool:
	if now.size() != before.size():
		return false
	var same := true
	for i in now.size():
		if now[i][0] != before[i][0] or now[i][1] != before[i][1]:
			return false
		var off := maxf(_off_outline(now[i][2], before[i][2]), _off_outline(before[i][2], now[i][2]))
		tally.farthest = maxf(tally.farthest, off)
		same = same and off <= SAME_AREA
	return same


## The farthest a corner of points lies from the outline of polygon, in metres.
static func _off_outline(points: PackedVector2Array, polygon: PackedVector2Array) -> float:
	var farthest := 0.0
	for point in points:
		var nearest := INF
		for i in polygon.size():
			nearest = minf(nearest, point.distance_to(
				Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])))
		farthest = maxf(farthest, nearest)
	return farthest


## The farthest two corners of a contact lie from each other, in metres.
static func _span(points: PackedVector2Array) -> float:
	var span := 0.0
	for a in points:
		for b in points:
			span = maxf(span, a.distance_to(b))
	return span


## CubeContacts.between as it was before cube structures 1c's D5a, with the
## face_contact and the _width it had: every two faces whose boxes in plan view
## come within EPSILON are worked out whole, and an overlap that is a point
## has a width of INF. What this task did not touch is called, not copied.
static func _between_as_before(top: BuildingPiece, below: BuildingPiece) -> Array:
	var contacts := []
	var region := top.box().grow(SupportGraph.EPSILON).intersection(below.box().grow(SupportGraph.EPSILON))
	if region.size == Vector3.ZERO:
		return contacts
	var lows := CubeContacts.faces(top, false, region)
	var highs := CubeContacts.faces(below, true, region)
	if lows.is_empty() or highs.is_empty():
		return contacts
	# The highest faces by the 0.5 m squares of plan view they cover.
	var buckets := {}
	for i in highs.size():
		for key in CubeContacts._buckets((highs[i][2] as Rect2).grow(SupportGraph.EPSILON)):
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(i)
	for low: Array in lows:
		var rect: Rect2 = low[2]
		var near := {}
		for key in CubeContacts._buckets(rect):
			for i: int in buckets.get(key, []):
				near[i] = true
		var candidates := near.keys()
		candidates.sort()
		for i: int in candidates:
			var high: Array = highs[i]
			if not (high[2] as Rect2).grow(SupportGraph.EPSILON).intersects(rect):
				continue
			var points := _face_contact_as_before(low[1], high[1])
			if not points.is_empty():
				contacts.append([low[0], high[0], points])
	return contacts


static func _face_contact_as_before(upper: PackedVector3Array, lower: PackedVector3Array) -> PackedVector2Array:
	var none := PackedVector2Array()
	var a := CubeContacts._height_plane(upper)
	var b := CubeContacts._height_plane(lower)
	if a.is_empty() or b.is_empty():
		return none
	var overlap := CubeContacts._plan(upper)
	var clip := CubeContacts._plan(lower)
	var turn := signf(CubeContacts._area(clip))
	for i in clip.size():
		var from := clip[i]
		var edge := clip[(i + 1) % clip.size()] - from
		var normal := Vector2(edge.y, -edge.x) * turn
		overlap = CubeContacts._clip(overlap, normal, -normal.dot(from))
		if overlap.size() < 3:
			return none
	if _width_as_before(overlap) < SupportGraph.EPSILON:
		return none
	var g := Vector2(b[0] - a[0], b[1] - a[1])
	var c := a[2] - b[2]
	overlap = CubeContacts._clip(overlap, g, c - SupportGraph.EPSILON)
	overlap = CubeContacts._clip(overlap, -g, -c - SupportGraph.EPSILON)
	if overlap.size() < 3:
		return none
	return overlap


static func _width_as_before(polygon: PackedVector2Array) -> float:
	var width := INF
	for i in polygon.size():
		var edge := polygon[(i + 1) % polygon.size()] - polygon[i]
		if edge.length() < 1e-9:
			continue
		var normal := Vector2(-edge.y, edge.x).normalized()
		var far := 0.0
		for p in polygon:
			far = maxf(far, absf(normal.dot(p - polygon[i])))
		width = minf(width, far)
	return width


## The district, loaded once for the checks that read it.
func _district_arena() -> Arena:
	if _district == null:
		Arena.player_design_path = STARTER_DESIGN
		_district = load(DISTRICT_SCENE).instantiate()
		root.add_child(_district)
		await _physics_frames(10)
	return _district


## The slope of the tilted slab of _sloped, in radians: it rises 2 m over the
## 8 m between the near edges of its two pillars' tops.
static func _slope() -> float:
	return atan2(2.0, 8.0)


## A building in world of a floor slab copy tilted about x, resting on a
## concrete pillar on the floor ("Low", its top's -z edge at z = -4) and on
## one on a static block 2 m high ("High", its top's -z edge at z = 4): the
## slab's bottom face passes through both edges, rising towards +z.
func _sloped(world: Node3D) -> Building:
	var top := CONCRETE_PILLAR.size.y
	var half := CONCRETE_PILLAR.size.z / 2.0
	_block(world, Vector3(4.0, 2.0, 4.0), Vector3(0.0, 1.0, 4.0 + half))
	var building := _building(world)
	building.add_piece(CONCRETE_PILLAR, "Low", Vector3(0.0, top / 2.0, -4.0 + half), CONCRETE_PILLAR.size)
	building.add_piece(CONCRETE_PILLAR, "High", Vector3(0.0, 2.0 + top / 2.0, 4.0 + half), CONCRETE_PILLAR.size)
	var slab_type := _hard(FLOOR_SLAB)
	var turn := Basis(Vector3.RIGHT, -_slope())
	var bottom_middle := Vector3(0.0, top + 1.0, 0.0)
	building.add_piece(slab_type, "Slab", bottom_middle + turn.y * (slab_type.size.y / 2.0), slab_type.size, 0, turn)
	await _physics_frames(2)
	return building


## Destroys a piece's cubes at cells in one batch.
func _destroy(piece: BuildingPiece, cells: Array[Vector3i]) -> void:
	Building.batch(func() -> void:
		for cell in cells:
			piece.damage_cell(cell, INF))


## The cells of a piece whose centres lie within half a metre of a point in
## plan view, in the world.
func _cells_over(piece: BuildingPiece, at: Vector2) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for cell in piece.cubes.standing_cells():
		var centre := piece.global_transform * PieceType.cell_center(cell, piece.type.size)
		if absf(centre.x - at.x) < 0.5 and absf(centre.z - at.y) < 0.5:
			cells.append(cell)
	return cells


## The cells of a type's bottom layer.
static func _bottom_cells(type: PieceType) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for cell in type.cube_cells():
		if cell.y == 0:
			cells.append(cell)
	return cells


static func _same_cells(a: Array[Vector3i], b: Array[Vector3i]) -> bool:
	var left := a.duplicate()
	var right := b.duplicate()
	left.sort()
	right.sort()
	return left == right


## A copy of a type whose cubes only go when a check destroys them.
static func _hard(type: PieceType) -> PieceType:
	var copy: PieceType = type.duplicate()
	copy.cube_health = HARD
	return copy


## The names of the bodies that fall from a building, as they fall.
func _record_falls(building: Building) -> Array[String]:
	var fell: Array[String] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
		for body in bodies:
			fell.append(String(body.name)))
	return fell


## The pieces that split in a building, as they split.
func _record_splits(building: Building) -> Array[String]:
	var splits: Array[String] = []
	building.piece_split.connect(func(piece: BuildingPiece, _parts: Array[BuildingPiece]) -> void: splits.append(String(piece.name)))
	return splits


## A bare world in the tree: a 100 x 1 x 100 m floor, its top at y = 0.
func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	_block(world, Vector3(100.0, 1.0, 100.0), Vector3(0.0, -0.5, 0.0))
	return world


## A static box on Layers.WORLD in world, placed before it enters the tree.
func _block(world: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Block"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	world.add_child(body)
	return body


func _building(world: Node3D) -> Building:
	var building := Building.new()
	building.name = "Building"
	world.add_child(building)
	return building


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
