extends SceneTree

## Stage 2d checks: 0.5 m cubes, damage that carries on past a destroyed cube,
## cubes breaking off as fragments, one mesh per module, and the detailed tank
## cut from a model. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage2d.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const TANK_TYPES: Array[StringName] = [&"track", &"hull", &"glacis", &"engine_deck", &"turret_ring", &"turret", &"heavy_cannon"]

var _failures := 0
var _world: Node3D
var _projectiles: ProjectileSystem


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	# The bonuses of stage 5 are not part of these checks.
	BonusRules.enabled = false
	_build_world()
	await _physics_frames(2)

	_check_converted_robots_keep_their_shapes()
	await _check_a_plate_takes_as_many_shots_as_before()
	await _check_leftover_damage_digs_a_hole()
	await _check_destroyed_cubes_fly_off_and_go()
	_check_each_module_is_one_mesh_with_few_colliders()
	_check_every_tank_cube_has_its_piece()
	_check_the_tank_is_built_around_its_core()

	print("stage 2d: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Each 1 m cube of stages 2 to 2c became eight 0.5 m cubes filling the same
## space: every robot's cubes come in whole 2 x 2 x 2 blocks on the 1 m grid,
## and the robots measure what they did.
func _check_converted_robots_keep_their_shapes() -> void:
	var expected := {
		# Measured on the 1 m designs of stage 2c.
		STARTER_DESIGN: AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 3, 3)),
		STRIDER_DESIGN: AABB(Vector3(-2.5, 0, -1.5), Vector3(5, 6, 2)),
		DUMMY_DESIGN: AABB(Vector3(-3.5, 0, -2.5), Vector3(6, 4, 5)),
	}
	for path: String in expected:
		var robot := _spawn_robot(load(path), Vector3(40, 0, 40))
		var cells := {}
		var count := 0
		for module in robot.get_modules():
			for cube in module.cubes:
				cells[cube.cell] = true
				count += 1
		var whole_blocks := cells.keys().all(func(cell: Vector3i) -> bool:
			var corner := Vector3i(cell.x - posmod(cell.x + 1, 2), cell.y - posmod(cell.y, 2), cell.z - posmod(cell.z + 1, 2))
			for x in 2:
				for y in 2:
					for z in 2:
						if not cells.has(corner + Vector3i(x, y, z)):
							return false
			return true)
		var bounds := robot.get_bounds()
		_expect(whole_blocks and count % 8 == 0 and bounds.is_equal_approx(expected[path]),
			"%s keeps its shape: %d cubes in whole 1 m blocks, %s" % [robot.design.display_name, count, bounds])
		robot.free()


## The dummy's armour, shot by 10-damage cannon rounds spread over its front.
## It is destroyed below 30% of its cubes: with 1 m cubes that took 3 of its 4
## cubes at 70 each, 21 shots; now 23 of 32 at 8.75 each, at least 21 shots.
func _check_a_plate_takes_as_many_shots_as_before() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var armor := robot.find_module_at(Vector3i(0, 4, 0))
	var low := Vector3.INF
	var high := -Vector3.INF
	for cube in armor.cubes:
		low = low.min(RobotModule.cell_center(cube.cell))
		high = high.max(RobotModule.cell_center(cube.cell))
	var shots := 0
	while robot.get_modules().has(armor) and shots < 80:
		# A 4 x 4 grid of aim points over the plate's front face, in turn.
		var t := Vector2((shots % 4) / 3.0, ((shots / 4) % 4) / 3.0)
		var aim := robot.to_global(Vector3(lerpf(low.x, high.x, t.x), lerpf(low.y, high.y, t.y), low.z))
		var from := aim + Vector3(0, 0, -8)
		_projectiles.spawn(from, Vector3(0, 0, 70), Layers.PLAYER_SHOTS, 10.0)
		shots += 1
		await _physics_frames(8)
	_expect(shots >= 18 and shots <= 30,
		"the dummy's armour plate falls after about as many 10-damage shots as before (%d, 21 with 1 m cubes)" % shots)
	robot.free()
	_projectiles.clear()
	await _clear_debris()


func _check_leftover_damage_digs_a_hole() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var armor := robot.find_module_at(Vector3i(0, 4, 0))
	var before := _cells(robot)
	var health := _total_health(robot)
	# Straight at the armour's front face, weaker than the cube it hits.
	var from := robot.to_global(Vector3(0.25, 2.25, -9.0))
	_projectiles.spawn(from, Vector3(0, 0, 70), Layers.PLAYER_SHOTS, 5.0)
	await _physics_frames(10)
	_expect(_cells(robot).size() == before.size() and is_equal_approx(health - _total_health(robot), 5.0),
		"a shot weaker than the cube it hits only dents that cube")
	health = _total_health(robot)
	before = _cells(robot)
	_projectiles.spawn(from, Vector3(0, 0, 70), Layers.PLAYER_SHOTS, 45.0)
	await _physics_frames(10)
	var after := _cells(robot)
	var gone := before.keys().filter(func(cell: Vector3i) -> bool: return not after.has(cell))
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in gone:
		low = low.min(cell)
		high = high.max(cell)
	var depth := high.z - low.z + 1
	var width := high.x - low.x + 1
	_expect(is_equal_approx(health - _total_health(robot), 45.0) and gone.size() >= 5,
		"a 45-damage shot spends all of it and destroys %d cubes, starting with the dented one (armour cubes %.2f)" % [gone.size(), armor.type.cube_health])
	_expect(depth >= 2 and depth >= width,
		"and digs a hole deeper than wide along the shot (%d cubes deep, %d wide)" % [depth, width])
	robot.free()
	_projectiles.clear()
	await _clear_debris()


func _check_destroyed_cubes_fly_off_and_go() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var start := CubeFragment.count_alive()
	var armor := robot.find_module_at(Vector3i(0, 4, 0))
	var cube := armor.cubes[0]
	var where := robot.to_global(RobotModule.cell_center(cube.cell))
	robot.damage_cube(armor, cube, cube.health, Vector3(0, 0, 70))
	var fragments := _world.get_children().filter(func(node: Node) -> bool: return node is CubeFragment)
	var flew := false
	await _physics_frames(20)
	if fragments.size() == 1 and is_instance_valid(fragments[0]):
		flew = fragments[0].global_position.distance_to(where) > 0.3
	_expect(CubeFragment.count_alive() == start + 1 and fragments.size() == 1 and flew,
		"a destroyed cube flies off as a fragment of its own")
	await _physics_frames(roundi(CubeFragment.LIFETIME * 60.0))
	_expect(CubeFragment.count_alive() == start and not is_instance_valid(fragments[0]),
		"and disappears after %.0f s" % CubeFragment.LIFETIME)
	robot.free()
	await _clear_debris()


func _check_each_module_is_one_mesh_with_few_colliders() -> void:
	for path in [DUMMY_DESIGN, TANK_DESIGN]:
		var robot := _spawn_robot(load(path), Vector3(40, 0, 40))
		var meshes := robot.get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D).size()
		var colliders := robot.get_children().filter(func(node: Node) -> bool: return node is CollisionShape3D).size()
		var cubes := 0
		for module in robot.get_modules():
			cubes += module.cubes.size()
		_expect(meshes == robot.get_modules().size() and colliders * 4 <= cubes,
			"%s: one mesh per module (%d) and %d box colliders for %d cubes" % [robot.design.display_name, meshes, colliders, cubes])
		robot.free()


func _check_every_tank_cube_has_its_piece() -> void:
	var wrong := []
	for id in TANK_TYPES:
		var type := ModuleCatalog.get_type(id)
		var pieces := RobotBody.model_pieces(type)
		var cubes := {}
		for cell in type.cubes:
			cubes[cell] = true
		if type.model == null or pieces.size() != cubes.size() or not pieces.keys().all(func(c: Vector3i) -> bool: return cubes.has(c)):
			wrong.append(id)
	_expect(wrong.is_empty(), "every cube of the tank's modules has its piece of the model, and every piece its cube (wrong: %s)" % [wrong])


func _check_the_tank_is_built_around_its_core() -> void:
	var robot := _spawn_robot(load(TANK_DESIGN), Vector3(40, 0, 40))
	var core := robot.get_core()
	var open_sides := 0
	for cube in core.cubes:
		for direction in RobotGraph.DIRECTIONS:
			if direction == Vector3i.DOWN:
				continue
			var cell: Vector3i = cube.cell + direction
			if core.cube_at(cell) == null and robot.find_module_at(cell) == null:
				open_sides += 1
	var cubes := 0
	for module in robot.get_modules():
		cubes += module.cubes.size()
	_expect(robot.get_modules().size() == 9 and open_sides == 0 and is_equal_approx(robot.get_mobility(), 1.0),
		"the tank is 9 modules and %d cubes, its core covered on every side but the bottom, at full mobility" % cubes)
	robot.free()


func _cells(robot: RobotBody) -> Dictionary:
	var cells := {}
	for module in robot.get_modules():
		for cube in module.cubes:
			cells[cube.cell] = true
	return cells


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
	robot.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	_world.add_child(robot)
	return robot


func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


## Frees every piece of debris and every fragment, so the next check starts on
## a clear floor.
func _clear_debris() -> void:
	for node in _world.get_children():
		if node is Debris or node is CubeFragment:
			node.free()
	await _physics_frames(1)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
