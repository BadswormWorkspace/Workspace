extends SceneTree

## The explosive shell, task 1 (docs/scrap-arena/explosive-shell-plan.md): the
## blast alone. Explosion is its rule, Reaction its numbers, Reactor.blast_at
## what it does to a level: every standing cube in its radius takes its own
## share, less behind other cubes, robots take it as a hit and loose bodies are
## pushed away. Each check builds its pieces in a bare world of its own: a
## 100 x 1 x 100 m floor on Layers.WORLD, its top at y = 0. Run headless from
## the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_blast.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran.

const VEHICLE := preload("res://data/robots/vehicle.tres")
const BARRIER := preload("res://data/structures/barrier.tres")
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
## A cube health no blast here comes near, so a cube's loss is its whole share.
const HARD := 1000.0
const TOLERANCE := 0.01
## How far inside a cube a line must go to count as crossing it, in metres.
const GRAZE := 0.001
## The step a line is sampled at to count what it crosses, in metres.
const SAMPLE := 0.0002
const SETTLE_SECONDS := FallingPiece.MAX_FALL_SECONDS + 2.0
const EXPECTED_CHECKS := 18

var _failures := 0
var _checks_run := 0


## A robot that keeps every hit it is given, as [damage, point, velocity].
class HitRobot extends RobotBody:
	var hits := []

	func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
		hits.append([damage, hit_position, velocity])
		super.take_hit(damage, hit_position, velocity)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_the_fall_off()
	_check_what_a_line_crosses()
	await _check_each_cube_loses_its_own_share()
	await _check_cubes_behind_standing_cubes_take_less()
	await _check_brick_shields_less()
	await _check_the_blast_does_not_depend_on_order()
	await _check_a_robot_in_the_blast_takes_a_hit()
	await _check_one_robot_does_not_hide_another()
	await _check_a_struck_robot_is_hit_once()
	await _check_what_has_fallen_takes_it_too()
	await _check_every_loose_body_is_pushed()
	await _check_a_piece_without_cubes()
	await _check_what_is_gone_is_skipped()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("blast: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_fall_off() -> void:
	var blast := _reaction(6.0, 90.0, 8.0)
	var open: Array[float] = []
	for distance: float in [0.0, 3.0, 6.0, 7.0]:
		open.append(Explosion.damage_at(blast, distance, 0))
	var one := Explosion.damage_at(blast, 3.0, 1)
	var two := Explosion.damage_at(blast, 3.0, 2)
	var brick := Explosion.damage_at(blast, 3.0, 0, 1)
	var both := Explosion.damage_at(blast, 3.0, 1, 1)
	var push := Explosion.push_at(blast, 3.0)
	_expect(open == [90.0, 45.0, 0.0, 0.0] and one == 22.5 and two == 11.25 and is_equal_approx(brick, 40.5) and is_equal_approx(both, 20.25) and push == 4.0 and Explosion.push_at(blast, 7.0) == 0.0,
		"a blast of 90 over 6 m deals %s at 0, 3, 6 and 7 m, %.2f and %.2f at 3 m behind one and two cubes, %.2f behind one that lets brick's share through, %.2f behind one of each, and pushes at %.1f of 8 m/s at 3 m"
			% [open, one, two, brick, both, push])


func _check_what_a_line_crosses() -> void:
	var boxes: Array[AABB] = []
	for x in 4:
		boxes.append(AABB(Vector3(x, 0, 0), Vector3.ONE))
	var from := Vector3(-1.0, 0.5, 0.5)
	var through := Explosion.crossed(from, Vector3(2.5, 0.5, 0.5), boxes)
	var short := Explosion.crossed(from, Vector3(1.0, 0.5, 0.5), boxes)
	var along_a_face := Explosion.crossed(Vector3(-1.0, 1.0, 0.5), Vector3(5.0, 1.0, 0.5), boxes)
	var past_an_edge := Explosion.crossed(Vector3(-1.0, 0.0, 0.5), Vector3(1.0, 2.0, 0.5), boxes)
	var inside := Explosion.crossed(Vector3(0.5, 0.5, 0.5), Vector3(0.5, 5.0, 0.5), boxes)
	_expect(through == 3 and short == 1 and along_a_face == 0 and past_an_edge == 0 and inside == 1,
		"a line counts the boxes it goes through inside: three of a row of four (%d); one up to its far face (%d); none along a face (%d) nor past an edge (%d); the one it starts in (%d)"
			% [through, short, along_a_face, past_an_edge, inside])


# The distance is to each cube's centre, and the cubes crossed are counted here
# on their own, by sampling the line.
func _check_each_cube_loses_its_own_share() -> void:
	var world := await _world()
	var building := _building(world)
	var wall := building.add_piece(_hard(BRICK_WALL), "Wall", Vector3(0, 2.25, 0), BRICK_WALL.size)
	var reactor := _reactor(world, [building])
	var blast := _reaction(3.0, 90.0, 8.0)
	var center := Vector3(0.31, 1.87, 1.25)
	await _physics_frames(2)
	var expected := _expected_losses([wall], center, blast)
	reactor.blast_at(center, blast)
	var wrong := 0
	var hurt := 0
	var spared := 0
	for cell in wall.cubes.standing_cells():
		var lost := HARD - wall.cubes.health(cell)
		wrong += int(absf(lost - float(expected[[wall, cell]])) > TOLERANCE)
		hurt += int(lost > 0.0)
		spared += int(lost == 0.0)
	_expect(wrong == 0 and hurt > 0 and spared > 0 and wall.cubes.standing_count() == wall.type.cube_pieces().size(),
		"1 m in front of a wall one cube thick, every cube in the radius loses its own share and the others nothing (%d hurt, %d spared, %d wrong)"
			% [hurt, spared, wrong])
	world.free()


# Three walls back to back make one three cubes thick, so what shields a cube
# may be another piece's.
func _check_cubes_behind_standing_cubes_take_less() -> void:
	var world := await _world()
	var building := _building(world)
	var type := _hard(CONCRETE_WALL)
	var walls: Array[BuildingPiece] = []
	for i in 3:
		walls.append(building.add_piece(type, "Wall%d" % i, Vector3(0, 2.25, -0.5 * i), type.size))
	var reactor := _reactor(world, [building])
	var blast := _reaction(6.0, 90.0, 8.0)
	var center := Vector3(0.25, 1.75, 1.25)
	await _physics_frames(2)
	reactor.blast_at(center, blast)
	var lost: Array[float] = []
	var due: Array[float] = []
	for i in 3:
		lost.append(HARD - walls[i].cubes.health(PieceType.cell_at(walls[i].to_local(Vector3(0.25, 1.75, -0.5 * i)), type.size)))
		due.append(Explosion.damage_at(blast, 1.25 + 0.5 * i, i))
	_expect(range(3).all(func(i: int) -> bool: return absf(lost[i] - due[i]) <= TOLERANCE) and lost[0] > lost[1] and lost[1] > lost[2] and lost[2] > 0.0,
		"on the axis of a blast on a wall three cubes thick, the layers lose %s, each the half of its share for every cube in front (%s)" % [lost, due])
	world.free()


# A brick wall before a concrete one and a vehicle: brick lets 0.9 of a blast
# through to the cubes of buildings, and half to machines, as concrete does
# (docs/scrap-arena/brick-and-sheet-metal-design.md).
func _check_brick_shields_less() -> void:
	var world := await _world()
	var robot := _robot(world, Vector3.ZERO)
	await _physics_frames(2)
	var surface := _surface(robot, Vector3(10, robot.get_center_global().y, robot.get_center_global().z))
	var building := _building(world)
	var type := _hard(BRICK_WALL)
	building.add_piece(type, "Before", Vector3(surface.x + 0.5, 2.25, surface.z + 0.25), type.size, 1)
	var wall := building.add_piece(type, "First", Vector3(20, 2.25, 0), type.size)
	var behind_type := _hard(CONCRETE_WALL)
	var behind := building.add_piece(behind_type, "Behind", Vector3(20, 2.25, -0.5), behind_type.size)
	var reactor := _reactor(world, [building])
	var blast := _reaction(6.0, 90.0, 8.0)
	await _physics_frames(2)
	reactor.blast_at(Vector3(20.25, 1.75, 1.25), blast)
	var lost: Array[float] = []
	for piece: BuildingPiece in [wall, behind]:
		lost.append(HARD - piece.cubes.health(PieceType.cell_at(piece.to_local(Vector3(20.25, 1.75, piece.position.z)), piece.type.size)))
	var due := [Explosion.damage_at(blast, 1.25, 0) * 2.0, Explosion.damage_at(blast, 1.75, 0) * 0.9]
	reactor.blast_at(surface + Vector3(1, 0, 0), _reaction(3.0, 40.0, 8.0))
	var hit: float = robot.hits[0][0] if robot.hits.size() == 1 else -1.0
	_expect(absf(lost[0] - due[0]) <= TOLERANCE and absf(lost[1] - due[1]) <= TOLERANCE
		and absf(hit - Explosion.damage_at(_reaction(3.0, 40.0, 8.0), 1.0, 1)) <= TOLERANCE,
		"a brick cube takes a blast twice (%.2f) and lets 0.9 of it through to the concrete behind (%.2f); a vehicle behind brick still takes half (%.2f)"
			% [lost[0], lost[1], hit])
	world.free()


# Review Focus 2.
func _check_the_blast_does_not_depend_on_order() -> void:
	var ends: Array[Dictionary] = []
	for backwards: bool in [false, true]:
		var world := await _world()
		var places := [["A", BRICK_WALL, 0.0], ["B", CONCRETE_WALL, -0.5], ["C", BRICK_WALL, -1.0]]
		if backwards:
			places.reverse()
		var buildings: Array[Building] = [_building(world), _building(world)]
		for place: Array in places:
			var type: PieceType = place[1]
			buildings[int(place[0] == "C")].add_piece(type, place[0], Vector3(0, 2.25, place[2]), type.size)
		if backwards:
			buildings.reverse()
		var reactor := _reactor(world, buildings)
		await _physics_frames(2)
		reactor.blast_at(Vector3(0.1, 1.9, 0.75), _reaction(6.0, 90.0, 8.0))
		ends.append(_healths(buildings))
		world.free()
	var full := 3 * BRICK_WALL.cube_pieces().size()
	var same: bool = ends[0].size() == ends[1].size() and ends[0].keys().all(func(at: Vector3) -> bool:
		return ends[1].has(at) and absf(ends[0][at] - ends[1][at]) <= 0.001)
	_expect(same and ends[0].size() < full and ends[0].size() > 0,
		"the same three walls built and watched in opposite orders lose the same cubes (%d and %d left of %d) and keep the same health"
			% [ends[0].size(), ends[1].size(), full])


func _check_a_robot_in_the_blast_takes_a_hit() -> void:
	var blast := _reaction(3.0, 40.0, 8.0)
	var taken: Array[float] = []
	var lost: Array[float] = []
	var points_off := 0.0
	for staging: Array in [[1.0, false], [1.0, true], [3.5, false]]:
		var world := await _world()
		var robot := _robot(world, Vector3.ZERO)
		await _physics_frames(2)
		var surface := _surface(robot, Vector3(10, robot.get_center_global().y, robot.get_center_global().z))
		var center := surface + Vector3(staging[0], 0, 0)
		var building := _building(world)
		if staging[1]:
			var type := _hard(CONCRETE_WALL)
			building.add_piece(type, "Wall", Vector3(surface.x + 0.5, 2.25, surface.z + 0.25), type.size, 1)
		var reactor := _reactor(world, [building])
		await _physics_frames(2)
		var before := _robot_health(robot)
		reactor.blast_at(center, blast)
		taken.append(robot.hits[0][0] if robot.hits.size() == 1 else -float(robot.hits.size()))
		lost.append(before - _robot_health(robot))
		if robot.hits.size() == 1:
			points_off = maxf(points_off, (robot.hits[0][1] as Vector3).distance_to(surface))
		world.free()
	_expect(absf(taken[0] - Explosion.damage_at(blast, 1.0, 0)) <= TOLERANCE and lost[0] > 0.0 and points_off <= TOLERANCE,
		"the vehicle 1 m from a blast takes one hit of %.2f where it is nearest, and loses %.2f of its health" % [taken[0], lost[0]])
	_expect(absf(taken[1] - Explosion.damage_at(blast, 1.0, 1)) <= TOLERANCE and lost[1] > 0.0 and lost[1] < lost[0],
		"behind a wall one cube thick it takes %.2f and loses %.2f" % [taken[1], lost[1]])
	_expect(taken[2] == 0.0 and lost[2] == 0.0, "3.5 m from a blast of 3 m it takes nothing (%.2f lost)" % lost[2])


func _check_one_robot_does_not_hide_another() -> void:
	var world := await _world()
	var near := _robot(world, Vector3(3, 0, 0))
	var far := _robot(world, Vector3(6.5, 0, 0))
	var reactor := _reactor(world, [])
	await _physics_frames(2)
	reactor.blast_at(Vector3(0, near.get_center_global().y, near.get_center_global().z), _reaction(8.0, 40.0, 8.0))
	_expect(near.hits.size() == 1 and far.hits.size() == 1 and near.hits[0][0] > far.hits[0][0] and far.hits[0][0] > 0.0,
		"two vehicles in line from a blast each take one hit (%s and %s)" % [near.hits.map(_damage_of), far.hits.map(_damage_of)])
	world.free()


# D5: the robot struck takes the whole blast at the point of impact, along the
# shot, and not a second time as one in reach.
func _check_a_struck_robot_is_hit_once() -> void:
	var world := await _world()
	var robot := _robot(world, Vector3.ZERO)
	var reactor := _reactor(world, [])
	await _physics_frames(2)
	var at := _surface(robot, Vector3(10, robot.get_center_global().y, robot.get_center_global().z))
	reactor.blast_at(at, _reaction(2.0, 22.5, 4.0), robot, Vector3.LEFT)
	_expect(robot.hits == [[22.5, at, Vector3.LEFT * 4.0]],
		"the robot a shell strikes takes the whole blast once, at the point of impact and along the shot (%s)" % [robot.hits])
	world.free()


func _check_what_has_fallen_takes_it_too() -> void:
	var world := await _world()
	var building := _building(world)
	var type := _hard(BARRIER)
	building.knock_over(building.add_piece(type, "Lying", Vector3(0, 0.6, 0), type.size), Vector3.ZERO)
	var lying: FallingPiece = building.get_falling()[0]
	var waited := 0
	while not lying.is_settled and waited < SETTLE_SECONDS * Engine.physics_ticks_per_second:
		await physics_frame
		waited += 1
	var reactor := _reactor(world, [building])
	var blast := _reaction(3.0, 90.0, 8.0)
	var center := lying.global_position + Vector3(1.0, 0.3, 0.1)
	var expected := _expected_losses([lying], center, blast)
	reactor.blast_at(center, blast)
	var wrong := 0
	for cell in lying.cubes.standing_cells():
		wrong += int(absf(HARD - lying.cubes.health(cell) - float(expected[[lying, cell]])) > TOLERANCE)
	_expect(lying.is_settled and building.get_fallen() == [lying] and building.get_falling().is_empty() and wrong == 0 and lying.cubes.health_share() < 1.0,
		"a part that fell and settled is still among the fallen, and loses each cube's share (%d wrong)" % wrong)

	for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		building.knock_over(building.add_piece(type, "Loose", Vector3(10, 6, 0), type.size), Vector3.ZERO)
		var loose: FallingPiece = building.get_falling()[0]
		await _physics_frames(2)
		var before := loose.linear_velocity
		reactor.blast_at(loose.global_position - side, _reaction(4.0, 1.0, 8.0))
		await _physics_frames(2)
		var gained := loose.linear_velocity - before
		# Of 6 m/s, gravity takes no more than a few frames' worth.
		_expect(gained.dot(side) > 5.0 and gained.dot(side) < 6.5,
			"one in the air, 1 m from a blast that pushes at 8 m/s over 4 m, keeps going %s at %.2f m/s more" % ["up" if side == Vector3.UP else "away", gained.dot(side)])
		loose.free()
	world.free()


# More bodies than the 32 a shape query gives unless told otherwise.
func _check_every_loose_body_is_pushed() -> void:
	var world := await _world()
	var bodies: Array[RigidBody3D] = []
	for i in 80:
		var body := RigidBody3D.new()
		body.collision_layer = Layers.PROPS
		body.collision_mask = 0
		body.gravity_scale = 0.0
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3.ONE * 0.1
		collider.shape = shape
		body.add_child(collider)
		world.add_child(body)
		body.global_position = Vector3(0, 5, 0) + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 80.0) * 2.0
		bodies.append(body)
	bodies[0].freeze = true
	var robot := _robot(world, Vector3(0, 6, 0))
	var reactor := _reactor(world, [])
	await _physics_frames(2)
	reactor.blast_at(Vector3(0, 5, 0), _reaction(4.0, 1.0, 8.0))
	await _physics_frames(2)
	var away := bodies.filter(func(body: RigidBody3D) -> bool:
		return absf(body.linear_velocity.dot((body.global_position - Vector3(0, 5, 0)).normalized()) - 4.0) < 0.2).size()
	_expect(away == 79 and bodies[0].linear_velocity == Vector3.ZERO and robot.hits.size() == 1,
		"of 80 loose bodies 2 m from a blast, %d go away from it at 4 m/s, the frozen one stays, and the robot among them is hit (%d)" % [away, robot.hits.size()])
	world.free()


# The M1 house's pieces: a blast beside one leaves it alone, one on it is the
# shell's (D5).
func _check_a_piece_without_cubes() -> void:
	var world := await _world()
	var building := _building(world)
	var type := load(Building.PILLAR_PATH) as PieceType
	var pillar := building.add_piece(type, "Pillar", Vector3(0, 2.5, 0), Vector3(1, 5, 1))
	var wall_type := _hard(BRICK_WALL)
	var wall := building.add_piece(wall_type, "Wall", Vector3(0, 2.25, 1.5), wall_type.size)
	var reactor := _reactor(world, [building])
	var blast := _reaction(2.0, 22.5, 4.0)
	await _physics_frames(2)
	var full := pillar.health
	reactor.blast_at(Vector3(0, 2, 0.6), blast)
	var beside := pillar.health
	reactor.blast_at(Vector3(0, 2, 0.5), blast, pillar, Vector3.FORWARD)
	_expect(beside == full and absf(full - pillar.health - 22.5) <= TOLERANCE,
		"a piece without cubes loses nothing to a blast beside it (%.1f of %.1f) and the whole of one that strikes it (%.1f left)" % [beside, full, pillar.health])
	var center := Vector3(0.25, 1.75, 1.75)
	var expected := _expected_losses([wall], center, blast)
	var cell := PieceType.cell_at(wall.to_local(Vector3(0.25, 1.75, 1.5)), wall_type.size)
	var before := wall.cubes.health(cell)
	reactor.blast_at(center, blast, wall, Vector3.FORWARD)
	_expect(absf(before - wall.cubes.health(cell) - float(expected[[wall, cell]])) <= TOLERANCE,
		"a piece with cubes that is struck takes its cubes' shares and no more (%.2f, %.2f)" % [before - wall.cubes.health(cell), expected[[wall, cell]]])
	world.free()


func _check_what_is_gone_is_skipped() -> void:
	var world := await _world()
	var gone := _building(world)
	var building := _building(world)
	var wall_type := _hard(BRICK_WALL)
	var wall := building.add_piece(wall_type, "Wall", Vector3(0, 2.25, 0), wall_type.size)
	var robot := _robot(world, Vector3(0, 0, 5))
	var reactor := _reactor(world, [gone, building])
	await _physics_frames(2)
	gone.free()
	robot.queue_free()
	reactor.blast_at(Vector3(0, 2, 0.3), _reaction(2.0, 22.5, 4.0), robot, Vector3.FORWARD)
	_expect(robot.hits.is_empty() and wall.cubes.health_share() < 1.0,
		"a building gone and a struck robot being freed are passed over, and the wall beside takes the blast")
	world.free()


# --- Staging.

func _reaction(radius: float, damage: float, push: float) -> Reaction:
	var blast := Reaction.new()
	blast.blast_radius = radius
	blast.blast_damage = damage
	blast.blast_push = push
	return blast


func _world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	ground.position.y = -0.5
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(100, 1, 100)
	collider.shape = shape
	ground.add_child(collider)
	world.add_child(ground)
	await _physics_frames(1)
	return world


func _building(world: Node3D) -> Building:
	var building := Building.new()
	world.add_child(building)
	return building


func _reactor(world: Node3D, buildings: Array) -> Reactor:
	var reactor := Reactor.new()
	world.add_child(reactor)
	for building: Building in buildings:
		reactor.watch_building(building)
	return reactor


func _robot(world: Node3D, at: Vector3) -> HitRobot:
	var robot := HitRobot.new()
	robot.design = VEHICLE
	robot.collision_layer = Layers.ENEMIES
	robot.position = at
	world.add_child(robot)
	return robot


func _hard(type: PieceType) -> PieceType:
	var copy := type.duplicate() as PieceType
	copy.cube_health = HARD
	return copy


## Where a line from a point to the robot's middle meets it.
func _surface(robot: RobotBody, from: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, robot.get_center_global(), Layers.ENEMIES)
	return robot.get_world_3d().direct_space_state.intersect_ray(query)["position"]


func _robot_health(robot: RobotBody) -> float:
	var sum := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			sum += cube.health
	return sum


func _damage_of(taken: Array) -> float:
	return taken[0]


## What each standing cube of the holders should lose, by [holder, cell]. A cube
## stands between where a sample of the line lies more than GRAZE inside it.
func _expected_losses(holders: Array, center: Vector3, blast: Reaction) -> Dictionary:
	var losses := {}
	for holder: Node3D in holders:
		var cubes: PieceView = holder.get(&"cubes")
		var from := holder.to_local(center)
		for cell in cubes.standing_cells():
			var to := PieceType.cell_center(cell, cubes.type.size)
			var distance := from.distance_to(to)
			var between := {}
			var brick := 0
			if distance < blast.blast_radius:
				for i in range(1, ceili(distance / SAMPLE)):
					var point := from.lerp(to, i * SAMPLE / distance)
					var at := PieceType.cell_at(point, cubes.type.size)
					var off := (point - PieceType.cell_center(at, cubes.type.size)).abs()
					if at != cell and cubes.is_standing(at) and maxf(off.x, maxf(off.y, off.z)) < PieceType.CELL / 2.0 - GRAZE:
						between[at] = true
			for at: Vector3i in between:
				brick += int(cubes.type.cube_material(at) == &"brick")
			losses[[holder, cell]] = Explosion.damage_at(blast, distance, between.size() - brick, brick) \
				* (2.0 if cubes.type.cube_material(cell) == &"brick" else 1.0)
	return losses


## The health of every standing cube of the buildings, by where it stands.
func _healths(buildings: Array[Building]) -> Dictionary:
	var healths := {}
	for building in buildings:
		var holders: Array = building.get_pieces() + (building.get_fallen() as Array)
		for holder: Node3D in holders:
			var cubes: PieceView = holder.get(&"cubes")
			for cell in cubes.standing_cells():
				healths[(holder.global_transform * PieceType.cell_center(cell, cubes.type.size)).snappedf(0.01)] = cubes.health(cell)
	return healths


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])
