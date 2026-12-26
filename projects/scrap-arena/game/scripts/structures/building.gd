class_name Building
extends Node3D

## A building made of pieces: pillars, floors and walls, each a box with its
## own health. Each piece knows what it rests on, back to the ground (see
## SupportGraph). When a piece breaks, every piece that no longer stands falls
## as a FallingPiece, crushes what is below it and settles as static debris.

signal piece_broken(piece: BuildingPiece)
## Emitted once per collapse, with the pieces that started to fall.
signal pieces_fell(pieces: Array[FallingPiece])
signal piece_settled(piece: FallingPiece)

const PILLAR := preload("res://data/structures/pillar.tres")
const FLOOR := preload("res://data/structures/floor.tres")
const WALL := preload("res://data/structures/wall.tres")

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

var _graph := SupportGraph.new()
var _pieces := {}
var _falling: Array[FallingPiece] = []
var _next_id := 0


## The arena house: two bays side by side and two storeys. Each bay stands on
## its own: the pillars on the line the bays share are split in two halves,
## one per bay, so one bay can fall while the other stays. The ground floor is
## open at the front and on the left, so a robot can stand under the left bay;
## the right bay has walls at the back and the right. origin is the floor
## point under the centre of the back left pillar; the house extends to +x
## and +z. Pieces are named after their bay, storey and place, such as
## Bay0GroundPillarFrontLeft, Bay0Floor, Bay1UpperWallRight. The piece types
## are the graybox ones unless given, as the district gives its surfaced ones.
func build_house(origin: Vector3, pillar_type: PieceType = PILLAR, floor_type: PieceType = FLOOR,
		wall_type: PieceType = WALL) -> void:
	var half := PILLAR_WIDTH * 0.5
	var shared := origin.x + BAY
	var types: Array[PieceType] = [pillar_type, floor_type, wall_type]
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


func add_piece(type: PieceType, piece_name: String, center: Vector3, piece_size: Vector3) -> BuildingPiece:
	var piece := BuildingPiece.new()
	piece.name = piece_name
	piece.piece_id = _next_id
	_next_id += 1
	piece.building = self
	piece.setup(type, piece_size)
	add_child(piece)
	piece.global_position = center
	piece.record_rest_frame()
	_pieces[piece.piece_id] = piece
	_graph.add(piece.piece_id, piece.box())
	return piece


## The pieces still standing.
func get_pieces() -> Array[BuildingPiece]:
	var pieces: Array[BuildingPiece] = []
	for piece: BuildingPiece in _pieces.values():
		pieces.append(piece)
	return pieces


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


## The pieces that fell and are still moving.
func get_falling() -> Array[FallingPiece]:
	var moving: Array[FallingPiece] = []
	for body in _falling:
		if is_instance_valid(body) and not body.is_settled:
			moving.append(body)
	return moving


## Breaks a standing piece into rubble, then lets fall whatever no longer stands.
func break_piece(piece: BuildingPiece, push := Vector3.ZERO) -> void:
	if not _pieces.has(piece.piece_id):
		return
	_pieces.erase(piece.piece_id)
	_graph.remove(piece.piece_id)
	_scatter_rubble(piece, push)
	piece_broken.emit(piece)
	# Out of the way at once, so nothing lands on it before it is freed.
	piece.collision_layer = 0
	piece.visible = false
	piece.queue_free()
	_collapse()


func _collapse() -> void:
	var fallen: Array[FallingPiece] = []
	for id in _graph.settle():
		var piece: BuildingPiece = _pieces[id]
		_pieces.erase(id)
		var body := FallingPiece.replace(piece)
		body.settled.connect(func(settled_body: FallingPiece) -> void: piece_settled.emit(settled_body))
		_falling.append(body)
		fallen.append(body)
		piece.queue_free()
	if not fallen.is_empty():
		pieces_fell.emit(fallen)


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
