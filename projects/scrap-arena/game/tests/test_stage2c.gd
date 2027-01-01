extends SceneTree

## Stage 2c checks: rotating joints, tank steering, and the robot and tank
## designs. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage2c.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
const TICK := 1.0 / 60.0
## Open floor in the arena's south half, with room to move a few metres.
const CLEAR_SPOT := Vector3(0.0, 0.05, 15.0)

var _failures := 0
var _world: Node3D
var _projectiles: ProjectileSystem


## Counts the hits it takes: how many, how many on the core, and the type of the
## first module hit.
class CountingRobot extends RobotBody:
	var hits := 0
	var core_hits := 0
	var first_hit := &""

	func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
		var found := find_cube_at_point(to_local(hit_position + velocity.normalized() * HIT_PROBE))
		if not found.is_empty():
			hits += 1
			if found[0] == get_core():
				core_hits += 1
			if first_hit == &"":
				first_hit = found[0].type.id
		super.take_hit(damage, hit_position, velocity)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	# The enemies of stage 4 are not part of these checks.
	Arena.enemies_enabled = false
	# The bonuses of stage 5 are not part of these checks.
	BonusRules.enabled = false
	InputActions.ensure()
	_build_world()
	await _physics_frames(2)

	_check_catalog_and_designs()
	await _check_a_joint_turns_at_its_rate()
	await _check_a_limited_joint_stops_at_its_limit()
	await _check_turret_weapons_fire_once_turned()
	await _check_hits_follow_the_turret()
	await _check_destroying_a_joint_drops_what_it_carries()
	await _check_dummy_aims_at_the_core()
	_world.free()
	await _check_tank_turns_on_the_spot_and_drives_along_its_hull()
	await _check_strider_keeps_its_torso_on_the_crosshair()
	await _check_keys_choose_the_design()
	await _check_losing_stops_the_game()

	print("stage 2c: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_catalog_and_designs() -> void:
	var ids: Array[String] = []
	for type in ModuleCatalog.all_types():
		ids.append(String(type.id))
	var expected := ["track", "hull", "turret_ring", "waist", "heavy_cannon", "strider_leg", "torso", "head"]
	var missing := expected.filter(func(id: String) -> bool: return not ids.has(id))
	_expect(missing.is_empty(), "the catalog loads the new module types from data (missing %s)" % [missing])
	for case in [[STRIDER_DESIGN, &"waist", 4], [TANK_DESIGN, &"turret_ring", 2]]:
		var design: RobotDesign = load(case[0])
		var robot := _spawn_robot(design, Vector3(40, 0, 40))
		var joint := robot.get_joints()[0] if robot.get_joints().size() == 1 else null
		var riders := robot.get_modules().filter(func(m: RobotModule) -> bool: return m.mount != null and m.mount == joint)
		_expect(robot.get_modules().size() == design.modules.size() and robot.get_core() != null
				and joint != null and joint.type.id == case[1] and riders.size() == case[2],
			"%s builds all %d modules around a core, with %d mounted on its %s" % [
				design.display_name, design.modules.size(), riders.size(), case[1]])
		robot.free()


func _check_a_joint_turns_at_its_rate() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3.ZERO)
	await _physics_frames(1)
	var ring := tank.get_joints()[0]
	var right := tank.to_global(Vector3(20, 2.5, 0))
	for i in 30:
		tank.aim_joints_at(right, TICK)
	var after_half_second := rad_to_deg(ring.yaw)
	for i in 90:
		tank.aim_joints_at(right, TICK)
	var after_two_seconds := rad_to_deg(ring.yaw)
	_expect(absf(after_half_second + 45.0) < 1.0 and absf(after_two_seconds + 90.0) < 0.5,
		"the turret turns at 90 degrees a second and stops on the target (%.1f after 0.5 s, %.1f after 2 s)" % [
			after_half_second, after_two_seconds])
	tank.free()
	await _physics_frames(1)


func _check_a_limited_joint_stops_at_its_limit() -> void:
	var strider := _spawn_robot(load(STRIDER_DESIGN), Vector3.ZERO)
	await _physics_frames(1)
	var waist := strider.get_joints()[0]
	var behind := strider.to_global(Vector3(-0.5, 4.5, 20))
	for i in 120:
		strider.aim_joints_at(behind, TICK)
	var at_limit := rad_to_deg(waist.yaw)
	var front_left := strider.to_global(Vector3(-20, 4.5, -20 * sqrt(3.0)))
	for i in 120:
		strider.aim_joints_at(front_left, TICK)
	var reached := rad_to_deg(waist.yaw)
	_expect(absf(absf(at_limit) - 120.0) < 0.5 and absf(reached - 30.0) < 0.5,
		"the waist stops at its 120 degree limit for a point behind, then turns back to one in reach (%.1f, then %.1f)" % [
			at_limit, reached])
	strider.free()
	await _physics_frames(1)


func _check_turret_weapons_fire_once_turned() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3.ZERO)
	await _physics_frames(1)
	var right := tank.to_global(Vector3(20, 2.5, 0))
	var before_turning := tank.fire_weapons_at(right, Layers.PLAYER_SHOTS, true)
	for i in 70:
		tank.aim_joints_at(right, TICK)
	var turned := tank.fire_weapons_at(right, Layers.PLAYER_SHOTS, true)
	var cannon := tank.get_weapons()[0]
	var muzzle := tank.to_global(cannon.pose() * cannon.muzzle_local())
	_expect(before_turning == 0 and turned == 1,
		"the heavy cannon holds fire until the turret faces the target (%d shots, then %d)" % [before_turning, turned])
	_expect(muzzle.x > 2.5 and absf(muzzle.z) < 0.3,
		"and fires from where the turret has turned it (muzzle at %s)" % muzzle)
	tank.free()
	_projectiles.clear()
	await _physics_frames(1)


func _check_hits_follow_the_turret() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3.ZERO)
	await _physics_frames(1)
	var right := tank.to_global(Vector3(20, 2.5, 0))
	for i in 90:
		tank.aim_joints_at(right, TICK)
	await _physics_frames(2)
	var cannon := tank.get_weapons()[0]
	var muzzle := cannon.cube_at(cannon.muzzle_cell())
	# The muzzle cube sits at (0.25, 2.25, -4.25); turned a quarter right
	# about the ring's middle, it comes to (4.25, 2.25, 0.25).
	var turned_center := Vector3(4.25, 2.25, 0.25)
	var target := tank.to_global(turned_center)
	var query := PhysicsPointQueryParameters3D.new()
	query.position = target
	query.collision_mask = Layers.ENEMIES
	var touching := tank.get_world_3d().direct_space_state.intersect_point(query)
	var found := tank.find_cube_at_point(turned_center)
	_expect(touching.size() == 1 and touching[0]["collider"] == tank and not found.is_empty() and found[1] == muzzle,
		"the turret's cubes move with it: the muzzle cube and a collider are where it has turned them")
	var from := target + Vector3(8, 0, 0)
	var others_before := _total_health(tank) - muzzle.health
	# Less than the cube's health, so nothing carries on to the next cube.
	_projectiles.spawn(from, from.direction_to(target) * 70.0, Layers.PLAYER_SHOTS, 2.0)
	await _physics_frames(10)
	_expect(is_equal_approx(muzzle.health, cannon.type.cube_health - 2.0)
			and is_equal_approx(_total_health(tank) - muzzle.health, others_before),
		"a shot hits the cube where the turret has turned it, and only that cube (%.1f of %.1f)" % [
			muzzle.health, cannon.type.cube_health])
	tank.free()
	_projectiles.clear()
	await _physics_frames(1)


func _check_destroying_a_joint_drops_what_it_carries() -> void:
	for case in [[TANK_DESIGN, ["heavy_cannon", "turret"]],
			[STRIDER_DESIGN, ["cannon", "cannon", "head", "torso"]]]:
		var robot := _spawn_robot(load(case[0]), Vector3.ZERO)
		await _physics_frames(1)
		var joint := robot.get_joints()[0]
		var touching := _riders_touching_the_hull(robot, joint)
		var detached: Array[String] = []
		var pieces := [0]
		robot.modules_detached.connect(func(_debris: Debris, modules: Array[RobotModule]) -> void:
			pieces[0] += 1
			for module in modules:
				detached.append(String(module.type.id)))
		var kept: int = robot.get_modules().size() - case[1].size() - 1
		robot.destroy_module(joint)
		detached.sort()
		_expect(detached == case[1] and pieces[0] == 1 and robot.alive and robot.get_modules().size() == kept,
			"destroying the %s's joint drops what it carries as one piece (%s), the hull stays (%d modules)" % [
				robot.design.display_name, detached, robot.get_modules().size()])
		if case[0] == TANK_DESIGN:
			_expect(touching > 0, "on the tank the turret touches the hull on %d faces in the design pose, and still comes off" % touching)
		robot.free()
		await _clear_debris()


func _check_dummy_aims_at_the_core() -> void:
	# Standing still: the armour plate in front of the core takes the first hits.
	var still := _spawn_counting(load(STARTER_DESIGN), Vector3(0, 0.05, -12))
	var dummy := _spawn_dummy(still)
	var seconds := 0.0
	while still.alive and seconds < 20.0:
		await physics_frame
		seconds += TICK
	_expect(not still.alive and seconds < 15.0 and still.hits == dummy.shots_fired and still.first_hit == &"armor",
		"the dummy aims at the core: a starter standing in front of it loses the armour plate first, then its core (%.1f s, %d of %d shots hit, first on the %s)" % [
			seconds, still.hits, dummy.shots_fired, still.first_hit])
	dummy.free()
	still.free()
	_projectiles.clear()
	await _clear_debris()

	# Strafing at full speed: it shoots where the core will be.
	var moving := _spawn_counting(load(STARTER_DESIGN), Vector3(0, 0.05, -12))
	dummy = _spawn_dummy(moving)
	var direction := 1.0
	for i in 600:
		if not moving.alive:
			break
		if absf(moving.global_position.x) > 6.0:
			direction = -signf(moving.global_position.x)
		moving.drive(Vector3(direction, 0, 0), TICK)
		await physics_frame
	await _physics_frames(20)
	_expect(moving.hits >= dummy.shots_fired * 0.8 and moving.core_hits > 0,
		"and leads a robot strafing at full speed: %d of %d shots hit, %d on the core" % [
			moving.hits, dummy.shots_fired, moving.core_hits])
	dummy.free()
	moving.free()
	_projectiles.clear()
	await _clear_debris()


func _check_tank_turns_on_the_spot_and_drives_along_its_hull() -> void:
	var arena := await _arena_with(TANK_DESIGN)
	var tank := arena.player
	arena.teleport_player(CLEAR_SPOT, 0.0)
	await _physics_frames(5)
	var start := tank.global_position
	var start_yaw := tank.rotation.y
	Input.action_press(InputActions.MOVE_RIGHT)
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_RIGHT)
	var turned := rad_to_deg(angle_difference(start_yaw, tank.rotation.y))
	var drift := Vector2(tank.global_position.x - start.x, tank.global_position.z - start.z).length()
	_expect(absf(turned + 60.0) < 2.0 and drift < 0.2,
		"D turns the tank right on the spot at 60 degrees a second (%.1f degrees, moved %.2f m)" % [turned, drift])
	arena.camera_rig.yaw = tank.rotation.y + deg_to_rad(90.0) # look somewhere else
	var hull_forward := -tank.global_basis.z
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(10)
	var early_speed := Vector2(tank.velocity.x, tank.velocity.z).length()
	await _physics_frames(50)
	Input.action_release(InputActions.MOVE_FORWARD)
	var velocity := Vector3(tank.velocity.x, 0.0, tank.velocity.z)
	_expect(velocity.normalized().dot(hull_forward) > 0.99,
		"W drives along the hull, not where the camera looks")
	_expect(absf(velocity.length() - 7.0) < 0.1 and early_speed < 2.5,
		"its tracks reach 7 m/s, slower than legs, and take time to get there (%.2f m/s after 1/6 s, %.2f after 1 s)" % [
			early_speed, velocity.length()])
	arena.free()
	await _physics_frames(2)


func _check_strider_keeps_its_torso_on_the_crosshair() -> void:
	var arena := await _arena_with(STRIDER_DESIGN)
	var strider := arena.player
	var waist := strider.get_joints()[0]
	arena.teleport_player(CLEAR_SPOT, 0.0)
	await _physics_frames(5)
	Input.action_press(InputActions.MOVE_RIGHT)
	await _physics_frames(45)
	var hull := rad_to_deg(strider.rotation.y)
	var torso_world := rad_to_deg(wrapf(strider.rotation.y + waist.yaw, -PI, PI))
	# The crosshair point, seen from the waist: the camera sits off to one side.
	var to_aim := arena.camera_rig.get_aim_point([strider.get_rid()]) - strider.to_global(waist.footprint_center())
	var aim_yaw := rad_to_deg(atan2(-to_aim.x, -to_aim.z))
	Input.action_release(InputActions.MOVE_RIGHT)
	_expect(absf(hull + 90.0) < 5.0 and absf(angle_difference(deg_to_rad(torso_world), deg_to_rad(aim_yaw))) < deg_to_rad(3.0),
		"walking right, the strider faces right (%.1f) while its torso stays on the crosshair (%.1f for %.1f)" % [
			hull, torso_world, aim_yaw])
	Input.action_press(InputActions.MOVE_BACK)
	await _physics_frames(45)
	var backwards_hull := rad_to_deg(wrapf(strider.rotation.y, -PI, PI))
	var moving_back := strider.velocity.z > 4.0
	Input.action_release(InputActions.MOVE_BACK)
	_expect(absf(backwards_hull) < 5.0 and moving_back,
		"walking back, it walks backwards facing the view (%.1f degrees) instead of turning round" % backwards_hull)
	arena.free()
	await _physics_frames(2)


func _check_keys_choose_the_design() -> void:
	var keys := []
	for action in InputActions.CHOOSE_DESIGN:
		keys.append((InputMap.action_get_events(action)[0] as InputEventKey).physical_keycode)
	_expect(keys == [KEY_1, KEY_2, KEY_3, KEY_4], "keys 1 to 4 are bound to the four designs")
	var arena := await _arena_with(STARTER_DESIGN)
	current_scene = arena
	arena.choose_design(2)
	await _physics_frames(5)
	var fresh := current_scene as Arena
	_expect(fresh != null and fresh != arena and fresh.player.design.display_name == "Tank"
			and fresh.player.get_status_text().begins_with("Tank | "),
		"choosing the third design restarts the arena with the tank (%s)" % (fresh.player.get_status_text() if fresh else "no arena"))
	if is_instance_valid(fresh):
		current_scene = null
		fresh.free()
	await _physics_frames(1)
	var heights := {}
	for path in M1Level.PLAYER_DESIGNS:
		var one := await _arena_with(path)
		heights[one.player.design.display_name] = one.camera_rig.pivot_height
		one.free()
		await _physics_frames(1)
	_expect(heights == {"Starter": 4.4, "Strider": 7.4, "Tank": 4.4, "Vehicle": 4.9},
		"the camera rises to see over taller robots (%s)" % [heights])
	Arena.player_design_path = STARTER_DESIGN


func _check_losing_stops_the_game() -> void:
	var arena := await _arena_with(STARTER_DESIGN)
	current_scene = arena
	arena.teleport_player(Arena.DUMMY_SPAWN + Vector3(0, 0, 12), 0.0) # behind it, in its rear cannon's arc
	arena.dummy.fire_enabled = true
	await _physics_frames(60)
	var shots_alive := arena.dummy.shots_fired
	# Stage 6 replaced the loss message with the end screen.
	var message: EndScreen = arena.end_screen
	var hidden_before := not message.visible
	arena.player.destroy_module(arena.player.get_core())
	var shots_at_loss := arena.dummy.shots_fired
	await _physics_frames(60)
	var running_after_one_second := not paused
	await _physics_frames(80)
	_expect(shots_alive > 0 and arena.dummy.shots_fired == shots_at_loss,
		"once the player's core is destroyed the dummy stops firing (%d shots in 1 s before, %d in 2.3 s after)" % [
			shots_alive, arena.dummy.shots_fired - shots_at_loss])
	_expect(hidden_before and message.visible and arena.lost,
		"a message in the middle of the screen says so (%s / %s)" % [message.title.text, message.reason.text])
	_expect(running_after_one_second and paused,
		"the pieces fall for %.0f s, then the game stops" % Arena.END_PAUSE_SECONDS)
	var press := InputEventAction.new()
	press.action = InputActions.RESTART
	press.pressed = true
	Input.parse_input_event(press)
	await _physics_frames(5)
	var release := InputEventAction.new()
	release.action = InputActions.RESTART
	Input.parse_input_event(release)
	var fresh := current_scene as Arena
	_expect(not paused and fresh != null and fresh != arena and fresh.player.alive and not fresh.lost,
		"R works while the game is stopped: it runs again with a new robot")
	paused = false
	if is_instance_valid(fresh):
		current_scene = null
		fresh.free()
	await _physics_frames(1)


func _arena_with(design_path: String) -> Arena:
	Arena.player_design_path = design_path
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	arena.camera_rig.force_aim = true
	await _physics_frames(10)
	return arena


## A robot facing the dummy at the origin, on the player's layer.
func _spawn_counting(design: RobotDesign, at: Vector3) -> CountingRobot:
	var robot := CountingRobot.new()
	robot.design = design
	robot.position = at
	robot.rotation.y = PI
	robot.projectiles = _projectiles
	robot.collision_layer = Layers.PLAYER
	robot.collision_mask = Layers.WORLD | Layers.PROPS | Layers.ENEMIES
	_world.add_child(robot)
	return robot


## The arena's dummy at the origin, facing -Z, firing at the target.
func _spawn_dummy(target: RobotBody) -> DummyRobot:
	var dummy := DummyRobot.new()
	dummy.design = load(DUMMY_DESIGN)
	dummy.projectiles = _projectiles
	dummy.target = target
	_world.add_child(dummy)
	return dummy


func _riders_touching_the_hull(robot: RobotBody, joint: RobotModule) -> int:
	var count := 0
	for rider in robot.get_modules():
		if rider.mount != joint:
			continue
		for cell in rider.footprint:
			for direction in RobotGraph.DIRECTIONS:
				var other := robot.find_module_at(cell + direction)
				if other and other.mount == null and other != joint:
					count += 1
	return count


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
