extends SceneTree

## Cube structures 1a, task 1: the kit cut into cubes. Every kit piece type
## has a cube model, cut by art/kit/build_kit.py into one mesh per 0.5 m cell
## of the piece's box that the model fills, each named cell_i_j_k and centred
## on its cell, the cut faces drawn with the look's cut material. Nothing in
## the game draws the cubes yet. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_kit.gd
## Prints one line per check and exits with code 0 only when all pass.

const STRUCTURES := "res://data/structures"
## How closely the cubes, put together, must cover the whole model's box.
const BOUNDS_TOLERANCE := 0.01

var _failures := 0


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
	_expect(pieces.size() == cells.size() and pieces.keys().all(func(cell: Vector3i) -> bool: return cell in cells),
		"%s: there is a mesh for every cube and for nothing else" % type.id)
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
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
