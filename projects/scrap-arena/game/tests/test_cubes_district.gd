extends SceneTree

## Cube structures 1a, task 3: the district's pieces drawn and collided from
## their cubes. Every piece whose type has a cube model draws its PieceView's
## mesh and collides as its boxes, which together are the piece's box narrowed
## by the joint, turned pieces included, and each of which is the box of the
## cubes it covers, one by one. A piece knocked over takes its cubes with it,
## a hidden cube stays hidden, and its boxes are rebuilt on the falling body.
## The M1 arena's house, which has no cube model, is drawn and collided as
## before, each piece as one box of the size its place in the house gives it.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_district.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const M1_SCENE := "res://scenes/arena.tscn"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
## How long a knocked over pole may take to settle, in physics frames: past
## FallingPiece.MAX_FALL_SECONDS.
const SETTLE_FRAMES := 720
## A triangle smaller than this, in square metres, is not one.
const MIN_AREA := 1e-6
## How far a cell's box is shrunk, in metres, to look for triangles inside it
## and not on its faces.
const SHRINK := 0.001
const TOLERANCE := 1e-3
## The types whose cubes do not fill their box, so their boxes together are
## the box of their cubes rather than the piece's, with why. The light pole's
## box is 9 m high, but its model ends at 8.9 m: the top cell holds less than
## the kit's MIN_CUBE_VOLUME, so the kit joins it to the cube below (see
## art/kit/build_kit.py, cubes_of), and its cubes stop at 8.5 m.
const SHORT_OF_THEIR_BOX := {&"light_pole": "its top cell is a scrap joined to the cube below"}

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	await _check_the_district_is_drawn_from_cubes()
	await _check_the_m1_house_is_drawn_whole()

	print("cubes district: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_district_is_drawn_from_cubes() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var buildings := arena.find_children("*", "Building", true, false)
	var checked := 0
	var without := PackedStringArray()
	var miscounted := PackedStringArray()
	var undrawn := PackedStringArray()
	var off := PackedStringArray()
	var turned := PackedStringArray()
	var short := PackedStringArray()
	var boxes_off := PackedStringArray()
	var boxes := 0
	for building: Building in buildings:
		for piece in building.get_pieces():
			if piece.type.cube_pieces().is_empty():
				continue
			checked += 1
			var label := "%s/%s" % [building.name, piece.name]
			if piece.cubes == null:
				without.append(label)
				continue
			if piece.cubes.standing_count() != piece.type.cube_cells().size():
				miscounted.append(label)
			if piece.view != piece.cubes.mesh or piece.cubes.mesh.get_parent() != piece:
				undrawn.append(label)
			var shapes := piece.find_children("*", "CollisionShape3D", false, false)
			var narrow := _narrowed(piece.box())
			if SHORT_OF_THEIR_BOX.has(piece.type.id):
				narrow = narrow.intersection(_world_cells_box(piece))
				short.append(label)
			var union := _world_union(piece.cubes.colliders)
			var volume := _volume_problem(piece)
			if shapes.size() != piece.cubes.colliders.size() or not _same_box(union, narrow) or volume != "":
				off.append("%s (%s, wanted %s%s)" % [label, union, narrow, volume])
			elif piece.yaw_quarters % 2 == 1:
				turned.append(label)
			boxes += piece.cubes.colliders.size()
			var one_by_one := _boxes_problem(piece)
			if one_by_one != "":
				boxes_off.append("%s: %s" % [label, one_by_one])
	_expect(checked > 0 and without.is_empty(),
		"every piece of the district whose type has a cube model has its cubes (%d pieces; without: %s)" % [checked, without])
	_expect(miscounted.is_empty(), "each stands every cube of its type (miscounted: %s)" % [miscounted])
	_expect(undrawn.is_empty(), "each draws its cubes' mesh as its view (not: %s)" % [undrawn])
	_expect(off.is_empty(),
		"each collides as its cubes' boxes only, which do not overlap, fill its cubes and together are its box narrowed by the joint on x and z (off: %s)" % [off])
	_expect(not short.is_empty(),
		"or, for %s, the box of its cubes narrowed so: %s (%s)" % [SHORT_OF_THEIR_BOX.keys(), SHORT_OF_THEIR_BOX.values(), short])
	_expect(not turned.is_empty(), "turned a quarter too, as %s" % [turned])
	_expect(boxes > 0 and boxes_off.is_empty(),
		"each of their %d boxes, one by one, is the box of the cubes whose centres it holds, all of them cubes of the piece, narrowed by the joint only on the piece's outer x and z faces, and each cube is in one box (off: %s)" % [
			boxes, ", ".join(boxes_off.slice(0, 5)) if not boxes_off.is_empty() else "none"])

	var wall := DistrictLevel.CONTAINER
	_expect(BuildingPiece.size_problem(wall, wall.size) == "" and BuildingPiece.size_problem(wall, wall.size + Vector3(1.0, 0.0, 0.0)) != "",
		"a piece whose size is not its cube type's is reported (%s)" % BuildingPiece.size_problem(wall, wall.size + Vector3(1.0, 0.0, 0.0)))

	await _check_a_knocked_over_pole_keeps_its_cubes(arena.get_node("LightPole0") as Building)
	arena.free()
	await _physics_frames(2)


## Review Focus 3: a pole knocked over falls as a body that draws the pole's
## mesh, with the cube it lost still gone, its wear pinned where it stood, and
## its boxes rebuilt on the body.
func _check_a_knocked_over_pole_keeps_its_cubes(building: Building) -> void:
	var pole := building.find_piece("LightPole")
	var cubes := pole.cubes
	_expect(cubes != null, "the light pole has its cubes")
	if cubes == null:
		return
	var type := pole.type
	var cells := type.cube_cells()
	var cell := cells[cells.size() / 2]
	var before := _triangles_inside(cubes.mesh.mesh as ArrayMesh, cell, type.size)
	var rest_frame := pole.rest_frame
	cubes.hide_cell(cell)
	var fell: Array[FallingPiece] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies), CONNECT_ONE_SHOT)
	building.knock_over(pole, Vector3(4.0, 0.0, 0.0))
	_expect(fell.size() == 1, "knocking the pole over drops it as one body (%d)" % fell.size())
	if fell.size() != 1:
		return
	var body := fell[0]
	for i in SETTLE_FRAMES:
		if body.is_settled:
			break
		await physics_frame
	_expect(body.is_settled, "the pole settles")
	_expect(body.view == cubes.mesh and cubes.mesh.get_parent() == body,
		"the falling body draws the pole's cubes' mesh")
	var pinned := rest_frame * body.view.transform
	var view := body.view
	var wear_pinned := _is_vector(view, &"rest_origin", pinned.origin) and _is_vector(view, &"rest_x", pinned.basis.x)
	wear_pinned = wear_pinned and _is_vector(view, &"rest_y", pinned.basis.y) and _is_vector(view, &"rest_z", pinned.basis.z)
	var moved := not view.global_transform.is_equal_approx(pinned)
	_expect(wear_pinned and moved,
		"and keeps its wear pinned where the pole stood: its rest_origin and rest_x, _y, _z are the pole's rest frame, though it has moved (%s)" % [view.get_instance_shader_parameter(&"rest_origin")])
	var after := _triangles_inside(cubes.mesh.mesh as ArrayMesh, cell, type.size)
	_expect(before > 0 and after == 0 and not cubes.is_standing(cell) and cubes.standing_count() == cells.size() - 1,
		"the cube hidden before the fall is still hidden (%d triangles in its cell before, %d after)" % [before, after])
	cubes.rebuild_colliders()
	var shapes := body.find_children("*", "CollisionShape3D", false, false)
	_expect(not cubes.colliders.is_empty() and shapes.size() == cubes.colliders.size()
		and cubes.colliders.all(func(c: CollisionShape3D) -> bool: return c.get_parent() == body),
		"rebuilding its colliders puts its %d boxes on the body, and no other shape" % cubes.colliders.size())
	var covered := cells.all(func(c: Vector3i) -> bool:
		var centre := PieceType.cell_center(c, type.size)
		var inside := cubes.colliders.filter(func(box: CollisionShape3D) -> bool: return _local_box(box).has_point(centre)).size()
		return inside == (0 if c == cell else 1))
	_expect(covered, "each standing cube's centre is in one of the body's boxes, the hidden one's in none")


## Whether an instance shader parameter of a mesh is set to a vector.
func _is_vector(view: GeometryInstance3D, parameter: StringName, wanted: Vector3) -> bool:
	var value: Variant = view.get_instance_shader_parameter(parameter)
	return value is Vector3 and (value as Vector3).is_equal_approx(wanted)


## Review Focus 5: a type without a cube model draws and collides as before.
## Each collides as one box, the size its place in the house gives it
## (_house_size) narrowed by the joint on x and z, in the world.
func _check_the_m1_house_is_drawn_whole() -> void:
	var arena := await _arena(M1_SCENE)
	var pieces := arena.house.get_pieces()
	var wrong := PackedStringArray()
	var sizes := {}
	for piece in pieces:
		var shapes := piece.find_children("*", "CollisionShape3D", false, false)
		var place := _house_size(String(piece.name))
		var narrow := place - Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
		var whole := shapes.size() == 1 and (shapes[0] as CollisionShape3D).shape is BoxShape3D \
			and (shapes[0] as CollisionShape3D).position.is_zero_approx()
		var world_size := Vector3.ZERO
		if whole:
			var shape := (shapes[0] as CollisionShape3D).shape as BoxShape3D
			world_size = ((shapes[0] as CollisionShape3D).global_transform * AABB(-shape.size / 2.0, shape.size)).size
			sizes["(%.2f, %.2f, %.2f)" % [world_size.x, world_size.y, world_size.z]] = true
		if piece.cubes != null or not _drawn_whole(piece) or not whole or place == Vector3.ZERO or not world_size.is_equal_approx(narrow):
			wrong.append("%s (%s, wanted %s)" % [piece.name, world_size, narrow])
	_expect(not pieces.is_empty() and wrong.is_empty(),
		"the M1 house's %d pieces have no cubes, each draws its model or its box as before, and collides as one box the size of its place in the house narrowed by the joint, in the world: %s (wrong: %s)" % [
			pieces.size(), ", ".join(sizes.keys()), wrong])
	arena.free()
	await _physics_frames(2)


## The size of a piece's place in the M1 house in the world, by its name, from
## the house's layout (Building.build_house): outer pillars a pillar wide and
## the halves on the line the bays share half as wide, a storey high; walls
## between the pillars; floors and roofs over the bay to the shared line. Zero
## for a name the house has no place for.
static func _house_size(piece_name: String) -> Vector3:
	var height := Building.GROUND_STOREY if piece_name.contains("Ground") else Building.UPPER_STOREY
	var width := Building.PILLAR_WIDTH
	if piece_name.contains("Pillar"):
		var shared := piece_name.begins_with("Bay0") == piece_name.ends_with("Right")
		return Vector3(width * 0.5 if shared else width, height, width)
	if piece_name.contains("WallBack"):
		return Vector3(Building.BAY - width, height, Building.WALL_THICKNESS)
	if piece_name.contains("WallLeft") or piece_name.contains("WallRight"):
		return Vector3(Building.WALL_THICKNESS, height, Building.BAY - width)
	if piece_name.ends_with("Floor") or piece_name.ends_with("Roof"):
		return Vector3(Building.BAY + width * 0.5, Building.SLAB, Building.BAY + width)
	return Vector3.ZERO


## What is wrong with a piece's colliders one by one, or "": each, in the
## piece's space, must be the box of the cells whose centres it holds, every
## one of them a cube of the piece, narrowed by half the joint on each face
## that lies on the outside of the piece's box in x or z; and each cube's centre
## must be in one box.
static func _boxes_problem(piece: BuildingPiece) -> String:
	var size := piece.type.size
	var cubes := piece.type.cube_pieces()
	var inset := BuildingPiece.JOINT / 2.0
	var seen := {}
	for collider in piece.cubes.colliders:
		var box := _local_box(collider)
		var held: Array[Vector3i] = []
		var outer := AABB(-size / 2.0, size)
		var low := PieceType.cell_at(box.position + Vector3.ONE * TOLERANCE, size)
		var high := PieceType.cell_at(box.end - Vector3.ONE * TOLERANCE, size)
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					var cell := Vector3i(x, y, z)
					if not box.has_point(PieceType.cell_center(cell, size)):
						continue
					if not cubes.has(cell):
						return "a box at %s holds the empty cell %s" % [box, cell]
					if seen.has(cell):
						return "the cube %s is in two boxes" % cell
					seen[cell] = true
					held.append(cell)
		if held.is_empty():
			return "a box at %s holds no cube" % box
		var wanted := PieceView.Shared.cells_box(held, size)
		var wanted_low := wanted.position
		var wanted_high := wanted.end
		for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			if is_equal_approx(wanted_low[axis], outer.position[axis]):
				wanted_low[axis] += inset
			if is_equal_approx(wanted_high[axis], outer.end[axis]):
				wanted_high[axis] -= inset
		if not _same_box(box, AABB(wanted_low, wanted_high - wanted_low)):
			return "a box at %s, wanted the box of its %d cubes %s" % [box, held.size(), AABB(wanted_low, wanted_high - wanted_low)]
	if seen.size() != cubes.size():
		return "%d of %d cubes in a box" % [seen.size(), cubes.size()]
	return ""


## Whether a piece without cubes draws as BuildingPiece.setup drew it before
## cubes: its type's model, or a box of its size (with a material) or of its
## narrow size (a graybox colour), centred on the piece.
static func _drawn_whole(piece: BuildingPiece) -> bool:
	var view := piece.view as MeshInstance3D
	if view == null or view.get_parent() != piece or view.mesh == null:
		return false
	if piece.type.model_mesh():
		return view.mesh == piece.type.model_mesh()
	var unturned := Vector3(piece.size.z, piece.size.y, piece.size.x) if piece.yaw_quarters % 2 == 1 else piece.size
	var wanted := unturned if piece.type.material else unturned - Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
	var box := view.get_aabb()
	return box.size.is_equal_approx(wanted) and box.get_center().is_zero_approx()


## What is wrong with the volume a piece's colliders cover, or "": they must not
## overlap, and must cover its cubes' cells exactly, each cut to the piece's box
## narrowed by the joint on x and z. The union of the boxes alone hides a gap.
static func _volume_problem(piece: BuildingPiece) -> String:
	var colliders := piece.cubes.colliders
	var overlap := 0.0
	var covered := 0.0
	for i in colliders.size():
		covered += _volume(_local_box(colliders[i]))
		for j in range(i + 1, colliders.size()):
			overlap += _volume(_local_box(colliders[i]).intersection(_local_box(colliders[j])))
	var narrow := piece.type.size - Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
	var piece_box := AABB(-narrow / 2.0, narrow)
	var cells := 0.0
	for cell in piece.type.cube_cells():
		var centre := PieceType.cell_center(cell, piece.type.size)
		cells += _volume(AABB(centre - Vector3.ONE * PieceType.CELL / 2.0, Vector3.ONE * PieceType.CELL).intersection(piece_box))
	if overlap > TOLERANCE or absf(covered - cells) > TOLERANCE:
		return "; boxes cover %.3f m3 of %.3f, %.3f m3 overlapping" % [covered, cells, overlap]
	return ""


static func _volume(box: AABB) -> float:
	return box.size.x * box.size.y * box.size.z


func _arena(scene: String) -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


## A box narrowed by the joint on x and z, about its centre.
static func _narrowed(box: AABB) -> AABB:
	var joint := Vector3(BuildingPiece.JOINT, 0.0, BuildingPiece.JOINT)
	return AABB(box.position + joint / 2.0, box.size - joint)


## The box around a piece's cube cells, in the world.
static func _world_cells_box(piece: BuildingPiece) -> AABB:
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell in piece.type.cube_cells():
		low = low.min(cell)
		high = high.max(cell + Vector3i.ONE)
	var corner := -piece.type.size / 2.0
	var model := AABB(corner + Vector3(low) * PieceType.CELL, Vector3(high - low) * PieceType.CELL)
	return piece.global_transform * model


## The box around colliders, in the world.
static func _world_union(colliders: Array[CollisionShape3D]) -> AABB:
	var union := AABB()
	for i in colliders.size():
		var box := colliders[i].global_transform * AABB(-(colliders[i].shape as BoxShape3D).size / 2.0,
			(colliders[i].shape as BoxShape3D).size)
		union = box if i == 0 else union.merge(box)
	return union


## A collider's box, in the body it is a child of.
static func _local_box(collider: CollisionShape3D) -> AABB:
	var size := (collider.shape as BoxShape3D).size
	return AABB(collider.position - size / 2.0, size)


static func _same_box(a: AABB, b: AABB) -> bool:
	return _largest(a.position - b.position) <= TOLERANCE and _largest(a.end - b.end) <= TOLERANCE


## How many triangles of a mesh, of an area over MIN_AREA, have their middle
## inside the box of a cell of a piece of a size, shrunk by SHRINK.
static func _triangles_inside(mesh: ArrayMesh, cell: Vector3i, piece_size: Vector3) -> int:
	var box := AABB(PieceType.cell_center(cell, piece_size) - Vector3.ONE * (PieceType.CELL / 2.0 - SHRINK),
		Vector3.ONE * (PieceType.CELL - 2.0 * SHRINK))
	var count := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, indices.size(), 3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i + 1]]
			var c := vertices[indices[i + 2]]
			if 0.5 * (b - a).cross(c - a).length() > MIN_AREA and box.has_point((a + b + c) / 3.0):
				count += 1
	return count


static func _largest(v: Vector3) -> float:
	return maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
