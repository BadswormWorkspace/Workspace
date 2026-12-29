extends SceneTree

## Cube structures 1a, task 1: the kit cut into cubes. Every kit piece type
## has a cube model, cut by art/kit/build_kit.py into one mesh per 0.5 m cell
## of the piece's box that the model fills, each named cell_i_j_k and centred
## on its cell, the cut faces drawn with the look's cut material. Since cube
## structures 1b, task 5, no kit type has pre-cut fragments any more, and
## every cube is closed, as every hole shows the cubes round it. Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_kit.gd
## Prints one line per check and exits with code 0 only when all pass.

const STRUCTURES := "res://data/structures"
const MODELS := "res://data/models/kit"
## How closely the cubes, put together, must cover the whole model's box.
const BOUNDS_TOLERANCE := 0.01
## A cube's corners this close together, in metres, are one corner when its
## closure is checked.
const WELD := 1e-4
## An edge lies along another when both its corners are this close to the
## other's line, in metres, and an open stretch of an edge this short is none,
## so a slit this wide or wider fails the check. The kit's cut leaves
## features a tenth of a millimetre across (CUT_GROW in art/kit/build_kit.py)
## and the import moves the corners by a few thousandths of one. Swept with
## WELD at 0.1 mm on the committed kit (cube structures 1b, task 5, fix round
## 1): at 0.10 mm, open stretches in barrier 25, concrete_wall 74, floor_slab
## 142, stairs 2, storage_tank 15 and water_tower_tank 11, all of that
## margin and rounding; at 0.125, 0.15, 0.20 and 0.30 mm, none on any piece.
## 0.15 mm, half again the margin, is the allowance the plan's ruling took.
const GAP := 1.5e-4
## The check lines the file prints when no check stops early, as on a script
## error: CHECKS for the kit as a whole, and CHECKS_PER_TYPE for each of its
## types (_check_type's and _check_every_cube_is_closed's).
const CHECKS := 11
const CHECKS_PER_TYPE := 12

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var types := _kit_types()
	_expect(not types.is_empty(), "the kit has piece types with a model (%d)" % types.size())
	_expect(&"cut" in Look.MATERIALS, "the look has a material for the cubes' cut faces, cut")
	for type in types:
		_check_type(type)
	_check_the_storage_tank_is_hollow()
	_check_the_water_tower_tank_is_hollow()
	_check_the_water_tower_roof_is_hollow()
	_check_the_window_wall_has_glass_cubes()
	_check_no_kit_type_has_fragments()
	_check_every_cube_is_closed(types)

	var expected := CHECKS + CHECKS_PER_TYPE * types.size()
	if _checks_run != expected:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, expected])
		_failures += 1
	print("cubes kit: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Every piece type of data/structures/ whose model is set, by file name.
func _kit_types() -> Array[PieceType]:
	var types: Array[PieceType] = []
	var files := Array(DirAccess.get_files_at(STRUCTURES))
	files.sort()
	for file: String in files:
		if file.get_extension() != "tres":
			continue
		var type := load("%s/%s" % [STRUCTURES, file]) as PieceType
		if type and type.model:
			types.append(type)
	return types


func _check_type(type: PieceType) -> void:
	var cells := type.cube_cells()
	_expect(type.cube_model != null, "%s: has a cube model" % type.id)
	_expect(not cells.is_empty(), "%s: its cube model has cubes (%d)" % [type.id, cells.size()])
	if cells.is_empty():
		return
	var grid := Vector3i((type.size / PieceType.CELL).round())
	var outside := cells.filter(func(cell: Vector3i) -> bool:
		return cell.x < 0 or cell.y < 0 or cell.z < 0 or cell.x >= grid.x or cell.y >= grid.y or cell.z >= grid.z)
	_expect(outside.is_empty(), "%s: every cube lies in its %s grid (outside: %s)" % [type.id, grid, outside])
	var sorted := cells.duplicate()
	sorted.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return a.y < b.y or (a.y == b.y and (a.z < b.z or (a.z == b.z and a.x < b.x))))
	_expect(cells == sorted, "%s: the cubes are listed by y, then z, then x" % type.id)

	var pieces := type.cube_pieces()
	_expect(cells.all(func(cell: Vector3i) -> bool: return pieces.has(cell)), "%s: there is a mesh for every cube" % type.id)
	_expect(pieces.keys().all(func(cell: Vector3i) -> bool: return cell in cells),
		"%s: there is no mesh for anything but a cube (%d meshes for %d cubes)" % [type.id, pieces.size(), cells.size()])
	_expect(is_same(type.cube_pieces()[cells[0]], pieces[cells[0]]),
		"%s: the cube meshes are made once" % type.id)
	var bounds := AABB()
	var first := true
	for cell: Vector3i in pieces:
		var box: AABB = (pieces[cell] as Mesh).get_aabb()
		box.position += PieceType.cell_center(cell, type.size)
		bounds = box if first else bounds.merge(box)
		first = false
	var whole := type.model_mesh().get_aabb()
	var off := maxf(_largest(bounds.position - whole.position), _largest(bounds.end - whole.end))
	_expect(off <= BOUNDS_TOLERANCE,
		"%s: the cubes, each at its cell's centre, cover the whole model's box %s (theirs %s, %.4f m off)" % [
			type.id, whole, bounds, off])

	var names := _surface_names(type)
	var unknown := names.filter(func(surface_name: StringName) -> bool: return not Look.MATERIALS.has(surface_name))
	_expect(not names.is_empty(), "%s: its cubes have named surfaces (%s)" % [type.id, names])
	_expect(unknown.is_empty(), "%s: every cube surface is named after a surface of the look (unknown: %s)" % [type.id, unknown])
	var drawn := true
	for cell: Vector3i in pieces:
		var mesh: Mesh = pieces[cell]
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i)
			drawn = drawn and (material == type.material or Look.MATERIALS.values().has(material))
	_expect(drawn, "%s: every cube surface draws with the type's material or one of the look's" % type.id)


## The storage tank's shell is a steel plate round an empty inside, so the
## cell at the middle of its grid is no cube.
func _check_the_storage_tank_is_hollow() -> void:
	var type := load("%s/storage_tank.tres" % STRUCTURES) as PieceType
	var middle := Vector3i((type.size / PieceType.CELL / 2.0).round())
	_expect(not type.cube_cells().is_empty(), "storage_tank: has cubes")
	_expect(middle not in type.cube_cells(),
		"storage_tank: the cell at the middle of its grid, %s, is not a cube (it is hollow)" % middle)


## The water tower's tank is a steel plate round an empty drum, closed by a
## funnel below and a lid above, so the cells of its middle column between
## the two (the funnel's top is 1.1 m and its lid 4.9 m up its box) are no
## cubes, and its wall, 3 m out from the axis, is.
func _check_the_water_tower_tank_is_hollow() -> void:
	var type := load("%s/water_tower_tank.tres" % STRUCTURES) as PieceType
	var cells := type.cube_cells()
	var middle := Vector3i((type.size / PieceType.CELL / 2.0).round())
	var drum: Array[Vector3i] = []
	for height in range(3, 9):
		drum.append(Vector3i(middle.x, height, middle.z))
	var filled := drum.filter(func(cell: Vector3i) -> bool: return cell in cells)
	var wall := Vector3i(middle.x + 6, middle.y, middle.z)
	_expect(wall in cells, "water_tower_tank: its wall cell %s is a cube" % wall)
	_expect(filled.is_empty(),
		"water_tower_tank: the cells of its middle column %s to %s are not cubes (filled: %s)" % [drum.front(), drum.back(), filled])


## The water tower's roof is a steel plate cone round an empty inside, closed
## by a disc at its base, so the four cells round its axis just above that
## disc are no cubes, and the cone's plate, 2 m out from the axis, is.
func _check_the_water_tower_roof_is_hollow() -> void:
	var type := load("%s/water_tower_roof.tres" % STRUCTURES) as PieceType
	var cells := type.cube_cells()
	var middle := Vector3i((type.size / PieceType.CELL / 2.0).round())
	var axis: Array[Vector3i] = []
	for dx in [-1, 0]:
		for dz in [-1, 0]:
			axis.append(Vector3i(middle.x + dx, 1, middle.z + dz))
	var filled := axis.filter(func(cell: Vector3i) -> bool: return cell in cells)
	var plate := Vector3i(middle.x + 3, 1, middle.z)
	_expect(plate in cells, "water_tower_roof: its plate cell %s is a cube" % plate)
	_expect(filled.is_empty(), "water_tower_roof: the cells round its axis %s are not cubes (filled: %s)" % [axis, filled])


func _check_the_window_wall_has_glass_cubes() -> void:
	var type := load("%s/window_wall.tres" % STRUCTURES) as PieceType
	var glass := 0
	var surfaces := _imported_surfaces(type)
	for cell: Vector3i in surfaces:
		if &"glass" in surfaces[cell]:
			glass += 1
	_expect(glass > 0, "window_wall: %d of its cubes have a glass surface" % glass)


## No kit type has pre-cut fragments any more (cube structures 1b, task 5): no
## .tres of data/structures names fragments, and no *_fragments.glb is left
## in data/models/kit.
func _check_no_kit_type_has_fragments() -> void:
	var naming := PackedStringArray()
	for file in DirAccess.get_files_at(STRUCTURES):
		if file.get_extension() != "tres":
			continue
		var text := FileAccess.get_file_as_string("%s/%s" % [STRUCTURES, file])
		if text.contains("_fragments.glb") or text.contains("\nfragments ="):
			naming.append(file)
	var left := PackedStringArray()
	for file in DirAccess.get_files_at(MODELS):
		if file.contains("_fragments.glb"):
			left.append(file)
	_expect(naming.is_empty(), "no piece type of %s names fragments (naming them: %s)" % [
		STRUCTURES, ", ".join(naming) if not naming.is_empty() else "none"])
	_expect(left.is_empty(), "no *_fragments.glb is left in %s (left: %s)" % [MODELS, ", ".join(left) if not left.is_empty() else "none"])


## Every cube mesh of every kit type is closed: with its corners welded within
## WELD, every stretch of every triangle's edge is covered by an edge of
## another triangle of the cube, of any of its surfaces, lying along it within
## GAP (an edge split on one side by a T-junction counts as covered).
## Triangles whose corners weld into fewer than three draw nothing and are
## left out. One line per piece, with its open stretches: how many, in how
## many cubes, their length, and the cubes with the most; and, as a record,
## the edges shared by more than two triangles, which close a cube too.
func _check_every_cube_is_closed(types: Array[PieceType]) -> void:
	for type in types:
		var open_cubes := {}
		var stretches := 0
		var length := 0.0
		var shared := [0, 0]
		var pieces := type.cube_pieces()
		for cell: Vector3i in type.cube_cells():
			var closure := _closure(pieces[cell] as Mesh)
			if closure["shared"] > 0:
				shared[0] += closure["shared"]
				shared[1] += 1
			var open: Array[float] = closure["open"]
			if open.is_empty():
				continue
			open_cubes[cell] = open.size()
			stretches += open.size()
			for stretch: float in open:
				length += stretch
		var worst := open_cubes.keys()
		worst.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return open_cubes[a] > open_cubes[b] or open_cubes[a] == open_cubes[b] and _cell_before(a, b))
		var named := PackedStringArray()
		for cell: Vector3i in worst.slice(0, 5):
			named.append("cell_%d_%d_%d %d" % [cell.x, cell.y, cell.z, open_cubes[cell]])
		_expect(stretches == 0,
			"%s: every cube is closed (open stretches: %d in %d of %d cubes, %.4f m; most in %s; edges in more than two triangles: %d in %d cubes)" % [
				type.id, stretches, open_cubes.size(), type.cube_cells().size(), length,
				", ".join(named) if not named.is_empty() else "none", shared[0], shared[1]])


## How closed a mesh is, its corners welded within WELD (see
## _check_every_cube_is_closed): "open", the lengths of the stretches of its
## triangles' edges that no edge of another of its triangles covers, and
## "shared", how many of its edges are in more than two triangles.
static func _closure(mesh: Mesh) -> Dictionary:
	var points := PackedVector3Array()
	var triangles := PackedInt32Array()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var base := points.size()
		points.append_array(vertices)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i in vertices.size():
				triangles.append(base + i)
		else:
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				triangles.append(base + index)
	var weld := _welded(points)
	var corners: PackedVector3Array = weld[0]
	var of: PackedInt32Array = weld[1]
	# Each edge of each triangle that draws, and the triangles each edge is in.
	var edges: Array[Vector2i] = []
	var owners: Array[int] = []
	var by_key := {}
	for t in range(0, triangles.size() - 2, 3):
		var a := of[triangles[t]]
		var b := of[triangles[t + 1]]
		var c := of[triangles[t + 2]]
		if a == b or b == c or c == a:
			continue
		for edge: Vector2i in [Vector2i(a, b), Vector2i(b, c), Vector2i(c, a)]:
			var key := Vector2i(mini(edge.x, edge.y), maxi(edge.x, edge.y))
			edges.append(key)
			owners.append(t)
			by_key[key] = by_key.get(key, 0) + 1
	var open: Array[float] = []
	var shared := 0
	for key: Vector2i in by_key:
		if by_key[key] > 2:
			shared += 1
	for e in edges.size():
		if by_key[edges[e]] > 1:
			continue
		var from := corners[edges[e].x]
		var along := corners[edges[e].y] - from
		var span := along.length()
		var way := along / span
		var covered: Array[Vector2] = []
		for o in edges.size():
			if owners[o] == owners[e]:
				continue
			var p := corners[edges[o].x] - from
			var q := corners[edges[o].y] - from
			if (p - way * p.dot(way)).length() > GAP or (q - way * q.dot(way)).length() > GAP:
				continue
			var lo := clampf(minf(p.dot(way), q.dot(way)), 0.0, span)
			var hi := clampf(maxf(p.dot(way), q.dot(way)), 0.0, span)
			if hi > lo:
				covered.append(Vector2(lo, hi))
		covered.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
		var reached := 0.0
		for stretch in covered:
			if stretch.x - reached > GAP:
				open.append(stretch.x - reached)
			reached = maxf(reached, stretch.y)
		if span - reached > GAP:
			open.append(span - reached)
	return {"open": open, "shared": shared}


## The corners of a list of points welded within WELD, and the corner of each
## point: [corners, index of each point's corner]. Points are looked up in a
## grid of cells 2 x WELD wide, in the cell they lie in and its neighbours
## on the sides they lie nearer.
static func _welded(points: PackedVector3Array) -> Array:
	var corners := PackedVector3Array()
	var of := PackedInt32Array()
	of.resize(points.size())
	var grid := {}
	var exact := {}
	for i in points.size():
		var point := points[i]
		if exact.has(point):
			of[i] = exact[point]
			continue
		var scaled := point / (WELD * 2.0)
		var home := Vector3i(scaled.floor())
		var side := Vector3i(-1 if scaled.x - home.x < 0.5 else 1, -1 if scaled.y - home.y < 0.5 else 1,
			-1 if scaled.z - home.z < 0.5 else 1)
		var found := -1
		for dx in [0, side.x]:
			for dy in [0, side.y]:
				for dz in [0, side.z]:
					for corner: int in grid.get(home + Vector3i(dx, dy, dz), []):
						if found < 0 and corners[corner].distance_to(point) <= WELD:
							found = corner
		if found < 0:
			found = corners.size()
			corners.append(point)
			if not grid.has(home):
				grid[home] = []
			(grid[home] as Array).append(found)
		exact[point] = found
		of[i] = found
	return [corners, of]


## Whether a cell comes before another as cube_cells lists them: by y, then
## z, then x.
static func _cell_before(a: Vector3i, b: Vector3i) -> bool:
	return a.y < b.y or (a.y == b.y and (a.z < b.z or (a.z == b.z and a.x < b.x)))


## The names of the surfaces of the cube model's meshes, each once.
func _surface_names(type: PieceType) -> Array[StringName]:
	var names: Array[StringName] = []
	var surfaces := _imported_surfaces(type)
	for cell: Vector3i in surfaces:
		for surface_name: StringName in surfaces[cell]:
			if surface_name not in names:
				names.append(surface_name)
	return names


## The names of each cube's surfaces as imported, the names of their
## materials, by cell.
func _imported_surfaces(type: PieceType) -> Dictionary:
	var surfaces := {}
	if type.cube_model == null:
		return surfaces
	var scene := type.cube_model.instantiate()
	for view: MeshInstance3D in scene.find_children("cell_*", "MeshInstance3D", true, false):
		var parts := String(view.name).split("_")
		var names: Array[StringName] = []
		for i in view.mesh.get_surface_count():
			var material := view.mesh.surface_get_material(i)
			names.append(StringName(material.resource_name) if material else &"")
		surfaces[Vector3i(parts[1].to_int(), parts[2].to_int(), parts[3].to_int())] = names
	scene.free()
	return surfaces


static func _largest(v: Vector3) -> float:
	return maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
