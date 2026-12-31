extends SceneTree
## Tries the explosive shell of docs/scrap-arena/explosive-shell-plan.md on the
## kit's real pieces (issue #235), before and after the damage kinds: brick
## takes the blast once (kinds=no) or twice (kinds=yes). It changes no game
## code. It is ammunition-plan-198/shell_probe.gd with that switch, and with the
## robot struck as the plan says: the hit, then the blast, both at the point of
## impact, beside today's one hit of 45.

const HIT := 22.5
const BLAST := 22.5
const RADIUS := 2.0
const SHIELD := 0.5
const SOLID := 45.0
const MOST_SHOTS := 80

var _world: Node3D
var _brick := 2.0 if "kinds=yes" in OS.get_cmdline_user_args() else 1.0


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
					amount *= _brick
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


## One hit of 45 on a machine, and the shell's two of 22.5 at the same point,
## from four sides and two heights: what the cubes lose in all, the cubes gone,
## and whether every cube ends the same.
func _on_a_robot() -> void:
	for design: String in ["tank", "vehicle"]:
		for from: Vector3 in [Vector3(0, 1.0, 12), Vector3(0, 1.0, -12), Vector3(12, 1.0, 0), Vector3(-12, 1.0, 0),
				Vector3(0, 1.75, 12), Vector3(0, 1.75, -12), Vector3(12, 1.75, 0), Vector3(-12, 1.75, 0)]:
			var ends := []
			var words := []
			for hits: Array in [[SOLID], [HIT, BLAST]]:
				var robot := RobotBody.new()
				robot.design = load("res://data/robots/%s.tres" % design)
				robot.collision_layer = Layers.ENEMIES
				_world.add_child(robot)
				await physics_frame
				await physics_frame
				var cubes := _cubes(robot)
				var before := _healths(robot, cubes)
				var to := Vector3(0, from.y, 0)
				var hit := _world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.ENEMIES))
				if hit.is_empty():
					words.append("missed")
				else:
					for damage: float in hits:
						robot.take_hit(damage, hit["position"], from.direction_to(to) * 90.0)
					var after := _healths(robot, cubes)
					var lost := 0.0
					var gone := 0
					for i in cubes.size():
						lost += before[i] - after[i]
						gone += int(after[i] <= 0.0)
					words.append("%.1f lost, %d gone" % [lost, gone])
					ends.append(after)
				robot.free()
				await physics_frame
			var same := ends.size() == 2
			for i in (ends[0].size() if same else 0):
				same = same and absf(ends[0][i] - ends[1][i]) < 0.001
			print("ROBOT %s from %s: one hit of 45: %s; the shell: %s; %s" % [design, from, words[0], words[1],
				"every cube the same" if same else "not every cube the same"])


func _cubes(robot: RobotBody) -> Array:
	var cubes := []
	for module: RobotModule in robot.get_modules():
		for cube: RobotModule.Cube in module.cubes:
			cubes.append([module, cube])
	return cubes


## Each cube's health now, 0 for one that is no longer on the robot.
func _healths(robot: RobotBody, cubes: Array) -> Array:
	var on := robot.get_modules()
	return cubes.map(func(pair: Array) -> float:
		return pair[1].health if on.has(pair[0]) and pair[0].cubes.has(pair[1]) else 0.0)
