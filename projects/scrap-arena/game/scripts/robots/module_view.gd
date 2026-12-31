class_name ModuleView
extends RefCounted

## How one module of a robot is drawn and hit. All its cubes are one mesh,
## drawn with a shader that reads each cube's colour from a small texture and
## hides the cubes that are gone, so damage changes a texel and never the mesh.
## A module with a model draws its pieces; one without draws boxes, with a
## small gap where they face another module. The colliders are the fewest
## boxes that cover the standing cubes, rebuilt when one goes: far fewer shapes
## to move and to cast rays against than one per cube.

const SHADER := preload("res://shaders/module.gdshader")
## Gap left on each side of a box that faces another module or empty space, so
## modules read as separate pieces.
const GAP := 0.04
## Size of the barrel tip drawn past a weapon's muzzle cube, across and along.
const TIP_ACROSS := 0.25
const TIP_ALONG := 0.4
## How much soot covers the wreck of a destroyed robot, from 0 to 1: dark enough
## to tell it from a live one across the arena.
const BURNT := 0.93

var mesh: MeshInstance3D
var colliders: Array[CollisionShape3D] = []
## How the mesh moves on its own, in robot space after the pose: for a wheel,
## its spin, steer and suspension travel (see WheelMotion). Only the mesh
## moves; the colliders stay where the pose puts them. Call place() after
## setting it.
var motion := Transform3D.IDENTITY
## How the whole robot's drawn body leans, in robot space, over the pose (see
## WheelMotion). Like motion, it moves only the mesh.
var lean := Transform3D.IDENTITY
## Where a shot's recoil has jolted the mesh, in robot space after everything
## else (see ShotRecoil). It is seen only: the colliders, the muzzle and the
## fragments that break off do not know of it. Set it with set_kick.
var kick := Transform3D.IDENTITY

# Weak, as the module holds its view.
var _module_ref: WeakRef
var _module: RobotModule:
	get:
		return _module_ref.get_ref()
var _image: Image
var _texture: ImageTexture
var _box_centers: Array[Vector3] = []
var _pieces: Dictionary


## Builds the mesh and colliders of a module as children of a node, usually
## its robot. Cubes are numbered in the order they stand now.
func _init(module: RobotModule, parent: Node3D, pieces: Dictionary) -> void:
	_module_ref = weakref(module)
	_pieces = pieces
	for i in module.cubes.size():
		module.cubes[i].index = i
	_image = Image.create(maxi(module.cubes.size(), 1), 1, false, Image.FORMAT_RGBA8)
	_image.fill(Color.WHITE)
	_texture = ImageTexture.create_from_image(_image)
	mesh = MeshInstance3D.new()
	mesh.name = "%s_%d_%d_%d" % [module.type.id, module.origin.x, module.origin.y, module.origin.z]
	mesh.mesh = _build_mesh()
	parent.add_child(mesh)
	rebuild_colliders(parent)


## Whether a cube is drawn as a piece of the module's model.
func has_piece(cube: RobotModule.Cube) -> bool:
	return _pieces.has(cube.offset)


## The mesh that draws one cube on its own, centred on the cube, for a fragment
## that flies off: its piece of the model, or a box in its colour. Null for a
## cube of a model with no piece there.
func cube_mesh(cube: RobotModule.Cube) -> Mesh:
	if has_piece(cube):
		return _pieces[cube.offset]
	if not _pieces.is_empty():
		return null
	var box := BoxMesh.new()
	box.size = cube.box_size
	box.material = Graybox.make_material(cube.color)
	return box


## Where cube_mesh sits in robot space, where the module's joint has turned it
## and its motion and lean have moved it.
func cube_transform(cube: RobotModule.Cube) -> Transform3D:
	var center := RobotModule.cell_center(cube.cell)
	var placed := lean * _module.pose() * motion
	if has_piece(cube):
		return placed * Transform3D(RobotModule.facing_basis(_module.facing), center)
	return placed * Transform3D(Basis.IDENTITY, center + cube.box_offset)


## Sets the colour a cube's material is multiplied by. Pass upload = false
## while setting several, then call upload once.
func set_color(cube: RobotModule.Cube, color: Color, upload_now := true) -> void:
	cube.color = color
	_image.set_pixel(cube.index, 0, Color(color, 1.0))
	if upload_now:
		upload()


func hide_cube(cube: RobotModule.Cube) -> void:
	_image.set_pixel(cube.index, 0, Color(0, 0, 0, 0))
	upload()


## Draws the module burnt, as part of the wreck of a destroyed robot.
func burn() -> void:
	for surface in mesh.mesh.get_surface_count():
		(mesh.mesh.surface_get_material(surface) as ShaderMaterial).set_shader_parameter(&"burnt", BURNT)


## Covers the module with a flat colour, by a strength from 0, not at all, to 1.
func light_up(color: Color, strength: float) -> void:
	for surface in mesh.mesh.get_surface_count():
		var material: ShaderMaterial = mesh.mesh.surface_get_material(surface)
		material.set_shader_parameter(&"lit_color", color)
		material.set_shader_parameter(&"lit", strength)


func upload() -> void:
	_texture.update(_image)


## Covers the standing cubes with the fewest boxes found by growing each box
## along x, then z, then y, and puts them where the joint has turned them.
func rebuild_colliders(parent: Node3D) -> void:
	var cells: Array[Vector3i] = []
	for cube in _module.cubes:
		cells.append(cube.cell)
	var boxes := cover(cells)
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
	_box_centers.clear()
	for i in boxes.size():
		var box := boxes[i]
		(colliders[i].shape as BoxShape3D).size = box.size * RobotModule.CELL_SIZE
		_box_centers.append((box.position + box.size * 0.5) * RobotModule.CELL_SIZE)
	place()


## Moves the mesh and colliders to where the module's joint has turned them,
## and the mesh on by its motion, lean and kick.
func place() -> void:
	var pose := _module.pose()
	_place_mesh(pose)
	for i in colliders.size():
		colliders[i].transform = pose * Transform3D(Basis.IDENTITY, _box_centers[i])


## Jolts the mesh alone (see kick), leaving the colliders untouched.
func set_kick(to: Transform3D) -> void:
	if kick == to:
		return
	kick = to
	_place_mesh(_module.pose())


func _place_mesh(pose: Transform3D) -> void:
	mesh.transform = kick * lean * pose * motion


## Moves the mesh and colliders to another body, keeping where they are. The
## mesh no longer leans or recoils: what comes off is drawn where it is hit.
func move_to(body: Node3D) -> void:
	if lean != Transform3D.IDENTITY or kick != Transform3D.IDENTITY:
		lean = Transform3D.IDENTITY
		kick = Transform3D.IDENTITY
		place()
	for node: Node3D in [mesh] + colliders:
		node.reparent(body, true)


func free_nodes() -> void:
	for node: Node3D in [mesh] + colliders:
		if node.get_parent():
			node.get_parent().remove_child(node)
		node.queue_free()
	colliders.clear()


## Boxes, in cells, that together hold every given cell exactly once.
static func cover(cells: Array[Vector3i]) -> Array[AABB]:
	var left := {}
	for cell in cells:
		left[cell] = true
	var sorted := cells.duplicate()
	sorted.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return [a.y, a.z, a.x] < [b.y, b.z, b.x])
	var boxes: Array[AABB] = []
	for start: Vector3i in sorted:
		if not left.has(start):
			continue
		var size := Vector3i.ONE
		while left.has(start + Vector3i(size.x, 0, 0)):
			size.x += 1
		while _all_left(left, start + Vector3i(0, 0, size.z), Vector3i(size.x, 1, 1)):
			size.z += 1
		while _all_left(left, start + Vector3i(0, size.y, 0), Vector3i(size.x, 1, size.z)):
			size.y += 1
		for x in size.x:
			for y in size.y:
				for z in size.z:
					left.erase(start + Vector3i(x, y, z))
		boxes.append(AABB(Vector3(start), Vector3(size)))
	return boxes


static func _all_left(left: Dictionary, low: Vector3i, size: Vector3i) -> bool:
	for x in size.x:
		for y in size.y:
			for z in size.z:
				if not left.has(low + Vector3i(x, y, z)):
					return false
	return true


func _build_mesh() -> ArrayMesh:
	# One surface per material: the boxes share one, a model brings its own.
	var groups := {}
	var muzzle := _module.cube_at(_module.muzzle_cell()) if _module.type.is_weapon() else null
	for cube in _module.cubes:
		if has_piece(cube):
			var piece: Mesh = _pieces[cube.offset]
			var place_piece := Transform3D(RobotModule.facing_basis(_module.facing), RobotModule.cell_center(cube.cell))
			var surfaces := _surfaces_of(piece)
			for surface in surfaces.size():
				_append(groups, piece.surface_get_material(surface), surfaces[surface], place_piece, cube.index)
			continue
		if not _pieces.is_empty():
			# A model with no piece here: the cube is felt, not seen.
			continue
		_fit_box(cube)
		var center := RobotModule.cell_center(cube.cell) + cube.box_offset
		_append(groups, null, _unit_box(), Transform3D(Basis.from_scale(cube.box_size), center), cube.index)
		if cube == muzzle:
			# A barrel tip along the facing, so the firing direction is visible.
			var along := Vector3(_module.facing)
			var tip_size := Vector3.ONE * TIP_ACROSS + along.abs() * (TIP_ALONG - TIP_ACROSS)
			var tip_center := RobotModule.cell_center(cube.cell) \
				+ RobotModule.facing_basis(_module.facing) * _module.type.muzzle_offset \
				+ along * (RobotModule.CELL_SIZE * 0.5 + TIP_ALONG * 0.5)
			_append(groups, null, _unit_box(), Transform3D(Basis.from_scale(tip_size), tip_center), cube.index)
	var result := ArrayMesh.new()
	for key: Variant in groups:
		var group: Dictionary = groups[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = group["vertices"]
		arrays[Mesh.ARRAY_NORMAL] = group["normals"]
		arrays[Mesh.ARRAY_TEX_UV2] = group["uv2"]
		arrays[Mesh.ARRAY_INDEX] = group["indices"]
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, _material_like(group["source"]))
	return result


func _append(groups: Dictionary, source: Material, arrays: Array, place: Transform3D, index: int) -> void:
	var key: Variant = source if source else &"box"
	if not groups.has(key):
		groups[key] = {"source": source, "vertices": PackedVector3Array(), "normals": PackedVector3Array(),
			"uv2": PackedVector2Array(), "indices": PackedInt32Array()}
	var group: Dictionary = groups[key]
	var vertices: PackedVector3Array = group["vertices"]
	var normals: PackedVector3Array = group["normals"]
	var uv2: PackedVector2Array = group["uv2"]
	var indices: PackedInt32Array = group["indices"]
	var first := vertices.size()
	var normal_basis := place.basis.inverse().transposed()
	var source_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in source_vertices.size():
		vertices.append(place * source_vertices[i])
		normals.append((normal_basis * source_normals[i]).normalized())
		uv2.append(Vector2(index + 0.5, 0.5))
	var source_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if source_indices.is_empty():
		for i in source_vertices.size():
			indices.append(first + i)
	else:
		for i in source_indices:
			indices.append(first + i)
	group["vertices"] = vertices
	group["normals"] = normals
	group["uv2"] = uv2
	group["indices"] = indices


func _material_like(source: Material) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"cube_state", _texture)
	material.set_shader_parameter(&"grime_amount", _module.type.grime)
	var standard := source as BaseMaterial3D
	if standard:
		material.set_shader_parameter(&"albedo", standard.albedo_color)
		material.set_shader_parameter(&"metallic", standard.metallic)
		material.set_shader_parameter(&"roughness", standard.roughness)
	return material


## Sizes a cube's box so that cubes of one module touch and a gap separates
## them from other modules and from empty space.
func _fit_box(cube: RobotModule.Cube) -> void:
	var half := RobotModule.CELL_SIZE * 0.5
	var low := Vector3.ONE * (half - GAP)
	var high := low
	for axis in 3:
		var step := Vector3i.ZERO
		step[axis] = 1
		if _module.cube_at(cube.cell + step):
			high[axis] = half
		if _module.cube_at(cube.cell - step):
			low[axis] = half
	cube.box_size = low + high
	cube.box_offset = (high - low) * 0.5


## The arrays of each surface of each model piece, by mesh, read once: with a
## renderer, reading a mesh's arrays fetches them back from it, and a model's
## pieces are read again for every robot built, as the debug hangar builds one
## at every edit and every start of its preview loop.
static var _surfaces_by_mesh := {}


static func _surfaces_of(piece: Mesh) -> Array:
	if not _surfaces_by_mesh.has(piece):
		var surfaces := []
		for surface in piece.get_surface_count():
			surfaces.append(piece.surface_get_arrays(surface))
		_surfaces_by_mesh[piece] = surfaces
	return _surfaces_by_mesh[piece]


static var _unit_box_arrays: Array = []


static func _unit_box() -> Array:
	if _unit_box_arrays.is_empty():
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		_unit_box_arrays = box.get_mesh_arrays()
	return _unit_box_arrays
