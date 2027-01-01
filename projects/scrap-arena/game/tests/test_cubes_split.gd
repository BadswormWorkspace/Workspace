extends SceneTree

## Cube structures 1b, task 2: a piece that comes apart splits. At the end of
## a change (Building.batch), a piece whose standing cubes form more than one
## face-connected group keeps the group of its first cube (D4); every other
## group of more than Building.CRUMBLE_CUBES cubes becomes a part, a piece of
## the same type holding only its own cubes, named <origin name>Part<n>, and
## every smaller group crumbles into fragments (D5). Parts stand or fall by
## the support graph, read on their cubes (CubeContacts). A part weighs its
## share of its piece (D6). The last check measures how long each weapon with
## data takes to cut each kind of column (D11). Each check builds its pieces in
## a bare world of its own: a 100 x 1 x 100 m floor on Layers.WORLD, its top at
## y = 0. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_split.gd
## Prints one line per check and exits with code 0 only when all pass.

const MODULES_DIR := "res://data/modules"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
const LIGHT_POLE := preload("res://data/structures/light_pole.tres")
const WATER_TOWER_LEG := preload("res://data/structures/water_tower_leg.tres")
const CATWALK_LEG := preload("res://data/structures/catwalk_leg.tres")
const STEEL_COLUMN := preload("res://data/structures/steel_column.tres")
## A cube health no crush in these checks comes near, for the copies whose
## cubes must only go when a check destroys them.
const HARD := 100000.0
## The columns D11 measures, in its order.
const COLUMNS: Array[PieceType] = [CONCRETE_PILLAR, WATER_TOWER_LEG, CATWALK_LEG, STEEL_COLUMN]
## D11's lower bounds, by weapon and column, and its target band by weapon
## (docs/scrap-arena/cube-structures-plan-1b.md, D11). The catwalk leg is not
## in D11's table.
const D11_BOUNDS := {
	&"vehicle_gun": {&"concrete_pillar": "10 shots, 1.8 s", &"water_tower_leg": "16 shots, 3.0 s", &"steel_column": "4 shots, 0.6 s"},
	&"heavy_cannon": {&"concrete_pillar": "3 shots, 3.0 s", &"water_tower_leg": "4 shots, 4.5 s", &"steel_column": "1 shot"},
	&"ram": {&"concrete_pillar": "2 blows", &"water_tower_leg": "3 blows", &"steel_column": "1 blow"},
}
const D11_BANDS := {&"vehicle_gun": "2 to 4 s of focused fire", &"heavy_cannon": "2 to 4 shots", &"ram": "2 to 3 blows at top speed"}
## A column must split within this many seconds or this many shots or blows.
const CUT_SECONDS := 10.0
const CUT_HITS := 10
## How far from the column's face each weapon fires, in metres.
const MUZZLE_DISTANCE := 4.0
## The vehicle's top speed, in metres per second, at which D11 takes its ram.
const RAM_SPEED := 14.0
const TOLERANCE := 1e-4
## The kit types whose cube model is more than one group of face neighbours
## as built, with the sizes of those groups in order: the catwalk leg's X
## braces cross in pairs of cubes that meet the leg only at edges (D5 makes
## both pairs crumble at its first lost cube). A question for the owner on
## the cube model, recorded here so a change to it shows.
const SPLIT_AS_BUILT := {&"catwalk_leg": [34, 2, 2]}

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


## Run with `-- --fixed-aim` to keep every shot at the middle of a column's
## face (see _shot_target): the cuts that need the aim to move then print
## "no split" and fail, as the evidence records.
var _fixed_aim := OS.get_cmdline_user_args().has("--fixed-aim")


func _run() -> void:
	_check_each_kit_type_is_one_group_as_built()
	_check_a_hole_leaves_one_part()
	_check_a_cut_column_becomes_two_parts()
	_check_the_upper_part_falls_with_what_it_holds()
	_check_a_diagonal_cut_splits()
	_check_every_part_keeps_the_type_and_the_origin()
	await _check_crumbs_crumble()
	_check_parts_share_the_types_mesh_data()
	_check_a_part_weighs_its_share()
	_check_a_part_carries_its_look()
	await _check_a_freed_piece_in_a_batch()
	_check_a_slab_hit_in_the_batch_that_drops_it()
	await _check_each_weapon_cuts_a_column()

	print("cubes split: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# Every kit type in data/structures with a cube model is one group of face
# neighbours as built, but those SPLIT_AS_BUILT names, whose groups are the
# sizes it gives.
func _check_each_kit_type_is_one_group_as_built() -> void:
	var world := _world()
	var building := _building(world)
	var found := {}
	var problems := PackedStringArray()
	for type in _kit_types():
		var piece := building.add_piece(type, String(type.id), Vector3(found.size() * 20.0, type.size.y / 2.0, 0.0), type.size)
		var sizes: Array = piece.cubes.groups().map(func(group: Array) -> int: return group.size())
		if sizes.size() > 1:
			found[type.id] = sizes
		if sizes != SPLIT_AS_BUILT.get(type.id, [type.cube_cells().size()]):
			problems.append("%s %s" % [type.id, sizes])
	_expect(problems.is_empty() and not _kit_types().is_empty(),
		"every one of the %d kit types with a cube model is one group as built but %s (more than one: %s; problems: %s)" % [
			_kit_types().size(), SPLIT_AS_BUILT, found, ", ".join(problems) if not problems.is_empty() else "none"])
	world.free()


# A brick_wall with a hole shot through its middle (cubes destroyed by
# damage_cell, the wall's edges left whole) stays one piece: no piece_split.
func _check_a_hole_leaves_one_part() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var splits := _record_splits(building)
	var hole: Array[Vector3i] = []
	for cell in BRICK_WALL.cube_cells():
		if cell.x >= 2 and cell.x <= 5 and cell.y >= 3 and cell.y <= 5:
			hole.append(cell)
	Building.batch(func() -> void:
		for cell in hole:
			wall.damage_cell(cell, INF))
	_expect(splits.is_empty() and building.get_pieces().size() == 1 and building.get_pieces()[0] == wall and wall.cubes.groups().size() == 1
		and wall.cubes.standing_count() == BRICK_WALL.cube_cells().size() - hole.size(),
		"a hole of %d cubes through the middle of a brick wall leaves it one piece (%d groups, %d pieces, %d piece_split)"
			% [hole.size(), wall.cubes.groups().size(), building.get_pieces().size(), splits.size()])
	world.free()


# A concrete_pillar 4.5 m high on the floor, a floor_slab copy resting on it
# centred (cube_health high, so the crush destroys nothing): destroy every
# cube of its fifth layer of cells (y index 4) in one batch. One piece_split
# with one part; the pillar keeps cells below the cut, the part holds those
# above, and both have the pillar's type and origin_id. The pillar's box as
# built (built_box, what its dust cloud is as big as when it breaks) stays
# its type's box where it stands; the part's, when it is made, is the box of
# its own cubes.
func _check_a_cut_column_becomes_two_parts() -> void:
	var staged := _cut_column()
	var pillar: BuildingPiece = staged["pillar"]
	var splits: Array = staged["splits"]
	var part: BuildingPiece = splits[0][1][0] if splits.size() == 1 and (splits[0][1] as Array).size() == 1 else null
	var below := pillar.type.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.y < 4)
	var above := pillar.type.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.y > 4)
	var whole := AABB(pillar.global_position - pillar.size * 0.5, pillar.size)
	_expect(part != null and pillar.built_box() == whole and splits[0][4] == [true],
		"the cut pillar's box as built is still its type's box where it stands (%s), and the part's, when it is made, the box of its own cubes (%s)"
			% [pillar.built_box(), splits[0][4] if not splits.is_empty() else []])
	_expect(part != null and splits[0][0] == pillar and pillar.cubes.standing_cells() == below
		and splits[0][2] == [above] and part.type == pillar.type and part.origin_id == pillar.origin_id
		and pillar.origin_id == pillar.piece_id and part.piece_id != pillar.piece_id,
		"a concrete pillar cut through at its fifth layer splits once into one part (%d piece_split, %s parts): the pillar keeps the %d cubes below the cut, the part holds the %d above (%d), both of type %s and origin %d (%s, %s)"
			% [splits.size(), (splits[0][1] as Array).size() if not splits.is_empty() else 0, pillar.cubes.standing_count(), above.size(),
				(splits[0][2][0] as Array).size() if part else 0, pillar.type.id, pillar.origin_id,
				part.type.id if part else "none", part.origin_id if part else -1])
	(staged["world"] as Node).free()


# Same staging: the part above the cut and the slab fall (pieces_fell), and
# the pillar's lower part stands.
func _check_the_upper_part_falls_with_what_it_holds() -> void:
	var staged := _cut_column()
	var building: Building = staged["building"]
	var pillar: BuildingPiece = staged["pillar"]
	var fell: Array[String] = staged["fell"]
	var part_name: String = staged["part_names"][0] if not (staged["part_names"] as Array).is_empty() else "none"
	_expect(fell.has(part_name) and fell.has("Slab") and fell.size() == 2 and building.get_pieces().size() == 1
		and building.get_pieces()[0] == pillar
		and building.find_piece("Slab") == null,
		"the part above the cut, %s, and the slab it held fall in the same collapse (%s), and the pillar's lower part stands (%s)"
			% [part_name, fell, building.get_pieces().map(func(piece: BuildingPiece) -> String: return String(piece.name))])
	(staged["world"] as Node).free()


# A brick_wall (8 x 9 x 1 cells) with the cells (i, i, 0) destroyed, from a
# bottom corner up to the opposite side: the cells left on either side meet
# only at edges, so it splits into the two sides.
func _check_a_diagonal_cut_splits() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var splits := _record_splits(building)
	Building.batch(func() -> void:
		for i in 8:
			wall.damage_cell(Vector3i(i, i, 0), INF))
	var lower := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x > cell.y)
	var upper := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x < cell.y)
	_expect(splits.size() == 1 and (splits[0][1] as Array).size() == 1 and wall.cubes.standing_cells() == lower
		and splits[0][2] == [upper],
		"a brick wall cut along its diagonal (i, i, 0) splits into its two sides, which meet only at edges: the wall keeps the %d cubes right of the cut, a part holds the %d left of it (%d piece_split)"
			% [lower.size(), upper.size(), splits.size()])
	world.free()


# Every part's name is <origin name>Part<n>, n from 1 in the order of the
# groups' first cells, and the same cuts in another order of damage_cell
# calls, inside one batch, give the same parts with the same names and cells
# (Review Focus 1).
func _check_every_part_keeps_the_type_and_the_origin() -> void:
	# Two columns of cells cut through the wall's whole height, x = 2 and x =
	# 5: three groups standing on the floor.
	var cuts := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x == 2 or cell.x == 5)
	var reversed := cuts.duplicate()
	reversed.reverse()
	var runs: Array[Dictionary] = []
	for order: Array in [cuts, reversed]:
		var world := _world()
		var building := _building(world)
		var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
		var splits := _record_splits(building)
		var redraws := wall.cubes.redraws
		Building.batch(func() -> void:
			for cell: Vector3i in order:
				wall.damage_cell(cell, INF))
		var pieces := {}
		for piece in building.get_pieces():
			pieces[String(piece.name)] = [piece.cubes.standing_cells(), piece.type, piece.origin_id]
		runs.append({"world": world, "building": building, "wall": wall, "splits": splits.size(), "pieces": pieces,
			"redraws": wall.cubes.redraws - redraws})
	var first: Dictionary = runs[0]
	var wall: BuildingPiece = first["wall"]
	var names: Array = (first["pieces"] as Dictionary).keys()
	var all_kept := (first["pieces"] as Dictionary).values().all(func(entry: Array) -> bool:
		return entry[1] == BRICK_WALL and entry[2] == wall.piece_id)
	var left := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x < 2)
	var middle := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x > 2 and cell.x < 5)
	var right := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x > 5)
	var pieces: Dictionary = first["pieces"]
	_expect(names == ["Wall", "WallPart1", "WallPart2"] and pieces["Wall"][0] == left
		and pieces.get("WallPart1", [[]])[0] == middle and pieces.get("WallPart2", [[]])[0] == right and all_kept,
		"a brick wall cut through at x = 2 and x = 5 keeps its left group and makes WallPart1 of the middle and WallPart2 of the right, in the order of their first cells, each of its type and its origin %d (%s)"
			% [wall.piece_id, names])
	_expect(runs.all(func(run: Dictionary) -> bool: return run["pieces"] == first["pieces"] and run["splits"] == 1 and run["redraws"] == 1),
		"the same cuts dealt in the reverse order in one batch give the same parts, names and cells, each batch with one piece_split and one redraw of the wall (%s and %s piece_split, %s and %s redraws)"
			% [runs[0]["splits"], runs[1]["splits"], runs[0]["redraws"], runs[1]["redraws"]])
	# A part that splits again counts on from its origin's parts: the right
	# part cut through at its fifth layer leaves its lower group as WallPart2
	# and makes WallPart3 of the upper one, which falls.
	var building: Building = first["building"]
	var part := building.find_piece("WallPart2")
	var again := _record_splits(building)
	if part:
		Building.batch(func() -> void:
			for cell in part.cubes.standing_cells():
				if cell.y == 4:
					part.damage_cell(cell, INF))
	var made: Array = again[0][1] if again.size() == 1 else []
	var third: BuildingPiece = made[0] if made.size() == 1 else null
	var third_name: String = again[0][3][0] if third else "no part"
	_expect(third != null and third_name == "WallPart3" and third.origin_id == wall.piece_id and third.type == BRICK_WALL
		and again[0][0] == part and part.cubes.standing_cells() == right.filter(func(cell: Vector3i) -> bool: return cell.y < 4),
		"cut through again, WallPart2 keeps its lower cubes and makes %s of its upper ones, of origin %d"
			% [third_name, third.origin_id if third else -1])
	for run in runs:
		(run["world"] as Node).free()


# A light_pole cut leaving its top cube alone above the cut: that group of
# one cube crumbles into a fragment and no part is made (D5).
func _check_crumbs_crumble() -> void:
	var cells := LIGHT_POLE.cube_cells()
	var top := cells.size() - 1
	# Cut below the top 1, 2 and 3 cubes: groups of 1 and 2 cubes crumble, one
	# of 3 becomes a part.
	for left: int in [1, 2, Building.CRUMBLE_CUBES + 1]:
		await _physics_frames(1)
		var world := _world()
		var building := _building(world)
		var pole := building.add_piece(LIGHT_POLE, "Pole", Vector3(0.0, LIGHT_POLE.size.y / 2.0, 0.0), LIGHT_POLE.size)
		var splits := _record_splits(building)
		var thrown := [0]
		world.child_entered_tree.connect(func(node: Node) -> void:
			if node is CubeFragment:
				thrown[0] += 1)
		var cut := cells[top - left]
		Building.batch(func() -> void: pole.damage_cell(cut, INF))
		var above := cells.slice(top - left + 1)
		if left <= Building.CRUMBLE_CUBES:
			_expect(splits.is_empty() and building.get_pieces().size() == 1 and thrown[0] == 1 + left
				and above.all(func(cell: Vector3i) -> bool: return not pole.cubes.is_standing(cell))
				and pole.cubes.standing_cells() == cells.slice(0, top - left)
				and is_equal_approx(pole.box().end.y, (top - left) * PieceType.CELL),
				"a light pole cut below its top %d cube%s: %s crumble%s into fragments (%d thrown with the cut cube), no part is made (%d piece_split, %d pieces), and its box now ends at the cut (%.2f m)"
					% [left, "" if left == 1 else "s", "it" if left == 1 else "they", "s" if left == 1 else "", thrown[0], splits.size(),
						building.get_pieces().size(), pole.box().end.y])
		else:
			_expect(splits.size() == 1 and splits[0][2] == [above] and thrown[0] == 1,
				"cut below its top %d cubes, more than CRUMBLE_CUBES (%d), the pole makes them a part (%d piece_split, %d fragment thrown)"
					% [left, Building.CRUMBLE_CUBES, splits.size(), thrown[0]])
		world.free()


# Splitting adds no entry to PieceView's shared data by type, and a part's
# mesh is drawn from its type's shared arrays.
func _check_parts_share_the_types_mesh_data() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var types_before := PieceView._shared_by_type.size()
	var splits := _record_splits(building)
	Building.batch(func() -> void:
		for cell in BRICK_WALL.cube_cells():
			if cell.x == 3:
				wall.damage_cell(cell, INF))
	var part: BuildingPiece = splits[0][1][0] if splits.size() == 1 else null
	var shared: PieceView.Shared = PieceView._shared_by_type[BRICK_WALL]
	var same_arrays := part != null
	if part:
		var mesh := part.cubes.mesh.mesh as ArrayMesh
		same_arrays = mesh != shared.mesh and mesh.get_surface_count() > 0
		for i in mesh.get_surface_count():
			var source: PieceView.Surface = shared.surfaces.filter(func(surface: PieceView.Surface) -> bool:
				return surface.material == mesh.surface_get_material(i)).front()
			same_arrays = same_arrays and mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] == source.arrays[Mesh.ARRAY_VERTEX]
	_expect(part != null and PieceView._shared_by_type.size() == types_before and part.cubes._shared == shared
		and wall.cubes._shared == shared and same_arrays,
		"splitting a brick wall adds no shared data by type (%d types, %d before), and its part draws from the type's shared arrays (%s)"
			% [PieceView._shared_by_type.size(), types_before, "yes" if same_arrays else "no"])
	world.free()


# A part's mass is its share of the piece's (D6); an intact piece's mass()
# is what it was before this plan.
func _check_a_part_weighs_its_share() -> void:
	var intact := PackedStringArray()
	var boxes := PackedStringArray()
	var world := _world()
	var building := _building(world)
	var x := 0.0
	for type in _kit_types():
		var piece := building.add_piece(type, String(type.id), Vector3(x, type.size.y / 2.0, 40.0), type.size)
		x += 12.0
		if not is_equal_approx(piece.mass(), type.density * type.size.x * type.size.y * type.size.z):
			intact.append("%s %.2f" % [type.id, piece.mass()])
		var whole := AABB(piece.global_position - piece.size * 0.5, piece.size)
		if not piece.box().is_equal_approx(whole) and type != LIGHT_POLE:
			boxes.append("%s %s" % [type.id, piece.box()])
	var pole := building.find_piece("light_pole")
	_expect(intact.is_empty() and boxes.is_empty() and pole != null
		and is_equal_approx(pole.box().size.y, LIGHT_POLE.size.y - PieceType.CELL),
		"an intact kit piece weighs its type's density times its box's volume, as before (off: %s), and its box() is its type's box (off: %s), but the light pole's, whose cubes stop 0.5 m short (%.2f m high)"
			% [intact, boxes, pole.box().size.y if pole else 0.0])
	world.free()
	var staged := _cut_column()
	var pillar: BuildingPiece = staged["pillar"]
	var parts: Array = staged["splits"][0][1] if not (staged["splits"] as Array).is_empty() else []
	var bodies: Array[FallingPiece] = staged["bodies"]
	var built := pillar.type.density * pillar.volume()
	var count := float(pillar.type.cube_cells().size())
	var body: FallingPiece = bodies.filter(func(falling: FallingPiece) -> bool:
		return String(falling.name) == staged["part_names"][0]).front() if not parts.is_empty() else null
	var part_mass := built * 16.0 / count
	_expect(parts.size() == 1 and is_equal_approx(pillar.mass(), built * 16.0 / count) and body != null
		and is_equal_approx((parts[0] as BuildingPiece).mass(), part_mass) and is_equal_approx(body.mass, part_mass),
		"cut through, the pillar of %.1f as built weighs %.2f for its 16 cubes of %d, and its part %.2f, which it falls with (%.2f)"
			% [built, pillar.mass(), int(count), (parts[0] as BuildingPiece).mass() if not parts.is_empty() else 0.0,
				body.mass if body else 0.0])
	(staged["world"] as Node).free()


# A part keeps its wear pinned at the piece's rest frame and its hidden
# cubes hidden, and its mesh's custom_aabb is its own cubes' (Review Focus 4).
func _check_a_part_carries_its_look() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size, 1)
	# A cube of what becomes the part, gone before the split, and its
	# neighbour worn.
	var gone := Vector3i(6, 4, 0)
	var worn := Vector3i(6, 5, 0)
	wall.damage_cell(gone, INF)
	wall.damage_cell(worn, 5.0)
	var splits := _record_splits(building)
	var looks := []
	building.piece_split.connect(func(_piece: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		for part in parts:
			looks.append([part.view.get_instance_shader_parameter(&"rest_origin"), part.view.get_instance_shader_parameter(&"rest_x"),
				part.view.get_instance_shader_parameter(&"rest_z"), part.view.get_instance_shader_parameter(&"crack")]))
	Building.batch(func() -> void:
		for cell in BRICK_WALL.cube_cells():
			if cell.x == 3:
				wall.damage_cell(cell, INF))
	var part: BuildingPiece = splits[0][1][0] if splits.size() == 1 else null
	var own := BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x > 3 and cell != gone)
	var pinned: bool = not looks.is_empty() and looks[0][0] == wall.rest_frame.origin and looks[0][1] == wall.rest_frame.basis.x \
		and looks[0][2] == wall.rest_frame.basis.z
	var expected := _bounds_of(wall.cubes, own)
	var triangles := _triangles_of(part.cubes.mesh.mesh as ArrayMesh) if part else -1
	_expect(part != null and pinned and part.rest_frame == wall.rest_frame and part.global_transform.is_equal_approx(wall.global_transform)
		and not part.cubes.is_standing(gone) and part.cubes.standing_cells() == own
		and is_equal_approx(part.cubes.health(worn), BRICK_WALL.cube_max_health(worn) - 5.0)
		and triangles == _shared_triangles(BRICK_WALL, own)
		and part.cubes.mesh.custom_aabb.is_equal_approx(expected) and wall.cubes.mesh.custom_aabb.is_equal_approx(
			_bounds_of(wall.cubes, wall.cubes.standing_cells())),
		"a part of a wall turned a quarter keeps the wall's rest frame and transform and its wear pinned there (%s), the cube gone before the split hidden, the worn one's health (%.0f), draws only its %d cubes (%d triangles), and its mesh box is its own cubes' %s (%s)"
			% ["yes" if pinned else "no", part.cubes.health(worn) if part else 0.0, own.size(), triangles, expected,
				part.cubes.mesh.custom_aabb if part else AABB()])
	world.free()


# A building freed by a restart while a batch holds one of its pieces: the
# batch ends with no error and no part made (Review Focus 5).
func _check_a_freed_piece_in_a_batch() -> void:
	for how: String in ["queued for deletion with its level", "freed at once"]:
		await _physics_frames(1)
		var level := _world()
		var building := _building(level)
		var pillar := building.add_piece(CONCRETE_PILLAR, "Pillar", Vector3(0.0, CONCRETE_PILLAR.size.y / 2.0, 0.0), CONCRETE_PILLAR.size)
		var splits := _record_splits(building)
		var made := [0]
		level.child_entered_tree.connect(func(_node: Node) -> void: made[0] += 1)
		var queued := how.begins_with("queued")
		Building.batch(func() -> void:
			for cell in CONCRETE_PILLAR.cube_cells():
				if cell.y == 4:
					pillar.damage_cell(cell, INF)
			if queued:
				level.queue_free()
			else:
				building.free())
		var left := Building._changed.size() + Building._held.size()
		await _physics_frames(2)
		var gone := not is_instance_valid(level) if queued else not is_instance_valid(building)
		_expect(splits.is_empty() and made[0] == 0 and left == 0 and gone,
			"a pillar cut through in a batch whose building is %s before the batch ends: the batch ends with nothing left noted (%d), no part made (%d piece_split) and nothing thrown (%d nodes added)"
				% [how, left, splits.size(), made[0]])
		if is_instance_valid(level):
			level.free()


# One batch cuts a concrete_pillar through at its fifth layer and hits the
# floor_slab it holds (both of HARD cube health): the pillar's part above the
# cut and the slab fall in that batch's support pass, the slab before its own
# change is followed. Cut through at x = 10, the slab falls and then splits
# at the batch's end into its x < 10 cubes and a falling part SlabPart1 of
# the x > 10 ones; with every cube destroyed, its body emits part_broken and
# goes, with no cube left drawn or collided. Either way the batch runs one
# support pass (Building.support_pass_us), the pillar's: the slab's change is
# followed on its falling body, which needs none (Review Focus 1).
func _check_a_slab_hit_in_the_batch_that_drops_it() -> void:
	for emptied: bool in [false, true]:
		var pillar_type: PieceType = CONCRETE_PILLAR.duplicate()
		pillar_type.cube_health = HARD
		var slab_type: PieceType = FLOOR_SLAB.duplicate()
		slab_type.cube_health = HARD
		var world := _world()
		var building := _building(world)
		var pillar := building.add_piece(pillar_type, "Pillar", Vector3(0.0, pillar_type.size.y / 2.0, 0.0), pillar_type.size)
		var slab := building.add_piece(slab_type, "Slab", Vector3(0.0, pillar_type.size.y + slab_type.size.y / 2.0, 0.0), slab_type.size)
		var bodies: Array[FallingPiece] = []
		var masses: Array[float] = []
		building.pieces_fell.connect(func(falling: Array[FallingPiece]) -> void:
			for body in falling:
				bodies.append(body)
				masses.append(body.mass))
		var broken: Array[FallingPiece] = []
		building.part_broken.connect(func(body: FallingPiece) -> void: broken.append(body))
		var cut := slab_type.cube_cells().filter(func(cell: Vector3i) -> bool: return emptied or cell.x == 10)
		var timing := Building.timing_support
		Building.timing_support = true
		Building.support_pass_us.clear()
		Building.batch(func() -> void:
			for cell in pillar_type.cube_cells():
				if cell.y == 4:
					pillar.damage_cell(cell, INF)
			for cell: Vector3i in cut:
				slab.damage_cell(cell, INF))
		var passes := Building.support_pass_us.size()
		Building.timing_support = timing
		Building.support_pass_us.clear()
		var left := Building._changed.size() + Building._held.size()
		var body := _falling_named(bodies, "Slab")
		var names: Array = bodies.map(func(b: FallingPiece) -> String: return String(b.name) if is_instance_valid(b) else "freed")
		var weighed := masses.all(func(mass: float) -> bool: return mass > 0.0)
		if emptied:
			var gone: bool = body != null and broken == [body] and body.is_queued_for_deletion() and body.collision_layer == 0 \
				and not body.visible and not building.get_falling().has(body)
			_expect(gone and passes == 1 and left == 0 and weighed,
				"a slab emptied in the batch that cuts the pillar under it falls in that batch and its body goes, emitting part_broken once (%d, %s), out of the way (layer %d, %s) and no longer among the falling; one support pass ran (%d), nothing is left noted (%d), and every falling body weighed more than 0 (%s)"
					% [broken.size(), "it" if gone else "not it", body.collision_layer if body else -1, "hidden" if body and not body.visible else "drawn",
						passes, left, masses])
		else:
			var part := _falling_named(bodies, "SlabPart1")
			var lower := slab_type.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x < 10)
			var upper := slab_type.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.x > 10)
			var share := func(b: FallingPiece, cells: Array) -> bool:
				return b != null and is_equal_approx(b.mass, slab.built_mass() * cells.size() / float(slab_type.cube_cells().size()))
			var split: bool = body != null and part != null and body.cubes.standing_cells() == lower and part.cubes.standing_cells() == upper \
				and body.cubes.groups().size() == 1 and part.cubes.groups().size() == 1 and share.call(body, lower) and share.call(part, upper) \
				and part.origin_id == slab.piece_id and broken.is_empty()
			_expect(split and passes == 1 and left == 0 and weighed,
				"a slab cut through at x = 10 in the batch that cuts the pillar under it falls in that batch (%s) and splits as it falls: its body keeps the %d cubes at x < 10 (%d groups), a falling part SlabPart1 holds the %d at x > 10 (%d groups), each weighing its share (%.1f and %.1f); one support pass ran (%d) and nothing is left noted (%d)"
					% [names, body.cubes.standing_count() if body else 0, body.cubes.groups().size() if body else 0,
						part.cubes.standing_count() if part else 0, part.cubes.groups().size() if part else 0,
						body.mass if body else 0.0, part.mass if part else 0.0, passes, left])
		world.free()


## The body of a name among bodies, or null.
func _falling_named(bodies: Array[FallingPiece], body_name: String) -> FallingPiece:
	for body in bodies:
		if is_instance_valid(body) and String(body.name) == body_name:
			return body
	return null


# D11, per weapon: in the bare world, each of concrete_pillar,
# water_tower_leg, catwalk_leg and steel_column stands on the floor with a
# slab on top. For each weapon type in data/modules/ that fires (today
# vehicle_gun and heavy_cannon), a ProjectileSystem fires that type's
# damage at its fire_interval, both read from its .tres, at the column's
# middle until it splits. Then the vehicle's ram blow at its top speed
# (RamRule.damage with the vehicle design's mass at 14 m/s), dealt through
# take_hit at the column's face every RamRule.COOLDOWN, until it splits.
# Prints, per weapon and column, the shots or blows and the seconds, beside
# D11's lower bound and target band; expects each column to split within
# 10 s or 10 shots or blows. A weapon given data later joins the list.
func _check_each_weapon_cuts_a_column() -> void:
	var weapons: Array[ModuleType] = []
	for file in DirAccess.get_files_at(MODULES_DIR):
		if file.ends_with(".tres"):
			var type := load("%s/%s" % [MODULES_DIR, file]) as ModuleType
			if type and type.is_weapon():
				weapons.append(type)
	weapons.sort_custom(func(a: ModuleType, b: ModuleType) -> bool: return a.id < b.id)
	var ids := weapons.map(func(type: ModuleType) -> StringName: return type.id)
	_expect(ids.has(&"vehicle_gun") and ids.has(&"heavy_cannon"),
		"the weapon types with data, vehicle_gun and heavy_cannon among them, are %s" % [ids])
	for weapon in weapons:
		for column in COLUMNS:
			var cut := await _cut_by_fire(column, weapon)
			_report_cut(weapon.id, column, cut, weapon.damage, weapon.fire_interval, "shot")
	var stats := DesignStats.of(load(VEHICLE_DESIGN))
	var blow := RamRule.damage(stats["mass"], RAM_SPEED)
	_expect(is_equal_approx(blow, 56.0), "the vehicle (%.0f kg) rams at %.0f m/s for %.1f" % [stats["mass"], RAM_SPEED, blow])
	for column in COLUMNS:
		var cut := await _cut_by_ram(column, blow)
		_report_cut(&"ram", column, cut, blow, RamRule.COOLDOWN, "blow")


## Fires a weapon's shots, each its hit and its blast if it has one (D2 of
## docs/scrap-arena/explosive-shell-plan.md), at its rate at a column's face, where
## _shot_target aims when each is fired, from MUZZLE_DISTANCE away, through a ProjectileSystem, until
## the column splits or the time and the shots allowed both run out. Returns
## {"hits": shots fired, "seconds": physics seconds from the first shot to the
## split, "split": whether it split} and what _cut_layer gives.
func _cut_by_fire(column: PieceType, weapon: ModuleType) -> Dictionary:
	var interval := weapon.fire_interval
	var blast: Reaction = null
	if weapon.blast_share > 0.0:
		blast = Reaction.new()
		blast.blast_radius = weapon.blast_radius
		blast.blast_damage = weapon.damage * weapon.blast_share
		blast.blast_push = weapon.blast_push
	await _physics_frames(1)
	var staged := _column_with_slab(column)
	var world: Node3D = staged["world"]
	var piece: BuildingPiece = staged["piece"]
	var projectiles := ProjectileSystem.new()
	world.add_child(projectiles)
	projectiles.reactor = Reactor.new()
	world.add_child(projectiles.reactor)
	projectiles.reactor.watch_building(staged["building"])
	var direction: Vector3 = _aim_of(piece)["direction"]
	var split := [-1]
	(staged["building"] as Building).piece_split.connect(func(_piece: BuildingPiece, _parts: Array[BuildingPiece]) -> void:
		if split[0] < 0:
			split[0] = Engine.get_physics_frames())
	var shots := 0
	var start := Engine.get_physics_frames()
	var next := 0.0
	var ticks := 0
	var limit := maxf(CUT_SECONDS, (CUT_HITS + 1) * interval) * Engine.physics_ticks_per_second
	while split[0] < 0 and ticks < limit:
		var now := float(ticks) / Engine.physics_ticks_per_second
		if now >= next - TOLERANCE:
			var face := _shot_target(piece)
			projectiles.spawn(face - direction * MUZZLE_DISTANCE, direction * weapon.projectile_speed, Layers.WORLD,
				weapon.damage * (1.0 - weapon.blast_share), blast)
			shots += 1
			next += interval
		await physics_frame
		ticks += 1
	var result := {"hits": shots, "seconds": float(split[0] - start) / Engine.physics_ticks_per_second if split[0] >= 0 else INF,
		"split": split[0] >= 0}
	result.merge(_cut_layer(piece, column))
	world.free()
	return result


## Deals the vehicle's ram blow through take_hit at the middle of a column's
## face (_aim_of), every RamRule.COOLDOWN, until it splits or CUT_HITS blows are dealt.
## Returns what _cut_by_fire does.
func _cut_by_ram(column: PieceType, blow: float) -> Dictionary:
	await _physics_frames(1)
	var staged := _column_with_slab(column)
	var world: Node3D = staged["world"]
	var piece: BuildingPiece = staged["piece"]
	var direction: Vector3 = _aim_of(piece)["direction"]
	var splits := _record_splits(staged["building"])
	var blows := 0
	var start := Engine.get_physics_frames()
	var at := start
	while splits.is_empty() and blows < CUT_HITS:
		piece.take_hit(blow, _aim_of(piece)["face"], direction * RAM_SPEED)
		blows += 1
		at = Engine.get_physics_frames()
		if not splits.is_empty():
			break
		await _physics_frames(int(RamRule.COOLDOWN * Engine.physics_ticks_per_second))
	var result := {"hits": blows, "seconds": float(at - start) / Engine.physics_ticks_per_second if not splits.is_empty() else INF,
		"split": not splits.is_empty()}
	result.merge(_cut_layer(piece, column))
	world.free()
	return result


## Prints and checks one weapon's cut of one column beside D11.
func _report_cut(weapon: StringName, column: PieceType, cut: Dictionary, damage: float, interval: float, unit: String) -> void:
	var health: float = cut["health"]
	var least := ceili(health / damage) if health > 0.0 else 0
	var hits: int = cut["hits"]
	var fire := (hits - 1) * interval
	var within: bool = cut["split"] and (hits <= CUT_HITS or (unit == "shot" and cut["seconds"] <= CUT_SECONDS))
	var bound: String = (D11_BOUNDS.get(weapon, {}) as Dictionary).get(column.id, "not in D11")
	_expect(within,
		"%s on %s: split after %d %s%s, %.2f s of %s (%.2f s from the first to the split; layer %d cut whole); the layer aimed at, %d, has %.0f of health as built, for which D11's formula gives %d %s%s, %.2f s; D11's lower bound %s; its band %s"
			% [weapon, column.id, hits, unit, "" if hits == 1 else "s", fire, "fire" if unit == "shot" else "blows", cut["seconds"],
				cut["layer"], cut["aimed"], health, least, unit, "" if least == 1 else "s", (least - 1) * interval, bound,
				D11_BANDS.get(weapon, "none yet")]
			if cut["split"] else
			"%s on %s: no split after %d %s%s (%.2f s); D11's band %s" % [weapon, column.id, hits, unit, "" if hits == 1 else "s", fire,
				D11_BANDS.get(weapon, "none yet")])


## The layer of a column's cells its weapon aims at (_aim_of), with the
## health of that layer's cubes as built (D11's H), and the lowest layer with
## no cube left standing, or -1 when no layer is cut whole.
func _cut_layer(piece: BuildingPiece, column: PieceType) -> Dictionary:
	var aimed: int = _aim_of(piece)["aimed"]
	var health := 0.0
	var layers := {}
	for cell in column.cube_cells():
		if cell.y == aimed:
			health += column.cube_max_health(cell)
		layers[cell.y] = layers.get(cell.y, true) and not piece.cubes.is_standing(cell)
	var cut := -1
	for y: int in layers:
		if layers[y] and (cut < 0 or y < cut):
			cut = y
	return {"aimed": aimed, "health": health, "layer": cut}


## A column on the floor with a floor slab centred on its top, in a world of
## its own: {"world", "building", "piece", "slab"}.
func _column_with_slab(column: PieceType) -> Dictionary:
	var world := _world()
	var building := _building(world)
	var piece := building.add_piece(column, "Column", Vector3(0.0, column.size.y / 2.0, 0.0), column.size)
	var slab := building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, column.size.y + FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size)
	return {"world": world, "building": building, "piece": piece, "slab": slab}


## Where a weapon aims at a column: along its thinner axis, -x for a column
## thinner in x, else -z, at the layer of cells holding the column's middle.
## {"direction", "aimed": that layer, "face": the middle of the column's face
## at the middle of that layer, "fallback": the point on the face in front of
## the standing cube of that layer nearest the column's middle, first in
## cube_cells order among the nearest, or "face" with none}.
func _aim_of(piece: BuildingPiece) -> Dictionary:
	var size := piece.type.size
	var direction := Vector3.LEFT if piece.size.x < piece.size.z else Vector3.FORWARD
	var aimed := PieceType.cell_at(Vector3.ZERO, size).y
	var middle := Vector3(0.0, PieceType.cell_center(Vector3i(0, aimed, 0), size).y, 0.0)
	var nearest := middle
	var best := INF
	for cell in piece.cubes.standing_cells():
		var centre := PieceType.cell_center(cell, size)
		var away := Vector2(centre.x, centre.z).length()
		if cell.y == aimed and away < best - TOLERANCE:
			best = away
			nearest = centre
	var depth := absf(direction.x) * piece.size.x + absf(direction.z) * piece.size.z
	var to_face := func(local: Vector3) -> Vector3:
		var point := piece.to_global(local)
		return point - direction * (depth / 2.0 + (point - piece.global_position).dot(direction))
	return {"direction": direction, "aimed": aimed, "face": to_face.call(middle), "fallback": to_face.call(nearest)}


## Where the next shot at a column is fired at: the middle of its face while
## a shot there would still meet the column, else the fallback of _aim_of, as
## focused fire stays on the column rather than on the line a hole has
## opened through it.
func _shot_target(piece: BuildingPiece) -> Vector3:
	var aim := _aim_of(piece)
	var direction: Vector3 = aim["direction"]
	var face: Vector3 = aim["face"]
	var query := PhysicsRayQueryParameters3D.create(face - direction * MUZZLE_DISTANCE, face + direction * piece.size.length(), Layers.WORLD)
	if _fixed_aim:
		return face
	var hit := piece.get_world_3d().direct_space_state.intersect_ray(query)
	return face if not hit.is_empty() and hit["collider"] == piece else aim["fallback"]


## A concrete_pillar copy on the floor with a floor_slab copy centred on it,
## both of HARD cube health, its fifth layer of cells destroyed in one batch:
## {"world", "building", "pillar", "splits" (see _record_splits), "fell": the
## names of the bodies that fell, "bodies": those bodies, "part_names": the
## names of the parts at the split}.
func _cut_column() -> Dictionary:
	var pillar_type: PieceType = CONCRETE_PILLAR.duplicate()
	pillar_type.cube_health = HARD
	var slab_type: PieceType = FLOOR_SLAB.duplicate()
	slab_type.cube_health = HARD
	var world := _world()
	var building := _building(world)
	var pillar := building.add_piece(pillar_type, "Pillar", Vector3(0.0, pillar_type.size.y / 2.0, 0.0), pillar_type.size)
	building.add_piece(slab_type, "Slab", Vector3(0.0, pillar_type.size.y + slab_type.size.y / 2.0, 0.0), slab_type.size)
	var splits := _record_splits(building)
	var part_names: Array[String] = []
	building.piece_split.connect(func(_piece: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		for part in parts:
			part_names.append(String(part.name)))
	var fell: Array[String] = []
	var bodies: Array[FallingPiece] = []
	building.pieces_fell.connect(func(falling: Array[FallingPiece]) -> void:
		for body in falling:
			fell.append(String(body.name))
			bodies.append(body))
	Building.batch(func() -> void:
		for cell in pillar_type.cube_cells():
			if cell.y == 4:
				pillar.damage_cell(cell, INF))
	return {"world": world, "building": building, "pillar": pillar, "splits": splits, "fell": fell, "bodies": bodies,
		"part_names": part_names}


## Records each piece_split of a building as [piece, parts, the standing
## cells of each part, the name of each part, whether each part's box as
## made (built_box) is its box], read when the signal comes (a part that
## falls after is renamed, see FallingPiece.replace).
func _record_splits(building: Building) -> Array:
	var splits := []
	building.piece_split.connect(func(piece: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		splits.append([piece, parts, parts.map(func(part: BuildingPiece) -> Array[Vector3i]: return part.cubes.standing_cells()),
			parts.map(func(part: BuildingPiece) -> String: return String(part.name)),
			parts.map(func(part: BuildingPiece) -> bool: return part.built_box().is_equal_approx(part.box()))]))
	return splits


## Every kit type: the types in data/structures/ with a cube model.
func _kit_types() -> Array[PieceType]:
	var types: Array[PieceType] = []
	for file in DirAccess.get_files_at("res://data/structures"):
		if file.ends_with(".tres"):
			var type := load("res://data/structures/%s" % file) as PieceType
			if type and type.cube_model:
				types.append(type)
	return types


## The box round the meshes of a view's cubes at cells, in the piece's space.
func _bounds_of(view: PieceView, cells: Array[Vector3i]) -> AABB:
	var box := AABB()
	for i in cells.size():
		var cube := view.cube_transform(cells[i]) * view.cube_mesh(cells[i]).get_aabb()
		box = cube if i == 0 else box.merge(cube)
	return box


## How many triangles a mesh draws, over its surfaces.
func _triangles_of(mesh: ArrayMesh) -> int:
	var count := 0
	for i in mesh.get_surface_count():
		count += (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## How many triangles a type's shared surfaces draw for the cubes at cells.
func _shared_triangles(type: PieceType, cells: Array[Vector3i]) -> int:
	var count := 0
	for surface in (PieceView._shared_by_type[type] as PieceView.Shared).surfaces:
		for cell in cells:
			if surface.cube_indices.has(cell):
				count += (surface.cube_indices[cell] as PackedInt32Array).size() / 3
	return count


## A bare world in the tree: a 100 x 1 x 100 m floor, its top at y = 0.
func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = Layers.WORLD
	floor_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	return world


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
