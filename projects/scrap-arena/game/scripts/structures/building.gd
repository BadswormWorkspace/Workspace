class_name Building
extends Node3D

## A building made of pieces: pillars, floors and walls. Each piece knows what
## it rests on, back to the ground, read on its cubes (see SupportGraph and
## CubeContacts): found once when it is built, and only lost as its cubes go.
## A piece may be turned by any angle and lie sloped. A kit piece is made of
## cubes, each with its own health: hits destroy them one by one (see
## BuildingPiece.take_hit), and the piece breaks when its last cube goes. A
## piece without cubes, as the M1 arena's boxes, has one health and breaks
## into rubble. When a piece breaks, every piece that no longer stands falls
## as a FallingPiece, crushes what is below it and settles as static debris.
## A piece can also be knocked over whole (knock_over), as a vehicle knocks
## over a light prop. Many hits can be dealt as one batch (batch), whose
## consequences run once at its end. A piece whose standing cubes come apart
## splits into parts (piece_split), each a piece of the same type, which stand
## or fall as any piece does. A piece or part that falls keeps its cubes
## (FallingPiece.cubes): shots dig it, falling or settled, and whatever
## follows runs here too, at the end of the batch: with no cube left it is
## freed (part_broken); come apart, it splits into falling parts, reported in
## pieces_fell, and a settled one wakes to fall again (D10). The M1 arena's house is built of boxes
## (build_house); the district's buildings are built from the kit's pieces
## (build_from).

signal piece_broken(piece: BuildingPiece)
## Emitted once per collapse, with the pieces that started to fall.
signal pieces_fell(pieces: Array[FallingPiece])
signal piece_settled(piece: FallingPiece)
## Emitted when a piece's cubes came apart, with the parts made of them: the
## piece keeps the group of its first cube (D4), and each part, a new piece of
## its type, holds another group. Before the support pass that follows.
signal piece_split(piece: BuildingPiece, parts: Array[BuildingPiece])
## Emitted when a piece that fell lost its last cube, just before it is freed
## (B7). A standing piece that does breaks instead (piece_broken).
signal part_broken(body: FallingPiece)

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
## A group of a piece's cubes this small or smaller, come apart from the rest,
## makes no part: it crumbles, its cubes destroyed and thrown as fragments
## (D5), so the bodies stay few.
const CRUMBLE_CUBES := 2

## Inside a batch (see batch): how deep its calls are nested, the pieces whose
## cubes changed, and the fragments of the cubes destroyed, each by the
## instance id of its piece, held for its end.
static var _batch_depth := 0
static var _changed := {}
static var _held := {}

var _graph := SupportGraph.new()
var _pieces := {}
var _falling: Array[FallingPiece] = []
var _next_id := 0
## The name of each piece as built, and how many parts were made of it so
## far, by its piece_id (BuildingPiece.origin_id): the parts' names count on
## from these (D4).
var _origin_names := {}
var _parts_made := {}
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
## its name, the centre of its box, how many quarter turns about y its model
## is turned (yaw_quarters, 0 when left out) and a turn of any angle on top
## of them (turn, a Basis, the identity when left out). The pieces have their
## type's size.
func build_from(placements: Array[Dictionary]) -> void:
	for placement in placements:
		var type: PieceType = placement["type"]
		add_piece(type, placement["name"], placement["center"], type.size, placement.get("yaw_quarters", 0),
			placement.get("turn", Basis.IDENTITY))


## Adds a standing piece placed at center. piece_size is the size of its
## model, which yaw_quarters turns about y; its box stays aligned with the
## world, x and z swapped on odd quarters. turn turns it further, by any
## angle: its basis is turn times its quarter turns (BuildingPiece.turn).
## Its contacts with the pieces already built whose boxes touch its own, both
## ways, and its cubes on the ground are found here, once (D8). The ground is
## found by a physics query, which sees a static body added in the same frame
## (one moved after it entered the tree only from the next physics frame), so
## the building is built in the tree, on ground already there.
func add_piece(type: PieceType, piece_name: String, center: Vector3, piece_size: Vector3, yaw_quarters := 0,
		turn := Basis.IDENTITY) -> BuildingPiece:
	var piece := BuildingPiece.new()
	piece.name = piece_name
	piece.piece_id = _next_id
	piece.origin_id = piece.piece_id
	_origin_names[piece.piece_id] = piece_name
	_next_id += 1
	piece.building = self
	piece.setup(type, piece_size, yaw_quarters, turn)
	# Made now, once per type, rather than in the frame it is first hit or
	# breaks: its cubes' materials and health, or its fragments and their
	# hulls for a type without cubes.
	if piece.cubes:
		type.built_health()
	else:
		type.fragment_parts()
	add_child(piece)
	piece.global_position = center
	piece.record_rest_frame()
	var box := piece.box()
	_built_box = box if piece.piece_id == 0 else _built_box.merge(box)
	var near := box.grow(SupportGraph.EPSILON)
	var touching: Array[BuildingPiece] = []
	for other: BuildingPiece in _pieces.values():
		if near.intersects(other.box()):
			touching.append(other)
	_pieces[piece.piece_id] = piece
	_graph.add(piece.piece_id, CubeContacts.ground_cells(piece), piece.plan_centre(), piece.lowest())
	for other in touching:
		_graph.add_contacts(piece.piece_id, other.piece_id, CubeContacts.between(piece, other))
		_graph.add_contacts(other.piece_id, piece.piece_id, CubeContacts.between(other, piece))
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


## Runs action as one batch of hits, on pieces of any building. Inside it a
## piece whose cubes change is only noted, and the fragments of the cubes it
## loses are held. At its end each noted piece, by building and then by
## piece_id, throws its fragments (at most CubeFragment.MAX_ALIVE of them,
## D14, and its share of the physics frame's budget, CubeHits.share_budget,
## so a batch spawns no more than CubeFragment.MAX_ALIVE), is drawn once and
## has its colliders rebuilt once (see BuildingPiece.show_cubes), and then
## what follows runs: a piece with no standing cube breaks (piece_broken,
## then the support pass); a standing piece whose cubes came apart splits
## (see _after_change: piece_split, then the support pass), and one whose box
## changed has the support pass run on its new box. A falling or settled
## piece noted (FallingPiece.take_hit) is drawn and collided anew too, and
## then freed with no cube left (part_broken) or split if its cubes came apart
## (see _after_fall_change). A batch called inside another joins the
## outermost. Outside a batch all this runs at once, after each hit.
static func batch(action: Callable) -> void:
	_batch_depth += 1
	action.call()
	_batch_depth -= 1
	if _batch_depth == 0:
		_end_batch()


## Whether a batch is running (see batch).
static func is_batching() -> bool:
	return _batch_depth > 0


## Notes that the cubes of a piece, standing or fallen (a BuildingPiece or a
## FallingPiece), changed: what follows runs at the end of the batch, or at
## once outside one (see batch).
static func note_changed(piece: Node3D) -> void:
	_changed[piece.get_instance_id()] = piece
	if _batch_depth == 0:
		_end_batch()


## Holds the fragments of cubes destroyed in a batch, under holder, each
## pushed by push, to be thrown at the batch's end (see CubeHits.fly_off).
static func hold_fragments(holder: Node3D, view: PieceView, cells: Array[Vector3i], push: Vector3) -> void:
	var key := holder.get_instance_id()
	if not _held.has(key):
		var held_cells: Array[Vector3i] = []
		var held_pushes: Array[Vector3] = []
		_held[key] = [holder, view, held_cells, held_pushes]
	var held: Array = _held[key]
	for cell in cells:
		(held[2] as Array[Vector3i]).append(cell)
		(held[3] as Array[Vector3]).append(push)


## Runs what follows the hits of a batch, piece by piece in batch order (see
## batch), until nothing is left noted. What it runs is a batch of its own, so
## anything it changes waits for the next round. A piece freed meanwhile, or
## about to be with its building or level (a restart), is dropped.
static func _end_batch() -> void:
	_batch_depth += 1
	while not _changed.is_empty() or not _held.is_empty():
		var held := _held.values().filter(func(entry: Array) -> bool: return _is_live(entry[0]))
		_held = {}
		held.sort_custom(func(a: Array, b: Array) -> bool: return _in_batch_order(a[0], b[0]))
		var counts: Array[int] = []
		for entry: Array in held:
			counts.append(CubeHits.flying(entry[2]).size())
		var shares := CubeHits.share_budget(counts)
		for i in held.size():
			CubeHits.throw(held[i][0], held[i][1], held[i][2], held[i][3], shares[i])
		var pieces := _changed.values().filter(_is_live)
		_changed = {}
		pieces.sort_custom(_in_batch_order)
		for holder: Node3D in pieces:
			var body := holder as FallingPiece
			if body:
				if body.building:
					body.building._after_fall_change(body)
				else:
					body.show_cubes()
				continue
			var piece := holder as BuildingPiece
			if piece.building and piece.cubes.standing_count() == 0:
				piece.building._break_emptied(piece)
			elif piece.building and piece.building._pieces.get(piece.piece_id) == piece:
				piece.building._after_change(piece)
			else:
				piece.show_cubes()
	_batch_depth -= 1


## Whether a node is still there and not about to go: neither it nor any
## node above it is queued for deletion, as a level is on a restart.
static func _is_live(node: Variant) -> bool:
	if not is_instance_valid(node):
		return false
	var at := node as Node
	while at:
		if at.is_queued_for_deletion():
			return false
		at = at.get_parent()
	return true


## The order a batch visits pieces in: by building, its path in the tree,
## then by piece_id; anything else after the pieces, by its path, so a
## building's falling pieces, its children, after its standing ones, by name.
static func _in_batch_order(a: Node3D, b: Node3D) -> bool:
	var key_a := _batch_key(a)
	var key_b := _batch_key(b)
	if key_a[0] != key_b[0]:
		return key_a[0] < key_b[0]
	return key_a[1] < key_b[1]


static func _batch_key(node: Node3D) -> Array:
	var piece := node as BuildingPiece
	var owner_node: Node = piece.building if piece and piece.building else node
	var path := str(owner_node.get_path()) if owner_node.is_inside_tree() else String(owner_node.name)
	return [path, piece.piece_id if piece else -1]


## Breaks a standing piece, then lets fall whatever no longer stands. A piece
## with cubes loses every one of them, which fly off pushed by push (at most
## CubeFragment.MAX_ALIVE, D14), and breaks once they are gone (see batch);
## a piece without cubes breaks into rubble at once.
func break_piece(piece: BuildingPiece, push := Vector3.ZERO) -> void:
	if not _pieces.has(piece.piece_id):
		return
	if piece.cubes:
		var cells := piece.cubes.standing_cells()
		for cell in cells:
			piece.cubes.damage(cell, INF)
		CubeHits.fly_off(piece, piece.cubes, cells, push)
		note_changed(piece)
		return
	_pieces.erase(piece.piece_id)
	_graph.remove(piece.piece_id)
	if piece.type.fragments:
		_scatter_fragments(piece, push)
	else:
		_scatter_rubble(piece, push)
	_broken(piece)


## What follows a change to a standing piece's cubes. A piece whose standing
## cubes form more than one face-connected group (PieceView.groups) keeps the
## group of its first cube (D4); each other group of more than CRUMBLE_CUBES
## cubes becomes a part (_add_part), and each smaller one crumbles, its cubes
## destroyed and thrown as fragments within the frame's budget (D5). The
## piece and its parts are drawn as they are now. Then the support graph
## moves the contacts and ground of each part's cells to the part, drops
## those of the cells destroyed, and takes the new centres of mass and lowest
## cubes; piece_split is emitted for the parts, and the support pass lets
## fall whatever no longer stands. The pass is left out when it can change
## nothing: no part made, no contact or ground lost, and the piece on the
## ground, where it stands whatever its centre.
func _after_change(piece: BuildingPiece) -> void:
	var groups := piece.cubes.groups()
	var parts: Array[BuildingPiece] = []
	if groups.size() > 1:
		var crumbs: Array[Vector3i] = []
		for group: Array[Vector3i] in groups.slice(1):
			if group.size() > CRUMBLE_CUBES:
				parts.append(_add_part(piece, group))
				continue
			for cell in group:
				piece.cubes.damage(cell, INF)
				crumbs.append(cell)
		CubeHits.fly_off(piece, piece.cubes, crumbs, Vector3.ZERO)
	piece.show_cubes()
	for part in parts:
		part.show_cubes()
	for part in parts:
		_graph.split(piece.piece_id, part.piece_id, part.cubes.standing_cells())
		_graph.set_centre(part.piece_id, part.plan_centre())
		_graph.set_bottom(part.piece_id, part.lowest())
	var lost: Array[Vector3i] = []
	for cell in _graph.cells_of(piece.piece_id):
		if not piece.cubes.is_standing(cell):
			lost.append(cell)
	_graph.drop_cells(piece.piece_id, lost)
	_graph.set_centre(piece.piece_id, piece.plan_centre())
	_graph.set_bottom(piece.piece_id, piece.lowest())
	if parts.is_empty() and lost.is_empty() and _graph.on_ground(piece.piece_id):
		return
	if not parts.is_empty():
		piece_split.emit(piece, parts)
	_collapse([])


## A new part of a piece, holding its cubes at cells: of the piece's type,
## turn, transform and rest frame, its wear pinned there, with the piece's
## origin_id, the next piece_id, and the next name of its origin's parts
## (_part_name, D4). It is in the building, not yet in its support graph.
func _add_part(piece: BuildingPiece, cells: Array[Vector3i]) -> BuildingPiece:
	var part := BuildingPiece.new()
	part.name = _part_name(piece.origin_id, piece.name)
	part.piece_id = _next_id
	_next_id += 1
	part.origin_id = piece.origin_id
	part.building = self
	part.setup_part(piece, cells)
	add_child(part)
	part.global_transform = piece.global_transform
	part.reset_physics_interpolation()
	part.rest_frame = piece.rest_frame
	BuildingPiece.pin_wear(part.view, part.rest_frame * part.view.transform)
	_pieces[part.piece_id] = part
	return part


## The next name of the parts of a piece as built, by its piece_id (origin):
## <origin name>Part<n>, n counting up from 1 over every part made of it,
## standing or falling (D4). fallback names the origin when it is not known.
func _part_name(origin: int, fallback: String) -> String:
	var made: int = _parts_made.get(origin, 0) + 1
	_parts_made[origin] = made
	return "%sPart%d" % [_origin_names.get(origin, fallback), made]


## What follows a change to the cubes of a piece that fell. With none left it
## is freed (_part_broken). Otherwise, as for a standing piece (_after_change),
## a body whose standing cubes form more than one group keeps the group of
## its first cube (D4); each other group of more than CRUMBLE_CUBES cubes
## becomes a new falling part (FallingPiece.split_off), named as a part of its
## origin, and each smaller one crumbles into fragments within the frame's
## budget (D5). The body and its parts are drawn and collided as they are now,
## each weighing its share (D6); the body moves on as its own cubes' centre
## did. A settled body that split wakes (D10), and the new parts are reported
## in pieces_fell. No support pass runs: what a falling piece rests on holds
## it by the physics (D8).
func _after_fall_change(body: FallingPiece) -> void:
	if body.cubes.standing_count() == 0:
		_part_broken(body)
		return
	var groups := body.cubes.groups()
	var parts: Array[FallingPiece] = []
	if groups.size() > 1:
		var kept_velocity := body.point_velocity(body.global_transform * body._centre_of(groups[0]))
		var crumbs: Array[Vector3i] = []
		for group: Array[Vector3i] in groups.slice(1):
			if group.size() > CRUMBLE_CUBES:
				parts.append(body.split_off(group, _part_name(body.origin_id, body.name)))
				continue
			for cell in group:
				body.cubes.damage(cell, INF)
				crumbs.append(cell)
		CubeHits.fly_off(body, body.cubes, crumbs, Vector3.ZERO)
		if not body.is_settled:
			body.linear_velocity = kept_velocity
	body.show_cubes()
	for part in parts:
		part.show_cubes()
		part.settled.connect(func(settled_body: FallingPiece) -> void: piece_settled.emit(settled_body))
		_falling.append(part)
	if parts.is_empty():
		return
	body.wake()
	pieces_fell.emit(parts)


## A piece that fell lost its last cube: it says so (part_broken) and goes,
## out of the way at once, so nothing lands on it before it is freed.
func _part_broken(body: FallingPiece) -> void:
	_falling.erase(body)
	part_broken.emit(body)
	body.collision_layer = 0
	body.visible = false
	body.queue_free()


## A standing piece with cubes lost its last one: it breaks, and whatever no
## longer stands falls.
func _break_emptied(piece: BuildingPiece) -> void:
	if not _pieces.has(piece.piece_id):
		return
	_pieces.erase(piece.piece_id)
	_graph.remove(piece.piece_id)
	_broken(piece)


## A piece, already out of the building, is broken: it says so, goes, and
## whatever no longer stands falls.
func _broken(piece: BuildingPiece) -> void:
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
## a FallingPiece, with its cubes, which counts among the falling until it
## settles.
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
