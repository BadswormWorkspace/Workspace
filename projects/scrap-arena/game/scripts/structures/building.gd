class_name Building
extends Node3D

## A building made of pieces: pillars, floors and walls, each a box with its
## own health. Each piece knows what it rests on, back to the ground (see
## SupportGraph). When a piece breaks, it splits into its type's fragments, or
## into rubble without them, and every piece that no longer stands falls as a
## FallingPiece, crushes what is below it and settles as static debris. A piece
## can also be knocked over whole (knock_over), as a vehicle knocks over a
## light prop. The M1 arena's house is built of boxes (build_house); the
## district's buildings are built from the kit's pieces (build_from).

signal piece_broken(piece: BuildingPiece)
## Emitted once per collapse, with the pieces that started to fall.
signal pieces_fell(pieces: Array[FallingPiece])
signal piece_settled(piece: FallingPiece)

## The graybox piece types of the arena house, by path. They load when a house
## is built, not with this script: PieceType's script reaches this one through
## FallingPiece and BuildingPiece, so a preload here would load a piece type
## while PieceType itself is still loading, whenever a script that reaches
## PieceType first (DistrictLevel, M1Level) is the first to load.
const PILLAR_PATH := "res://data/structures/pillar.tres"
const FLOOR_PATH := "res://data/structures/floor.tres"
const WALL_PATH := "res://data/structures/wall.tres"

## The arena house: bays of BAY metres between pillar centres.
const BAY := 10.0
const PILLAR_WIDTH := 1.0
const GROUND_STOREY := 5.0
const UPPER_STOREY := 4.0
const SLAB := 0.5
const WALL_THICKNESS := 0.5
## Rubble a broken piece scatters, at most this big.
const RUBBLE_CHUNKS := 6
const RUBBLE_SIZE := 0.8
## A broken piece's fragments start moving as one body, so no two start
## moving into each other. A piece that falls over (see _fall_way) turns that
## way about the foot of its back face, its top moving at FRAGMENT_TOPPLE
## metres per second; the fragments of any other piece spread level from its
## middle at FRAGMENT_SPREAD metres per second for each metre away. They pass
## through the standing pieces above and beside the piece (_hemming), so a
## wall that filled the room up to the floor above can fall out of its frame;
## they land on what was below it.
const FRAGMENT_SPREAD := 0.5
const FRAGMENT_TOPPLE := 2.5
## A piece whose middle is this close to the building's, in metres along the
## way it falls over, stands on the building's middle (see _fall_way).
const ON_MIDDLE := 0.05

var _graph := SupportGraph.new()
var _pieces := {}
var _falling: Array[FallingPiece] = []
var _next_id := 0
## The box round every piece the building was built with, standing or not:
## its middle is the one a broken piece falls away from (see _fall_way).
var _built_box := AABB()


## The arena house: two bays side by side and two storeys. Each bay stands on
## its own: the pillars on the line the bays share are split in two halves,
## one per bay, so one bay can fall while the other stays. The ground floor is
## open at the front and on the left, so a robot can stand under the left bay;
## the right bay has walls at the back and the right. origin is the floor
## point under the centre of the back left pillar; the house extends to +x
## and +z. Pieces are named after their bay, storey and place, such as
## Bay0GroundPillarFrontLeft, Bay0Floor, Bay1UpperWallRight. The piece types
## are the graybox ones unless given, as the district gives its surfaced ones.
func build_house(origin: Vector3, pillar_type: PieceType = null, floor_type: PieceType = null,
		wall_type: PieceType = null) -> void:
	var half := PILLAR_WIDTH * 0.5
	var shared := origin.x + BAY
	var types: Array[PieceType] = [
		pillar_type if pillar_type else load(PILLAR_PATH) as PieceType,
		floor_type if floor_type else load(FLOOR_PATH) as PieceType,
		wall_type if wall_type else load(WALL_PATH) as PieceType,
	]
	_add_bay(0, origin, Vector2(origin.x - half, origin.x + half), Vector2(shared - half, shared), false, types)
	_add_bay(1, origin, Vector2(shared, shared + half), Vector2(shared + BAY - half, shared + BAY + half), true, types)


## A bay between two pillar lines, given as their spans in x. Bay 0 has its
## outer walls on the left, bay 1 on the right; ground walls stand only where
## ground_walls is set. types are the pillar, floor and wall types.
func _add_bay(bay: int, origin: Vector3, left: Vector2, right: Vector2, ground_walls: bool, types: Array[PieceType]) -> void:
	var prefix := "Bay%d" % bay
	var back := origin.z
	var front := origin.z + BAY
	var outer := left if bay == 0 else right
	var outer_side := "Left" if bay == 0 else "Right"
	var bottom := origin.y
	for storey: String in ["Ground", "Upper"]:
		var height := GROUND_STOREY if storey == "Ground" else UPPER_STOREY
		var middle := bottom + height * 0.5
		for span: Vector2 in [left, right]:
			for z: float in [back, front]:
				add_piece(types[0], "%s%sPillar%s%s" % [prefix, storey, "Back" if z == back else "Front", "Left" if span == left else "Right"],
					Vector3((span.x + span.y) * 0.5, middle, z), Vector3(span.y - span.x, height, PILLAR_WIDTH))
		if storey == "Upper" or ground_walls:
			add_piece(types[2], "%s%sWallBack" % [prefix, storey], Vector3((left.y + right.x) * 0.5, middle, back),
				Vector3(right.x - left.y, height, WALL_THICKNESS))
			add_piece(types[2], "%s%sWall%s" % [prefix, storey, outer_side], Vector3((outer.x + outer.y) * 0.5, middle, (back + front) * 0.5),
				Vector3(WALL_THICKNESS, height, BAY - PILLAR_WIDTH))
		add_piece(types[1], prefix + ("Floor" if storey == "Ground" else "Roof"),
			Vector3((left.x + right.y) * 0.5, bottom + height + SLAB * 0.5, (back + front) * 0.5),
			Vector3(right.y - left.x, SLAB, BAY + PILLAR_WIDTH))
		bottom += height + SLAB


## Builds the pieces of placements, each a dictionary with the piece's type,
## its name, the centre of its box and how many quarter turns about y its
## model is turned (yaw_quarters, 0 when left out). The pieces have their
## type's size.
func build_from(placements: Array[Dictionary]) -> void:
	for placement in placements:
		var type: PieceType = placement["type"]
		add_piece(type, placement["name"], placement["center"], type.size, placement.get("yaw_quarters", 0))


## Adds a standing piece whose box is centred on center. piece_size is the
## size of its model, which yaw_quarters turns about y; its box stays aligned
## with the world, x and z swapped on odd quarters.
func add_piece(type: PieceType, piece_name: String, center: Vector3, piece_size: Vector3, yaw_quarters := 0) -> BuildingPiece:
	var piece := BuildingPiece.new()
	piece.name = piece_name
	piece.piece_id = _next_id
	_next_id += 1
	piece.building = self
	piece.setup(type, piece_size, yaw_quarters)
	# Its fragments and their hulls are made now, once per type, rather than
	# in the frame it breaks.
	type.fragment_parts()
	add_child(piece)
	piece.global_position = center
	piece.record_rest_frame()
	_built_box = piece.box() if piece.piece_id == 0 else _built_box.merge(piece.box())
	_pieces[piece.piece_id] = piece
	_graph.add(piece.piece_id, piece.box())
	return piece


## The pieces still standing.
func get_pieces() -> Array[BuildingPiece]:
	var pieces: Array[BuildingPiece] = []
	for piece: BuildingPiece in _pieces.values():
		pieces.append(piece)
	return pieces


## The standing pieces that stand on the ground, in the order of get_pieces.
func ground_pieces() -> Array[BuildingPiece]:
	return get_pieces().filter(func(piece: BuildingPiece) -> bool: return _graph.on_ground(piece.piece_id))


func find_piece(piece_name: String) -> BuildingPiece:
	for piece: BuildingPiece in _pieces.values():
		if piece.name == piece_name:
			return piece
	return null


## The names of the pieces a standing piece rests on.
func rests_on(piece: BuildingPiece) -> Array[String]:
	var names: Array[String] = []
	for id in _graph.rests_on(piece.piece_id):
		names.append(String(_pieces[id].name))
	names.sort()
	return names


## The pieces that fell and are still moving: neither frozen nor held at rest
## on something that can move (see FallingPiece.is_held).
func get_falling() -> Array[FallingPiece]:
	var moving: Array[FallingPiece] = []
	for body in _falling:
		if is_instance_valid(body) and not body.is_settled and not body.is_held:
			moving.append(body)
	return moving


## Breaks a standing piece into its fragments, or into rubble, then lets
## fall whatever no longer stands.
func break_piece(piece: BuildingPiece, push := Vector3.ZERO) -> void:
	if not _pieces.has(piece.piece_id):
		return
	_pieces.erase(piece.piece_id)
	_graph.remove(piece.piece_id)
	if piece.type.fragments:
		_scatter_fragments(piece, push)
	else:
		_scatter_rubble(piece, push)
	piece_broken.emit(piece)
	# Out of the way at once, so nothing lands on it before it is freed.
	piece.collision_layer = 0
	piece.visible = false
	piece.queue_free()
	_collapse([])


## Knocks a standing piece over whole, as a vehicle ramming a light prop does
## (see RamRule): it falls as a FallingPiece, named as it was, moving at push,
## and whatever rested on it falls too, in the same pieces_fell.
func knock_over(piece: BuildingPiece, push: Vector3) -> void:
	if not _pieces.has(piece.piece_id):
		return
	_pieces.erase(piece.piece_id)
	_graph.remove(piece.piece_id)
	var body := _fall(piece)
	body.linear_velocity = push
	_collapse([body])


## Lets fall every piece that no longer stands, and reports them, after the
## pieces that started to fall already, if there are any.
func _collapse(fallen: Array[FallingPiece]) -> void:
	for id in _graph.settle():
		var piece: BuildingPiece = _pieces[id]
		_pieces.erase(id)
		fallen.append(_fall(piece))
	if not fallen.is_empty():
		pieces_fell.emit(fallen)


## A standing piece, already taken out of the building, falls in its place as
## a FallingPiece, which counts among the falling until it settles.
func _fall(piece: BuildingPiece) -> FallingPiece:
	var body := FallingPiece.replace(piece)
	body.settled.connect(func(settled_body: FallingPiece) -> void: piece_settled.emit(settled_body))
	_falling.append(body)
	piece.queue_free()
	return body


## The piece's fragments, one falling body each where it lay in the piece,
## falling over and apart; they share the piece's mass by the size of their
## boxes, keep the wear of their place in it, and count among the building's
## falling pieces until they settle.
func _scatter_fragments(piece: BuildingPiece, push: Vector3) -> void:
	if not is_inside_tree():
		return
	var parts := piece.type.fragment_parts()
	var volumes: Array[float] = []
	var total := 0.0
	for part: Array in parts:
		volumes.append((part[0] as Mesh).get_aabb().get_volume())
		total += volumes[-1]
	var middle := piece.global_position
	var hemming := _hemming(piece)
	var way := _fall_way(piece, push, hemming)
	var half_depth := (absf(way.x) * piece.size.x + absf(way.z) * piece.size.z) * 0.5
	var pivot := Vector3(middle.x, piece.box().position.y, middle.z) - way * half_depth
	var spin := Vector3.UP.cross(way) * FRAGMENT_TOPPLE / piece.size.y
	for i in parts.size():
		var local: Transform3D = parts[i][1]
		var place := piece.global_transform * local
		var velocity := spin.cross(place.origin - pivot)
		if way == Vector3.ZERO:
			velocity = (place.origin - middle) * Vector3(1.0, 0.0, 1.0) * FRAGMENT_SPREAD
		var body := FallingPiece.spawn_fragment(get_parent(), parts[i][0], place, piece.mass() * volumes[i] / total,
			velocity, piece.type.id)
		body.name = "%sFragment%d" % [piece.name, i]
		body.angular_velocity = spin
		for other in hemming:
			body.add_collision_exception_with(other)
		# The fragment keeps the wear of the place in the piece it came from.
		BuildingPiece.pin_wear(body.view, piece.rest_frame * local)
		body.settled.connect(func(settled_body: FallingPiece) -> void: piece_settled.emit(settled_body))
		_falling.append(body)


## The standing pieces that touch a piece above or beside it, not below.
func _hemming(piece: BuildingPiece) -> Array[BuildingPiece]:
	var near := piece.box().grow(BuildingPiece.JOINT)
	var foot := piece.box().position.y + BuildingPiece.JOINT
	return get_pieces().filter(func(other: BuildingPiece) -> bool:
		return other.box().intersects(near) and other.box().end.y > foot)


## The way a broken piece falls over, level, or zero when it does not: a
## piece no taller than it is narrow does not, nor does a square one that was
## not pushed. Otherwise it falls the way it was pushed, or else across its
## narrower side to a side with room (_has_room_beside), and not at all when
## neither has. When both have room it falls away from the middle of the
## building as built (_built_box), +x or +z before -x or -z when it stands on
## the middle, so an unpushed collapse falls the same way every time.
func _fall_way(piece: BuildingPiece, push: Vector3, hemming: Array[BuildingPiece]) -> Vector3:
	if piece.size.y <= minf(piece.size.x, piece.size.z):
		return Vector3.ZERO
	var level := Vector3(push.x, 0.0, push.z)
	if level.length() > 0.1:
		return level.normalized()
	if is_equal_approx(piece.size.x, piece.size.z):
		return Vector3.ZERO
	var across := Vector3.RIGHT if piece.size.x < piece.size.z else Vector3.BACK
	var free := [across, -across].filter(func(way: Vector3) -> bool: return _has_room_beside(piece, way, hemming))
	if free.size() < 2:
		return free[0] if not free.is_empty() else Vector3.ZERO
	var out := (piece.global_position - _built_box.get_center()).dot(across)
	return -across if out < -ON_MIDDLE else across


## Whether the place a piece's own thickness beside it, the way given, is clear
## of the world, the piece and the pieces hemming it aside: a leg that stands
## against another building falls away from it.
func _has_room_beside(piece: BuildingPiece, way: Vector3, hemming: Array[BuildingPiece]) -> bool:
	var shape := BoxShape3D.new()
	shape.size = piece.size - Vector3.ONE * BuildingPiece.JOINT * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var thickness := absf(way.x) * piece.size.x + absf(way.z) * piece.size.z
	query.transform = Transform3D(Basis.IDENTITY, piece.global_position + way * thickness)
	query.collision_mask = Layers.WORLD
	var exclude: Array[RID] = [piece.get_rid()]
	for other in hemming:
		exclude.append(other.get_rid())
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _scatter_rubble(piece: BuildingPiece, push: Vector3) -> void:
	if not is_inside_tree():
		return
	var chunk := minf(RUBBLE_SIZE, minf(piece.size.x, minf(piece.size.y, piece.size.z)))
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * chunk
	mesh.material = piece.type.material if piece.type.material else Graybox.make_material(piece.current_color())
	var away := push.normalized() * 2.0 if push.length() > 0.0 else Vector3.ZERO
	for i in RUBBLE_CHUNKS:
		var offset := Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * (piece.size - Vector3.ONE * chunk)
		var local := Transform3D(Basis.IDENTITY, offset)
		var fragment := CubeFragment.spawn(get_parent(), piece.global_transform * local, mesh, away,
			chunk * chunk * chunk * piece.type.density, chunk)
		# The chunk keeps the wear of the place in the piece it came from.
		BuildingPiece.pin_wear(fragment.view, piece.rest_frame * local)
