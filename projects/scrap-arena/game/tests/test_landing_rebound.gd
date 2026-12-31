extends SceneTree

## A landing does not throw a part up, and what the game sends up still rises
## (D9c of docs/scrap-arena/landing-damage-design.md, issue #162). Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_landing_rebound.gd
## Prints one line per check and exits with code 0 only when all pass and every
## check line ran.

const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const LIGHT_POLE := preload("res://data/structures/light_pole.tres")
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
## The highest climbs allowed, in metres. The workshop's is the design's, and
## half a centimetre for its rounding. The tower's is over the 0.74 to 0.87 m
## measured since parts break (evidence/163-break-on-landing.md), which change
## with the order the engine holds the bodies in. With no limit it climbed
## 2.84 m.
const WORKSHOP_CLIMB := 0.07 + 0.005
const TOWER_CLIMB := 1.0
const FALL_SECONDS := 12.0
const PUSH_UP := 6.0
## The wall under the slab weighs much less than it.
const STACK_PUSH_UP := 20.0
const EXPECTED_CHECKS := 9

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	# The tower first: a stack this tall climbs a little more or less with the
	# order the engine holds its bodies in, which another scene before it changes.
	await _check_the_tower()
	await _check_the_workshop()
	await _check_a_push_up()
	await _check_a_shot_from_below()
	await _check_a_stack_sent_up()
	await _check_a_robot_from_below()
	await _check_a_robot_from_the_side()
	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("landing rebound: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_workshop() -> void:
	Arena.enemies_enabled = false
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	await _frames(60)
	var building := arena.layout.largest_building
	var climb: Array = await _collapse(building, func() -> void:
		Building.batch(func() -> void:
			for piece in building.ground_pieces():
				building.break_piece(piece)))
	_expect(climb[0] > 0 and climb[1] <= WORKSHOP_CLIMB,
		"the workshop does: %d parts fall, and none climbs more than %.3f m from its lowest point (%.3f)" % [climb[0], WORKSHOP_CLIMB, climb[1]])
	arena.free()
	paused = false
	await _frames(2)


func _check_the_tower() -> void:
	var bench: ScaleBench = load("res://scenes/scale_bench.tscn").instantiate()
	bench.city_size = 64.0
	root.add_child(bench)
	if bench.tower == null:
		bench.build()
	await _frames(30)
	var climb: Array = await _collapse(bench.tower, func() -> void:
		for piece in bench.tower.ground_pieces():
			bench.tower.break_piece(piece))
	_expect(climb[0] > 0 and climb[1] <= TOWER_CLIMB,
		"the ten-storey tower loses its ground storey: %d parts fall, and none climbs more than %.3f m (%.3f)" % [climb[0], TOWER_CLIMB, climb[1]])
	_expect(climb[2] > 0.0 and climb[2] <= FallingPiece.MAX_REBOUND + 0.001,
		"and none goes up faster than %.1f m/s (%.3f)" % [FallingPiece.MAX_REBOUND, climb[2]])
	bench.free()
	await _frames(2)


# Knocked over with an upward push, as a ram or a blast gives, a part rises as
# far as gravity lets it, and comes down without bouncing.
func _check_a_push_up() -> void:
	var world := _world()
	var body := await _loose(world, CONCRETE_WALL, 0.0, Vector3.UP * PUSH_UP)
	var start := CONCRETE_WALL.size.y / 2.0
	var rise := 0.0
	var low := INF
	var climb := 0.0
	for i in 180:
		await physics_frame
		rise = maxf(rise, _height(body) - start)
		if body.linear_velocity.y > -0.1 and i > 60:
			low = minf(low, _height(body))
			climb = maxf(climb, _height(body) - low)
	var free := _free_rise(PUSH_UP, body.linear_damp + float(ProjectSettings.get_setting("physics/3d/default_linear_damp")))
	_expect(absf(rise - free) < free * 0.02, "a wall knocked over at %.0f m/s upwards rises %.2f m, as a free body does (%.2f)" % [PUSH_UP, rise, free])
	_expect(climb < 0.1, "and once down climbs %.3f m" % climb)
	world.free()


func _check_a_shot_from_below() -> void:
	var world := _world()
	var body := await _loose(world, LIGHT_POLE, 6.0, Vector3.ZERO)
	var shots := ProjectileSystem.new()
	world.add_child(shots)
	var before := body.linear_velocity.y
	var velocity := Vector3.UP * 3.0 * body.mass / shots.impulse_per_speed
	shots._apply_hit({"collider": body, "position": body.global_position, "normal": Vector3.DOWN}, velocity, 0.0)
	await _frames(2)
	_expect(body.linear_velocity.y - before > 2.4, "a shot from below that gives a falling pole 3 m/s changes its speed by %.2f in two steps, gravity included" % (body.linear_velocity.y - before))
	world.free()


# A slab on a wall that is sent up goes up with it.
func _check_a_stack_sent_up() -> void:
	var world := _world()
	var wall := await _loose(world, CONCRETE_WALL, 0.0, Vector3.ZERO)
	var slab := await _loose(world, FLOOR_SLAB, CONCRETE_WALL.size.y + 0.02, Vector3.ZERO)
	await _frames(5)
	var start := _height(slab)
	wall.linear_velocity = Vector3.UP * STACK_PUSH_UP
	wall.sent_up(STACK_PUSH_UP)
	var rise := 0.0
	for i in 60:
		await physics_frame
		rise = maxf(rise, _height(slab) - start)
	_expect(rise > 0.3, "a slab lying on a wall that is sent up at %.0f m/s rises %.2f m with it" % [STACK_PUSH_UP, rise])
	world.free()


# A robot moving up under a part, not yet held, takes it along.
func _check_a_robot_from_below() -> void:
	var world := _world()
	var robot := PlayerRobot.new()
	robot.design = load(VEHICLE_DESIGN)
	robot.controls = RobotControls.new()
	world.add_child(robot)
	await _frames(5)
	robot.global_position = Vector3(0.0, 0.05, 0.0)
	var slab := await _loose(world, FLOOR_SLAB, robot.get_bounds().end.y + 0.1, Vector3.ZERO)
	await _frames(12)
	var start := _height(slab)
	robot.velocity = Vector3.UP * PUSH_UP
	var fastest := 0.0
	var rise := 0.0
	for i in 40:
		await physics_frame
		fastest = maxf(fastest, slab.linear_velocity.y)
		rise = maxf(rise, _height(slab) - start)
	_expect(fastest > 2.0, "a robot thrown up at %.0f m/s under a slab takes it up at %.2f m/s, %.2f m high" % [PUSH_UP, fastest, rise])
	world.free()


# A robot driving along a part that leans on its side gives it no upward speed,
# so what the engine throws the part up at in that step is still taken away.
func _check_a_robot_from_the_side() -> void:
	var world := _world()
	var robot := PlayerRobot.new()
	robot.design = load(VEHICLE_DESIGN)
	robot.controls = RobotControls.new()
	world.add_child(robot)
	robot.global_position = Vector3(CONCRETE_WALL.size.x / 2.0 + 0.05 - robot.get_bounds().position.x, 0.05, 2.5)
	await _frames(5)
	var wall := await _loose(world, CONCRETE_WALL, 0.0, Vector3.ZERO)
	robot.car.forward_speed = 7.0
	var touches := 0
	var fastest := 0.0
	for i in 40:
		wall.linear_velocity = Vector3(0.5, 2.0, 0.0)
		await physics_frame
		if wall._touched_robot and robot.velocity.length() > 2.0:
			touches += 1
			fastest = maxf(fastest, wall.linear_velocity.y)
	_expect(touches > 0 and fastest <= FallingPiece.MAX_REBOUND + 0.001,
		"a wall thrown up at 2 m/s in the %d steps a robot drives along its side keeps %.2f m/s at most" % [touches, fastest])
	world.free()


## Follows the parts of a collapse: how many fell, the most one climbed from its
## lowest point, as trace_collapse_bounce.gd measures it, and the fastest one
## went up.
func _collapse(building: Building, start: Callable) -> Array:
	var tracks := {}
	building.pieces_fell.connect(func(parts: Array[FallingPiece]) -> void:
		for part in parts:
			tracks[part] = {"vy": 0.0, "low": INF, "climb": 0.0, "centre": _centre(part)})
	await physics_frame
	start.call()
	var fastest := 0.0
	for i in int(FALL_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		for part: Variant in tracks:
			if not is_instance_valid(part):
				continue
			var track: Dictionary = tracks[part]
			var body := part as FallingPiece
			fastest = maxf(fastest, body.linear_velocity.y)
			var y := _height(body)
			# A part that breaks has its centre of mass elsewhere at once: that is
			# no climb.
			var centre := _centre(body)
			if centre != track["centre"]:
				track["low"] += (body.global_basis * (centre - (track["centre"] as Vector3))).y
				track["centre"] = centre
			if track["low"] != INF or body.linear_velocity.y > float(track["vy"]):
				track["low"] = minf(track["low"], y)
				track["climb"] = maxf(track["climb"], y - float(track["low"]))
			track["vy"] = body.linear_velocity.y
	return [tracks.size(), tracks.values().reduce(func(most: float, track: Dictionary) -> float: return maxf(most, track["climb"]), 0.0), fastest]


## A piece knocked over at a push, its foot at a height.
func _loose(world: Node3D, type: PieceType, foot: float, push: Vector3) -> FallingPiece:
	var building := Building.new()
	world.add_child(building)
	var piece := building.add_piece(type, "Loose", Vector3(0.0, foot + type.size.y / 2.0, 0.0), type.size)
	var fell: Array[FallingPiece] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies))
	building.knock_over(piece, push)
	return fell[0]


## A body's centre of mass, in its own frame.
func _centre(body: FallingPiece) -> Vector3:
	return PhysicsServer3D.body_get_direct_state(body.get_rid()).center_of_mass_local


## The height of a body's centre of mass.
func _height(body: FallingPiece) -> float:
	var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
	return (state.transform.origin + state.center_of_mass).y


## How far a body that touches nothing rises from a speed upwards, step by step
## as the engine moves it, with its damping.
func _free_rise(speed: float, damp: float) -> float:
	var step := 1.0 / Engine.physics_ticks_per_second
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var rise := 0.0
	while speed > 0.0:
		speed = (speed - gravity * step) * (1.0 - damp * step)
		rise += maxf(speed, 0.0) * step
	return rise


func _world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	floor_body.add_child(shape)
	world.add_child(floor_body)
	floor_body.global_position = Vector3.DOWN * 0.5
	return world


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
