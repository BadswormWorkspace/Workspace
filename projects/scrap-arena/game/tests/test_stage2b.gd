extends SceneTree

## Stage 2b checks: robots built from modules of several cubes, damaged cube by
## cube, with four module states. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage2b.gd
## Prints one line per check and exits with code 0 only when all pass.

const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
const PLAYER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const INTACT := RobotModule.State.INTACT
const WORKING := RobotModule.State.WORKING
const DAMAGED := RobotModule.State.DAMAGED
const DESTROYED := RobotModule.State.DESTROYED
## Cells are named on the 1 m grid these checks were written for.
const M := preload("res://tests/metre_grid.gd")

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

	_check_states_follow_the_thresholds()
	_check_what_each_state_keeps()
	await _check_a_hit_removes_only_the_cube_it_strikes()
	await _check_states_change_as_cubes_go()
	await _check_a_damaged_module_still_links()
	await _check_a_destroyed_module_drops_its_cubes_and_cuts_off_the_rest()
	await _check_a_damaged_cannon_fires_more_slowly()
	await _check_damaged_legs_walk_more_slowly()
	await _check_status_and_look_show_the_states()

	print("stage 2b: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Pure state rules, on a five-cube type with the default thresholds, and on
## the armour plate, whose threshold comes from its data file.
func _check_states_follow_the_thresholds() -> void:
	var type := ModuleType.new()
	type.id = &"test_bar5"
	type.cubes = [Vector3i(0, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, -2), Vector3i(0, 0, -3), Vector3i(0, 0, -4)]
	var module := RobotModule.new(type, Vector3i.ZERO)
	var states: Array[RobotModule.State] = []
	for left in range(5, -1, -1):
		module.cubes.resize(left)
		states.append(module.state())
	_expect(states == [INTACT, WORKING, WORKING, DAMAGED, DESTROYED, DESTROYED],
		"five cubes: intact at 5, working down to 60%% (3), damaged down to 25%% (2), destroyed below (states %s)" % [_names(states)])
	# The plate is four 1 m blocks of eight cubes.
	var armor := RobotModule.new(ModuleCatalog.get_type(&"armor"), Vector3i.ZERO)
	states.clear()
	for blocks in range(4, 0, -1):
		armor.cubes.resize(blocks * 8)
		states.append(armor.state())
	_expect(states == [INTACT, WORKING, DAMAGED, DESTROYED],
		"the armour plate's data sets its own threshold: one block of four left is destroyed (states %s)" % [_names(states)])


func _check_what_each_state_keeps() -> void:
	# The frame is three 1 m blocks of eight cubes.
	var module := RobotModule.new(ModuleCatalog.get_type(&"frame"), Vector3i.ZERO)
	var rows := []
	for blocks in [3, 2, 1, 0]:
		module.cubes.resize(blocks * 8)
		rows.append([module.function_factor(), module.gives_bonuses(), module.counts_for_circuits()])
	_expect(rows == [[1.0, true, true], [1.0, true, false], [0.5, false, false], [0.0, false, false]],
		"function, bonuses and circuit bonuses by state: intact all, working no circuits, damaged half function, destroyed nothing (%s)" % [rows])


func _check_a_hit_removes_only_the_cube_it_strikes() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var armor := robot.find_module_at(M.cell(Vector3i(0, 2, 0)))
	# The top front cube of the plate, with nothing in front of it.
	var struck := armor.cube_at(M.cell(Vector3i(0, 3, -1)) + Vector3i(0, 1, -1))
	var target := robot.to_global(RobotModule.cell_center(struck.cell))
	var from := target + Vector3(0, 0, -8)
	var before := _total_health(robot)
	var size := armor.cubes.size()
	# Exactly the cube's health, so nothing carries on to the next cube.
	_projectiles.spawn(from, from.direction_to(target) * 70.0, Layers.PLAYER_SHOTS, armor.type.cube_health)
	await _physics_frames(10)
	var others_full := armor.cubes.all(func(cube: RobotModule.Cube) -> bool:
		return is_equal_approx(cube.health, armor.type.cube_health))
	_expect(armor.cube_at(struck.cell) == null and armor.cubes.size() == size - 1 and others_full,
		"a hit removes only the cube it strikes: the plate keeps its other %d cubes at full health" % (size - 1))
	_expect(is_equal_approx(before - _total_health(robot), armor.type.cube_health) and armor.state() == WORKING,
		"the rest of the robot is untouched, and the plate is now working")
	robot.free()
	_projectiles.clear()
	await _clear_debris()


func _check_states_change_as_cubes_go() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	var seen: Array[RobotModule.State] = []
	robot.module_state_changed.connect(func(_module: RobotModule, state: RobotModule.State) -> void: seen.append(state))
	var armor := robot.find_module_at(M.cell(Vector3i(0, 2, 0)))
	for cell in [Vector3i(0, 3, -1), Vector3i(0, 3, 0), Vector3i(0, 2, -1)]:
		M.destroy_block(robot, armor, cell)
	_expect(seen == [WORKING, DAMAGED, DESTROYED] and not robot.get_modules().has(armor),
		"the plate goes working, damaged and destroyed as its cubes go, and leaves the robot (%s)" % [_names(seen)])
	robot.free()
	await _clear_debris()


## The owner's rule: a damaged module loses its bonuses but still holds the
## modules around it.
func _check_a_damaged_module_still_links() -> void:
	var robot := _spawn_robot(load(DUMMY_DESIGN), Vector3.ZERO)
	var detached := [0]
	robot.modules_detached.connect(func(_debris: Debris, modules: Array[RobotModule]) -> void: detached[0] += modules.size())
	var rail := robot.find_module_at(M.cell(Vector3i(-1, 1, 0)))
	var left_cannon := robot.find_module_at(M.cell(Vector3i(-2, 1, 0)))
	# Its middle block is the one the left cannon touches.
	for cell in [Vector3i(-1, 1, 0), Vector3i(-1, 1, 1)]:
		M.destroy_block(robot, rail, cell)
	_expect(rail.state() == DAMAGED and robot.get_modules().has(left_cannon) and detached[0] == 0,
		"a damaged rail still holds the left cannon, even with the cube it touches gone")
	M.destroy_block(robot, rail, Vector3i(-1, 1, -1))
	_expect(not robot.get_modules().has(left_cannon) and detached[0] == 1,
		"once the rail is destroyed the left cannon comes off")
	robot.free()
	await _clear_debris()


func _check_a_destroyed_module_drops_its_cubes_and_cuts_off_the_rest() -> void:
	# Core, an armour plate in front of it, and a cannon held only by the plate.
	var design := RobotDesign.new()
	design.add_module(&"core", M.origin(Vector3i(0, 0, 0))).add_module(&"armor", M.origin(Vector3i(0, 0, -1))) \
		.add_module(&"cannon", M.origin(Vector3i(0, 0, -3)))
	var robot := _spawn_robot(design, Vector3(-30, 0, 0))
	await _physics_frames(2)
	var debris_bodies: Array[Debris] = []
	var watch := func(node: Node) -> void:
		if node is Debris:
			debris_bodies.append(node)
	_world.child_entered_tree.connect(watch)
	var armor := robot.find_module_at(M.cell(Vector3i(0, 0, -1)))
	var left := [0]
	robot.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		if module == armor and state == DESTROYED:
			left[0] = armor.cubes.size())
	for cell in [Vector3i(0, 0, -1), Vector3i(0, 0, -2), Vector3i(0, 1, -1)]:
		M.destroy_block(robot, armor, cell)
	_world.child_entered_tree.disconnect(watch)
	var scrap := debris_bodies.filter(func(d: Debris) -> bool: return d.module_types.is_empty())
	var whole := debris_bodies.filter(func(d: Debris) -> bool: return not d.module_types.is_empty())
	_expect(scrap.size() == 1 and left[0] > 0 and scrap[0].scrap_cubes == left[0]
			and scrap[0].find_children("*", "MeshInstance3D", false, false).size() == 1,
		"the destroyed plate's remaining %d cubes fall as one piece of scrap (%d scrap pieces)" % [left[0], scrap.size()])
	_expect(whole.size() == 1 and whole[0].module_types == [ModuleCatalog.get_type(&"cannon")]
			and robot.get_modules() == [robot.get_core()] and robot.alive,
		"the cannon it held comes off whole, and the robot keeps only its core")
	robot.free()
	await _clear_debris()


func _check_a_damaged_cannon_fires_more_slowly() -> void:
	var design := RobotDesign.new()
	design.add_module(&"core", M.origin(Vector3i(0, 0, 0))).add_module(&"cannon", M.origin(Vector3i(0, 0, -1)))
	var robot := _spawn_robot(design, Vector3(30, 0, 0))
	await _physics_frames(2)
	var cannon := robot.get_weapons()[0]
	var intact_shots := await _shots_in(robot, 120)
	M.destroy_block(robot, cannon, Vector3i(0, 0, -1))
	var damaged_shots := await _shots_in(robot, 120)
	_expect(cannon.state() == DAMAGED and intact_shots >= 9 and damaged_shots * 2 <= intact_shots + 1,
		"a damaged cannon fires at half the rate (%d shots in 2 s intact, %d damaged)" % [intact_shots, damaged_shots])
	robot.free()
	_projectiles.clear()
	await _clear_debris()


func _check_damaged_legs_walk_more_slowly() -> void:
	var robot := _spawn_robot(load(PLAYER_DESIGN), Vector3(0, 0.05, 20))
	var leg := robot.find_module_at(M.cell(Vector3i(-1, 0, 0)))
	var full_speed := await _speed_after_driving(robot)
	M.destroy_block(robot, leg, Vector3i(-1, 0, 1))
	var working_mobility := robot.get_mobility()
	M.destroy_block(robot, leg, Vector3i(-1, 0, 0))
	var damaged_mobility := robot.get_mobility()
	var damaged_speed := await _speed_after_driving(robot)
	_expect(leg.state() == DAMAGED and is_equal_approx(working_mobility, 1.0) and damaged_mobility < 0.95,
		"a working leg keeps full mobility; a damaged one lowers it (%.2f, then %.2f)" % [working_mobility, damaged_mobility])
	_expect(damaged_speed < full_speed * 0.95,
		"and the robot walks more slowly (%.2f to %.2f m/s)" % [full_speed, damaged_speed])
	robot.free()
	await _clear_debris()


func _check_status_and_look_show_the_states() -> void:
	InputActions.ensure() # the player robot reads the movement actions
	var player := PlayerRobot.new()
	player.design = load(PLAYER_DESIGN)
	_world.add_child(player)
	await _physics_frames(1)
	var start_text := player.get_status_text()
	var armor := player.find_module_at(M.cell(Vector3i(0, 1, 0)))
	var before := _brightness(armor.cubes[0].color)
	M.destroy_block(player, armor, Vector3i(0, 2, -1))
	var working_text := player.get_status_text()
	M.destroy_block(player, armor, Vector3i(0, 2, 0))
	var damaged_text := player.get_status_text()
	var after := _brightness(armor.cubes[0].color)
	_expect(start_text.ends_with("Modules: 7 intact, 0 working, 0 damaged")
			and working_text.ends_with("6 intact, 1 working, 0 damaged")
			and damaged_text.ends_with("6 intact, 0 working, 1 damaged"),
		"the HUD line counts modules by state (%s)" % damaged_text)
	_expect(after < before * 0.7, "a damaged module is drawn darker (brightness %.2f to %.2f)" % [before, after])
	# Cubes of one module touch; a gap separates them from other modules.
	var frame := player.find_module_at(M.cell(Vector3i(0, 0, 0)))
	var middle := frame.cube_at(M.cell(Vector3i(0, 0, 0))).box_size
	_expect(is_equal_approx(middle.z, RobotModule.CELL_SIZE) and middle.x < RobotModule.CELL_SIZE - 0.01,
		"a module reads as one piece, separate from its neighbours (middle frame cube %s)" % middle)
	player.free()
	await _clear_debris()


func _shots_in(robot: RobotBody, ticks: int) -> int:
	var before := robot.shots_fired
	var point := robot.to_global(Vector3(0, 0.5, -30))
	for i in ticks:
		robot.fire_weapons_at(point, Layers.PLAYER_SHOTS)
		await physics_frame
	return robot.shots_fired - before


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


func _speed_after_driving(robot: RobotBody) -> float:
	robot.velocity = Vector3.ZERO
	var drive := func() -> void: robot.drive(Vector3.FORWARD, 1.0 / Engine.physics_ticks_per_second)
	physics_frame.connect(drive)
	await _physics_frames(60)
	physics_frame.disconnect(drive)
	return Vector2(robot.velocity.x, robot.velocity.z).length()


func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


static func _brightness(color: Color) -> float:
	return (color.r + color.g + color.b) / 3.0


static func _names(states: Array) -> Array:
	return states.map(func(state: int) -> String: return RobotModule.State.keys()[state].to_lower())


## Frees every piece of debris, so the next check starts on a clear floor.
func _clear_debris() -> void:
	for node in _world.get_children():
		if node is Debris:
			node.free()
	await _physics_frames(1)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
