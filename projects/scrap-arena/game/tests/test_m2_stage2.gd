extends SceneTree

## M2 stage 2 checks: the four-wheeled vehicle, modelled by script and cut into
## cubes like the tank, and its car handling: the front wheels steer, it has
## momentum and slides a little, and it cannot turn on the spot. Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage2.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const VEHICLE_TYPES: Array[StringName] = [&"vehicle_chassis", &"vehicle_cabin", &"vehicle_ram", &"wheel",
	&"vehicle_turret", &"vehicle_gun"]
## A game's budget for the vehicle, drawn whole.
const TRIANGLE_BUDGET := 120000
const TICK := 1.0 / 60.0

var _failures := 0
var _world: Node3D
var _projectiles: ProjectileSystem


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	_build_world()
	await _physics_frames(2)

	_check_the_design()
	_check_the_model()
	await _check_the_turret_keeps_its_aim_while_the_vehicle_turns()
	await _check_hull_weapons_aim_by_turning_the_vehicle()
	_check_it_cannot_turn_on_the_spot()
	_check_it_turns_at_speed_and_slides_a_little()
	_check_it_reverses_out_of_a_corner()
	await _check_a_shot_removes_chassis_cubes_one_by_one()
	await _check_the_suspension_follows_the_ground()
	_world.free()
	await _check_driving_in_the_district()
	await _check_lost_wheels()
	await _check_through_a_run()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 2: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_design() -> void:
	var design: RobotDesign = load(VEHICLE_DESIGN)
	_expect(design != null, "the vehicle's design loads")
	if design == null:
		return
	var robot := _spawn_robot(design, Vector3(40, 0, 40))
	var wheels := _wheels(robot)
	_expect(robot.get_modules().size() == design.modules.size() and robot.get_core() != null
		and robot.get_handling() == ModuleType.Handling.CAR and wheels.size() == 4,
		"it builds all %d modules around a core, steers like a car and has four wheels (%d)" % [design.modules.size(), wheels.size()])
	var missing := VEHICLE_TYPES.filter(func(id: StringName) -> bool:
		return not robot.get_modules().any(func(module: RobotModule) -> bool: return module.type.id == id))
	_expect(missing.is_empty() and robot.get_joints().size() == 1 and robot.get_weapons().size() == 1
		and robot.get_weapons()[0].mount == robot.get_joints()[0],
		"it has a chassis, a cabin, a ram, wheels and a gun on a roof turret (missing %s)" % [missing])
	var ram := _module_of(robot, &"vehicle_ram")
	var ahead := ram != null and robot.get_modules().all(func(module: RobotModule) -> bool:
		return module.footprint_center().z >= ram.footprint_center().z)
	_expect(ahead and ram.type.ram and is_equal_approx(robot.get_mobility(), 1.0),
		"its ram leads at the front and is marked as a ram, at full mobility (%.2f)" % robot.get_mobility())
	robot.free()


func _check_the_model() -> void:
	var wrong := []
	for id in VEHICLE_TYPES:
		var type := ModuleCatalog.get_type(id)
		var pieces := RobotBody.model_pieces(type)
		var cubes := {}
		for cell in type.cubes:
			cubes[cell] = true
		if type.model == null or pieces.size() != cubes.size() or not pieces.keys().all(func(c: Vector3i) -> bool: return cubes.has(c)):
			wrong.append(id)
	_expect(wrong.is_empty(), "every cube of the vehicle's modules has its piece of the model, and every piece its cube (wrong: %s)" % [wrong])
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3(40, 0, 40))
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3(-40, 0, 40))
	var vehicle_triangles := _triangles(vehicle)
	var tank_triangles := _triangles(tank)
	_expect(vehicle_triangles > tank_triangles and vehicle_triangles <= TRIANGLE_BUDGET,
		"the vehicle is drawn with more triangles than the tank, within a game's budget (%d, the tank %d, budget %d)" % [
			vehicle_triangles, tank_triangles, TRIANGLE_BUDGET])
	vehicle.free()
	tank.free()


## The gun on the roof turret stays on a fixed point while the vehicle turns
## under it at 60 degrees a second, slower than the turret turns.
func _check_the_turret_keeps_its_aim_while_the_vehicle_turns() -> void:
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3.ZERO)
	await _physics_frames(1)
	var turret := vehicle.get_joints()[0]
	var gun := vehicle.get_weapons()[0]
	var point := vehicle.to_global(Vector3(0.0, 3.3, -25.0))
	for i in 30:
		vehicle.aim_joints_at(point, TICK)
	var worst := 0.0
	for i in 90:
		vehicle.rotation.y += deg_to_rad(60.0) * TICK
		vehicle.aim_joints_at(point, TICK)
		worst = maxf(worst, _aim_error(vehicle, turret, gun, point))
	_expect(worst < 2.0 and absf(rad_to_deg(turret.yaw) + 90.0) < 2.0,
		"while the vehicle turns 90 degrees, its turret keeps the gun on a fixed point (off by %.2f degrees at worst, turret at %.1f)" % [
			worst, rad_to_deg(turret.yaw)])
	vehicle.free()
	await _physics_frames(1)


## A weapon fixed to the hull keeps its arc: turning the vehicle aims it.
func _check_hull_weapons_aim_by_turning_the_vehicle() -> void:
	var design: RobotDesign = load(VEHICLE_DESIGN).duplicate(true)
	for entry in design.modules:
		if entry["type"] == &"vehicle_gun":
			entry.erase("mount")
	var vehicle := _spawn_robot(design, Vector3.ZERO)
	await _physics_frames(1)
	var gun := vehicle.get_weapons()[0] if vehicle.get_weapons().size() == 1 else null
	var point := vehicle.to_global(Vector3(0.0, 3.3, -25.0))
	var shots: Array[int] = []
	for yaw_degrees: float in [0.0, 90.0, 30.0]:
		vehicle.rotation.y = deg_to_rad(yaw_degrees)
		shots.append(vehicle.fire_weapons_at(point, Layers.PLAYER_SHOTS, true))
	_expect(gun != null and gun.mount == null and shots == [1, 0, 1],
		"a gun fixed to the hull fires ahead, not once the vehicle turns 90 degrees away, and again when it turns back (%s)" % [shots])
	vehicle.free()
	_projectiles.clear()
	await _physics_frames(1)


func _check_it_cannot_turn_on_the_spot() -> void:
	var car := CarHandling.new()
	var yaw := 0.0
	for i in 60:
		yaw += _step(car, 0.0, 1.0)
	_expect(absf(rad_to_deg(yaw)) < 1.0 and is_zero_approx(car.forward_speed),
		"from a standstill, a second of full steer without throttle turns it %.2f degrees, not on the spot" % rad_to_deg(yaw))


func _check_it_turns_at_speed_and_slides_a_little() -> void:
	var car := CarHandling.new()
	car.forward_speed = 0.7 * _wheel_type().top_speed
	var yaw := 0.0
	for i in 60:
		yaw += _step(car, 0.7, 1.0)
	var slide := car.lateral_speed
	_expect(absf(rad_to_deg(yaw)) > 30.0,
		"at 70%% of top speed, a second of full steer turns it %.1f degrees" % rad_to_deg(yaw))
	for i in 60:
		_step(car, 0.7, 0.0)
	_expect(slide > 0.0 and car.lateral_speed < 0.5,
		"it slides out of the turn (%.2f m/s sideways), and the slide fades a second after straightening (%.2f m/s)" % [
			slide, car.lateral_speed])


## Review Focus 1: a car against a wall gets out by reversing with full steer.
func _check_it_reverses_out_of_a_corner() -> void:
	var car := CarHandling.new()
	var yaw := 0.0
	for i in 120:
		yaw += _step(car, -1.0, 1.0)
	_expect(absf(rad_to_deg(yaw)) > 20.0 and car.forward_speed < 0.0,
		"two seconds of reverse with full steer turn it %.1f degrees" % rad_to_deg(yaw))


func _check_a_shot_removes_chassis_cubes_one_by_one() -> void:
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3.ZERO)
	await _physics_frames(2)
	var chassis := _module_of(vehicle, &"vehicle_chassis")
	# The cube furthest left among those beside the core, on the side armour.
	var core_z := vehicle.get_core().footprint_center().z
	var target: RobotModule.Cube
	for cube in chassis.cubes:
		var center := RobotModule.cell_center(cube.cell)
		if absf(center.z - core_z) < 0.5 and center.y > 0.5 and center.y < 1.5 \
				and (target == null or center.x < RobotModule.cell_center(target.cell).x):
			target = cube
	var before := chassis.cubes.size()
	var aim := vehicle.to_global(RobotModule.cell_center(target.cell))
	_projectiles.spawn(aim + Vector3(-8.0, 0.0, 0.0), Vector3(70.0, 0.0, 0.0), Layers.PLAYER_SHOTS, 10.0)
	await _physics_frames(10)
	var lost := before - chassis.cubes.size()
	_expect(lost >= 1 and lost <= 3 and vehicle.get_modules().has(chassis),
		"a 10-damage shot at the chassis side takes %d of its %d cubes, as for the tank" % [lost, before])
	vehicle.free()
	_projectiles.clear()
	await _clear_debris()


## A standing wheel over a low step rises by the step's height, and by no more
## than its travel over a high one; the other wheels stay where they rest.
func _check_the_suspension_follows_the_ground() -> void:
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3(20, 0, 0))
	await _physics_frames(1)
	var front_left: RobotModule
	for wheel in _wheels(vehicle):
		if wheel.footprint_center().z < 0.0 and wheel.footprint_center().x < 0.0:
			front_left = wheel
	var under := vehicle.to_global(front_left.footprint_center() * Vector3(1.0, 0.0, 1.0))
	var rises := PackedFloat32Array()
	var others := 0.0
	for height: float in [0.1, 0.4]:
		var step := Graybox.static_box("Step", Vector3(0.8, height, 0.8), under + Vector3(0.0, height * 0.5, 0.0), Color.DIM_GRAY)
		_world.add_child(step)
		await _physics_frames(1)
		var motion := WheelMotion.new()
		for i in 60:
			motion.update(vehicle, 0.0, 0.0, TICK)
		rises.append(front_left.view.motion.origin.y)
		for wheel in _wheels(vehicle):
			if wheel != front_left:
				others = maxf(others, absf(wheel.view.motion.origin.y))
		step.free()
	_expect(absf(rises[0] - 0.1) < 0.01 and absf(rises[1] - WheelMotion.TRAVEL) < 0.001 and others < 0.01,
		"a wheel over a 0.1 m step rises %.3f m, over a 0.4 m one %.3f m (its travel), the others %.3f m at most" % [
			rises[0], rises[1], others])
	vehicle.free()
	await _physics_frames(1)


func _check_driving_in_the_district() -> void:
	var arena := await _district_with(VEHICLE_DESIGN)
	var vehicle := arena.player
	var start := vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(120)
	var moved := _flat(vehicle.global_position - start).length()
	var rear := _wheels(vehicle).filter(func(wheel: RobotModule) -> bool: return wheel.footprint_center().z > 0.0)
	var spinning := rear.size() == 2 and rear.all(func(wheel: RobotModule) -> bool: return wheel.spin != 0.0)
	_expect(moved > 8.0 and spinning,
		"two seconds of W drive it %.1f m forward, its rear wheels spinning" % moved)
	var start_yaw := vehicle.rotation.y
	Input.action_press(InputActions.MOVE_LEFT)
	await _physics_frames(20)
	var front_steer := PackedFloat32Array()
	var rear_steer := PackedFloat32Array()
	for wheel in _wheels(vehicle):
		(front_steer if wheel.footprint_center().z < 0.0 else rear_steer).append(rad_to_deg(wheel.steer))
	Input.action_release(InputActions.MOVE_LEFT)
	Input.action_release(InputActions.MOVE_FORWARD)
	var turned := rad_to_deg(angle_difference(start_yaw, vehicle.rotation.y))
	var front_turned := front_steer.size() == 2 and Array(front_steer).all(func(angle: float) -> bool: return angle > 0.0)
	var rear_straight := rear_steer.size() == 2 and Array(rear_steer).all(func(angle: float) -> bool: return angle == 0.0)
	_expect(front_turned and rear_straight and turned > 2.0,
		"A steers its front wheels left (%s degrees) and not the rear ones (%s), and it turns left (%.1f degrees)" % [
			_degrees(front_steer), _degrees(rear_steer), turned])
	_expect(_wheels(vehicle).all(_drawn_by_its_motion),
		"each wheel's mesh is drawn turned by its motion, its colliders left where they were")
	arena.free()
	await _physics_frames(2)


## Review Focus 5: a vehicle that lost wheels.
func _check_lost_wheels() -> void:
	var arena := await _district_with(VEHICLE_DESIGN)
	var vehicle := arena.player
	var front_left: RobotModule
	for wheel in _wheels(vehicle):
		if wheel.footprint_center().z < 0.0 and wheel.footprint_center().x < 0.0:
			front_left = wheel
	vehicle.destroy_module(front_left)
	await _physics_frames(30)
	var start := vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(60)
	var moved := _flat(vehicle.global_position - start).length()
	var start_yaw := vehicle.rotation.y
	Input.action_press(InputActions.MOVE_LEFT)
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_LEFT)
	Input.action_release(InputActions.MOVE_FORWARD)
	var turned := rad_to_deg(angle_difference(start_yaw, vehicle.rotation.y))
	_expect(_wheels(vehicle).size() == 3 and moved > 2.0 and turned > 10.0,
		"with its front left wheel destroyed, it still drives (%.1f m in 1 s) and steers on the other (%.1f degrees)" % [moved, turned])
	for wheel in _wheels(vehicle):
		vehicle.destroy_module(wheel)
	await _physics_frames(60)
	start = vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(30)
	Input.action_release(InputActions.MOVE_FORWARD)
	var crawled := _flat(vehicle.global_position - start).length()
	_expect(vehicle.alive and _wheels(vehicle).is_empty() and vehicle.get_mobility() == 0.0 and crawled < 0.1,
		"with all four wheels destroyed its mobility is 0 and it no longer moves (%.2f m)" % crawled)
	arena.free()
	await _physics_frames(2)


## Key 4 of the M1 arena is the vehicle's, and key 1 of the district starts a
## run with it; the workshop can rebuild it: a wheel upgraded, the gun taken
## off and a cannon mounted turned left, then every wheel taken off, which
## leaves it to the existing mobility rule.
func _check_through_a_run() -> void:
	var keys := []
	for action in InputActions.CHOOSE_DESIGN:
		keys.append((InputMap.action_get_events(action)[0] as InputEventKey).physical_keycode)
	_expect(keys.size() == 4 and keys[3] == KEY_4 and M1Level.PLAYER_DESIGNS[3] == VEHICLE_DESIGN,
		"key 4 is bound to the fourth design, the vehicle")
	var arena := await _district_with(STARTER_DESIGN)
	current_scene = arena
	arena.choose_design(0)
	await _physics_frames(5)
	var fresh := current_scene as Arena
	var vehicle := fresh.player if fresh and fresh != arena else null
	_expect(vehicle != null and vehicle.design.resource_path == VEHICLE_DESIGN and vehicle.get_handling() == ModuleType.Handling.CAR
		and vehicle.get_status_text().begins_with("Vehicle | "),
		"choosing the district's first design starts a run with the vehicle (%s)" % (vehicle.get_status_text() if vehicle else "no arena"))
	if vehicle == null:
		current_scene = null
		return
	var design := DesignRules.design_of(vehicle)
	_expect(design.modules.size() == vehicle.design.modules.size(),
		"the design the workshop takes from it keeps its %d modules" % design.modules.size())

	fresh.inventory.add(&"cannon")
	fresh.inventory.scrap = 30
	var workshop := _open_workshop(fresh)
	workshop.hover_face(_cell_of_type(workshop.design, &"wheel"), Vector3i(-1, 0, 0))
	var upgraded := workshop.upgrade_hovered()
	workshop.hover_face(_cell_of_type(workshop.design, &"vehicle_gun"), Vector3i.UP)
	var removed := workshop.remove_hovered()
	workshop.select(&"cannon")
	workshop.turn()
	var mounted := _mount_on_the_chassis_top(workshop)
	workshop.finish()
	await _physics_frames(5)
	vehicle = fresh.player
	_stop_the_enemies(fresh)
	var levels := _wheels(vehicle).map(func(wheel: RobotModule) -> int: return wheel.level)
	var start := vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_FORWARD)
	var moved := _flat(vehicle.global_position - start).length()
	var cannon := vehicle.get_weapons()[0] if vehicle.get_weapons().size() == 1 else null
	_expect(upgraded == DesignRules.OK and removed == DesignRules.OK and mounted == DesignRules.OK
		and vehicle.get_handling() == ModuleType.Handling.CAR and levels.has(2) and cannon != null
		and cannon.type.id == &"cannon" and cannon.facing == Vector3i(-1, 0, 0) and moved > 2.0,
		"rebuilt in the workshop (a wheel upgraded, the gun off, a cannon on turned left) it still drives as a car (%.1f m in 1 s, wheel levels %s)" % [
			moved, levels])

	var workshop_again := _open_workshop(fresh)
	var taken := 0
	while _entry_of_type(workshop_again.design, &"wheel") != {}:
		workshop_again.hover_face(_cell_of_type(workshop_again.design, &"wheel"), Vector3i(-1, 0, 0))
		if workshop_again.remove_hovered() != DesignRules.OK:
			break
		taken += 1
	workshop_again.finish()
	await _physics_frames(30)
	vehicle = fresh.player
	_stop_the_enemies(fresh)
	start = vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(30)
	Input.action_release(InputActions.MOVE_FORWARD)
	var crawled := _flat(vehicle.global_position - start).length()
	_expect(taken == 4 and _wheels(vehicle).is_empty() and vehicle.get_mobility() == 0.0 and crawled < 0.1,
		"rebuilt with no wheels, it falls back to the existing rule: mobility 0, and it stays put (%.2f m)" % crawled)
	current_scene = null
	fresh.free()
	await _physics_frames(1)


## The workshop after a cleared wave, as Enter opens it.
func _open_workshop(arena: Arena) -> Workshop:
	arena.phase = Arena.Phase.CLEARED
	arena.open_workshop()
	return arena.workshop


## Mounts the selected module on the first top face of the chassis where it
## fits, behind the cabin, and returns what the workshop answered.
func _mount_on_the_chassis_top(workshop: Workshop) -> String:
	var chassis := _entry_of_type(workshop.design, &"vehicle_chassis")
	var module := RobotModule.new(ModuleCatalog.get_type(&"vehicle_chassis"), chassis["cell"], chassis["facing"])
	var cells := module.footprint.duplicate()
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, -a.z, a.x] < [-b.y, -b.z, b.x])
	for cell: Vector3i in cells:
		if cell.z < 2 or DesignRules.index_at(workshop.design, cell + Vector3i.UP) >= 0:
			continue
		workshop.hover_face(cell, Vector3i.UP)
		if workshop.candidate_reason == DesignRules.OK and not workshop.candidate.is_empty():
			return workshop.place_selected()
	return "no top face of the chassis fits it"


## The enemies the next wave brought stop fighting, so the checks drive alone.
func _stop_the_enemies(arena: Arena) -> void:
	for enemy in arena.enemies:
		if enemy and is_instance_valid(enemy):
			enemy.free()
	arena.enemies.clear()


## A cell that a module of a type fills in a design: not always the cell it is
## placed by, as a wheel's corners are empty.
func _cell_of_type(design: RobotDesign, type_id: StringName) -> Vector3i:
	var entry := _entry_of_type(design, type_id)
	return RobotModule.new(ModuleCatalog.get_type(type_id), entry["cell"], entry["facing"]).footprint[0]


func _entry_of_type(design: RobotDesign, type_id: StringName) -> Dictionary:
	for entry in design.modules:
		if entry["type"] == type_id:
			return entry
	return {}


## True when a wheel's mesh has turned by its motion and its colliders have not.
static func _drawn_by_its_motion(wheel: RobotModule) -> bool:
	if not wheel.view.mesh.transform.is_equal_approx(wheel.pose() * wheel.view.motion):
		return false
	if wheel.view.motion.is_equal_approx(Transform3D.IDENTITY):
		return false
	for collider in wheel.view.colliders:
		if not collider.transform.basis.is_equal_approx(Basis.IDENTITY):
			return false
	return true


func _step(car: CarHandling, throttle: float, steer: float) -> float:
	return car.step(throttle, steer, _wheel_type().top_speed, _wheel_type().acceleration, _wheelbase(), TICK)


func _wheel_type() -> ModuleType:
	return ModuleCatalog.get_type(&"wheel")


static var _vehicle_wheelbase := -1.0


## The vehicle's wheelbase, as its handling uses it.
func _wheelbase() -> float:
	if _vehicle_wheelbase < 0.0:
		var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3(-40, 0, -40))
		_vehicle_wheelbase = WheelMotion.wheelbase(vehicle)
		vehicle.free()
	return _vehicle_wheelbase


## How far the gun points from a point, seen from above, in degrees.
static func _aim_error(vehicle: RobotBody, turret: RobotModule, gun: RobotModule, point: Vector3) -> float:
	var pointing := vehicle.global_basis * (gun.pose().basis * Vector3(gun.facing))
	var wanted := point - vehicle.to_global(turret.footprint_center())
	return rad_to_deg(absf(Vector2(pointing.x, pointing.z).angle_to(Vector2(wanted.x, wanted.z))))


static func _triangles(robot: RobotBody) -> int:
	var count := 0
	for module in robot.get_modules():
		var mesh := module.view.mesh.mesh
		for surface in mesh.get_surface_count():
			count += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


static func _wheels(robot: RobotBody) -> Array[RobotModule]:
	var wheels: Array[RobotModule] = []
	for module in robot.get_modules():
		if module.type.id == &"wheel":
			wheels.append(module)
	return wheels


static func _module_of(robot: RobotBody, type_id: StringName) -> RobotModule:
	for module in robot.get_modules():
		if module.type.id == type_id:
			return module
	return null


static func _degrees(angles: PackedFloat32Array) -> String:
	return ", ".join(Array(angles).map(func(angle: float) -> String: return "%.1f" % angle))


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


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


## A new district arena with the player in a design, standing at its spawn
## facing north, after a few physics frames.
func _district_with(path: String) -> Arena:
	Arena.player_design_path = path
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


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
