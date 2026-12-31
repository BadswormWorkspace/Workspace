extends SceneTree

## Stage 3 checks: a building whose pieces know what they rest on, back to the
## ground; pieces left without support fall as physics bodies, crush what is
## below them and settle as static debris. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage3.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
## The two pillars at the front of the house's left bay, over the dummy.
const FRONT_LEFT_PILLARS: Array[String] = ["Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"]
## How long a collapse may take, from the break to the last piece at rest.
const SETTLE_SECONDS := 10.0
## A fallen piece ends at least this far, in metres, from where it stood.
const LEFT_ITS_PLACE := 0.5

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The enemies of stage 4 are not part of these checks.
	Arena.enemies_enabled = false
	# The bonuses of stage 5 are not part of these checks.
	BonusRules.enabled = false
	_check_a_floor_stands_on_enough_pillars()
	_check_a_collapse_reaches_everything_above()
	_check_resting_needs_meeting_faces()

	await _check_the_house_stands_when_built()
	await _check_shots_wear_a_pillar_down()
	await _check_the_left_bay_falls_on_the_dummy()
	await _check_the_whole_house_comes_down()
	await _check_a_new_dummy_comes_after_the_house_fell()

	print("stage 3: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## A 11 x 11 m floor on 1 m pillars at the corners of a 10 m bay.
func _bay() -> SupportGraph:
	var graph := SupportGraph.new()
	var corner := 0
	for x: float in [0.0, 10.0]:
		for z: float in [0.0, 10.0]:
			_add_box(graph, corner, AABB(Vector3(x - 0.5, 0.0, z - 0.5), Vector3(1.0, 4.0, 1.0)))
			corner += 1
	_add_box(graph, 10, AABB(Vector3(-0.5, 4.0, -0.5), Vector3(11.0, 0.5, 11.0)))
	return graph


## Adds a box to a graph as a building adds a piece without cubes (D12): one
## cube, cell Vector3i.ZERO, its box; on the ground when its bottom is at
## y = 0, its centre its box's, and its contacts with the boxes added before,
## both ways, found as CubeContacts finds them (cube structures 1b, task 3;
## the graph took the box itself before).
func _add_box(graph: SupportGraph, id: int, box: AABB) -> void:
	if not graph.has_meta(&"boxes"):
		graph.set_meta(&"boxes", {})
	var boxes: Dictionary = graph.get_meta(&"boxes")
	var ground: Array[Vector3i] = []
	if absf(box.position.y) < SupportGraph.EPSILON:
		ground.append(Vector3i.ZERO)
	graph.add(id, ground, Vector2(box.get_center().x, box.get_center().z), box.position.y)
	for other: int in boxes:
		for pair: Array in [[id, box, other, boxes[other]], [other, boxes[other], id, box]]:
			var points := CubeContacts.box_contact(pair[1], pair[3])
			if not points.is_empty():
				graph.add_contacts(pair[0], pair[2], [[Vector3i.ZERO, Vector3i.ZERO, points]])
	boxes[id] = box


## Corners: 0 at (0, 0), 1 at (0, 10), 2 at (10, 0), 3 at (10, 10).
func _check_a_floor_stands_on_enough_pillars() -> void:
	var cases := {
		"all four pillars": [[], true],
		"three pillars": [[3], true],
		"two pillars at opposite corners": [[1, 2], true],
		"the two pillars of one side": [[1, 3], false],
		"one pillar": [[1, 2, 3], false],
	}
	for label: String in cases:
		var graph := _bay()
		for pillar: int in cases[label][0]:
			graph.remove(pillar)
		var fallen := graph.settle()
		var stands: bool = cases[label][1]
		_expect(fallen.has(10) != stands and fallen.size() == (0 if stands else 1),
			"a floor on %s %s (fell: %s)" % [label, "stands" if stands else "falls", fallen])


## A second storey on the floor: when the floor loses its pillars, the
## pillars and roof above it fall with it, in one pass, lowest first.
func _check_a_collapse_reaches_everything_above() -> void:
	var graph := _bay()
	var upper := 20
	for x: float in [0.0, 10.0]:
		for z: float in [0.0, 10.0]:
			_add_box(graph, upper, AABB(Vector3(x - 0.5, 4.5, z - 0.5), Vector3(1.0, 3.0, 1.0)))
			upper += 1
	_add_box(graph, 30, AABB(Vector3(-0.5, 7.5, -0.5), Vector3(11.0, 0.5, 11.0)))
	_expect(graph.settle().is_empty() and graph.rests_on(30).size() == 4,
		"a two-storey bay stands, its roof resting on its four upper pillars")
	graph.remove(0)
	graph.remove(1)
	var fallen := graph.settle()
	var expected: Array[int] = [10, 20, 21, 22, 23, 30]
	var sorted := fallen.duplicate()
	sorted.sort()
	_expect(sorted == expected and fallen[0] == 10 and fallen[fallen.size() - 1] == 30 and graph.size() == 2,
		"losing the two pillars of one side drops the floor and everything above it, lowest first: %s" % [fallen])


## A piece rests on another only where their faces meet; a gap or a shared
## side is no support. A piece three quarters on a pillar, its centre over it,
## stands; one half on it, its centre on the edge, falls.
func _check_resting_needs_meeting_faces() -> void:
	var graph := SupportGraph.new()
	_add_box(graph, 0, AABB(Vector3(0, 0, 0), Vector3(1, 2, 1)))
	_add_box(graph, 1, AABB(Vector3(0, 2.05, 0), Vector3(1, 1, 1)))
	_add_box(graph, 2, AABB(Vector3(1, 0.5, 0), Vector3(1, 1, 1)))
	_add_box(graph, 3, AABB(Vector3(0, 2, 0.25), Vector3(1, 1, 1)))
	_add_box(graph, 4, AABB(Vector3(0.5, 2, 0), Vector3(1, 1, 1)))
	var fallen := graph.settle()
	fallen.sort()
	var expected: Array[int] = [1, 2, 4]
	_expect(fallen == expected and graph.has(0) and graph.has(3),
		"on a pillar, a piece 5 cm above it, one beside it and one half on it fall; one three quarters on it stands (fell: %s)" % [fallen])


func _check_the_house_stands_when_built() -> void:
	var arena := await _arena()
	var house := arena.house
	var pieces := house.get_pieces()
	var unsupported := pieces.filter(func(piece: BuildingPiece) -> bool:
		return piece.global_position.y > piece.size.y * 0.5 + 0.01 and house.rests_on(piece).is_empty())
	var floor_supports := house.rests_on(house.find_piece("Bay0Floor"))
	await _physics_frames(60)
	_expect(unsupported.is_empty() and house.get_pieces().size() == pieces.size() and house.get_falling().is_empty(),
		"the house stands: %d pieces, every one above the ground rests on another, none fell in a second" % pieces.size())
	_expect(floor_supports == ["Bay0GroundPillarBackLeft", "Bay0GroundPillarBackRight", "Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"],
		"the left bay's floor rests on its four ground pillars: %s" % [floor_supports])
	var dummy_box := AABB(arena.dummy.global_position + arena.dummy.get_bounds().position, arena.dummy.get_bounds().size)
	_expect(_box_under(house.find_piece("Bay0Floor")).encloses(AABB(dummy_box.position * Vector3(1, 0, 1), dummy_box.size * Vector3(1, 0, 1))),
		"the dummy stands under the left bay's floor")
	arena.free()


## Cannon rounds wear a pillar down, darkening it, until it breaks into
## rubble. A floor keeps standing on its other three pillars.
func _check_shots_wear_a_pillar_down() -> void:
	var arena := await _arena()
	var house := arena.house
	var pillar := house.find_piece("Bay0GroundPillarFrontLeft")
	var start_color := pillar.current_color()
	var shots := 0
	var half_way_darker := false
	var target := pillar.global_position + Vector3(0, -1.0, 0)
	var from := target + Vector3(-3.0, 0.0, 2.0)
	# Each round lands before the next is fired, so the count is of hits.
	while house.find_piece("Bay0GroundPillarFrontLeft") and shots < 100:
		arena.projectiles.spawn(from, from.direction_to(target) * 70.0, Layers.PLAYER_SHOTS, 10.0)
		shots += 1
		await _physics_frames(8)
		if shots == 10:
			half_way_darker = pillar.current_color().v < start_color.v
	await _physics_frames(2)
	var rubble := arena.get_children().filter(func(node: Node) -> bool: return node is CubeFragment).size()
	_expect(house.find_piece("Bay0GroundPillarFrontLeft") == null and shots == 20 and half_way_darker and rubble > 0,
		"a 200-health pillar takes %d rounds of 10, darkens on the way and breaks into %d chunks of rubble" % [shots, rubble])
	await _physics_frames(60)
	_expect(house.find_piece("Bay0Floor") != null and house.get_falling().is_empty(),
		"the left bay's floor stands on its other three pillars")
	arena.free()


## The check of the stage: breaking the two front pillars of the left bay
## drops that bay, and only it, on the dummy below, which takes damage. Every
## fallen piece comes to rest as static debris on the world layer, but those
## that lie on the dummy, or on such a piece: since M2 stage 7 a piece at rest
## on a robot is held there unfrozen, to fall when the robot goes.
##
## How far a piece's centre came down does not tell whether it fell. The dummy
## props the floor up, and now and then its front edge reaches the ground and
## its back edge rises: a back pillar then topples, slides metres along the
## floor and comes to rest on its high end, its centre about as high as it
## stood (issue #189). So every piece must have left its place, and lie on
## something that lies on the ground, on the standing house or on the dummy.
func _check_the_left_bay_falls_on_the_dummy() -> void:
	var arena := await _arena()
	var house := arena.house
	var dummy := arena.dummy
	var before := _total_health(dummy)
	var stood := {}
	for piece in house.get_pieces():
		stood[String(piece.name)] = piece.global_position
	var fell: Array[String] = []
	house.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
		for body in bodies:
			fell.append(String(body.name)))
	for piece_name in FRONT_LEFT_PILLARS:
		house.break_piece(house.find_piece(piece_name))
	fell.sort()
	var left_bay_above := ["Bay0Floor", "Bay0Roof", "Bay0UpperPillarBackLeft", "Bay0UpperPillarBackRight",
		"Bay0UpperPillarFrontLeft", "Bay0UpperPillarFrontRight", "Bay0UpperWallBack", "Bay0UpperWallLeft"]
	left_bay_above.sort()
	var standing := house.get_pieces().map(func(piece: BuildingPiece) -> String: return String(piece.name))
	var right_bay_stands := standing.size() == 16 and standing.all(func(piece_name: String) -> bool:
		return piece_name.begins_with("Bay1") or piece_name in ["Bay0GroundPillarBackLeft", "Bay0GroundPillarBackRight"])
	_expect(fell == left_bay_above and right_bay_stands,
		"breaking the two front pillars of the left bay drops everything above them, and the right bay stands: %s" % [fell])
	var seconds := await _wait_for_rest(house)
	var after := _total_health(dummy) if is_instance_valid(dummy) else 0.0
	var floor_body: FallingPiece = house.get_node_or_null("Bay0Floor")
	_expect(after < before and floor_body and floor_body.damage_dealt > 0.0,
		"the dummy underneath takes %.0f damage (health %.0f to %.0f); the floor dealt %.0f" % [
			before - after, before, after, floor_body.damage_dealt if floor_body else 0.0])
	var bodies := house.get_children().filter(func(node: Node) -> bool: return node is FallingPiece)
	var frozen := bodies.filter(func(body: FallingPiece) -> bool:
		return body.is_settled and body.freeze and body.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC and body.collision_layer == Layers.WORLD)
	var held := bodies.filter(func(body: FallingPiece) -> bool: return body.is_held and not body.freeze)
	var on_dummy := held.all(func(body: FallingPiece) -> bool:
		return _bodies_under(body).any(func(other: Node) -> bool: return other == dummy or other in held))
	_expect(seconds < SETTLE_SECONDS and bodies.size() == fell.size() and frozen.size() + held.size() == bodies.size() and on_dummy,
		"all %d fallen pieces are at rest %.1f s after the break: %d frozen static on the world layer, and %d held unfrozen where they lie on the dummy or on each other (%s)" % [
			bodies.size(), seconds, frozen.size(), held.size(), ", ".join(held.map(func(body: FallingPiece) -> String: return String(body.name)))])
	var drops := {}
	var stuck: Array[String] = []
	var hanging: Array[String] = []
	for body: FallingPiece in bodies:
		var from: Vector3 = stood[String(body.name)]
		drops[String(body.name)] = snappedf(from.y - body.global_position.y, 0.01)
		if from.distance_to(body.global_position) < LEFT_ITS_PLACE:
			stuck.append(String(body.name))
		if not _is_carried(body):
			hanging.append(String(body.name))
	_expect(stuck.is_empty() and hanging.is_empty() and drops["Bay0Floor"] > 0.25 and drops["Bay0Roof"] > 4.0,
		"every fallen piece left its place (stuck: %s) and lies on something (hanging: %s), the floor came down and the roof by more than 4 m: %s" % [stuck, hanging, drops])
	arena.free()


## Breaking every ground-floor piece brings the whole house down, and the
## pieces still come to rest.
func _check_the_whole_house_comes_down() -> void:
	var arena := await _arena()
	var house := arena.house
	var total := house.get_pieces().size()
	var ground := house.get_pieces().filter(func(piece: BuildingPiece) -> bool: return piece.name.contains("Ground"))
	for piece: BuildingPiece in ground:
		house.break_piece(piece)
	var seconds := await _wait_for_rest(house)
	var bodies := house.get_children().filter(func(node: Node) -> bool: return node is FallingPiece)
	_expect(house.get_pieces().is_empty() and bodies.size() == total - ground.size() and seconds < SETTLE_SECONDS,
		"breaking the %d ground-floor pieces brings down the other %d, all at rest %.1f s later" % [ground.size(), bodies.size(), seconds])
	arena.free()


## With the whole house down and the dummy destroyed under it, a new dummy
## still comes, standing on the floor clear of the fallen pieces.
func _check_a_new_dummy_comes_after_the_house_fell() -> void:
	var arena := await _arena()
	var house := arena.house
	for piece: BuildingPiece in house.get_pieces().filter(func(piece: BuildingPiece) -> bool: return piece.name.contains("Ground")):
		house.break_piece(piece)
	await _wait_for_rest(house)
	var old := arena.dummy
	if is_instance_valid(old) and old.alive:
		old.destroy_module(old.get_core())
	var ticks := 0
	while arena.dummy == old and ticks < 10 * Engine.physics_ticks_per_second:
		await physics_frame
		ticks += 1
	var fresh := arena.dummy
	var clear := false
	if fresh != old:
		fresh.fire_enabled = false
		await _physics_frames(60)
		var bounds := fresh.get_bounds()
		var room := AABB(fresh.global_position + bounds.position, bounds.size).grow(-0.05)
		clear = house.get_children().all(func(node: Node) -> bool:
			return not (node is FallingPiece) or not room.intersects(_world_box(node)))
	_expect(fresh != old and fresh.alive and fresh.is_on_floor() and clear,
		"after the whole house fell, a new dummy stands on the floor clear of the fallen pieces, at %s" % [
			fresh.global_position.snapped(Vector3.ONE * 0.1) if fresh != old else "none"])
	arena.free()


## The bodies a falling piece rests on: those its colliders meet moved 5 cm
## down, among those it collides with.
func _bodies_under(body: FallingPiece) -> Array[Node]:
	var found: Array[Node] = []
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [body.get_rid()]
	query.collision_mask = body.collision_mask
	var space := body.get_world_3d().direct_space_state
	for child in body.get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled or collider.shape == null:
			continue
		query.shape = collider.shape
		query.transform = collider.global_transform.translated(Vector3.DOWN * 0.05)
		for hit: Dictionary in space.intersect_shape(query):
			var other := hit["collider"] as Node
			if other and not found.has(other):
				found.append(other)
	return found


## Whether what a fallen piece lies on, through other fallen pieces, is the
## ground, a standing piece or a robot, rather than nothing.
func _is_carried(body: FallingPiece) -> bool:
	var heap: Array[FallingPiece] = [body]
	var i := 0
	while i < heap.size():
		for other in _bodies_under(heap[i]):
			if not (other is FallingPiece):
				return true
			if not heap.has(other):
				heap.append(other)
		i += 1
	return false


## A fallen piece's box in the world, around its turned mesh.
func _world_box(body: FallingPiece) -> AABB:
	for child in body.get_children():
		if child is MeshInstance3D:
			return body.global_transform * (child as MeshInstance3D).get_aabb()
	return AABB(body.global_position, Vector3.ZERO)


func _arena() -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


## Waits until no piece is falling and returns how long that took, in seconds.
func _wait_for_rest(house: Building) -> float:
	var ticks := 0
	while ticks < int(SETTLE_SECONDS * 2.0 * Engine.physics_ticks_per_second):
		await physics_frame
		ticks += 1
		if house.get_falling().is_empty():
			break
	return float(ticks) / Engine.physics_ticks_per_second


## The ground under a piece, as a flat box.
func _box_under(piece: BuildingPiece) -> AABB:
	var box := piece.box()
	return AABB(box.position * Vector3(1, 0, 1), box.size * Vector3(1, 0, 1))


func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
