extends SceneTree
## Tries the high-explosive shell of docs/scrap-arena/ammunition-plan.md (D1,
## D10) on the kit's real pieces (issue #198). It changes no game code. The hit
## is the game's own take_hit with 22.5. The blast is worked out by the chains
## plan's rules (its D1, D2, D10): 22.5 at the centre, 0 at 2 m, halved by each
## standing cube on the line, twice as much on brick, and applied through
## damage_cell. Each shell is a ray into what stands after the one before.

const HIT := 22.5
const BLAST := 22.5
const RADIUS := 2.0
const SHIELD := 0.5
const SOLID := 45.0
const MOST_SHOTS := 80

var _world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(400, 1, 400)
	ground.add_child(shape)
	_world.add_child(ground)
	ground.position.y = -0.5
	await physics_frame
	for id: String in ["brick_wall", "concrete_wall", "steel_column", "concrete_pillar", "water_tower_leg"]:
		for corner: bool in [false, true]:
			await _one_shell(id, corner)
	for id: String in ["steel_column", "concrete_pillar", "water_tower_leg"]:
		for corner: bool in [false, true]:
			for shell: bool in [true, false]:
				await _cut(id, corner, shell)
	await _on_a_robot()
	quit()


func _place(id: String) -> BuildingPiece:
	var type := load("res://data/structures/%s.tres" % id) as PieceType
	var building := Building.new()
	building.name = "Home"
	_world.add_child(building)
	var piece := building.add_piece(type, "P", Vector3(0, type.size.y * 0.5, 0), type.size)
	await physics_frame
	await physics_frame
	return piece


## Where a shot along -z aims: a cube near the middle of the piece's front,
## 1.75 m up, at its centre or 0.2 m from it both ways.
func _aim(piece: BuildingPiece, corner: bool) -> Vector3:
	var x := 0.25 if roundi(piece.type.size.x / PieceType.CELL) % 2 == 0 else 0.0
	return Vector3(x, 1.75, 0.0) + (Vector3(0.2, 0.2, 0.0) if corner else Vector3.ZERO)


func _shoot(aim: Vector3, shell: bool) -> bool:
	var query := PhysicsRayQueryParameters3D.create(aim + Vector3(0, 0, 8), aim - Vector3(0, 0, 8), Layers.WORLD)
	var hit := _world.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit["collider"] is BuildingPiece:
		return false
	var piece := hit["collider"] as BuildingPiece
	var building := piece.building
	piece.take_hit(HIT if shell else SOLID, hit["position"], Vector3(0, 0, -100))
	if shell:
		_blast(building, hit["position"])
	return true


func _blast(building: Building, centre: Vector3) -> void:
	var blows := []
	for piece in building.get_pieces():
		for cell in piece.cubes.standing_cells():
			var at := piece.global_transform * PieceType.cell_center(cell, piece.type.size)
			var distance := at.distance_to(centre)
			if distance < RADIUS:
				var amount := BLAST * (1.0 - distance / RADIUS) * pow(SHIELD, _crossed(piece, centre, at, cell))
				if piece.type.cube_material(cell) == &"brick":
					amount *= 2.0
				blows.append([piece, cell, amount])
	Building.batch(func() -> void:
		for blow: Array in blows:
			(blow[0] as BuildingPiece).damage_cell(blow[1], blow[2]))


func _crossed(piece: BuildingPiece, from: Vector3, to: Vector3, skip: Vector3i) -> int:
	var a := piece.to_local(from)
	var b := piece.to_local(to)
	var seen := {}
	var steps := maxi(ceili(a.distance_to(b) / 0.02), 1)
	for i in range(1, steps):
		var cell := PieceType.cell_at(a.lerp(b, float(i) / steps), piece.type.size)
		if cell != skip and piece.cubes.is_standing(cell):
			seen[cell] = true
	return seen.size()


func _one_shell(id: String, corner: bool) -> void:
	var piece := await _place(id)
	var building := piece.building
	var fell := [0]
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell[0] += bodies.size())
	var before := {}
	for cell in piece.cubes.standing_cells():
		before[cell] = piece.type.cube_material(cell)
	_shoot(_aim(piece, corner), true)
	await physics_frame
	var standing := {}
	for part in building.get_pieces():
		for cell in part.cubes.standing_cells():
			standing[cell] = true
	var gone := []
	var low := Vector3i.ONE * 999
	var high := -low
	if fell[0] == 0:
		for cell: Vector3i in before:
			if not standing.has(cell):
				gone.append(before[cell])
				low = low.min(cell)
				high = high.max(cell)
	print("SHELL %s, %s: %s" % [id, "corner" if corner else "centre", "cut, %d part fell" % fell[0] if fell[0] else
		"%d cubes gone (%s), %.1f m wide, %.1f m high" % [gone.size(), gone, (high.x - low.x + 1) * 0.5, (high.y - low.y + 1) * 0.5] if gone else "none gone"])
	building.free()


func _cut(id: String, corner: bool, shell: bool) -> void:
	var piece := await _place(id)
	var building := piece.building
	var aim := _aim(piece, corner)
	var fell := [0]
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell[0] += bodies.size())
	var shots := 0
	# A shot that finds nothing on its line goes to the next cube across.
	var sides := [0.0, -0.5, 0.5]
	while fell[0] == 0 and shots < MOST_SHOTS and not sides.is_empty():
		if _shoot(aim + Vector3(sides[0], 0, 0), shell):
			shots += 1
			await physics_frame
			await physics_frame
		else:
			sides.pop_front()
	print("CUT %s, %s, %s: %s after %d shots, %.1f s" % [id, "corner" if corner else "centre", "shells" if shell else "solid shot",
		"cut" if fell[0] else "NOT cut", shots, (shots - 1) * 1.5])
	building.free()


## What the chains plan's ray to a robot meets when the blast is on its hull.
func _on_a_robot() -> void:
	var tank := RobotBody.new()
	tank.design = load("res://data/robots/tank.tres")
	tank.collision_layer = Layers.ENEMIES
	_world.add_child(tank)
	await physics_frame
	await physics_frame
	for from: Vector3 in [Vector3(0, 1.0, 12), Vector3(0, 1.0, -12), Vector3(12, 1.0, 0)]:
		var middle := tank.get_center_global()
		var query := PhysicsRayQueryParameters3D.create(from, middle, Layers.ENEMIES)
		var space := _world.get_world_3d().direct_space_state
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			print("ROBOT from %s: missed" % from)
			continue
		var again := space.intersect_ray(PhysicsRayQueryParameters3D.create(hit["position"], middle, Layers.ENEMIES))
		var point: Vector3 = again["position"] if not again.is_empty() else middle
		var distance := point.distance_to(hit["position"])
		print("ROBOT from %s: the second ray meets %s, %.2f m from the impact: blast %.1f of %.1f" % [from,
			"a face" if not again.is_empty() else "nothing", distance, BLAST * maxf(1.0 - distance / RADIUS, 0.0), BLAST])
	tank.free()
