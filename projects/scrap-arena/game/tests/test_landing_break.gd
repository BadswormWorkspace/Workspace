extends SceneTree

## A hard landing breaks a falling part (D9b of
## docs/scrap-arena/landing-damage-design.md, issue #163). Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_landing_break.gd
## Prints one line per check and exits with code 0 only when all pass and every
## check line ran.

## What the rule gives for each piece of the kit, worked out by
## evidence/landing_break_check.py beside it.
const WORKED_OUT := "res://../evidence/landing-break-check.md"
const PIECES := "res://data/structures/%s.tres"
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const WINDOW_WALL := preload("res://data/structures/window_wall.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const SETTLE_SECONDS := 14.0
const EXPECTED_CHECKS := 16

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	_check_the_table()
	_check_a_hole_is_where_it_cracks()
	await _check_a_fall_breaks_once()
	await _check_its_parts_do_not_break_again()
	await _check_a_soft_landing()
	await _check_it_breaks_again_once_woken()
	await _check_a_robot_under_a_slab()
	await _check_none_freezes_as_it_falls()
	await _check_two_runs()
	await _check_the_queue()
	await _check_the_limits()
	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("landing break: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_table() -> void:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../evidence/landing-break-check.md"))
	var head := RegEx.create_from_string("^(\\w+): mass ([\\d.]+), (\\d+) cubes")
	var row := RegEx.create_from_string("([\\d.]+) m/s  damage +([\\d.]+)  panes +(\\d+)  cracks (\\d+)  parts \\d+: \\[([\\d, ]+)\\]")
	var type: PieceType
	var rows := 0
	var wrong: Array[String] = []
	for line in text.split("\n"):
		var named := head.search(line)
		if named:
			type = load(PIECES % named.get_string(1))
			var built := type.density * type.size.x * type.size.y * type.size.z
			if absf(built - named.get_string(2).to_float()) > 0.01:
				wrong.append("%s weighs %.2f" % [type.id, built])
		var found := row.search(line)
		if found == null:
			continue
		rows += 1
		var holder := Node3D.new()
		var view := PieceView.new(type, holder)
		var panes := view.glass_cells()
		var cracks := view.cracks(found.get_string(2).to_float())
		for cell in panes:
			view.damage(cell, INF)
		for crack in cracks:
			for cell: Vector3i in crack:
				view.damage(cell, INF)
		var sizes := view.groups().map(func(group: Array) -> int: return group.size())
		sizes.sort()
		sizes.reverse()
		var expected := Array(found.get_string(5).split(", ")).map(func(size: String) -> int: return size.to_int())
		if panes.size() != found.get_string(3).to_int() or cracks.size() != found.get_string(4).to_int() or sizes != expected:
			wrong.append("%s at %s m/s: %d panes, %d cracks, %s for %s" % [type.id, found.get_string(1), panes.size(), cracks.size(), sizes, expected])
		holder.free()
	_expect(rows == 40 and wrong.is_empty(), "every piece breaks as worked out, in %d falls (wrong: %s)" % [rows, wrong])


func _check_a_hole_is_where_it_cracks() -> void:
	var holder := Node3D.new()
	var view := PieceView.new(BRICK_WALL, holder)
	# Its longest side is its height.
	var layer := roundi(BRICK_WALL.size.y / PieceType.CELL) / 2 + 1
	var whole := view.cracks(10000.0, 1)[0] as Array
	view.damage(Vector3i(2, layer, 0), INF)
	view.damage(Vector3i(3, layer, 0), INF)
	var cut := view.cracks(10000.0, 1)[0] as Array
	_expect((whole[0] as Vector3i).y == layer - 1 and cut.all(func(cell: Vector3i) -> bool: return cell.y == layer) and cut.size() == whole.size() - 2,
		"a brick wall cracks at layer %d, and once a hole is shot at layer %d, there" % [(whole[0] as Vector3i).y, (cut[0] as Vector3i).y])
	holder.free()


# A window wall falling from 4.2 m, 9.1 m/s, loses its glass and breaks into
# parts, which do not break again.
func _check_a_fall_breaks_once() -> void:
	var world := _world()
	var building := _building(world)
	var bodies := _record_falls(building)
	var breaks := _record_breaks(building, bodies)
	building.knock_over(building.add_piece(WINDOW_WALL, "Wall", Vector3(0.0, 4.2 + WINDOW_WALL.size.y / 2.0, 0.0), WINDOW_WALL.size), Vector3.ZERO)
	var settled := await _wait_settled(bodies)
	var glass := 0
	for body in bodies:
		glass += body.cubes.glass_cells().size()
	_expect(settled and glass == 0 and bodies.size() == 4, "a window wall that falls 4.2 m is left in %d parts, %d panes standing" % [bodies.size(), glass])
	_expect(breaks.size() == 1, "it lands hard %d time" % breaks.size())
	world.free()


# A slab breaks on a narrow block 6 m high; its parts tip off it, land as hard
# on the ground, and do not break again.
func _check_its_parts_do_not_break_again() -> void:
	var world := _world()
	_block(world, Vector3(2.0, 6.0, 2.0), Vector3(0.0, 3.0, 0.0))
	var building := _building(world)
	var bodies := _record_falls(building)
	building.knock_over(building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, 8.5, 0.0), FLOOR_SLAB.size), Vector3.ZERO)
	var broke_into := 0
	var fastest := 0.0
	for i in int(SETTLE_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		if broke_into == 0 and bodies.size() > 1:
			broke_into = bodies.size()
		if broke_into > 0:
			for body in bodies:
				fastest = maxf(fastest, -body.linear_velocity.y)
	_expect(broke_into > 1 and fastest > 2.0 * FallingPiece.LANDING_MIN_SPEED - 2.0 and bodies.size() == broke_into,
		"a slab breaks into %d parts on a block 6 m high; they fall off it at up to %.1f m/s and are still %d" % [broke_into, fastest, bodies.size()])
	world.free()


func _check_a_soft_landing() -> void:
	var world := _world()
	var building := _building(world)
	var bodies := _record_falls(building)
	building.knock_over(building.add_piece(WINDOW_WALL, "Wall", Vector3(0.0, 0.8 + WINDOW_WALL.size.y / 2.0, 0.0), WINDOW_WALL.size), Vector3.ZERO)
	var settled := await _wait_settled(bodies)
	_expect(settled and bodies.size() == 1 and is_equal_approx(bodies[0].cubes.health_share(), 1.0),
		"one that falls 0.8 m keeps every cube, its glass too")
	world.free()


# A concrete wall that broke, settled and lost what it lay on breaks again.
func _check_it_breaks_again_once_woken() -> void:
	var world := _world()
	var block := _block(world, Vector3(20.0, 6.0, 20.0), Vector3(0.0, 3.0, 0.0))
	var building := _building(world)
	var bodies := _record_falls(building)
	building.knock_over(building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, 8.0, 0.0), FLOOR_SLAB.size), Vector3.ZERO)
	await _wait_settled(bodies)
	var first := bodies.size()
	block.free()
	for body in bodies.duplicate():
		body.wake()
	await _wait_settled(bodies)
	_expect(first == 2 and bodies.size() > first, "a slab in %d parts, woken as what it lay on goes, falls 6 m and is left in %d" % [first, bodies.size()])
	world.free()


# The vehicle under a slab is struck once by its landing, with the whole
# slab's weight: the parts it broke into take over when it struck, so pressed
# down on it again at once they do not strike. They may after STRIKE_COOLDOWN,
# as they tip off it.
func _check_a_robot_under_a_slab() -> void:
	var world := _world()
	var robot := PlayerRobot.new()
	robot.design = load(VEHICLE_DESIGN)
	robot.controls = RobotControls.new()
	world.add_child(robot)
	robot.global_position = Vector3(0.0, 0.05, 0.0)
	await _frames(20)
	var building := _building(world)
	var bodies := _record_falls(building)
	var breaks := _record_breaks(building, bodies)
	var top := robot.global_position.y + robot.get_bounds().end.y
	building.knock_over(building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, top + 2.5, 0.0), FLOOR_SLAB.size), Vector3.ZERO)
	var weight := bodies[0].mass
	var strikes: Array[float] = []
	var dealt := {}
	var first := -1
	for i in 5 * 60:
		if first >= 0 and i - first >= int(FallingPiece.STRIKE_COOLDOWN * Engine.physics_ticks_per_second):
			break
		if first >= 0 and i == first + 6:
			for body in bodies:
				body.linear_velocity = Vector3.DOWN * 8.0
		await physics_frame
		for body in bodies:
			if not is_instance_valid(body):
				continue
			var before: float = dealt.get(body, 0.0)
			if body.damage_dealt > before:
				strikes.append(body.damage_dealt - before)
				first = i if first < 0 else first
				dealt[body] = body.damage_dealt
	_expect(breaks.size() == 1 and bodies.size() > 1, "a slab that falls on the vehicle breaks, into %d parts" % bodies.size())
	_expect(strikes.size() == 1 and strikes[0] > 200.0, "and its landing strikes the vehicle once, for %s, as the whole slab of %.0f" % [strikes, weight])
	world.free()


# A part that slides off a heap late is still falling when its time is over.
func _check_none_freezes_as_it_falls() -> void:
	var world := _world()
	var building := _building(world)
	var bodies := _record_falls(building)
	building.knock_over(building.add_piece(CONCRETE_WALL, "Wall", Vector3(0.0, 20.0, 0.0), CONCRETE_WALL.size), Vector3.ZERO)
	var wall := bodies[0]
	await _frames(20)
	wall._fall_start = wall._age - FallingPiece.MAX_FALL_SECONDS
	await _frames(20)
	var falling := not wall.is_settled and wall.linear_velocity.y < -3.0
	await _wait_settled(bodies)
	_expect(falling and wall.is_settled and wall.global_position.y < CONCRETE_WALL.size.y,
		"a wall whose %.0f s end as it falls is not frozen in the air: it settles %.1f m up" % [FallingPiece.MAX_FALL_SECONDS, wall.global_position.y])
	world.free()


func _check_two_runs() -> void:
	var runs := []
	for run in 2:
		var world := _world()
		var building := _building(world)
		var bodies := _record_falls(building)
		var types: Array[PieceType] = [FLOOR_SLAB, BRICK_WALL, WINDOW_WALL, CONCRETE_WALL]
		for i in types.size():
			var piece := building.add_piece(types[i], "Piece%d" % i, Vector3(i * 14.0 - 21.0, 9.0 + types[i].size.y / 2.0, 0.0), types[i].size)
			building.knock_over(piece, Vector3(1.0, 0.0, 0.5))
		await _wait_settled(bodies)
		var parts := bodies.map(func(body: FallingPiece) -> String: return "%s %s" % [body.name, body.cubes.standing_cells()])
		parts.sort()
		runs.append(parts)
		world.free()
		await _frames(2)
	_expect(runs[0].size() > 4 and runs[0] == runs[1], "two runs of four pieces that fall 9 m leave the same %d parts, cube by cube" % runs[0].size())


# Parts that land together break the heaviest first, BREAKS_PER_STEP a step; one that settled in the meantime loses only its glass.
func _check_the_queue() -> void:
	var world := _world()
	var building := _building(world)
	var bodies := _record_falls(building)
	for i in 6:
		var type: PieceType = FLOOR_SLAB if i % 2 else BRICK_WALL
		building.knock_over(building.add_piece(type, "Piece%d" % i, Vector3(i * 12.0 - 30.0, 10.0, 0.0), type.size), Vector3.ZERO)
	var six := bodies.duplicate()
	var order: Array[String] = []
	building.pieces_fell.connect(func(parts: Array[FallingPiece]) -> void: order.append(String(parts[0].kind)))
	for body: FallingPiece in six:
		building.break_on_landing(body, 10000.0)
	await _frames(1)
	var first_step := order.size()
	await _frames(20)
	_expect(first_step == Building.BREAKS_PER_STEP
		and order == ["floor_slab", "floor_slab", "floor_slab", "brick_wall", "brick_wall", "brick_wall"],
		"six parts that land together break the heaviest first, %d of them in the first step: %s" % [first_step, order])
	# A slab that opens no crack does not take the turn of a wall that does.
	var pair := _record_falls(building)
	for type: PieceType in [FLOOR_SLAB, BRICK_WALL]:
		building.knock_over(building.add_piece(type, "Next%s" % type.id, Vector3(0.0, 30.0, 40.0 if type == FLOOR_SLAB else 60.0), type.size), Vector3.ZERO)
	order.clear()
	var both := pair.duplicate()
	building.break_on_landing(both[0], 0.0)
	building.break_on_landing(both[1], 10000.0)
	await _frames(1)
	_expect(order == ["brick_wall"], "a heavier part with nothing to break leaves its step to the next: %s" % [order])
	var wall := _record_falls(building)
	building.knock_over(building.add_piece(WINDOW_WALL, "Window", Vector3(0.0, WINDOW_WALL.size.y / 2.0, 20.0), WINDOW_WALL.size), Vector3.ZERO)
	await _wait_settled(wall)
	building.break_on_landing(wall[0], 10000.0)
	await _frames(3)
	_expect(wall.size() == 1 and wall[0].cubes.glass_cells().is_empty() and wall[0].is_settled,
		"a window wall at rest when its turn comes loses its glass and does not crack")
	world.free()


func _check_the_limits() -> void:
	var world := _world()
	var building := _building(world)
	var bodies := _record_falls(building)
	building.knock_over(building.add_piece(WINDOW_WALL, "Window", Vector3(0.0, 40.0, 0.0), WINDOW_WALL.size), Vector3.ZERO)
	var others: Array[Node] = []
	for i in Building.MAX_BROKEN_FALLING:
		var other := Node.new()
		other.add_to_group(FallingPiece.FALLING)
		world.add_child(other)
		others.append(other)
	building.break_on_landing(bodies[0], 10000.0)
	await _frames(3)
	_expect(bodies.size() == 1 and bodies[0].cubes.glass_cells().is_empty(), "with %d parts falling a landing breaks the glass and opens no crack" % Building.MAX_BROKEN_FALLING)
	world.free()
	await _frames(2)
	var after := get_node_count_in_group(FallingPiece.FALLING)
	_expect(after == 0, "and none counts as falling once it is gone (%d)" % after)


## The bodies that fall in a building, in the order they fall.
func _record_falls(building: Building) -> Array[FallingPiece]:
	var fell: Array[FallingPiece] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies))
	return fell


## Each time a part among bodies comes apart: the step it did.
func _record_breaks(building: Building, bodies: Array[FallingPiece]) -> Array[int]:
	var breaks: Array[int] = []
	building.pieces_fell.connect(func(_parts: Array[FallingPiece]) -> void:
		if bodies.size() > 1:
			breaks.append(Engine.get_physics_frames()))
	return breaks


func _wait_settled(bodies: Array[FallingPiece]) -> bool:
	for i in int(SETTLE_SECONDS * Engine.physics_ticks_per_second):
		if bodies.all(func(body: FallingPiece) -> bool: return is_instance_valid(body) and body.is_settled):
			return true
		await physics_frame
	return false


func _building(world: Node3D) -> Building:
	var building := Building.new()
	building.name = "Building"
	world.add_child(building)
	return building


func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	_block(world, Vector3(200.0, 1.0, 200.0), Vector3.DOWN * 0.5)
	return world


func _block(world: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	block.add_child(shape)
	block.position = center
	world.add_child(block)
	return block


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
