class_name GroundGrid
extends Node3D

## The ground as cubes of 0.5 m, DEPTH layers deep, over a grid of columns that
## spans from the node's origin along +x and +z. What it stores is how the
## ground was built, its size and the callable that gives each column's top
## material, and the cells removed since: nothing is stored for each cell of
## the grid, only for each cell removed and for each chunk.
##
## It is drawn and hit in chunks of CHUNK x CHUNK columns, each a StaticBody3D
## named Chunk_<x>_<z> with a MeshInstance3D named Mesh and its colliders. A
## chunk never dug is its flat layers: its top is a few rectangles, one for each
## run of a material, its sides are drawn only where they are on the grid's
## outer edge, and it collides as one box. A chunk with a removed cell draws only
## the faces between a solid cell and an empty one, and collides as boxes that
## cover its solid cells. Under the layers lies the bed, which cannot be removed
## and collides as one box for the whole grid.
##
## Every rectangle drawn has a vertex at each 0.5 m step round its edge, so two
## faces that share an edge, in one chunk or in two, share its vertices: no
## corner of one lies inside the edge of another (a T-junction), where the
## rasteriser would leave holes of a pixel along the edge.

## Emitted for each chunk rebuilt because a cell in it, or on the border of the
## chunk beside it, was removed. Not emitted for the chunks setup builds.
signal chunk_rebuilt(chunk: Vector2i)

## The side of a cube, in metres.
const CELL := 0.5
## How many layers of cubes the ground has: its cells have y from -DEPTH, the
## bottom layer, to -1, the top one, and the top face of the top layer is at
## y = 0.
const DEPTH := 6
## How many columns a chunk spans along x and along z.
const CHUNK := 32
## How thick the bed's collider is under the bottom layer, in metres.
const BED_THICKNESS := 1.0
## The material of every layer under the top one.
const DIRT := &"dirt"

const _DIRECTIONS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]
const _NO_CELLS := {}

var _columns := Vector2i.ZERO
var _top_material: Callable
## The cells removed, by the chunk they are in: chunk => {cell => true}.
var _removed := {}
var _removed_count := 0
## The materials drawn so far by id, and the id of each by name. A material is
## an id in the arrays that the meshes of chunks are made from.
var _material_names: Array[StringName] = []
var _material_ids := {}
var _dirt_id := 0
## The chunk nodes, by chunk.
var _chunks := {}


## Lays the ground over columns along x and along z, every cell solid.
## top_material.call(x, z) gives the material of the top layer's cube in a
## column, &"asphalt" or &"concrete" (a key of Look.MATERIALS); the layers
## below are dirt. Builds the chunks and the bed, as children, and takes the
## place of what an earlier setup built.
func setup(columns: Vector2i, top_material: Callable) -> void:
	assert(columns.x > 0 and columns.y > 0, "a ground needs columns")
	for child in get_children():
		child.free()
	_chunks.clear()
	_removed.clear()
	_removed_count = 0
	_material_names.clear()
	_material_ids.clear()
	_columns = columns
	_top_material = top_material
	_dirt_id = _id_of(DIRT)
	for z in ceili(float(columns.y) / CHUNK):
		for x in ceili(float(columns.x) / CHUNK):
			var chunk := Vector2i(x, z)
			var data := _new_chunk(chunk)
			_build(chunk, data, false)
	_add_bed()


## Whether there is a cube in a cell: it is on the ground's grid, in one of its
## layers, and has not been removed.
func is_solid(cell: Vector3i) -> bool:
	if cell.y < -DEPTH or cell.y > -1 or cell.x < 0 or cell.z < 0 or cell.x >= _columns.x or cell.z >= _columns.y:
		return false
	var dug: Dictionary = _removed.get(chunk_of(cell), _NO_CELLS)
	return not dug.has(cell)


## The material of the cube in a cell, &"" where there is none.
func material_at(cell: Vector3i) -> StringName:
	if not is_solid(cell):
		return &""
	if cell.y == -1:
		return _top_material.call(cell.x, cell.z)
	return DIRT


## Removes the cube in a cell, and rebuilds the mesh and colliders of its
## chunk, and of the chunk beside it when the cell is on their border, before
## returning. False, and nothing changes, where there is no cube to remove: the
## cell is beyond the grid, in the bed or already gone.
func remove_cell(cell: Vector3i) -> bool:
	if not is_solid(cell):
		return false
	var chunk := chunk_of(cell)
	if not _removed.has(chunk):
		_removed[chunk] = {}
	_removed[chunk][cell] = true
	_removed_count += 1
	var rebuilt: Array[Vector2i] = [chunk]
	var column := Vector2i(cell.x % CHUNK, cell.z % CHUNK)
	if column.x == 0 and chunk.x > 0:
		rebuilt.append(chunk + Vector2i.LEFT)
	if column.x == CHUNK - 1 and cell.x + 1 < _columns.x:
		rebuilt.append(chunk + Vector2i.RIGHT)
	if column.y == 0 and chunk.y > 0:
		rebuilt.append(chunk + Vector2i.UP)
	if column.y == CHUNK - 1 and cell.z + 1 < _columns.y:
		rebuilt.append(chunk + Vector2i.DOWN)
	for each in rebuilt:
		_build(each, _chunks[each], true)
	for each in rebuilt:
		chunk_rebuilt.emit(each)
	return true


## The cell that holds a point of the world. Outside the tree the grid has no
## place in a world, so the point is read in its parent's space.
func cell_at(point: Vector3) -> Vector3i:
	var local := to_local(point) if is_inside_tree() else transform.affine_inverse() * point
	return Vector3i(floori(local.x / CELL), floori(local.y / CELL), floori(local.z / CELL))


## The chunk a cell is in, by its columns.
func chunk_of(cell: Vector3i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.z) / CHUNK))


## How many chunks the grid is drawn and collided in.
func chunk_count() -> int:
	return _chunks.size()


## How many cells have been removed.
func removed_count() -> int:
	return _removed_count


## What is wrong with a top material that top_material gave, or "" when nothing
## is: it must be a key of Look.MATERIALS, as the chunks are drawn with it.
static func top_problem(material: StringName) -> String:
	if Look.MATERIALS.has(material):
		return ""
	return "top_material gave %s, which is not a key of Look.MATERIALS" % [material]


## The id of a material in the arrays of meshes, new for a name not met yet.
func _id_of(material: StringName) -> int:
	if not _material_ids.has(material):
		_material_ids[material] = _material_names.size()
		_material_names.append(material)
	return _material_ids[material]


## The node of a chunk, with an empty mesh and no collider yet.
func _new_chunk(chunk: Vector2i) -> Chunk:
	var data := Chunk.new()
	data.body = StaticBody3D.new()
	data.body.name = "Chunk_%d_%d" % [chunk.x, chunk.y]
	data.body.collision_layer = Layers.WORLD
	data.body.collision_mask = 0
	data.mesh = MeshInstance3D.new()
	data.mesh.name = "Mesh"
	data.mesh.mesh = ArrayMesh.new()
	data.body.add_child(data.mesh)
	add_child(data.body)
	_chunks[chunk] = data
	return data


## The bed under the layers: one box as wide as the grid, so the ground
## collides at the bottom of a hole dug through every layer.
func _add_bed() -> void:
	var bed := StaticBody3D.new()
	bed.name = "Bed"
	bed.collision_layer = Layers.WORLD
	bed.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_columns.x * CELL, BED_THICKNESS, _columns.y * CELL)
	shape.shape = box
	shape.position = Vector3(_columns.x * CELL / 2.0, -DEPTH * CELL - BED_THICKNESS / 2.0, _columns.y * CELL / 2.0)
	bed.add_child(shape)
	add_child(bed)


## Draws and collides a chunk as the cells removed leave it. With keep_tops, the
## chunk keeps the top materials it reads from the callable, so that rebuilding
## it again does not call the callable again.
func _build(chunk: Vector2i, data: Chunk, keep_tops: bool) -> void:
	var origin := Vector2i(chunk.x * CHUNK, chunk.y * CHUNK)
	var size := Vector2i(mini(CHUNK, _columns.x - origin.x), mini(CHUNK, _columns.y - origin.y))
	var dug: Dictionary = _removed.get(chunk, _NO_CELLS)
	var tops := data.tops
	if tops.is_empty():
		tops = _read_tops(origin, size)
		if keep_tops:
			data.tops = tops
	# The top material of each column where its top cube stands, -1 where not.
	var standing := tops.duplicate()
	for cell: Vector3i in dug:
		if cell.y == -1:
			standing[(cell.z - origin.y) * size.x + cell.x - origin.x] = -1

	var faces := Faces.new()
	var rects := _merge(standing, size.x, size.y)
	for i in range(0, rects.size(), 5):
		faces.add(rects[i + 4], Vector3.AXIS_Y, true, 0.0,
			(origin.y + rects[i + 1]) * CELL, (origin.y + rects[i + 1] + rects[i + 3]) * CELL,
			(origin.x + rects[i]) * CELL, (origin.x + rects[i] + rects[i + 2]) * CELL)
	if chunk.x == 0:
		_add_edge(faces, Vector3.AXIS_X, false, standing, origin, size, dug)
	if origin.x + size.x == _columns.x:
		_add_edge(faces, Vector3.AXIS_X, true, standing, origin, size, dug)
	if chunk.y == 0:
		_add_edge(faces, Vector3.AXIS_Z, false, standing, origin, size, dug)
	if origin.y + size.y == _columns.y:
		_add_edge(faces, Vector3.AXIS_Z, true, standing, origin, size, dug)
	for cell: Vector3i in dug:
		for direction in _DIRECTIONS:
			_add_face_of(faces, cell + direction, -direction, tops, origin, size, dug)
	var flat := faces.count
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var beside: Dictionary = _removed.get(chunk + step, _NO_CELLS)
		var toward := Vector3i(step.x, 0, step.y)
		for cell: Vector3i in beside:
			_add_face_of(faces, cell - toward, toward, tops, origin, size, dug)

	_draw(faces, data, not dug.is_empty() or faces.count > flat)
	_place_colliders(data, _collider_boxes(origin, size, dug))


## The id of the top material of each column of a chunk, row by row along x.
func _read_tops(origin: Vector2i, size: Vector2i) -> PackedInt32Array:
	var tops := PackedInt32Array()
	tops.resize(size.x * size.y)
	var i := 0
	for z in size.y:
		for x in size.x:
			var material: StringName = _top_material.call(origin.x + x, origin.y + z)
			var id: int = _material_ids.get(material, -1)
			if id < 0:
				assert(top_problem(material) == "", top_problem(material))
				id = _id_of(material)
			tops[i] = id
			i += 1
	return tops


## Adds the faces of the layers along a side of the grid that a chunk touches,
## in rectangles of one material: the top layer in the material of its column,
## the ones below in dirt, nothing where a cube is removed. The side is the
## negative or the positive end of an axis, x or z.
func _add_edge(faces: Faces, axis: int, positive: bool, standing: PackedInt32Array, origin: Vector2i, size: Vector2i, dug: Dictionary) -> void:
	var along_z := axis == Vector3.AXIS_X
	var count := size.y if along_z else size.x
	# The column of cells along the side: its place in the chunk, and its
	# coordinate in the grid.
	var local := (size.x - 1 if along_z else size.y - 1) if positive else 0
	var edge := (origin.x if along_z else origin.y) + local
	var mask := PackedInt32Array()
	mask.resize(count * DEPTH)
	mask.fill(_dirt_id)
	for i in count:
		mask[i] = standing[i * size.x + local] if along_z else standing[local * size.x + i]
	for cell: Vector3i in dug:
		if cell.y < -1 and (cell.x if along_z else cell.z) == edge:
			mask[(-1 - cell.y) * count + (cell.z - origin.y if along_z else cell.x - origin.x)] = -1
	var plane := (_columns.x if along_z else _columns.y) * CELL if positive else 0.0
	var rects := _merge(mask, count, DEPTH)
	for i in range(0, rects.size(), 5):
		var low := (origin.y if along_z else origin.x) + rects[i]
		var high := low + rects[i + 2]
		var top := -rects[i + 1]
		var bottom := -(rects[i + 1] + rects[i + 3])
		if along_z:
			faces.add(rects[i + 4], axis, positive, plane, bottom * CELL, top * CELL, low * CELL, high * CELL)
		else:
			faces.add(rects[i + 4], axis, positive, plane, low * CELL, high * CELL, bottom * CELL, top * CELL)


## Adds the face of a cell that looks along a normal, for a cell beside one
## that is removed, if the cell is in the chunk and is solid. The cell under
## the bottom layer is the bed, drawn as dirt.
func _add_face_of(faces: Faces, cell: Vector3i, normal: Vector3i, tops: PackedInt32Array, origin: Vector2i, size: Vector2i, dug: Dictionary) -> void:
	if cell.x < origin.x or cell.x >= origin.x + size.x or cell.z < origin.y or cell.z >= origin.y + size.y:
		return
	if cell.y > -1 or cell.y < -DEPTH - 1 or dug.has(cell):
		return
	var id := tops[(cell.z - origin.y) * size.x + cell.x - origin.x] if cell.y == -1 else _dirt_id
	var axis := 0 if normal.x != 0 else (1 if normal.y != 0 else 2)
	var positive := normal[axis] > 0
	var u_axis := (axis + 1) % 3
	var v_axis := (axis + 2) % 3
	faces.add(id, axis, positive, (cell[axis] + (1 if positive else 0)) * CELL,
		cell[u_axis] * CELL, (cell[u_axis] + 1) * CELL, cell[v_axis] * CELL, (cell[v_axis] + 1) * CELL)


## Puts the faces in the mesh of a chunk, a surface for each material. A chunk
## with a hole, or with a wall facing the hole of the chunk beside, casts
## shadows, so the hole shades its floor; the flat ground has nothing to shade.
func _draw(faces: Faces, data: Chunk, casts_shadow: bool) -> void:
	var mesh := data.mesh.mesh as ArrayMesh
	mesh.clear_surfaces()
	# The surface lookup a shot cast against (ImpactEffects._lookup_of) is of
	# the faces before, so it goes with them.
	if mesh.has_meta(&"surface_lookup"):
		mesh.remove_meta(&"surface_lookup")
	var ids := faces.surfaces.keys()
	ids.sort()
	for id: int in ids:
		var surface: Surface = faces.surfaces[id]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surface.vertices
		arrays[Mesh.ARRAY_NORMAL] = surface.normals
		arrays[Mesh.ARRAY_INDEX] = surface.indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Look.material(_material_names[id]))
	data.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The boxes that cover the solid cells of a chunk, in cells. A chunk with no
## cell removed is one box. Otherwise the columns without a removed cell are
## merged into boxes as deep as the ground, and the cells left in the columns
## with one are covered by ModuleView.cover.
static func _collider_boxes(origin: Vector2i, size: Vector2i, dug: Dictionary) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if dug.is_empty():
		boxes.append(AABB(Vector3(origin.x, -DEPTH, origin.y), Vector3(size.x, DEPTH, size.y)))
		return boxes
	var whole := PackedInt32Array()
	whole.resize(size.x * size.y)
	var cut := {}
	for cell: Vector3i in dug:
		whole[(cell.z - origin.y) * size.x + cell.x - origin.x] = -1
		cut[Vector2i(cell.x, cell.z)] = true
	var rects := _merge(whole, size.x, size.y)
	for i in range(0, rects.size(), 5):
		boxes.append(AABB(Vector3(origin.x + rects[i], -DEPTH, origin.y + rects[i + 1]), Vector3(rects[i + 2], DEPTH, rects[i + 3])))
	var left: Array[Vector3i] = []
	for column: Vector2i in cut:
		for y in range(-DEPTH, 0):
			var cell := Vector3i(column.x, y, column.y)
			if not dug.has(cell):
				left.append(cell)
	boxes.append_array(ModuleView.cover(left))
	return boxes


## Gives a chunk the colliders for boxes, in cells, reusing the shapes it has
## and adding or freeing the rest.
func _place_colliders(data: Chunk, boxes: Array[AABB]) -> void:
	while data.shapes.size() > boxes.size():
		var spare: CollisionShape3D = data.shapes.pop_back()
		data.body.remove_child(spare)
		spare.queue_free()
	while data.shapes.size() < boxes.size():
		var collider := CollisionShape3D.new()
		collider.shape = BoxShape3D.new()
		data.body.add_child(collider)
		data.shapes.append(collider)
	for i in boxes.size():
		(data.shapes[i].shape as BoxShape3D).size = boxes[i].size * CELL
		data.shapes[i].position = boxes[i].get_center() * CELL


## Rectangles that tile the cells of a mask, width by height, row by row, that
## hold an id of 0 or more: each has a single id, found by growing it along the
## row and then down. They come as groups of five numbers: x, y, width, height
## and id. Cells with -1 are left out.
static func _merge(mask: PackedInt32Array, width: int, height: int) -> PackedInt32Array:
	var rects := PackedInt32Array()
	if mask.is_empty():
		return rects
	if mask.count(mask[0]) == mask.size():
		if mask[0] >= 0:
			rects.append_array(PackedInt32Array([0, 0, width, height, mask[0]]))
		return rects
	var left := mask.duplicate()
	for y in height:
		var x := 0
		while x < width:
			var id := left[y * width + x]
			if id < 0:
				x += 1
				continue
			var run := 1
			while x + run < width and left[y * width + x + run] == id:
				run += 1
			var rows := 1
			while y + rows < height and _is_run(left, (y + rows) * width + x, run, id):
				rows += 1
			for row in rows:
				for column in run:
					left[(y + row) * width + x + column] = -1
			rects.append_array(PackedInt32Array([x, y, run, rows, id]))
			x += run
	return rects


## Whether the cells of a mask from an index, as many as the length, all hold an
## id.
static func _is_run(mask: PackedInt32Array, from: int, length: int, id: int) -> bool:
	for i in length:
		if mask[from + i] != id:
			return false
	return true


## What a chunk is made of: its node, its colliders, and what it remembers.
class Chunk:
	var body: StaticBody3D
	var mesh: MeshInstance3D
	var shapes: Array[CollisionShape3D] = []
	## The id of the top material of each column, row by row along x, once the
	## chunk has been rebuilt; empty until then.
	var tops := PackedInt32Array()


## The vertices, normals and indices of the faces of one material.
class Surface:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()


## The faces of a chunk, as a surface for each material by its id.
class Faces:
	var surfaces := {}
	## How many rectangles have been added.
	var count := 0


	## Adds a rectangle that looks along an axis (0 x, 1 y, 2 z) in the positive
	## or negative direction, at a place on the axis, from low to high along the
	## next axis (u) and the one after (v), where x is followed by y, y by z
	## and z by x. Its sides are whole cells long. It is drawn as a fan of
	## triangles round its centre, with a vertex at each cell's step round its
	## edge, so a face beside it shares every vertex on their common edge. Its
	## triangles wind clockwise seen from the front, as Godot draws front faces.
	func add(id: int, axis: int, positive: bool, plane: float, u_low: float, u_high: float, v_low: float, v_high: float) -> void:
		var surface: Surface = surfaces.get(id)
		if surface == null:
			surface = Surface.new()
			surfaces[id] = surface
		count += 1
		var u_axis := (axis + 1) % 3
		var v_axis := (axis + 2) % 3
		var normal := Vector3.ZERO
		normal[axis] = 1.0 if positive else -1.0
		var u_steps := roundi((u_high - u_low) / CELL)
		var v_steps := roundi((v_high - v_low) / CELL)
		var centre := surface.vertices.size()
		var point := Vector3.ZERO
		point[axis] = plane
		point[u_axis] = (u_low + u_high) * 0.5
		point[v_axis] = (v_low + v_high) * 0.5
		surface.vertices.push_back(point)
		# Round the edge from (u_low, v_low): along u, up v, back along u, down v.
		point[v_axis] = v_low
		for i in u_steps:
			point[u_axis] = u_low + i * CELL
			surface.vertices.push_back(point)
		point[u_axis] = u_high
		for i in v_steps:
			point[v_axis] = v_low + i * CELL
			surface.vertices.push_back(point)
		point[v_axis] = v_high
		for i in u_steps:
			point[u_axis] = u_high - i * CELL
			surface.vertices.push_back(point)
		point[u_axis] = u_low
		for i in v_steps:
			point[v_axis] = v_high - i * CELL
			surface.vertices.push_back(point)
		var round_edge := 2 * (u_steps + v_steps)
		for i in round_edge + 1:
			surface.normals.push_back(normal)
		var fan := PackedInt32Array()
		fan.resize(round_edge * 3)
		for i in round_edge:
			var here := centre + 1 + i
			var next := centre + 1 + (i + 1) % round_edge
			fan[i * 3] = centre
			fan[i * 3 + 1] = next if positive else here
			fan[i * 3 + 2] = here if positive else next
		surface.indices.append_array(fan)
