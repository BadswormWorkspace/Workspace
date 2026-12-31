extends SceneTree

## What the tests of the encounter yards share (issue #218). Not a test by
## itself: a test extends it, overrides _run() and ends with _done().

## What stands in a robot's way, the robots themselves left out.
const STANDING := Layers.WORLD | Layers.PROPS | Layers.ON_ROBOTS
## The spacing of the places _reachable and _route_clear look at, in metres.
const STEP := 0.5
## The height of the box they look with, and how far above the floor it starts.
const BOX_HEIGHT := 3.0
const BOX_LIFT := 0.1
## The room a car needs ahead of it at the start to turn away: about its turning
## radius at a standstill (CarHandling.MAX_STEER on its wheelbase).
const AHEAD := 5.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	pass


## The checks every yard passes. wreck is called with an arena and breaks what
## the yard's ways break.
func _check_common(scene: String, enemy_count: int, wreck: Callable) -> void:
	var arena := await _yard(scene)
	var fallen: Array[String] = []
	var before := 0
	for building in _buildings(arena):
		before += building.get_pieces().size()
		building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
			for body in bodies:
				fallen.append(String(body.name)))
	await _frames(180)
	var after := 0
	for building in _buildings(arena):
		after += building.get_pieces().size()
	_expect(fallen.is_empty() and after == before, "nothing falls in the first 3 s (%d of %d pieces; fell: %s)" % [after, before, fallen])
	_expect(arena.get_enemies().size() == enemy_count, "its enemies appear (%d)" % arena.get_enemies().size())
	arena.free()

	arena = await _yard(scene, "tank", false)
	var bounds := arena.player.get_bounds()
	var box := BoxShape3D.new()
	box.size = Vector3(bounds.size.x, BOX_HEIGHT, bounds.size.z)
	var at := arena.player.global_transform * bounds.get_center()
	at.y = BOX_LIFT + BOX_HEIGHT * 0.5
	_expect(_box_free(arena, box, at), "the tank starts clear of the walls")
	arena.free()

	arena = await _yard(scene, "vehicle", false)
	bounds = arena.player.get_bounds()
	box.size = Vector3(bounds.size.x, BOX_HEIGHT, bounds.size.z + AHEAD)
	at = arena.player.global_transform * (bounds.get_center() + Vector3(0.0, 0.0, -AHEAD * 0.5))
	at.y = BOX_LIFT + BOX_HEIGHT * 0.5
	_expect(_box_free(arena, box, at), "the vehicle has %.0f m ahead of it at the start" % AHEAD)
	arena.free()

	arena = await _yard(scene)
	wreck.call(arena)
	await _frames(360)
	arena.jump_to_wave(2)
	await _frames(300)
	_expect(arena.get_enemies().size() == enemy_count, "a second wave finds room in the wrecked yard (%d)" % arena.get_enemies().size())
	arena.free()


## A yard with a design; its enemies, when it has them, never fire.
func _yard(scene: String, design := "vehicle", enemies := true) -> Arena:
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	Arena.enemies_enabled = enemies
	Arena.enemies_hold_fire = true
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	await _frames(10)
	return arena


func _buildings(arena: Arena) -> Array[Building]:
	var buildings: Array[Building] = []
	for child in arena.get_children():
		if child is Building:
			buildings.append(child)
	return buildings


## The health of a robot's cubes, 0 once it is gone.
func _health(robot: Variant) -> float:
	if not is_instance_valid(robot) or not robot.alive:
		return 0.0
	var sum := 0.0
	for module: RobotModule in robot.get_modules():
		for cube in module.cubes:
			sum += cube.health
	return sum


## Puts an enemy at a place with a heading, standing still.
func _stage(enemy: EnemyRobot, at: Vector3, yaw: float) -> void:
	enemy.global_position = at
	enemy.rotation.y = yaw
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


## Whether a box width wide can get from one place on the floor to another,
## moving along x and z inside the yard.
func _reachable(arena: Arena, from: Vector3, to: Vector3, width: float) -> bool:
	var bounds := arena.layout.bounds
	var box := BoxShape3D.new()
	box.size = Vector3(width, BOX_HEIGHT, width)
	var start := Vector2i(roundi(from.x / STEP), roundi(from.z / STEP))
	var goal := Vector2i(roundi(to.x / STEP), roundi(to.z / STEP))
	var seen := {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		if cell == goal:
			return true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if seen.has(next):
				continue
			seen[next] = true
			var at := Vector3(next.x * STEP, BOX_LIFT + BOX_HEIGHT * 0.5, next.y * STEP)
			if at.x < bounds.position.x or at.x > bounds.end.x or at.z < bounds.position.z or at.z > bounds.end.z:
				continue
			if _box_free(arena, box, at):
				open.append(next)
	return false


## Whether a box width wide can follow a line of places on the floor.
func _route_clear(arena: Arena, points: Array[Vector3], width: float) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(width, BOX_HEIGHT, width)
	for i in points.size() - 1:
		var steps := ceili(points[i].distance_to(points[i + 1]) / STEP)
		for s in steps + 1:
			var at := points[i].lerp(points[i + 1], float(s) / steps)
			at.y = BOX_LIFT + BOX_HEIGHT * 0.5
			if not _box_free(arena, box, at):
				return false
	return true


## Whether nothing standing meets the straight line between two points.
func _clear_line(arena: Arena, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return arena.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _box_free(arena: Arena, box: BoxShape3D, center: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = STANDING
	return arena.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _done(label: String) -> void:
	print("%s: %s" % [label, "PASS" if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)
