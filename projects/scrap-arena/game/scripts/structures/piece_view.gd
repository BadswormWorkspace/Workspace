class_name PieceView
extends RefCounted

## How a building piece is drawn and hit, from the 0.5 m cubes of its type's
## cube model, and what is left of each cube. The cubes are one mesh with a
## surface for each material, the type's own, so the wear and cracks of the
## surface shader and the outline pass work as on a whole piece. The colliders
## are the fewest boxes that cover the standing cubes: far fewer shapes than
## one for each cube.
##
## Pieces of a type are the same until one loses a cube, so they share the
## mesh and the boxes, made once. A piece that hides a cube gets a mesh of its
## own, drawn from the shared arrays without the cubes that are gone. Health
## is kept only for the cubes that lost some, so the memory grows with the
## damage, not with the city.
##
## The standing cubes form face-connected groups (groups). When a piece
## comes apart, each group but one is handed to a view of its own, for a part
## of the piece (split_off): the part's view hides every cube but its own, and
## draws from the same shared arrays.

## The arrays that merge the cubes' surfaces of a material (the ones a vertex
## has, apart from its position).
const _PER_VERTEX := [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]

## The longest side a part must have for a landing to crack it, in metres, and
## the most cracks a landing opens in it (D9b of
## docs/scrap-arena/landing-damage-design.md).
const CRACK_MIN_SIDE := 3.0
const MAX_CRACKS := 3

## What the pieces of a type share, by type: a painted copy of a type is a type
## of its own, so is made on its own.
static var _shared_by_type := {}
## The cells next to a cell across each of its six faces.
const _FACES: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.DOWN, Vector3i.UP, Vector3i.FORWARD, Vector3i.BACK]

## The mesh with every cube, one surface for each material. A piece draws it
## until it hides a cube.
var mesh: MeshInstance3D
## The boxes that cover the standing cubes, in the piece's model space.
var colliders: Array[CollisionShape3D] = []
## The piece type whose cubes these are.
var type: PieceType:
	get:
		return _type
## How many times the mesh has been drawn again, and the colliders built
## again, since the view was made: counters for tests.
var redraws := 0
var collider_rebuilds := 0

var _type: PieceType
var _shared: Shared
## The cells of the cubes that are gone.
var _hidden := {}
## The health of each standing cube that has lost some, by cell.
var _health := {}
## The health lost so far, over every cube it holds or has lost.
var _lost := 0.0
## The health as built of every cube it holds or has lost: -1 for all the
## type's cubes (PieceType.built_health), else what split_off left it.
var _built := -1.0
## Whether a cube has gone since the mesh was last drawn.
var _stale := false
## The surface lookup of the mesh as drawn now, made when first asked for
## (surface_lookup); empty until then.
var _lookup := []
## The groups of the standing cubes (groups), and how many cubes were hidden
## when they were found: they hold until another cube goes.
var _groups: Array[Array] = []
var _grouped_hidden := -1
## The box of the standing cubes' cells (cell_bounds), and whether it holds.
var _cell_box := AABB()
var _cell_box_valid := false


## Builds the mesh and colliders of a piece of a type as children of a node,
## usually the piece, with every cube standing. A type without a cube model
## has no cubes, so nothing is drawn nor hit. A view made for a part
## (split_off) has no colliders until its first rebuild_colliders.
func _init(piece_type: PieceType, parent: Node3D, whole := true) -> void:
	_type = piece_type
	_shared = _shared_of(piece_type)
	mesh = MeshInstance3D.new()
	mesh.mesh = _shared.mesh
	parent.add_child(mesh)
	if whole:
		_place_colliders(_shared.boxes, parent)


## Whether the cube at a cell is drawn and hit.
func is_standing(cell: Vector3i) -> bool:
	return _type.cube_pieces().has(cell) and not _hidden.has(cell)


## How many cubes are drawn and hit.
func standing_count() -> int:
	return _type.cube_pieces().size() - _hidden.size()


## The cells of the standing cubes, in cube_cells order.
func standing_cells() -> Array[Vector3i]:
	var standing: Array[Vector3i] = []
	for cell in _type.cube_cells():
		if not _hidden.has(cell):
			standing.append(cell)
	return standing


## The health a cube has left: its type's cube_max_health until it is hit, 0
## once it is gone or where there is none.
func health(cell: Vector3i) -> float:
	if not is_standing(cell):
		return 0.0
	return _health.get(cell, _type.cube_max_health(cell))


## Takes up to amount of a cube's health and returns how much it took. A cube
## left at zero is gone: no longer standing, though it is drawn until refresh.
func damage(cell: Vector3i, amount: float) -> float:
	if amount <= 0.0 or not is_standing(cell):
		return 0.0
	var left := health(cell)
	var used := minf(amount, left)
	_lost += used
	if left - used <= 0.0:
		_health.erase(cell)
		_hidden[cell] = true
		_stale = true
		_cell_box_valid = false
	else:
		_health[cell] = left - used
	return used


## The health the cubes have left over their health as built (see
## PieceType.built_health): 1 for an untouched piece, 0 with every cube gone.
## A part counts the cubes it was split off with (split_off), and the piece
## it came from those it kept.
func health_share() -> float:
	var built := _type.built_health() if _built < 0.0 else _built
	return clampf((built - _lost) / built, 0.0, 1.0) if built > 0.0 else 0.0


## The face-connected groups of the standing cubes, two cubes joined where
## they share a face (six neighbours; an edge or a corner does not join them):
## each group's cells in cube_cells order, and the groups in the order of
## their first cells. Found again only once another cube has gone. The array
## and its groups are the view's own, kept until then: read them, do not
## modify them (copy first).
func groups() -> Array[Array]:
	if _grouped_hidden == _hidden.size():
		return _groups
	var standing := standing_cells()
	var label := {}
	for cell in standing:
		label[cell] = -1
	var count := 0
	for cell in standing:
		if label[cell] >= 0:
			continue
		label[cell] = count
		var queue: Array[Vector3i] = [cell]
		while not queue.is_empty():
			var at: Vector3i = queue.pop_back()
			for face in _FACES:
				var next := at + face
				if label.get(next, 0) == -1:
					label[next] = count
					queue.append(next)
		count += 1
	_groups = []
	for i in count:
		var group: Array[Vector3i] = []
		_groups.append(group)
	for cell in standing:
		(_groups[label[cell]] as Array[Vector3i]).append(cell)
	_grouped_hidden = _hidden.size()
	return _groups


## The standing cubes of glass, in cube_cells order: a hard landing breaks them
## all (D9b).
func glass_cells() -> Array[Vector3i]:
	return standing_cells().filter(func(cell: Vector3i) -> bool: return _type.cube_material(cell) == &"glass")


## The cracks a landing of that much damage opens in the standing cubes, its
## glass gone, at most `most` of them: each the cells of a layer to destroy.
## They open in the order of _find_cracks while the damage left pays for the
## next, which the damage does not change.
func cracks(damage_dealt: float, most := MAX_CRACKS) -> Array[Array]:
	var found := _shared.cracks_of(self) if _hidden.is_empty() and _health.is_empty() else _find_cracks()
	var opened: Array[Array] = []
	var left := damage_dealt
	for crack: Array in found:
		if opened.size() >= most or crack[1] > left:
			break
		left -= crack[1]
		opened.append(crack[0])
	return opened


## The cracks a landing can open, in order, each [its cells, what it costs]:
## a layer of cubes one cube thick across the longest side of the biggest part
## left, in the middle third of that side, where it costs least; on a tie the
## layer nearest the middle, then the lowest. It costs the health its cubes
## have left, against impacts (PieceType.IMPACT_MULTIPLIER). None in a part
## under CRACK_MIN_SIDE. Of two parts as big, the one with the first cell by
## x, y and z.
func _find_cracks() -> Array:
	var cost := {}
	for cell in standing_cells():
		if _type.cube_material(cell) != &"glass":
			cost[cell] = health(cell) / float(PieceType.IMPACT_MULTIPLIER.get(_type.cube_material(cell), 1.0))
	var parts := _parts_of(cost.keys())
	var found := []
	while found.size() < MAX_CRACKS and not parts.is_empty():
		parts.sort_custom(func(a: Array, b: Array) -> bool:
			return a.size() > b.size() if a.size() != b.size() else a.min() < b.min())
		var part: Array = parts[0]
		var low: Vector3i = part[0]
		var high: Vector3i = part[0]
		for cell: Vector3i in part:
			low = low.min(cell)
			high = high.max(cell)
		var sides := high - low + Vector3i.ONE
		var axis := sides.max_axis_index()
		if sides[axis] * PieceType.CELL < CRACK_MIN_SIDE:
			break
		var layers := {}
		for cell: Vector3i in part:
			layers[cell[axis]] = layers.get(cell[axis], 0.0) + cost[cell]
		var middle := low[axis] + (sides[axis] - 1) / 2.0
		var best := -1
		for layer in range(low[axis], high[axis] + 1):
			var away := absf(layer - middle)
			if away <= sides[axis] / 6.0 and (best < 0 or layers[layer] < layers[best]
					or layers[layer] == layers[best] and away < absf(best - middle)):
				best = layer
		found.append([part.filter(func(cell: Vector3i) -> bool: return cell[axis] == best), layers[best]])
		parts.remove_at(0)
		parts.append_array(_parts_of(part.filter(func(cell: Vector3i) -> bool: return cell[axis] != best)))
	return found


## The face-connected groups of some cells.
static func _parts_of(cells: Array) -> Array:
	var left := {}
	for cell: Vector3i in cells:
		left[cell] = true
	var parts := []
	for first: Vector3i in cells:
		if not left.erase(first):
			continue
		var part := [first]
		var at := 0
		while at < part.size():
			for face in _FACES:
				var next: Vector3i = part[at] + face
				if left.erase(next):
					part.append(next)
			at += 1
		parts.append(part)
	return parts


## A view of its own for some of the standing cubes, a part's, under parent:
## it holds the cubes at cells with the health each has left, and this view
## stops holding them, which neither counts as health lost. Both share the
## type's arrays (no type is read back from the GPU again), and neither is
## drawn again until refresh: the new one draws every cube until then, and
## has no colliders until rebuild_colliders.
func split_off(cells: Array[Vector3i], parent: Node3D) -> PieceView:
	var part := PieceView.new(_type, parent, false)
	if _built < 0.0:
		_built = _type.built_health()
	var given := {}
	for cell in cells:
		if is_standing(cell):
			given[cell] = true
	part._built = 0.0
	for cell: Vector3i in given:
		var built := _type.cube_max_health(cell)
		var lost := built - health(cell)
		if _health.has(cell):
			part._health[cell] = _health[cell]
			_health.erase(cell)
		part._built += built
		part._lost += lost
		_built -= built
		_lost -= lost
		_hidden[cell] = true
	for cell in _type.cube_cells():
		if not given.has(cell):
			part._hidden[cell] = true
	_stale = true
	part._stale = true
	_cell_box_valid = false
	return part


## Stops drawing the cube at a cell, and counts it as gone (hide_cells).
## For tests only, as hide_cells.
func hide_cell(cell: Vector3i) -> void:
	hide_cells([cell])


## Stops drawing the cubes at cells, with one redraw, and counts them as gone,
## with the health they had. The colliders stay as they are until
## rebuild_colliders, so many cubes can go at once. Only tests call it: it
## goes round the rules, so no cube flies off as a fragment, and the support
## graph, the split and the support pass never hear of it. A cube is
## destroyed in play through its piece (BuildingPiece.damage_cell, take_hit).
func hide_cells(cells: Array[Vector3i]) -> void:
	for cell in cells:
		if is_standing(cell):
			_lost += health(cell)
			_health.erase(cell)
			_hidden[cell] = true
			_stale = true
			_cell_box_valid = false
	refresh()


## Draws the mesh again, once, if a cube has gone since it was last drawn:
## from the shared arrays without the cubes that are gone, its box
## (custom_aabb) the standing cubes' (standing_bounds). Its surface lookup is
## made again when next asked for.
func refresh() -> void:
	if not _stale:
		return
	_stale = false
	redraws += 1
	if mesh.mesh == _shared.mesh:
		mesh.mesh = ArrayMesh.new()
		mesh.mesh.set_meta(&"surface_lookup_source", surface_lookup)
	_shared.draw_into(mesh.mesh as ArrayMesh, _hidden)
	mesh.custom_aabb = standing_bounds()
	_lookup = []


## The box round the standing cubes' meshes, in the piece's model space; an
## empty box with none.
func standing_bounds() -> AABB:
	var box := AABB()
	var first := true
	for cell in _type.cube_cells():
		if _hidden.has(cell):
			continue
		var cube: AABB = _shared.cube_boxes[cell]
		box = cube if first else box.merge(cube)
		first = false
	return box


## The box round the standing cubes' cells, in the piece's model space: for
## an untouched piece, its type's box where its cubes fill it; an empty box
## with none standing.
func cell_bounds() -> AABB:
	if _hidden.is_empty():
		return _shared.cell_box
	if not _cell_box_valid:
		_cell_box = Shared.cells_box(standing_cells(), _type.size)
		_cell_box_valid = true
	return _cell_box


## What ImpactEffects casts a shot against to find the surface it hit, for the
## mesh as drawn now: [the TriangleMesh of its faces, surface by surface,
## where each surface's faces end in it, the box of each surface]. Made from
## the shared arrays on the CPU, the cubes that are gone left out, and kept
## until the next redraw; an untouched piece's is its type's, made once. The
## view's meshes carry it as their &"surface_lookup_source" meta.
func surface_lookup() -> Array:
	if mesh.mesh == _shared.mesh:
		return _shared.lookup()
	if _lookup.is_empty():
		_lookup = _shared.lookup_without(_hidden)
	return _lookup


## Covers the standing cubes with boxes again, children of the node the
## colliders are children of now, which after a fall is the falling body.
func rebuild_colliders() -> void:
	var parent := colliders[0].get_parent() if not colliders.is_empty() else mesh.get_parent()
	collider_rebuilds += 1
	_place_colliders(_collider_boxes(standing_cells(), _type.size), parent)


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


## The mesh with every cube that every undamaged piece of a type draws, the
## same one its pieces' views draw until they hide a cube; made once, as for
## the type's first piece. A stand-in draws a piece with it (StandIn).
static func shared_mesh(type: PieceType) -> ArrayMesh:
	return _shared_of(type).mesh


## The box round every cube's cell of a type, in a piece's model space: what
## cell_bounds gives for an undamaged piece of it.
static func shared_cell_box(type: PieceType) -> AABB:
	return _shared_of(type).cell_box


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
	## The box of each cube's mesh, placed at its cell, by cell.
	var cube_boxes := {}
	## The box round every cube's cell (see PieceView.cell_bounds).
	var cell_box := AABB()
	## The surface lookup of the mesh with every cube (see
	## PieceView.surface_lookup), made when first asked for.
	var _lookup := []
	## The cracks of an untouched piece (PieceView._find_cracks), found once for
	## the cube_health they were found with.
	var _cracks := []
	var _cracks_for := -1.0


	func _init(type: PieceType) -> void:
		var pieces := type.cube_pieces()
		var by_material := {}
		for cell in type.cube_cells():
			var piece: Mesh = pieces[cell]
			var centre := PieceType.cell_center(cell, type.size)
			var box := piece.get_aabb()
			cube_boxes[cell] = AABB(box.position + centre, box.size)
			# Read once, and the type measures the cube's material from them.
			var arrays := type.cube_arrays(cell)
			for i in piece.get_surface_count():
				var material := piece.surface_get_material(i)
				if not by_material.has(material):
					by_material[material] = Surface.new(material)
					surfaces.append(by_material[material])
				(by_material[material] as Surface).add_cube(cell, centre, arrays[i])
		for surface in surfaces:
			assert(surface.length_problem() == "", "%s: %s" % [type.id, surface.length_problem()])
		draw_into(mesh, {})
		mesh.set_meta(&"surface_lookup_source", lookup)
		boxes = PieceView._collider_boxes(type.cube_cells(), type.size)
		cell_box = cells_box(type.cube_cells(), type.size)


	## The box round cells of a piece of a size, in its model space, on the
	## grid of its cells; an empty box for no cells.
	static func cells_box(cells: Array[Vector3i], piece_size: Vector3) -> AABB:
		if cells.is_empty():
			return AABB()
		var low := cells[0]
		var high := cells[0]
		for cell in cells:
			low = low.min(cell)
			high = high.max(cell)
		return AABB(-piece_size / 2.0 + Vector3(low) * PieceType.CELL, Vector3(high - low + Vector3i.ONE) * PieceType.CELL)


	## The cracks a landing can open in an untouched piece, asked for by one.
	func cracks_of(untouched: PieceView) -> Array:
		if _cracks_for != untouched.type.cube_health:
			_cracks_for = untouched.type.cube_health
			_cracks = untouched._find_cracks()
		return _cracks


	## The surface lookup of the mesh with every cube, made once.
	func lookup() -> Array:
		if _lookup.is_empty():
			_lookup = lookup_without({})
		return _lookup


	## The surface lookup of the mesh draw_into draws without the cubes at the
	## cells given: its surfaces are the same, in the same order.
	func lookup_without(hidden: Dictionary) -> Array:
		var faces := PackedVector3Array()
		var ends := PackedInt32Array()
		var surface_boxes: Array[AABB] = []
		for surface in surfaces:
			var start := faces.size()
			var box := AABB()
			var any := false
			for cell: Vector3i in surface.cube_faces:
				if hidden.has(cell):
					continue
				faces.append_array(surface.cube_faces[cell])
				box = box.merge(cube_boxes[cell]) if any else cube_boxes[cell]
				any = true
			if faces.size() == start:
				continue
			ends.append(faces.size() / 3)
			surface_boxes.append(box)
		var triangles := TriangleMesh.new()
		if not faces.is_empty():
			triangles.create_from_faces(faces)
		return [triangles, ends, surface_boxes]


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
	## The corners of each cube's triangles, three to a triangle, placed in the
	## piece, by cell: what a surface lookup casts against.
	var cube_faces := {}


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
		var faces := PackedVector3Array()
		if source[Mesh.ARRAY_INDEX] == null:
			indices.resize(placed.size())
			for i in placed.size():
				indices[i] = first + i
			faces = placed
		else:
			var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
			indices.resize(source_indices.size())
			faces.resize(source_indices.size())
			for i in source_indices.size():
				indices[i] = first + source_indices[i]
				faces[i] = placed[source_indices[i]]
		cube_indices[cell] = indices
		cube_faces[cell] = faces


	## The arrays of the surface with the cubes at the cells given left out.
	func arrays_without(hidden: Dictionary) -> Array:
		var result := arrays.duplicate()
		var indices := PackedInt32Array()
		for cell: Vector3i in cube_indices:
			if not hidden.has(cell):
				indices.append_array(cube_indices[cell])
		result[Mesh.ARRAY_INDEX] = indices
		return result
