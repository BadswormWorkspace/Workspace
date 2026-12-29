extends SceneTree

## Cube structures 1a, task 4: the ground as 0.5 m cubes. A GroundGrid stores
## the ground as what it was built as plus the cells removed, and draws and
## collides it in chunks: a chunk never dug is its flat layers (a few
## rectangles and one box), a dug chunk draws only the faces between a solid
## cell and an empty one and collides as the boxes that cover its solid cells.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_ground_grid.gd
## Prints one line per check and exits with code 0 only when all pass.

const CHUNK := GroundGrid.CHUNK
const CELL := GroundGrid.CELL
const DEPTH := GroundGrid.DEPTH
## The grid of most checks has two chunks along each side.
const SIDE := CHUNK * 2
## A chunk's side, and the grid's depth, in metres.
const SPAN := CHUNK * CELL
const DEEP := DEPTH * CELL
## How far two areas, in square metres, may differ.
const TOLERANCE := 1e-3
## How far a normal read back from a mesh, which keeps them compressed, may be
## from the one it was given.
const NORMAL_TOLERANCE := 0.01
## A column of the huge grid is street (asphalt) at the start of every
## BLOCK columns, and lot (concrete) after, as the proving city lays it.
const BLOCK := 104
const STREET := 24
const HUGE := 2000
## Where the top of the grid of the T-junction check turns from concrete to
## asphalt, inside its first chunk.
const MATERIAL_EDGE := 20
## The places on the 0.25 m lattice every vertex of the ground lies on (a
## face's corners and steps on the 0.5 m grid, its centre half a cell between).
const LATTICE := 4.0

var _failures := 0
var _rebuilt: Array[Vector2i] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ground := _grid(Vector2i(SIDE, SIDE), _concrete_then_asphalt)
	ground.chunk_rebuilt.connect(func(chunk: Vector2i) -> void: _rebuilt.append(chunk))
	_check_a_new_grid_is_solid_through_and_through(ground)
	_check_points_and_cells_find_each_other(ground)
	await _check_a_chunk_never_dug_is_its_flat_layers(ground)
	await _check_removing_a_top_cell(ground)
	await _check_removing_a_cell_on_a_border(ground)
	_check_cells_that_cannot_be_removed(ground)
	await _check_digging_a_column_down_to_the_bed(ground)
	_check_the_colliders_cover_the_solid_cells_exactly(ground)
	ground.free()
	_check_runs_of_a_material_are_drawn_as_rectangles()
	_check_faces_meet_vertex_to_vertex()
	_check_a_grid_in_a_moved_node_is_read_in_the_world()
	await _check_removing_cells_on_the_other_borders()
	_check_top_materials_are_checked()
	await _check_a_huge_grid()

	print("ground grid: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_a_new_grid_is_solid_through_and_through(ground: GroundGrid) -> void:
	var wrong := 0
	for x in SIDE:
		for z in SIDE:
			for y in range(-DEPTH, 0):
				var cell := Vector3i(x, y, z)
				var wanted := &"dirt"
				if y == -1:
					wanted = &"concrete" if x < CHUNK else &"asphalt"
				if not ground.is_solid(cell) or ground.material_at(cell) != wanted:
					wrong += 1
	_expect(wrong == 0, "every cell of every layer of the %d x %d grid is solid, its top follows the callable (concrete where x < %d, asphalt elsewhere) and the layers below are dirt (%d wrong)" % [SIDE, SIDE, CHUNK, wrong])
	_expect(ground.removed_count() == 0, "no cell is removed")
	_expect(ground.chunk_count() == 4, "the %d x %d grid is drawn in 4 chunks of %d x %d columns (%d)" % [SIDE, SIDE, CHUNK, CHUNK, ground.chunk_count()])

	var outside: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(5, -DEPTH - 1, 5), Vector3i(-1, -1, 5),
		Vector3i(SIDE, -1, 5), Vector3i(5, -1, -1), Vector3i(5, -1, SIDE)]
	_expect(outside.all(func(cell: Vector3i) -> bool: return not ground.is_solid(cell) and ground.material_at(cell) == &""),
		"above the top layer, in the bed and beyond the grid's sides a cell is not solid and has no material")


func _check_points_and_cells_find_each_other(ground: GroundGrid) -> void:
	_expect(ground.cell_at(Vector3(0.25, -0.25, 0.25)) == Vector3i(0, -1, 0)
		and ground.cell_at(Vector3(5.6, -2.9, 3.1)) == Vector3i(11, -6, 6)
		and ground.cell_at(Vector3(-0.1, 0.1, -0.1)) == Vector3i(-1, 0, -1),
		"a point is in the cell that spans it: y * %.1f to (y + 1) * %.1f, and a point before the grid's corner is in a cell with negative numbers" % [CELL, CELL])
	_expect(ground.chunk_of(Vector3i(CHUNK - 1, -1, 10)) == Vector2i(0, 0) and ground.chunk_of(Vector3i(CHUNK, -1, 10)) == Vector2i(1, 0)
		and ground.chunk_of(Vector3i(0, -6, SIDE - 1)) == Vector2i(0, 1) and ground.chunk_of(Vector3i(-1, -1, -1)) == Vector2i(-1, -1),
		"a cell's chunk is its columns divided by %d, rounding down" % CHUNK)


func _check_a_chunk_never_dug_is_its_flat_layers(ground: GroundGrid) -> void:
	var body := _chunk_body(ground, Vector2i(0, 0))
	var boxes := _boxes_of(body)
	_expect(boxes.size() == 1 and boxes[0].is_equal_approx(AABB(Vector3(0.0, -DEEP, 0.0), Vector3(SPAN, DEEP, SPAN))),
		"a chunk never dug collides as one box, its whole footprint and depth (%s)" % [boxes])
	_expect(body.collision_layer == Layers.WORLD and body.collision_mask == 0, "its body is on the world's layer and looks for nothing")
	var mesh := _mesh_of(body)
	var flat_area := SPAN * SPAN + 2.0 * SPAN * DEEP
	var flat_triangles := _fan(CHUNK, CHUNK) + 2 * (_fan(CHUNK, 1) + _fan(CHUNK, DEPTH - 1))
	_expect(_triangles_of(mesh).size() == flat_triangles and absf(_area_of(mesh) - flat_area) < TOLERANCE,
		"and draws its top as one rectangle and each of its two sides on the grid's edge as two, a triangle for each 0.5 m step round each (%d of %d), of their area (%.2f m2)" % [_triangles_of(mesh).size(), flat_triangles, _area_of(mesh)])
	var materials := _materials_of(mesh)
	_expect(materials.size() == 2 and materials.has(Look.material(&"concrete")) and materials.has(Look.material(&"dirt")),
		"with Look's own concrete for the top and dirt for the sides")
	var inner := _materials_of(_mesh_of(_chunk_body(ground, Vector2i(1, 1))))
	_expect(inner.size() == 2 and inner.has(Look.material(&"asphalt")) and inner.has(Look.material(&"dirt")),
		"a chunk of asphalt draws asphalt and dirt")

	var bed := ground.get_node("Bed") as StaticBody3D
	var bed_boxes := _boxes_of(bed)
	_expect(bed_boxes.size() == 1 and is_equal_approx(bed_boxes[0].end.y, -DEEP) and bed_boxes[0].size.y > 0.0
		and is_equal_approx(bed_boxes[0].position.x, 0.0) and is_equal_approx(bed_boxes[0].size.x, SIDE * CELL)
		and is_equal_approx(bed_boxes[0].position.z, 0.0) and is_equal_approx(bed_boxes[0].size.z, SIDE * CELL)
		and bed.collision_layer == Layers.WORLD and bed.collision_mask == 0,
		"the bed under the layers is one world box as wide as the grid, with its top at y = %.1f" % -DEEP)

	await _physics_frames(2)
	_expect(is_equal_approx(_top_at(ground, 5, 5), 0.0) and is_equal_approx(_top_at(ground, SIDE - 5, SIDE - 5), 0.0),
		"a ray straight down hits the ground at y = 0")


func _check_removing_a_top_cell(ground: GroundGrid) -> void:
	var middle := CHUNK + floori(CHUNK / 4.0)
	var cell := Vector3i(middle, -1, middle)
	var drawn_before := _area_of(_mesh_of(_chunk_body(ground, Vector2i(1, 1))))
	_rebuilt.clear()
	var removed := ground.remove_cell(cell)
	_expect(removed and not ground.is_solid(cell) and ground.material_at(cell) == &"" and ground.removed_count() == 1
		and ground.is_solid(cell + Vector3i.DOWN) and ground.is_solid(cell + Vector3i.RIGHT),
		"removing the top cell at %s leaves it empty, counts it, and leaves the cells round it solid" % [cell])
	_expect(_rebuilt.size() == 1 and _rebuilt[0] == Vector2i(1, 1),
		"it rebuilt its chunk, and no other, before the call returned (%s)" % [_rebuilt])

	var drawn_after := _area_of(_mesh_of(_chunk_body(ground, Vector2i(1, 1))))
	_expect(absf(drawn_after - drawn_before - 4.0 * CELL * CELL) < TOLERANCE,
		"the hole draws its floor in place of its top and four walls, %.2f m2 more" % (drawn_after - drawn_before))
	_expect(_faces_are_between_solid_and_empty(ground, Vector2i(SIDE, SIDE), Vector2i(1, 1)), "and every face its chunk draws is between a solid cell and an empty one")

	await _physics_frames(2)
	_expect(is_equal_approx(_top_at(ground, middle, middle), -CELL), "a ray straight down through its centre hits at y = %.1f" % -CELL)
	_expect(is_equal_approx(_top_at(ground, middle + 1, middle), 0.0) and is_equal_approx(_top_at(ground, middle, middle - 1), 0.0),
		"and the cells beside it still hit at y = 0")


func _check_removing_a_cell_on_a_border(ground: GroundGrid) -> void:
	var border := Vector3i(CHUNK - 1, -1, 10)
	var area_west := _area_of(_mesh_of(_chunk_body(ground, Vector2i(0, 0))))
	var area_east := _area_of(_mesh_of(_chunk_body(ground, Vector2i(1, 0))))
	_rebuilt.clear()
	_expect(ground.remove_cell(border) and ground.removed_count() == 2, "removing the top cell at %s, on the border of two chunks, works" % [border])
	var sorted := _rebuilt.duplicate()
	sorted.sort()
	_expect(sorted.size() == 2 and sorted[0] == Vector2i(0, 0) and sorted[1] == Vector2i(1, 0),
		"chunk_rebuilt fired once for each of chunks (0, 0) and (1, 0), and for no other (%s)" % [_rebuilt])

	var east := _chunk_body(ground, Vector2i(1, 0))
	_expect(absf(_area_of(_mesh_of(east)) - area_east - CELL * CELL) < TOLERANCE,
		"the chunk beside draws the wall of the cell that faces the hole, which is in the other chunk")
	_expect(absf(_area_of(_mesh_of(_chunk_body(ground, Vector2i(0, 0)))) - area_west - 3.0 * CELL * CELL) < TOLERANCE,
		"the chunk of the hole draws its floor and the three walls of its own cells")
	_expect(_faces_are_between_solid_and_empty(ground, Vector2i(SIDE, SIDE), Vector2i(0, 0)) and _faces_are_between_solid_and_empty(ground, Vector2i(SIDE, SIDE), Vector2i(1, 0)),
		"and every face of both is between a solid cell and an empty one")
	_expect(_boxes_of(east).size() == 1, "the chunk beside still collides as one box, as none of its cells is gone")
	var shadows := (east.get_node("Mesh") as MeshInstance3D).cast_shadow
	var untouched := (_chunk_body(ground, Vector2i(0, 1)).get_node("Mesh") as MeshInstance3D).cast_shadow
	_expect(shadows == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and untouched == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"the wall it draws facing the hole casts shadows, though none of its own cells is gone, and a chunk never dug nor beside a hole casts none")

	await _physics_frames(2)
	_expect(is_equal_approx(_top_at(ground, CHUNK - 1, 10), -CELL) and is_equal_approx(_top_at(ground, CHUNK, 10), 0.0),
		"a ray hits at y = %.1f through the cell on the border, and at y = 0 through the one beside it" % -CELL)

	_rebuilt.clear()
	ground.remove_cell(Vector3i(CHUNK - 1, -2, 10))
	ground.remove_cell(Vector3i(5, -1, 5))
	var chunks := _rebuilt.duplicate()
	chunks.sort()
	_expect(chunks.size() == 3 and chunks[0] == Vector2i(0, 0) and chunks[1] == Vector2i(0, 0) and chunks[2] == Vector2i(1, 0),
		"a cell on a border rebuilds the chunk beside it each time it goes, and one inside a chunk rebuilds only its chunk (%s)" % [_rebuilt])


func _check_cells_that_cannot_be_removed(ground: GroundGrid) -> void:
	var count := ground.removed_count()
	_rebuilt.clear()
	var again := Vector3i(CHUNK - 1, -1, 10)
	_expect(not ground.remove_cell(again), "removing the same cell again returns false")
	_expect(not ground.remove_cell(Vector3i(5, -DEPTH - 1, 5)), "so does a cell in the bed, at y = %d" % (-DEPTH - 1))
	_expect(not ground.remove_cell(Vector3i(5, 0, 5)) and not ground.remove_cell(Vector3i(-1, -1, 5)) and not ground.remove_cell(Vector3i(5, -1, SIDE)),
		"and a cell above the ground or beyond its sides")
	_expect(ground.removed_count() == count and _rebuilt.is_empty(), "none of them counts, nor rebuilds a chunk")


func _check_digging_a_column_down_to_the_bed(ground: GroundGrid) -> void:
	var removed := true
	for y in range(-1, -DEPTH - 1, -1):
		removed = ground.remove_cell(Vector3i(20, y, 20)) and removed
	_expect(removed and not ground.remove_cell(Vector3i(20, -DEPTH - 1, 20)), "every layer of a column can be removed, and the bed under it cannot")
	_expect(_faces_are_between_solid_and_empty(ground, Vector2i(SIDE, SIDE), Vector2i(0, 0)), "the chunk draws the bed's top at the bottom of the hole and walls on every layer")
	await _physics_frames(2)
	_expect(is_equal_approx(_top_at(ground, 20, 20), -DEEP), "a ray down the column hits the bed at y = %.1f" % -DEEP)


func _check_the_colliders_cover_the_solid_cells_exactly(ground: GroundGrid) -> void:
	var misplaced := 0
	for chunk_x in 2:
		for chunk_z in 2:
			var boxes := _boxes_of(_chunk_body(ground, Vector2i(chunk_x, chunk_z)))
			for x in range(chunk_x * CHUNK, (chunk_x + 1) * CHUNK):
				for z in range(chunk_z * CHUNK, (chunk_z + 1) * CHUNK):
					for y in range(-DEPTH, 0):
						var cell := Vector3i(x, y, z)
						var centre := (Vector3(cell) + Vector3.ONE * 0.5) * CELL
						var inside := 0
						for box in boxes:
							if box.has_point(centre):
								inside += 1
						if inside != (1 if ground.is_solid(cell) else 0):
							misplaced += 1
	_expect(misplaced == 0, "after the digging, the centre of each solid cell is in exactly one collider of its chunk and the centre of each removed cell in none (%d misplaced)" % misplaced)


func _check_runs_of_a_material_are_drawn_as_rectangles() -> void:
	var ground := _grid(Vector2i(10, 6), func(x: int, _z: int) -> StringName: return &"concrete" if x < 3 else &"asphalt")
	var body := _chunk_body(ground, Vector2i(0, 0))
	var mesh := _mesh_of(body)
	var concrete := Look.material(&"concrete")
	var asphalt := Look.material(&"asphalt")
	_expect(is_equal_approx(_area_of(mesh, concrete, Vector3.UP), 3.0 * 6.0 * CELL * CELL)
		and is_equal_approx(_area_of(mesh, asphalt, Vector3.UP), 7.0 * 6.0 * CELL * CELL),
		"on a grid narrower than a chunk, the top is drawn in the materials the callable gives, concrete over 3 columns and asphalt over 7")
	var triangles := _fan(3, 6) + _fan(7, 6) + 2 * (_fan(6, 1) + _fan(6, DEPTH - 1)) + 2 * (_fan(3, 1) + _fan(7, 1) + _fan(10, DEPTH - 1))
	_expect(_triangles_of(mesh).size() == triangles and absf(_area_of(mesh) - (10.0 * 6.0 * CELL * CELL + 2.0 * (10.0 + 6.0) * CELL * DEEP)) < TOLERANCE,
		"as two rectangles, with a rectangle for each run of a material on its four sides, a triangle for each 0.5 m step round each (%d of %d)" % [_triangles_of(mesh).size(), triangles])
	_expect(_faces_are_between_solid_and_empty(ground, Vector2i(10, 6), Vector2i(0, 0)), "all of them between a solid cell and an empty one")
	var boxes := _boxes_of(body)
	_expect(boxes.size() == 1 and boxes[0].is_equal_approx(AABB(Vector3(0.0, -DEEP, 0.0), Vector3(10.0 * CELL, DEEP, 6.0 * CELL))),
		"and it collides as one box as wide as the grid")
	_expect(ground.is_solid(Vector3i(9, -DEPTH, 5)) and not ground.is_solid(Vector3i(10, -1, 0)) and not ground.is_solid(Vector3i(0, -1, 6)),
		"the cells at its far corner are solid and the ones past it are not")
	ground.free()


## The final review's T-junctions: where a corner of one face lay inside an
## edge of another (one rectangle's corner on the side of a larger one, at a
## material's edge, round a hole, across a chunk's border), the rasteriser left
## pixel holes along the edge, which the outline pass drew as dark dots.
func _check_faces_meet_vertex_to_vertex() -> void:
	var ground := _grid(Vector2i(SIDE, SIDE), func(x: int, _z: int) -> StringName: return &"concrete" if x < MATERIAL_EDGE else &"asphalt")
	var flat := _t_junctions(ground)
	_expect(flat == 0, "a grid never dug, its top concrete then asphalt inside a chunk, has no vertex inside another face's edge (%d)" % flat)
	var cells: Array[Vector3i] = [Vector3i(10, -1, 10), Vector3i(10, -2, 10), Vector3i(12, -1, 11),
		Vector3i(MATERIAL_EDGE - 1, -1, 40), Vector3i(MATERIAL_EDGE, -1, 44), Vector3i(MATERIAL_EDGE, -2, 44),
		Vector3i(CHUNK - 1, -1, 20), Vector3i(CHUNK, -1, 52), Vector3i(40, -1, CHUNK - 1), Vector3i(0, -1, 30), Vector3i(SIDE - 1, -3, SIDE - 1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 12:
		cells.append(Vector3i(rng.randi_range(0, SIDE - 1), -1, rng.randi_range(0, SIDE - 1)))
	for cell in cells:
		ground.remove_cell(cell)
	var dug := _t_junctions(ground)
	_expect(dug == 0, "nor after %d cells are removed, in a chunk, at the material's edge, on chunks' borders, on the grid's edge and below the top (%d)" % [ground.removed_count(), dug])
	ground.free()


func _check_a_grid_in_a_moved_node_is_read_in_the_world() -> void:
	var ground := _grid(Vector2i(4, 4), _concrete_then_asphalt, Vector3(10.0, 0.0, -20.0))
	_expect(ground.cell_at(Vector3(10.25, -0.25, -19.75)) == Vector3i(0, -1, 0) and ground.cell_at(Vector3(11.9, -2.9, -18.1)) == Vector3i(3, -6, 3),
		"a grid whose node is moved reads a point of the world: cell_at takes the node's place into account")
	ground.free()
	var outside := GroundGrid.new()
	outside.position = Vector3(10.0, 0.0, -20.0)
	_expect(outside.cell_at(Vector3(10.25, -0.25, -19.75)) == Vector3i(0, -1, 0), "and so does one outside the tree, in its parent's space")
	outside.free()


## The other borders of a chunk than its +x one: the -x and -z sides, the +z
## side, and a corner, where a cell is on the border of three chunks but the
## one across the corner shares no face with it.
func _check_removing_cells_on_the_other_borders() -> void:
	var ground := _grid(Vector2i(SIDE, SIDE), _concrete_then_asphalt)
	ground.chunk_rebuilt.connect(func(chunk: Vector2i) -> void: _rebuilt.append(chunk))
	var cases := [
		[Vector3i(CHUNK, -1, 10), [Vector2i(0, 0), Vector2i(1, 0)], "on the -x side of chunk (1, 0)"],
		[Vector3i(10, -1, CHUNK - 1), [Vector2i(0, 0), Vector2i(0, 1)], "on the +z side of chunk (0, 0)"],
		[Vector3i(10, -1, CHUNK), [Vector2i(0, 0), Vector2i(0, 1)], "on the -z side of chunk (0, 1)"],
		[Vector3i(CHUNK - 1, -1, CHUNK - 1), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)], "at the corner of chunk (0, 0)"],
		[Vector3i(CHUNK, -1, CHUNK), [Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)], "at the corner of chunk (1, 1)"],
	]
	for case: Array in cases:
		_rebuilt.clear()
		var removed := ground.remove_cell(case[0])
		var sorted := _rebuilt.duplicate()
		sorted.sort()
		_expect(removed and sorted == case[1], "removing the top cell %s, %s, rebuilds %s (%s)" % [case[0], case[2], case[1], sorted])
	var right := true
	for chunk: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		right = right and _faces_are_between_solid_and_empty(ground, Vector2i(SIDE, SIDE), chunk)
	_expect(right, "and every face of the four chunks is between a solid cell and an empty one")
	await _physics_frames(2)
	_expect(is_equal_approx(_top_at(ground, CHUNK, CHUNK), -CELL) and is_equal_approx(_top_at(ground, CHUNK + 1, CHUNK), 0.0),
		"a ray hits at y = %.1f through the corner cell, and at y = 0 through the one beside it" % -CELL)
	ground.free()


## A top material that is not one Look draws is reported; the grid's own are not.
func _check_top_materials_are_checked() -> void:
	_expect(GroundGrid.top_problem(&"asphalt") == "" and GroundGrid.top_problem(&"concrete") == "",
		"asphalt and concrete are top materials the ground draws")
	_expect(GroundGrid.top_problem(&"lava") != "", "a top material Look does not have is reported (%s)" % GroundGrid.top_problem(&"lava"))


func _check_a_huge_grid() -> void:
	var started := Time.get_ticks_usec()
	var ground := _grid(Vector2i(HUGE, HUGE), _blocks)
	var setup_ms := (Time.get_ticks_usec() - started) / 1000.0
	_expect(ground.removed_count() == 0 and ground.is_solid(Vector3i(HUGE - 1, -DEPTH, HUGE - 1)) and not ground.is_solid(Vector3i(HUGE, -1, 0))
		and ground.material_at(Vector3i(0, -1, 0)) == &"asphalt" and ground.material_at(Vector3i(STREET, -1, STREET)) == &"concrete"
		and ground.material_at(Vector3i(STREET, -2, STREET)) == &"dirt",
		"a %d x %d grid sets up with no cell removed, and reads its far corner and its blocks (%.0f ms)" % [HUGE, HUGE, setup_ms])

	var at := Vector3i(1000, -1, 1000)
	var rebuilt: Array[Vector2i] = []
	ground.chunk_rebuilt.connect(func(chunk: Vector2i) -> void: rebuilt.append(chunk))
	started = Time.get_ticks_usec()
	var removed := ground.remove_cell(at)
	var dig_ms := (Time.get_ticks_usec() - started) / 1000.0
	_expect(removed and ground.removed_count() == 1 and rebuilt.size() == 1 and rebuilt[0] == ground.chunk_of(at),
		"and removing a cell of it rebuilds its chunk, and only that (%.1f ms)" % dig_ms)
	ground.free()


## A grid in the tree, set up, at a place.
func _grid(columns: Vector2i, top_material: Callable, at := Vector3.ZERO) -> GroundGrid:
	var ground := GroundGrid.new()
	ground.position = at
	root.add_child(ground)
	ground.setup(columns, top_material)
	return ground


## How many triangles a rectangle of cells, width by height, is drawn as: a
## fan with a triangle for each 0.5 m step round its edge.
func _fan(width: int, height: int) -> int:
	return 2 * (width + height)


## How many times a vertex of a chunk's mesh lies strictly inside the edge of
## a triangle of the ground, in its own chunk or another. Every vertex is on
## the 0.25 m lattice, so the points to look at along an edge are the lattice's.
func _t_junctions(ground: GroundGrid) -> int:
	var vertices := {}
	var edges: Array[Vector3i] = []
	for body in ground.get_children():
		if not body.has_node("Mesh"):
			continue
		var mesh := _mesh_of(body as StaticBody3D)
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keys: Array[Vector3i] = []
			for point in points:
				var key := Vector3i((point * LATTICE).round())
				keys.append(key)
				vertices[key] = true
			for i in range(0, indices.size(), 3):
				for corner in 3:
					edges.append(keys[indices[i + corner]])
					edges.append(keys[indices[i + (corner + 1) % 3]])
	var found := 0
	for i in range(0, edges.size(), 2):
		var step := edges[i + 1] - edges[i]
		var steps := _gcd(absi(step.x), _gcd(absi(step.y), absi(step.z)))
		for k in range(1, steps):
			if vertices.has(edges[i] + step / steps * k):
				found += 1
	return found


func _gcd(a: int, b: int) -> int:
	while b != 0:
		var r := a % b
		a = b
		b = r
	return a


func _concrete_then_asphalt(x: int, _z: int) -> StringName:
	return &"concrete" if x < CHUNK else &"asphalt"


## Streets along x and z, the blocks between them concrete.
func _blocks(x: int, z: int) -> StringName:
	return &"asphalt" if x % BLOCK < STREET or z % BLOCK < STREET else &"concrete"


func _chunk_body(ground: GroundGrid, chunk: Vector2i) -> StaticBody3D:
	return ground.get_node("Chunk_%d_%d" % [chunk.x, chunk.y]) as StaticBody3D


func _mesh_of(body: StaticBody3D) -> ArrayMesh:
	return (body.get_node("Mesh") as MeshInstance3D).mesh as ArrayMesh


## The boxes of a body's colliders, in the grid's space.
func _boxes_of(body: StaticBody3D) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for child in body.get_children():
		if child is CollisionShape3D:
			var size := ((child as CollisionShape3D).shape as BoxShape3D).size
			boxes.append(AABB((child as CollisionShape3D).position - size / 2.0, size))
	return boxes


func _materials_of(mesh: ArrayMesh) -> Array[Material]:
	var materials: Array[Material] = []
	for surface in mesh.get_surface_count():
		materials.append(mesh.surface_get_material(surface))
	return materials


## The height at which a ray straight down through the centre of a column
## hits the world, NAN where it hits nothing.
func _top_at(ground: GroundGrid, x: int, z: int) -> float:
	var from := ground.to_global(Vector3((x + 0.5) * CELL, 2.0, (z + 0.5) * CELL))
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 10.0, Layers.WORLD)
	var hit := root.get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else NAN


## Every triangle of a mesh, or of the surfaces that draw with a material, as
## its three corners and then its normal.
func _triangles_of(mesh: ArrayMesh, material: Material = null) -> Array[PackedVector3Array]:
	var triangles: Array[PackedVector3Array] = []
	for surface in mesh.get_surface_count():
		if material and mesh.surface_get_material(surface) != material:
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, indices.size(), 3):
			triangles.append(PackedVector3Array([vertices[indices[i]], vertices[indices[i + 1]], vertices[indices[i + 2]], normals[indices[i]]]))
	return triangles


## The area of the triangles of a mesh, or of those of the surfaces of a
## material, or of those among them with a normal.
func _area_of(mesh: ArrayMesh, material: Material = null, normal := Vector3.ZERO) -> float:
	var area := 0.0
	for triangle in _triangles_of(mesh, material):
		if normal == Vector3.ZERO or triangle[3].distance_to(normal) < NORMAL_TOLERANCE:
			area += 0.5 * (triangle[1] - triangle[0]).cross(triangle[2] - triangle[0]).length()
	return area


## Whether the mesh of a chunk of a grid of columns draws exactly the faces
## between a solid cell and an empty one: each triangle has a solid cell behind
## it and an empty one in front, as its normal says, and winds clockwise seen
## from the front, as Godot's front faces do; and their area is that of those
## faces, the bed's top under each removed bottom cell counting as one.
func _faces_are_between_solid_and_empty(ground: GroundGrid, columns: Vector2i, chunk: Vector2i) -> bool:
	var mesh := _mesh_of(_chunk_body(ground, chunk))
	var faces := 0
	for x in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, columns.x)):
		for z in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, columns.y)):
			for y in range(-DEPTH, 0):
				var cell := Vector3i(x, y, z)
				if not ground.is_solid(cell):
					faces += 1 if y == -DEPTH else 0
					continue
				for direction: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
					if not _is_filled(ground, columns, cell + direction):
						faces += 1
	var wrong := 0
	for triangle in _triangles_of(mesh):
		var normal := triangle[3]
		var winding := (triangle[1] - triangle[0]).cross(triangle[2] - triangle[0])
		var middle := (triangle[0] + triangle[1] + triangle[2]) / 3.0
		var behind := ground.cell_at(ground.to_global(middle - normal * CELL * 0.25))
		var front := ground.cell_at(ground.to_global(middle + normal * CELL * 0.25))
		if winding.dot(normal) >= 0.0 or not _is_filled(ground, columns, behind) or _is_filled(ground, columns, front):
			wrong += 1
	return wrong == 0 and absf(_area_of(mesh) - faces * CELL * CELL) < TOLERANCE


## Whether a cell is solid, or is the bed under a column of the grid.
func _is_filled(ground: GroundGrid, columns: Vector2i, cell: Vector3i) -> bool:
	if ground.is_solid(cell):
		return true
	return cell.y == -DEPTH - 1 and cell.x >= 0 and cell.z >= 0 and cell.x < columns.x and cell.z < columns.y


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
