class_name PieceType
extends Resource

## A kind of building piece, such as a pillar, a floor or a wall. A piece's
## mass grows with its volume, so a wide floor crushes harder. The M1 arena's
## pieces are boxes, whose health grows with their volume too; the district's
## are the kit's pieces, modelled in art/kit/build_kit.py, each with its model
## and its model cut into cubes, each cube with the health of its material
## (cube_max_health). A kit piece breaks only by its cubes: the pre-cut
## fragments it once broke into are gone (cube structures 1b, task 5).

## A cube's edge, in metres: a piece's box is a grid of cells this size.
const CELL := 0.5
## The health of a cube by its material (cube_material): a pane breaks at any
## hit, a steel member takes the most. Sheet metal is the steel of the types
## that say so (sheet_metal): an explosive shell opens about 1 m of it.
const CUBE_HEALTH := {&"glass": 1.0, &"wood": 10.0, &"brick": 15.0, &"sheet_metal": 16.0, &"concrete": 25.0, &"steel": 40.0, &"asphalt": 20.0}

## How much harder an impact hits a cube of a material than its health says:
## brick is weak to impacts (docs/scrap-arena/weapons-and-damage-design.md,
## section 2). 1 for a material not listed.
const IMPACT_MULTIPLIER := {&"brick": 2.0}

@export var id: StringName
@export var display_name := ""
## The whole health of a piece per cubic metre of its box, for the M1 arena's
## boxes only (D12): a type with a cube model keeps its health in its cubes
## (cube_max_health), so the kit's types leave this unset.
@export var health_per_cubic_metre := 10.0
## When over zero, the health of every cube in place of its material's, for
## tests and tuning.
@export var cube_health := 0.0
## Mass per cubic metre.
@export var density := 8.0
@export var color := Color(0.6, 0.6, 0.6)
## What the piece is made of in the district's cel-shaded look: &"asphalt",
## &"concrete", &"brick", &"steel" or &"glass". Empty in the M1 arena.
@export var surface: StringName
## Whether its steel is sheet metal, as a container's: its cubes of steel are
## &"sheet_metal" (cube_material), which gives way sooner (CUBE_HEALTH). It
## looks and sounds like steel, since the models call all their metal so.
@export var sheet_metal := false
## The material its box is drawn with, one of data/materials/; null draws it
## in color, as the M1 arena does. A model's surfaces named after surface are
## drawn with it, so a painted copy of the type paints the model.
@export var material: Material
## The piece's model: a scene with one mesh centred on the piece's box, its
## materials named after the surfaces they are drawn with. Null draws the box.
@export var model: PackedScene
## The model cut into cubes: a scene of meshes cell_i_j_k, one for each cell
## (i, j, k) of the piece's box that the model fills, each centred on its cell
## (see cell_center), the cut faces' surface named cut. What the model has
## outside the box belongs to the nearest cube. Null for a type without a
## model.
@export var cube_model: PackedScene
## The piece's size in metres, on the kit's 0.5 m grid; zero means whoever
## builds with it gives the size, as the M1 arena's boxes do.
@export var size := Vector3.ZERO
## A light prop, such as a fence panel, a light pole or a barrier: a vehicle
## ramming it knocks it over whole rather than damaging it (see RamRule).
@export var light := false

## The model's mesh and the cubes, with their materials, made once; the
## cubes' cells sorted as cube_cells gives them.
var _model_mesh: Mesh
var _cube_pieces := {}
var _cube_cells: Array[Vector3i] = []
## The surface each cube mesh's surfaces were named after, by cell; the
## material of each cube, by cell, measured once, when its arrays are first
## read (cube_material, cube_arrays); and the sum of the cubes' health for the
## cube_health it was summed with.
var _cube_surfaces := {}
var _cube_materials := {}
var _built_health := -1.0
var _built_for := 0.0


## The model's mesh, its surfaces drawn with this type's materials: those
## named after surface with material, the others with the look's material of
## their name. Null without a model.
func model_mesh() -> Mesh:
	if _model_mesh == null and model:
		var scene := model.instantiate()
		var views := scene.find_children("*", "MeshInstance3D", true, false)
		if not views.is_empty():
			_model_mesh = _with_materials((views[0] as MeshInstance3D).mesh)
		scene.free()
	return _model_mesh


## The cells of the cube model's cubes, sorted by y, then z, then x; a new
## array each call. Empty without a cube model.
func cube_cells() -> Array[Vector3i]:
	if _cube_cells.is_empty():
		_cube_cells.assign(cube_pieces().keys())
		_cube_cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			if a.y != b.y:
				return a.y < b.y
			if a.z != b.z:
				return a.z < b.z
			return a.x < b.x)
	return _cube_cells.duplicate()


## The cube model's meshes by cell, each centred on its cell, their surfaces
## drawn as the model's are; made once and shared by every piece of the type.
## Empty without a cube model.
func cube_pieces() -> Dictionary:
	if _cube_pieces.is_empty() and cube_model:
		var scene := cube_model.instantiate()
		for view: MeshInstance3D in scene.find_children("cell_*", "MeshInstance3D", true, false):
			var parts := String(view.name).split("_")
			var cell := Vector3i(parts[1].to_int(), parts[2].to_int(), parts[3].to_int())
			_cube_pieces[cell] = _with_materials(view.mesh)
			_cube_surfaces[cell] = _surface_names(view.mesh)
		scene.free()
	return _cube_pieces


## What a cube is made of (D1): the surface of its largest faces, by area,
## that are not cut; its type's surface where all its faces are cut, as for a
## cube inside a solid part. Steel is &"sheet_metal" where sheet_metal is set.
## Measured once for every cube of the type, from the cube meshes' surface
## areas; empty where the type has no cube there.
func cube_material(cell: Vector3i) -> StringName:
	if _cube_materials.size() < cube_pieces().size():
		_measure_cubes()
	return _cube_materials.get(cell, &"")


## The arrays of each surface of a cube's mesh, in order, as
## Mesh.surface_get_arrays gives them: read back from the GPU at each call,
## so read once per cube where possible. The first read of a cube measures
## its material (cube_material) from them, so it is never read again for it.
func cube_arrays(cell: Vector3i) -> Array:
	var mesh: Mesh = cube_pieces()[cell]
	var arrays := []
	for i in mesh.get_surface_count():
		arrays.append(mesh.surface_get_arrays(i))
	if not _cube_materials.has(cell):
		_cube_materials[cell] = _material_of(cell, arrays)
	return arrays


## A cube's health as built: cube_health when it is set, else its
## material's (CUBE_HEALTH), its type's surface's for a material not listed.
## A cube must have some (cube_health_problem): one with none would be hidden
## by the first hit with no fragment and no redraw.
func cube_max_health(cell: Vector3i) -> float:
	assert(cube_health_problem(cell) == "", cube_health_problem(cell))
	return _health_of(cell)


## What is wrong with a cube's health as built, or "" when nothing is (see
## health_problem).
func cube_health_problem(cell: Vector3i) -> String:
	return health_problem(id, cell, cube_material(cell), _health_of(cell))


## What is wrong with the health a cube of a type would have, or "" when
## nothing is: it must be over zero, so a kit material CUBE_HEALTH does not
## list, on a type whose surface it does not list either, fails loudly.
static func health_problem(type_id: StringName, cell: Vector3i, material: StringName, health: float) -> String:
	if health > 0.0:
		return ""
	return "%s: cube %s of material %s would have health %s; give the material a health in CUBE_HEALTH" % [
		type_id, cell, material, health]


## The health CUBE_HEALTH gives a material, or the fallback material's when it
## lists no such material, or 0.0 when it lists neither.
static func material_health(material: StringName, fallback: StringName) -> float:
	return CUBE_HEALTH.get(material, CUBE_HEALTH.get(fallback, 0.0))


func _health_of(cell: Vector3i) -> float:
	if cube_health > 0.0:
		return cube_health
	return material_health(cube_material(cell), surface)


## The health of every cube as built, summed.
func built_health() -> float:
	if _built_health < 0.0 or _built_for != cube_health:
		_built_for = cube_health
		_built_health = 0.0
		for cell: Vector3i in cube_pieces():
			_built_health += cube_max_health(cell)
	return _built_health


## The cell of a piece's box that holds a point of its model space: cell
## (i, j, k) spans cell_center's cell. It may lie outside the grid, where the
## point lies outside the box.
static func cell_at(point: Vector3, piece_size: Vector3) -> Vector3i:
	var grid := (point + piece_size / 2.0) / CELL
	return Vector3i(floori(grid.x), floori(grid.y), floori(grid.z))


## The centre of a cell of a piece's box, in the piece's model space: cell
## (i, j, k) spans -piece_size / 2 + (i, j, k) * CELL to one CELL more.
static func cell_center(cell: Vector3i, piece_size: Vector3) -> Vector3:
	return -piece_size / 2.0 + (Vector3(cell) + Vector3.ONE * 0.5) * CELL


## Finds the material (cube_material) of each cube not measured yet, reading
## its arrays (cube_arrays).
func _measure_cubes() -> void:
	for cell: Vector3i in cube_pieces():
		if not _cube_materials.has(cell):
			cube_arrays(cell)


## A cube's material from the arrays of its mesh's surfaces: the surface whose
## triangles cover the most of the cube, cut faces left out.
func _material_of(cell: Vector3i, arrays: Array) -> StringName:
	var names: Array = _cube_surfaces[cell]
	var areas := {}
	for i in arrays.size():
		if names[i] == &"cut":
			continue
		areas[names[i]] = areas.get(names[i], 0.0) + _area_of(arrays[i])
	var largest := surface
	var most := 0.0
	for name: StringName in areas:
		if areas[name] > most:
			most = areas[name]
			largest = name
	return &"sheet_metal" if sheet_metal and largest == &"steel" else largest


## The area of a surface's triangles, from its arrays.
static func _area_of(arrays: Array) -> float:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var area := 0.0
	if arrays[Mesh.ARRAY_INDEX] == null:
		for i in range(0, vertices.size() - 2, 3):
			area += (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i]).length()
		return area * 0.5
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size() - 2, 3):
		var a := vertices[indices[i]]
		area += (vertices[indices[i + 1]] - a).cross(vertices[indices[i + 2]] - a).length()
	return area * 0.5


## The surface each surface of an imported mesh is named after, in order:
## its material's name, or this type's surface where it has none.
func _surface_names(source: Mesh) -> Array[StringName]:
	var names: Array[StringName] = []
	for i in source.get_surface_count():
		var imported := source.surface_get_material(i)
		names.append(StringName(imported.resource_name) if imported else surface)
	return names


## A copy of an imported mesh whose surfaces draw with this type's materials.
func _with_materials(source: Mesh) -> Mesh:
	var mesh := source.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var imported := source.surface_get_material(i)
		var surface_name := StringName(imported.resource_name) if imported else surface
		if surface_name == surface and material:
			mesh.surface_set_material(i, material)
		elif Look.MATERIALS.has(surface_name):
			mesh.surface_set_material(i, Look.material(surface_name))
		else:
			push_error("%s: no material for the surface %s of its model" % [id, surface_name])
	return mesh
