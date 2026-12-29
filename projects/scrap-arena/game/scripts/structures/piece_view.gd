class_name PieceView
extends RefCounted

## How a building piece is drawn and hit, from the 0.5 m cubes of its type's
## cube model. The cubes are one mesh with a surface for each material, the
## type's own, so the wear and cracks of the surface shader and the outline
## pass work as on a whole piece. The colliders are the fewest boxes that
## cover the standing cubes: far fewer shapes than one for each cube.
##
## Pieces of a type are the same until one loses a cube, so they share the
## mesh and the boxes, made once. A piece that hides a cube gets a mesh of its
## own, drawn from the shared arrays without the cubes that are gone.

## The arrays that merge the cubes' surfaces of a material (the ones a vertex
## has, apart from its position).
const _PER_VERTEX := [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]

## What the pieces of a type share, by type: a painted copy of a type is a type
## of its own, so is made on its own.
static var _shared_by_type := {}

## The mesh with every cube, one surface for each material. A piece draws it
## until it hides a cube.
var mesh: MeshInstance3D
## The boxes that cover the standing cubes, in the piece's model space.
var colliders: Array[CollisionShape3D] = []

var _type: PieceType
var _shared: Shared
## The cells of the cubes that are gone.
var _hidden := {}


## Builds the mesh and colliders of a piece of a type as children of a node,
## usually the piece, with every cube standing. A type without a cube model
## has no cubes, so nothing is drawn nor hit.
func _init(piece_type: PieceType, parent: Node3D) -> void:
	_type = piece_type
	_shared = _shared_of(piece_type)
	mesh = MeshInstance3D.new()
	mesh.mesh = _shared.mesh
	parent.add_child(mesh)
	_place_colliders(_shared.boxes, parent)


## Whether the cube at a cell is drawn and hit.
func is_standing(cell: Vector3i) -> bool:
	return _type.cube_pieces().has(cell) and not _hidden.has(cell)


## How many cubes are drawn and hit.
func standing_count() -> int:
	return _type.cube_pieces().size() - _hidden.size()


## Stops drawing the cube at a cell, and counts it as gone. The colliders stay
## as they are until rebuild_colliders, so many cubes can go at once.
func hide_cell(cell: Vector3i) -> void:
	if not is_standing(cell):
		return
	_hidden[cell] = true
	if mesh.mesh == _shared.mesh:
		mesh.mesh = ArrayMesh.new()
	_shared.draw_into(mesh.mesh as ArrayMesh, _hidden)


## Covers the standing cubes with boxes again, children of the node the
## colliders are children of now, which after a fall is the falling body.
func rebuild_colliders() -> void:
	var parent := colliders[0].get_parent() if not colliders.is_empty() else mesh.get_parent()
	var standing: Array[Vector3i] = []
	for cell in _type.cube_cells():
		if not _hidden.has(cell):
			standing.append(cell)
	_place_colliders(_collider_boxes(standing, _type.size), parent)


## The mesh that draws one cube on its own, centred on the cube, for a fragment
## that flies off; null where the type has no cube. Every piece of the type
## shares it (PieceType.cube_pieces), so it must not be modified: copy it first.
func cube_mesh(cell: Vector3i) -> Mesh:
	return _type.cube_pieces().get(cell) as Mesh


## Where cube_mesh sits in the piece's space: at the centre of its cell.
func cube_transform(cell: Vector3i) -> Transform3D:
	return Transform3D(Basis.IDENTITY, PieceType.cell_center(cell, _type.size))


## Gives the colliders the boxes, reusing the shapes they have and adding or
## freeing the rest, as children of a node.
func _place_colliders(boxes: Array[AABB], parent: Node) -> void:
	while colliders.size() > boxes.size():
		var spare: CollisionShape3D = colliders.pop_back()
		if spare.get_parent():
			spare.get_parent().remove_child(spare)
		spare.queue_free()
	while colliders.size() < boxes.size():
		var collider := CollisionShape3D.new()
		collider.shape = BoxShape3D.new()
		parent.add_child(collider)
		colliders.append(collider)
	for i in boxes.size():
		(colliders[i].shape as BoxShape3D).size = boxes[i].size
		colliders[i].position = boxes[i].get_center()


## The boxes that cover cells of a piece of a size, in its model space. On the
## faces on the outside of the piece's box they are narrower by the joint on
## x and z (see BuildingPiece.JOINT), so the sides of neighbours never touch;
## tops and bottoms are full, and so are the faces between boxes.
static func _collider_boxes(cells: Array[Vector3i], piece_size: Vector3) -> Array[AABB]:
	var grid := Vector3i((piece_size / PieceType.CELL).round())
	var inset := BuildingPiece.JOINT / 2.0
	var boxes: Array[AABB] = []
	for box in ModuleView.cover(cells):
		var low := -piece_size / 2.0 + box.position * PieceType.CELL
		var high := low + box.size * PieceType.CELL
		for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			if Vector3i(box.position)[axis] == 0:
				low[axis] += inset
			if Vector3i(box.end)[axis] == grid[axis]:
				high[axis] -= inset
		boxes.append(AABB(low, high - low))
	return boxes


static func _shared_of(type: PieceType) -> Shared:
	if not _shared_by_type.has(type):
		_shared_by_type[type] = Shared.new(type)
	return _shared_by_type[type]


## What every piece of a type shares: its cubes merged by material, the mesh
## of them all, and the boxes that cover them all.
class Shared:
	## The mesh with every cube, made once.
	var mesh := ArrayMesh.new()
	## The boxes that cover every cube (see PieceView._collider_boxes).
	var boxes: Array[AABB]
	## The merged surfaces, in the order the materials first appear in the
	## cubes, listed by y, then z, then x.
	var surfaces: Array[Surface] = []


	func _init(type: PieceType) -> void:
		var pieces := type.cube_pieces()
		var by_material := {}
		for cell in type.cube_cells():
			var piece: Mesh = pieces[cell]
			var centre := PieceType.cell_center(cell, type.size)
			for i in piece.get_surface_count():
				var material := piece.surface_get_material(i)
				if not by_material.has(material):
					by_material[material] = Surface.new(material)
					surfaces.append(by_material[material])
				(by_material[material] as Surface).add_cube(cell, centre, piece.surface_get_arrays(i))
		for surface in surfaces:
			assert(surface.length_problem() == "", "%s: %s" % [type.id, surface.length_problem()])
		draw_into(mesh, {})
		boxes = PieceView._collider_boxes(type.cube_cells(), type.size)


	## Replaces the surfaces of a mesh with the merged ones, leaving out the
	## cubes at the cells given, and any material left with no cube.
	func draw_into(target: ArrayMesh, hidden: Dictionary) -> void:
		target.clear_surfaces()
		for surface in surfaces:
			var arrays := surface.arrays_without(hidden)
			if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			target.surface_set_material(target.get_surface_count() - 1, surface.material)


## The cubes' triangles that a material draws, one cube after the other, each
## with its own indices so any of them can be left out.
class Surface:
	var material: Material
	## The vertex arrays of every cube, as Mesh.add_surface_from_arrays takes
	## them, except the indices.
	var arrays := []
	## The indices of each cube into the arrays above, by cell.
	var cube_indices := {}


	func _init(surface_material: Material) -> void:
		material = surface_material
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()


	## What is wrong with a cube's surface arrays for merging, or "" when
	## nothing is: only the arrays in _PER_VERTEX are merged, so a custom
	## array, or bones and weights, would be dropped without a word.
	static func source_problem(source: Array) -> String:
		for key: int in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			if source[key] != null:
				return "the array %d of a cube would be dropped" % key
		return ""


	## What is wrong with the merged arrays, or "" when nothing is: each array
	## in _PER_VERTEX has an entry for every vertex (a tangent is four floats).
	## Cubes that do not all have the same arrays break it.
	func length_problem() -> String:
		var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for key: int in _PER_VERTEX:
			if arrays[key] == null:
				continue
			var entries: int = arrays[key].size() / (4 if key == Mesh.ARRAY_TANGENT else 1)
			if entries != count:
				return "the array %d has %d entries for %d vertices" % [key, entries, count]
		return ""


	## Adds a cube's surface, its mesh centred on the cube, placed at the
	## cube's centre in the piece.
	func add_cube(cell: Vector3i, centre: Vector3, source: Array) -> void:
		assert(Surface.source_problem(source) == "", Surface.source_problem(source))
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var first := vertices.size()
		var placed: PackedVector3Array = Transform3D(Basis.IDENTITY, centre) * (source[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		vertices.append_array(placed)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		for key: int in _PER_VERTEX:
			if source[key] == null:
				continue
			if arrays[key] == null:
				arrays[key] = source[key].duplicate()
			else:
				var merged: Variant = arrays[key]
				merged.append_array(source[key])
				arrays[key] = merged
		var indices := PackedInt32Array()
		if source[Mesh.ARRAY_INDEX] == null:
			indices.resize(placed.size())
			for i in placed.size():
				indices[i] = first + i
		else:
			var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
			indices.resize(source_indices.size())
			for i in source_indices.size():
				indices[i] = first + source_indices[i]
		cube_indices[cell] = indices


	## The arrays of the surface with the cubes at the cells given left out.
	func arrays_without(hidden: Dictionary) -> Array:
		var result := arrays.duplicate()
		var indices := PackedInt32Array()
		for cell: Vector3i in cube_indices:
			if not hidden.has(cell):
				indices.append_array(cube_indices[cell])
		result[Mesh.ARRAY_INDEX] = indices
		return result
