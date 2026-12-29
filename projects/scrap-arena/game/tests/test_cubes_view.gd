extends SceneTree

## Cube structures 1a, task 2: a piece drawn and collided from its cubes. A
## PieceView builds the piece's mesh, one surface for each material, and its
## colliders, the fewest boxes that cover the cubes, from its type's cube
## model. Pieces of a type share one mesh until a cube of one is hidden; the
## materials are always the type's own. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_view.gd
## Prints one line per check and exits with code 0 only when all pass.

const WALL := preload("res://data/structures/brick_wall.tres")
const PAINT := Color(0.2, 0.33, 0.52)
## A triangle smaller than this, in square metres, is not one: a hidden cube's
## are collapsed to nothing.
const MIN_AREA := 1e-6
## How far a cell's box is shrunk, in metres, to look for triangles inside it
## and not on its faces.
const SHRINK := 0.001
const TOLERANCE := 1e-4

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_a_new_view_draws_and_collides_every_cube()
	await _check_hiding_a_cube()
	_check_pieces_share_a_mesh_until_one_hides_a_cube()
	_check_a_painted_type_draws_with_its_paint()
	await _check_colliders_are_rebuilt_under_the_falling_body()
	_check_hiding_every_cube()
	_check_merge_problems_are_reported()

	print("cubes view: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_a_new_view_draws_and_collides_every_cube() -> void:
	var body := _body()
	var view := PieceView.new(WALL, body)
	var cells := WALL.cube_cells()
	_expect(view.standing_count() == cells.size() and cells.all(view.is_standing),
		"%s: every one of its %d cubes stands" % [WALL.id, cells.size()])
	_expect(view.mesh.get_parent() == body and view.colliders.all(func(c: CollisionShape3D) -> bool: return c.get_parent() == body),
		"the mesh and the colliders are children of the node given")

	var alone := cells.all(func(cell: Vector3i) -> bool:
		var centre := PieceType.cell_center(cell, WALL.size)
		return view.colliders.filter(func(c: CollisionShape3D) -> bool: return _box_of(c).has_point(centre)).size() == 1)
	_expect(alone, "the centre of each cube lies in exactly one collider")

	var union := _union_of(view.colliders)
	var narrow := WALL.size - Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
	var off := maxf(_largest(union.position + narrow / 2.0), _largest(union.end - narrow / 2.0))
	_expect(off <= TOLERANCE,
		"the colliders together are the piece's box, narrowed by the joint on x and z, centred (%s, wanted %s)" % [union.size, narrow])
	_expect(view.colliders.size() == 1, "a solid wall is covered by one box (%d)" % view.colliders.size())

	var materials := _materials_of(WALL)
	var drawn := view.mesh.mesh as ArrayMesh
	_expect(drawn.get_surface_count() == materials.size(),
		"the mesh has a surface for each of the %d materials of the cubes (%d)" % [materials.size(), drawn.get_surface_count()])
	_expect(range(drawn.get_surface_count()).all(func(i: int) -> bool: return materials.has(drawn.surface_get_material(i))),
		"each surface draws with a material of the type's cubes, not a copy")
	var triangles := _triangle_count(WALL.cube_pieces().values())
	_expect(_triangles_of(drawn).size() == triangles, "the mesh has the triangles of every cube (%d)" % triangles)
	var cell := Vector3i(4, 4, 0)
	var expected := Transform3D(Basis.IDENTITY, PieceType.cell_center(cell, WALL.size))
	_expect(view.cube_transform(cell).is_equal_approx(expected) and view.cube_mesh(cell) == WALL.cube_pieces()[cell]
		and view.cube_mesh(Vector3i(40, 0, 0)) == null,
		"a cube's mesh is its piece of the model and its transform puts it at its cell's centre")
	body.free()


func _check_hiding_a_cube() -> void:
	var body := _body()
	var view := PieceView.new(WALL, body)
	var cell := Vector3i(4, 4, 0)
	var centre := PieceType.cell_center(cell, WALL.size)
	await _physics_frames(2)
	_expect(not _ray_along_z(body, centre).is_empty(), "a ray along z through the middle of the wall hits it")
	var before := _triangles_inside(view.mesh.mesh as ArrayMesh, cell)
	var drawn_before := _triangles_of(view.mesh.mesh as ArrayMesh).size()
	var cube_triangles := _triangle_count([WALL.cube_pieces()[cell]])

	var collider_nodes := view.colliders.duplicate()
	view.hide_cell(cell)
	var after := _triangles_inside(view.mesh.mesh as ArrayMesh, cell)
	_expect(before > 0 and after == 0,
		"hiding a cube leaves no triangle in its box (%d before, %d after)" % [before, after])
	_expect(_triangles_of(view.mesh.mesh as ArrayMesh).size() == drawn_before - cube_triangles,
		"and only that cube's %d triangles go" % cube_triangles)
	_expect(not view.is_standing(cell) and view.standing_count() == WALL.cube_cells().size() - 1
		and view.is_standing(Vector3i(3, 4, 0)),
		"the cube is no longer standing, the others are")
	_expect(view.colliders == collider_nodes, "hiding a cube does not rebuild the colliders")
	view.hide_cell(cell)
	view.hide_cell(Vector3i(40, 0, 0))
	_expect(view.standing_count() == WALL.cube_cells().size() - 1, "hiding a cube twice, or one that is not there, changes nothing")

	view.rebuild_colliders()
	await _physics_frames(2)
	_expect(_ray_along_z(body, centre).is_empty(), "after the colliders are rebuilt, the same ray hits nothing")
	_expect(not _ray_along_z(body, centre + Vector3(1.0, 0.0, 0.0)).is_empty(), "and a ray through another cube still hits")
	var alone := WALL.cube_cells().all(func(c: Vector3i) -> bool:
		var inside := view.colliders.filter(func(box: CollisionShape3D) -> bool:
			return _box_of(box).has_point(PieceType.cell_center(c, WALL.size))).size()
		return inside == (1 if view.is_standing(c) else 0))
	_expect(alone, "each standing cube's centre is in exactly one collider, the hidden one's in none")
	var overlap := 0.0
	for i in view.colliders.size():
		for j in range(i + 1, view.colliders.size()):
			overlap += _volume(_box_of(view.colliders[i]).intersection(_box_of(view.colliders[j])))
	var covered := 0.0
	for collider in view.colliders:
		covered += _volume(_box_of(collider))
	var standing := _standing_volume(view, WALL)
	_expect(view.colliders.size() > 1 and overlap <= TOLERANCE and absf(covered - standing) <= TOLERANCE,
		"after a hide, %d boxes that do not overlap cover the standing cubes, joint left out (%.4f m3, wanted %.4f)"
			% [view.colliders.size(), covered, standing])
	body.free()


func _check_pieces_share_a_mesh_until_one_hides_a_cube() -> void:
	var body := _body()
	var first := PieceView.new(WALL, body)
	var second := PieceView.new(WALL, body)
	var third := PieceView.new(WALL, body)
	_expect(first.mesh.mesh == second.mesh.mesh and second.mesh.mesh == third.mesh.mesh, "pieces of a type draw one shared mesh")
	var cell := Vector3i(2, 2, 0)
	var shared_triangles := _triangles_of(second.mesh.mesh as ArrayMesh).size()
	first.hide_cell(cell)
	_expect(first.mesh.mesh != second.mesh.mesh and second.mesh.mesh == third.mesh.mesh,
		"a piece that hides a cube gets a mesh of its own, the others keep the shared one")
	_expect(_triangles_inside(second.mesh.mesh as ArrayMesh, cell) > 0
		and _triangles_of(second.mesh.mesh as ArrayMesh).size() == shared_triangles,
		"and the shared mesh still draws the cube")
	var own := first.mesh.mesh
	first.hide_cell(Vector3i(5, 5, 0))
	_expect(first.mesh.mesh == own and _triangles_inside(first.mesh.mesh as ArrayMesh, cell) == 0
		and _triangles_inside(first.mesh.mesh as ArrayMesh, Vector3i(5, 5, 0)) == 0,
		"the piece edits its own mesh from then on")
	body.free()


## Review Focus 2: a painted copy of a piece type draws its main surface with
## the paint, as a whole piece does.
func _check_a_painted_type_draws_with_its_paint() -> void:
	var container := DistrictBuildings.painted(DistrictLevel.CONTAINER, PAINT)
	var body := _body()
	var view := PieceView.new(container, body)
	var drawn := view.mesh.mesh as ArrayMesh
	var paint := DistrictBuildings.paint(PAINT)
	var painted: Array[int] = []
	for i in drawn.get_surface_count():
		if drawn.surface_get_material(i) == paint:
			painted.append(i)
	_expect(painted.size() == 1, "the painted container draws one surface, its main one, with the paint (%s)" % [painted])
	var plain := PieceView.new(DistrictLevel.CONTAINER, body)
	_expect(plain.mesh.mesh != view.mesh.mesh and not range((plain.mesh.mesh as ArrayMesh).get_surface_count()).any(
		func(i: int) -> bool: return (plain.mesh.mesh as ArrayMesh).surface_get_material(i) == paint),
		"the unpainted container has a mesh of its own and does not draw with the paint")
	var materials := _materials_of(container)
	_expect(drawn.get_surface_count() == materials.size(),
		"its mesh has a surface for each of the %d materials of its cubes (%d)" % [materials.size(), drawn.get_surface_count()])
	var plain_drawn := plain.mesh.mesh as ArrayMesh
	var main := DistrictLevel.CONTAINER.material if DistrictLevel.CONTAINER.material else Look.material(DistrictLevel.CONTAINER.surface)
	var same_elsewhere := plain_drawn.get_surface_count() == drawn.get_surface_count()
	for i in drawn.get_surface_count() if same_elsewhere else 0:
		var plain_material := plain_drawn.surface_get_material(i)
		if plain_material == main:
			same_elsewhere = same_elsewhere and drawn.surface_get_material(i) == paint
		else:
			same_elsewhere = same_elsewhere and drawn.surface_get_material(i) == plain_material
	_expect(not painted.is_empty() and plain_drawn.surface_get_material(painted[0]) == main and same_elsewhere,
		"the paint takes the place of the main surface's material, %s, and every other surface is as on the unpainted container"
			% DistrictLevel.CONTAINER.surface)
	body.free()


## A falling piece takes over the piece's mesh and colliders (FallingPiece.replace
## reparents every child), so the colliders are rebuilt where they are now.
func _check_colliders_are_rebuilt_under_the_falling_body() -> void:
	var standing := _body()
	var view := PieceView.new(WALL, standing)
	var falling := _body()
	for child in standing.get_children():
		child.reparent(falling, false)
	view.hide_cell(Vector3i(4, 4, 0))
	view.rebuild_colliders()
	await _physics_frames(2)
	_expect(not view.colliders.is_empty() and view.colliders.all(func(c: CollisionShape3D) -> bool: return c.get_parent() == falling)
		and standing.get_children().all(func(child: Node) -> bool: return child is not CollisionShape3D),
		"the rebuilt colliders are children of the body the piece's nodes were moved to (%d)" % view.colliders.size())
	_expect(not _ray_along_z(falling, PieceType.cell_center(Vector3i(5, 4, 0), WALL.size)).is_empty()
		and _ray_along_z(falling, PieceType.cell_center(Vector3i(4, 4, 0), WALL.size)).is_empty(),
		"and they hit where cubes stand and not where one is gone")
	standing.free()
	falling.free()


func _check_hiding_every_cube() -> void:
	var body := _body()
	var view := PieceView.new(WALL, body)
	for cell in WALL.cube_cells():
		view.hide_cell(cell)
	view.rebuild_colliders()
	_expect(view.standing_count() == 0 and view.colliders.is_empty() and (view.mesh.mesh as ArrayMesh).get_surface_count() == 0,
		"a piece with no cube left draws and collides with nothing")
	body.free()


## The merge of cubes reports what it would get wrong: a custom array, which it
## does not merge, and cubes that do not all have the same arrays.
func _check_merge_problems_are_reported() -> void:
	var source: Array = (WALL.cube_pieces()[Vector3i(4, 4, 0)] as Mesh).surface_get_arrays(0)
	_expect(PieceView.Surface.source_problem(source) == "", "a cube of the kit has no array the merge would drop")
	var custom: Array = source.duplicate()
	custom[Mesh.ARRAY_CUSTOM0] = PackedByteArray()
	custom[Mesh.ARRAY_CUSTOM0].resize((source[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4)
	_expect(PieceView.Surface.source_problem(custom) != "", "a cube with a custom array is reported (%s)" % PieceView.Surface.source_problem(custom))
	var skinned: Array = source.duplicate()
	skinned[Mesh.ARRAY_BONES] = PackedInt32Array()
	_expect(PieceView.Surface.source_problem(skinned) != "", "and so is one with bones (%s)" % PieceView.Surface.source_problem(skinned))

	var surface := PieceView.Surface.new(null)
	surface.add_cube(Vector3i.ZERO, Vector3.ZERO, source)
	surface.add_cube(Vector3i.ONE, Vector3.ONE, source)
	_expect(surface.length_problem() == "", "two cubes with the same arrays merge to arrays of one length")
	var without_normals: Array = source.duplicate()
	without_normals[Mesh.ARRAY_NORMAL] = null
	var uneven := PieceView.Surface.new(null)
	uneven.add_cube(Vector3i.ZERO, Vector3.ZERO, source)
	uneven.add_cube(Vector3i.ONE, Vector3.ONE, without_normals)
	_expect(source[Mesh.ARRAY_NORMAL] != null and uneven.length_problem() != "",
		"a cube missing an array the one before had is reported (%s)" % uneven.length_problem())


## A static body in the tree on the world's layer, at the origin.
func _body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	root.add_child(body)
	return body


## What a ray along z through a point, from 2 m in front of the body to 2 m
## behind it, hits in the body.
func _ray_along_z(body: StaticBody3D, point: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3(0.0, 0.0, -2.0), point + Vector3(0.0, 0.0, 2.0), Layers.WORLD)
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit if hit.get("collider") == body else {}


## A collider's box, in the body it is a child of.
func _box_of(collider: CollisionShape3D) -> AABB:
	var size := (collider.shape as BoxShape3D).size
	return AABB(collider.position - size / 2.0, size)


func _union_of(colliders: Array[CollisionShape3D]) -> AABB:
	var union := _box_of(colliders[0])
	for collider in colliders:
		union = union.merge(_box_of(collider))
	return union


## The corners of every triangle of a mesh, as arrays of three points.
func _triangles_of(mesh: ArrayMesh) -> Array:
	var triangles := []
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, indices.size(), 3):
			triangles.append([vertices[indices[i]], vertices[indices[i + 1]], vertices[indices[i + 2]]])
	return triangles


## How many triangles of a mesh, of an area over MIN_AREA, have their middle
## inside the box of a cell shrunk by SHRINK.
func _triangles_inside(mesh: ArrayMesh, cell: Vector3i) -> int:
	var box := AABB(PieceType.cell_center(cell, WALL.size) - Vector3.ONE * (PieceType.CELL / 2.0 - SHRINK),
		Vector3.ONE * (PieceType.CELL - 2.0 * SHRINK))
	var count := 0
	for triangle: Array in _triangles_of(mesh):
		var area: float = 0.5 * (triangle[1] - triangle[0]).cross(triangle[2] - triangle[0]).length()
		if area > MIN_AREA and box.has_point((triangle[0] + triangle[1] + triangle[2]) / 3.0):
			count += 1
	return count


## The materials of a type's cubes, as keys.
func _materials_of(type: PieceType) -> Dictionary:
	var materials := {}
	for mesh: Mesh in type.cube_pieces().values():
		for i in mesh.get_surface_count():
			materials[mesh.surface_get_material(i)] = true
	return materials


## How many triangles meshes have, over all their surfaces.
func _triangle_count(meshes: Array) -> int:
	var triangles := 0
	for mesh: Mesh in meshes:
		for i in mesh.get_surface_count():
			triangles += (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return triangles


## The volume of the standing cubes of a view, each cut to the piece's box
## narrowed by the joint on x and z, as the colliders are.
func _standing_volume(view: PieceView, type: PieceType) -> float:
	var narrow := type.size - Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
	var piece_box := AABB(-narrow / 2.0, narrow)
	var volume := 0.0
	for cell in type.cube_cells():
		if view.is_standing(cell):
			var centre := PieceType.cell_center(cell, type.size)
			volume += _volume(AABB(centre - Vector3.ONE * PieceType.CELL / 2.0, Vector3.ONE * PieceType.CELL).intersection(piece_box))
	return volume


static func _volume(box: AABB) -> float:
	return box.size.x * box.size.y * box.size.z


static func _largest(v: Vector3) -> float:
	return maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
