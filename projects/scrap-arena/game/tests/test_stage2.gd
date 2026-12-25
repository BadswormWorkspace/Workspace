extends SceneTree

## Stage 2 checks, run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage2.gd
## Prints one line per check and exits with code 0 only when all pass.

const DUMMY_DESIGN := "res://data/robots/target_dummy.tres"
const PLAYER_DESIGN := "res://data/robots/player_starter.tres"
const FORWARD := Vector3i(0, 0, -1)

var _failures := 0
var _world: Node3D
var _projectiles: ProjectileSystem


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_build_world()
	await _physics_frames(2)

	_check_catalog_and_designs()
	_check_blocked_faces_do_not_link()
	await _check_destroying_a_block_detaches_exactly_the_cut_off_blocks()
	await _check_damage_below_health_keeps_the_block()
	await _check_projectile_damages_the_block_it_hits()
	_check_arc_geometry()
	await _check_weapon_fires_only_inside_its_arc()
	await _check_dummy_stops_firing_into_a_lost_weapons_arc()
	await _check_lost_wheels_slow_the_robot()
	await _check_losing_the_core_destroys_the_robot()
	await _check_arena_has_dummy()
	await _check_dummy_respawns_on_the_floor_clear_of_debris()

	print("stage 2: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_catalog_and_designs() -> void:
	# Sorted as String: StringName ordering is not alphabetical.
	var ids: Array[String] = []
	for type in BlockCatalog.all_types():
		ids.append(String(type.id))
	ids.sort()
	var expected: Array[String] = ["armor", "cannon", "core", "frame", "wheel"]
	_expect(ids == expected, "the catalog loads every block type from data (%s)" % [ids])
	for path in [PLAYER_DESIGN, DUMMY_DESIGN]:
		var design: RobotDesign = load(path)
		var robot := _spawn_robot(design, Vector3(40, 0, 40))
		_expect(robot.get_blocks().size() == design.blocks.size() and robot.get_core() != null,
			"%s builds all %d blocks around a core" % [path.get_file(), design.blocks.size()])
		robot.free()


func _check_blocked_faces_do_not_link() -> void:
	# A block placed in front of a cannon's muzzle does not hold on to it.
	var blocks: Array[RobotBlock] = [
		RobotBlock.new(BlockCatalog.get_type(&"core"), Vector3i(0, 0, 0)),
		RobotBlock.new(BlockCatalog.get_type(&"cannon"), Vector3i(0, 0, -1), FORWARD),
		RobotBlock.new(BlockCatalog.get_type(&"frame"), Vector3i(0, 0, -2)),
	]
	var groups := RobotGraph.components(blocks)
	_expect(groups.size() == 2 and groups[0] == PackedInt32Array([0, 1]),
		"a cannon's muzzle face does not link to the block in front of it (groups %s)" % [groups])
	# The same holds when the cannon faces sideways: blocked faces turn with it.
	blocks[1] = RobotBlock.new(BlockCatalog.get_type(&"cannon"), Vector3i(0, 0, -1), Vector3i(1, 0, 0))
	blocks[2] = RobotBlock.new(BlockCatalog.get_type(&"frame"), Vector3i(1, 0, -1))
	groups = RobotGraph.components(blocks)
	_expect(groups.size() == 2, "a cannon facing +X blocks its +X face, not its front (groups %s)" % [groups])
	# A wheel's bottom face is blocked.
	var wheel_blocks: Array[RobotBlock] = [
		RobotBlock.new(BlockCatalog.get_type(&"core"), Vector3i(0, 0, 0)),
		RobotBlock.new(BlockCatalog.get_type(&"wheel"), Vector3i(0, 1, 0)),
	]
	_expect(RobotGraph.components(wheel_blocks).size() == 2, "a wheel does not link through its bottom face")


func _check_destroying_a_block_detaches_exactly_the_cut_off_blocks() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	var detached_cells: Array[Vector3i] = []
	var debris_bodies: Array[Debris] = []
	robot.blocks_detached.connect(func(debris: Debris, blocks: Array[RobotBlock]) -> void:
		debris_bodies.append(debris)
		for block in blocks:
			detached_cells.append(block.cell))
	var before := robot.get_blocks().size()
	# The first frame of the left arm holds the second frame and the left cannon.
	var link := robot.find_block_at(Vector3i(-1, 1, 0))
	robot.damage_block(link, link.health)
	detached_cells.sort()
	_expect(detached_cells == [Vector3i(-3, 1, 0), Vector3i(-2, 1, 0)],
		"destroying the arm's link detaches exactly the two blocks beyond it (%s)" % [detached_cells])
	_expect(robot.get_blocks().size() == before - 3 and robot.alive,
		"the robot keeps the other %d blocks and stays alive" % (before - 3))
	_expect(debris_bodies.size() == 1 and debris_bodies[0].block_types.size() == 2,
		"the detached blocks come off as one piece of debris that remembers both types")
	# Total travel, not height: the piece rises and falls back past its start.
	var start := debris_bodies[0].global_position if debris_bodies.size() == 1 else Vector3.ZERO
	await _physics_frames(30)
	var travelled := debris_bodies[0].global_position.distance_to(start) if debris_bodies.size() == 1 else 0.0
	_expect(travelled > 0.5, "the debris is a physics body that moves on its own (%.2f m in 30 ticks)" % travelled)
	# A block whose loss cuts nothing off detaches nothing.
	detached_cells.clear()
	var right_cannon := robot.find_block_at(Vector3i(2, 1, 0))
	robot.damage_block(right_cannon, right_cannon.health)
	_expect(detached_cells.is_empty(), "destroying an end block detaches nothing else")
	_free_all([robot] + debris_bodies)


func _check_damage_below_health_keeps_the_block() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	var armor := robot.find_block_at(Vector3i(0, 2, 0))
	robot.damage_block(armor, armor.type.max_health - 1.0)
	_expect(robot.get_blocks().has(armor) and is_equal_approx(armor.health, 1.0),
		"damage below a block's health keeps it, with the health reduced")
	robot.free()
	await _physics_frames(1)


func _check_projectile_damages_the_block_it_hits() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var front := robot.find_block_at(Vector3i(0, 1, -1))
	var target := robot.to_global(front.center_local())
	var from := target + Vector3(0, 0, -8)
	var others_before := _total_health(robot) - front.health
	_projectiles.spawn(from, from.direction_to(target) * 70.0, Layers.PLAYER_SHOTS, 7.0)
	await _physics_frames(10)
	_expect(is_equal_approx(front.health, front.type.max_health - 7.0)
			and is_equal_approx(_total_health(robot) - front.health, others_before),
		"a projectile damages only the block it hits (front cannon %.1f of %.1f)" % [front.health, front.type.max_health])
	robot.free()
	await _physics_frames(1)


func _check_arc_geometry() -> void:
	var cases := [
		# facing, direction, inside a 120 degree arc with pitch -30..45
		[FORWARD, Vector3(0, 0, -1), true],
		[FORWARD, Vector3(0, 0, 1), false],
		[FORWARD, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(55)), true],
		[FORWARD, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-65)), false],
		[FORWARD, Vector3(0, 1.2, -1), false], # pitch 50
		[FORWARD, Vector3(0, -0.5, -1), true], # pitch -27
		[Vector3i(1, 0, 0), Vector3(1, 0, 0.3), true],
		[Vector3i(1, 0, 0), Vector3(0, 0, -1), false],
		[Vector3i(0, 1, 0), Vector3(0, 0, 1), true], # facing up: any horizontal direction
	]
	var wrong := []
	for case: Array in cases:
		var inside := WeaponArc.contains_direction(case[0], 120.0, -30.0, 45.0, case[1])
		if inside != case[2]:
			wrong.append(case)
	_expect(wrong.is_empty(), "arc geometry matches %d hand-checked directions (wrong: %s)" % [cases.size(), wrong])


func _check_weapon_fires_only_inside_its_arc() -> void:
	var design := RobotDesign.new()
	design.add_block(&"core", Vector3i(0, 0, 0)).add_block(&"cannon", Vector3i(0, 0, -1))
	var robot := _spawn_robot(design, Vector3.ZERO)
	# Turn the robot, so the check also covers the change to robot space.
	robot.rotation.y = deg_to_rad(90.0)
	await _physics_frames(2)
	var muzzle := robot.to_global(robot.get_weapons()[0].muzzle_local())
	var forward := -robot.global_basis.z
	var results := {}
	for angle in [0.0, 50.0, -50.0, 70.0, 180.0]:
		var point := muzzle + forward.rotated(Vector3.UP, deg_to_rad(angle)) * 20.0
		results[angle] = robot.fire_weapons_at(point, Layers.PLAYER_SHOTS, true)
	_expect(results[0.0] == 1 and results[50.0] == 1 and results[-50.0] == 1,
		"a cannon fires at targets inside its 120 degree arc (0, 50, -50 degrees: %s)" % [results])
	_expect(results[70.0] == 0 and results[180.0] == 0,
		"a cannon holds fire at targets outside its arc (70, 180 degrees: %d, %d shots)" % [results[70.0], results[180.0]])
	robot.free()
	_projectiles.clear()
	await _physics_frames(1)


func _check_dummy_stops_firing_into_a_lost_weapons_arc() -> void:
	var dummy := DummyRobot.new()
	dummy.design = load(DUMMY_DESIGN)
	dummy.projectiles = _projectiles
	dummy.volley_interval = 0.1
	var target := Node3D.new()
	_world.add_child(target)
	dummy.target = target
	_world.add_child(dummy)
	target.global_position = Vector3(0, 0, -15) # in front of the dummy
	await _physics_frames(20)
	var in_front := dummy.shots_fired
	var front := dummy.find_block_at(Vector3i(0, 1, -1))
	dummy.damage_block(front, front.health)
	var after_loss := dummy.shots_fired
	await _physics_frames(30)
	var in_front_after := dummy.shots_fired - after_loss
	target.global_position = Vector3(-15, 0, 0) # on the dummy's left side
	var before_side := dummy.shots_fired
	await _physics_frames(20)
	var side := dummy.shots_fired - before_side
	_expect(in_front > 0, "the dummy fires at a target in front of it (%d shots)" % in_front)
	_expect(in_front_after == 0, "with its front cannon gone it holds fire at the target in front (%d shots)" % in_front_after)
	_expect(side > 0, "it still fires at a target on its left, covered by the left cannon (%d shots)" % side)
	_free_all([dummy, target])
	_projectiles.clear()


func _check_lost_wheels_slow_the_robot() -> void:
	var robot := _spawn_robot(load(PLAYER_DESIGN), Vector3(0, 0.05, 20))
	var full_mobility := robot.get_mobility()
	var full_speed := await _speed_after_driving(robot)
	for cell in [Vector3i(-1, 0, -1), Vector3i(1, 0, -1)]:
		var wheel := robot.find_block_at(cell)
		robot.damage_block(wheel, wheel.health)
	var reduced_mobility := robot.get_mobility()
	var reduced_speed := await _speed_after_driving(robot)
	_expect(is_equal_approx(full_mobility, 1.0) and reduced_mobility < 0.9,
		"losing two of four wheels lowers mobility (%.2f to %.2f)" % [full_mobility, reduced_mobility])
	_expect(reduced_speed < full_speed * 0.9,
		"and the robot drives slower (%.2f to %.2f m/s)" % [full_speed, reduced_speed])
	robot.free()
	await _physics_frames(1)


func _check_losing_the_core_destroys_the_robot() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	var destroyed := [false]
	var debris_bodies: Array[Debris] = []
	robot.destroyed.connect(func() -> void: destroyed[0] = true)
	robot.blocks_detached.connect(func(debris: Debris, _blocks: Array[RobotBlock]) -> void: debris_bodies.append(debris))
	var core := robot.get_core()
	robot.damage_block(core, core.health)
	var pieces := 0
	for debris in debris_bodies:
		pieces += debris.block_types.size()
	_expect(destroyed[0] and not robot.alive and robot.get_blocks().is_empty() and robot.collision_layer == 0,
		"destroying the core destroys the robot")
	_expect(pieces == robot.design.blocks.size() - 1,
		"every other block comes off as debris (%d of %d)" % [pieces, robot.design.blocks.size() - 1])
	_free_all([robot] + debris_bodies)
	await _physics_frames(1)


func _check_arena_has_dummy() -> void:
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _physics_frames(5)
	_expect(arena.dummy != null and arena.dummy.alive and arena.dummy.get_weapons().size() == 4,
		"the arena spawns a dummy with four weapons")
	_expect(arena.player.get_weapons().size() == 2 and is_equal_approx(arena.player.get_mobility(), 1.0),
		"the player's starter robot has two cannons and full mobility")
	arena.free()


## Regression: a new dummy used to appear inside the last one's debris and
## climb with a piece of it without end.
func _check_dummy_respawns_on_the_floor_clear_of_debris() -> void:
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	await _physics_frames(30)
	var old := arena.dummy
	old.damage_block(old.get_core(), old.get_core().health)
	await _physics_frames(60) # let the debris land on the spawn
	for i in 300:
		await physics_frame
		if arena.dummy != old:
			break
	var fresh := arena.dummy
	fresh.fire_enabled = false
	await _physics_frames(120)
	var debris_near := 0
	for node in arena.get_children():
		if node is Debris and Vector2(node.global_position.x - fresh.global_position.x,
				node.global_position.z - fresh.global_position.z).length() < 3.0:
			debris_near += 1
	_expect(fresh != old and fresh.alive and fresh.global_position.y < 0.1 and fresh.is_on_floor(),
		"a new dummy appears and stands on the floor (height %.2f m)" % fresh.global_position.y)
	_expect(debris_near == 0, "it appears clear of the last dummy's debris (%d pieces within 3 m)" % debris_near)
	arena.free()


func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "TestWorld"
	root.add_child(_world)
	_world.add_child(Graybox.static_box("Floor", Vector3(200, 1, 200), Vector3(0, -0.5, 0), Color.GRAY))
	_projectiles = ProjectileSystem.new()
	_world.add_child(_projectiles)


func _spawn_robot(design: RobotDesign, at: Vector3) -> RobotBody:
	var robot := RobotBody.new()
	robot.design = design
	robot.position = at
	robot.projectiles = _projectiles
	robot.collision_layer = Layers.ENEMIES
	# As the game's robots: they stand on and push loose bodies.
	robot.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	_world.add_child(robot)
	return robot


func _speed_after_driving(robot: RobotBody) -> float:
	robot.velocity = Vector3.ZERO
	var drive := func() -> void: robot.drive(Vector3.FORWARD, 1.0 / Engine.physics_ticks_per_second)
	physics_frame.connect(drive)
	await _physics_frames(60)
	physics_frame.disconnect(drive)
	return Vector2(robot.velocity.x, robot.velocity.z).length()


func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for block in robot.get_blocks():
		total += block.health
	return total


func _free_all(nodes: Array) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.free()


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
