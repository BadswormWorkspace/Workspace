extends SceneTree

## M2 stage 3b checks: wheels and tracks are tough and break by sections. They
## keep working with a few cubes gone, by the usual states; once the missing
## cubes cut a whole section across them they break at once and come off as
## scrap. A vehicle with no front wheel left no longer steers. This holds for
## the vehicle's wheels and for every track, the player's and the enemies'. Run
## headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage3b.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const M1_SCENE := "res://scenes/arena.tscn"
## A shot strong enough to dig through a whole slice of a track: the entry cube
## and nine more, with a track's cubes at 30 health.
const SLICE_SHOT_DAMAGE := 300.0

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

	_check_only_wheels_and_tracks_have_sections()
	_check_a_module_is_cut_by_a_whole_section()
	_check_wheels_and_tracks_are_tough()
	await _check_a_track_keeps_working_with_a_few_cubes_gone()
	await _check_a_track_is_destroyed_by_a_cut_slice()
	await _check_a_wheel_breaks_with_one_cube()
	await _check_which_vehicles_have_steering_wheels()
	_world.free()
	await _check_no_steering_without_front_wheels()
	await _check_the_players_wheel_comes_off_as_scrap()
	await _check_an_enemy_tank_loses_a_track()
	Arena.player_design_path = STARTER_DESIGN
	Arena.enemies_enabled = true

	print("m2 stage 3b: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_only_wheels_and_tracks_have_sections() -> void:
	var sectioned := {}
	for type in ModuleCatalog.all_types():
		if type.section_axes != Vector3i.ZERO:
			sectioned[type.id] = type.section_axes
	_expect(sectioned == {&"track": Vector3i(0, 0, 1), &"wheel": Vector3i(0, 1, 1)},
		"only the track (a slice across its length) and the wheel (a row across its width) break by sections (%s)" % [sectioned])


## The rule on a module alone, in every direction it can face: a section is
## found in module space, so where the module points does not change it.
func _check_a_module_is_cut_by_a_whole_section() -> void:
	var facings: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]
	var wheel_type := ModuleCatalog.get_type(&"wheel")
	var track_type := ModuleCatalog.get_type(&"track")
	var wheel_cut := 0
	var track_cut := 0
	var whole_survives := true
	var untouched := true
	for facing in facings:
		var whole_wheel := RobotModule.new(wheel_type, Vector3i.ZERO, facing)
		var whole_track := RobotModule.new(track_type, Vector3i.ZERO, facing)
		untouched = untouched and not whole_wheel.is_cut() and not whole_track.is_cut()
		# Any one cube of a wheel is a section on its own.
		for offset in wheel_type.cubes:
			var wheel := RobotModule.new(wheel_type, Vector3i.ZERO, facing)
			wheel.cubes.erase(_cube_at(wheel, offset))
			wheel_cut += 1 if wheel.is_cut() else 0
		# A track is cut by its four cubes at one point of its length, and by
		# no fewer of them.
		for z in 12:
			var cut := RobotModule.new(track_type, Vector3i.ZERO, facing)
			var partly := RobotModule.new(track_type, Vector3i.ZERO, facing)
			for cube in cut.cubes.duplicate():
				if cube.offset.z == z:
					cut.cubes.erase(cube)
			for cube in partly.cubes.duplicate():
				if cube.offset.z == z and cube.offset.x + cube.offset.y < 2:
					partly.cubes.erase(cube)
			track_cut += 1 if cut.is_cut() else 0
			whole_survives = whole_survives and not partly.is_cut()
	_expect(untouched and wheel_cut == facings.size() * wheel_type.cubes.size(),
		"a wheel is cut by the loss of any one of its %d cubes, whichever way it faces (%d of %d)" % [
			wheel_type.cubes.size(), wheel_cut, facings.size() * wheel_type.cubes.size()])
	_expect(track_cut == facings.size() * 12 and whole_survives,
		"a track is cut by the loss of the four cubes of any one of its 12 slices, and not by three of them (%d of %d cut)" % [
			track_cut, facings.size() * 12])
	var chassis := RobotModule.new(ModuleCatalog.get_type(&"vehicle_chassis"), Vector3i.ZERO)
	var armor := RobotModule.new(ModuleCatalog.get_type(&"armor"), Vector3i.ZERO)
	for module in [chassis, armor]:
		module.cubes.resize(1)
	_expect(not chassis.is_cut() and not armor.is_cut(),
		"a module with no section axes is never cut, however few cubes it has left (%d of %d, %d of %d)" % [
			chassis.cubes.size(), chassis.footprint.size(), armor.cubes.size(), armor.footprint.size()])


func _check_wheels_and_tracks_are_tough() -> void:
	var chassis := ModuleCatalog.get_type(&"vehicle_chassis")
	var wheel := ModuleCatalog.get_type(&"wheel")
	var track := ModuleCatalog.get_type(&"track")
	var tough := func(type: ModuleType) -> bool:
		return type.cube_health >= 2.0 * chassis.cube_health and type.cube_health >= 11.25
	_expect(tough.call(wheel) and tough.call(track),
		"a wheel's and a track's cubes have at least twice the chassis's health and at least 11.25 (wheel %.3f, track %.3f, chassis %.3f)" % [
			wheel.cube_health, track.cube_health, chassis.cube_health])


## Four cubes lost, each in a different slice, leave the track working; losing
## most of its cubes with a few left in every slice damages it, as any module.
func _check_a_track_keeps_working_with_a_few_cubes_gone() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3(40, 0, 40))
	await _physics_frames(2)
	var scraps: Array[Debris] = []
	tank.scrap_detached.connect(func(debris: Debris) -> void: scraps.append(debris))
	var track := _tracks(tank)[0]
	var full := tank.get_mobility()
	for z in [1, 4, 7, 10]:
		tank.damage_cube(track, _cube_at(track, Vector3i(0, 0, z)), 1000.0)
	_expect(tank.get_modules().has(track) and not track.is_cut() and track.cubes.size() == 44
		and track.state() == RobotModule.State.WORKING and scraps.is_empty() and tank.get_mobility() > 0.0,
		"a track that loses one cube in each of four slices is working, not cut and not destroyed, and the tank still moves (%d of 48 cubes, mobility %.2f of %.2f)" % [
			track.cubes.size(), tank.get_mobility(), full])
	# Three of the four cubes in seven slices as well: 23 of 48 cubes are left,
	# below the working share, with every slice still standing.
	for z in [0, 2, 3, 5, 6, 8, 9]:
		for cube in track.cubes.duplicate():
			if cube.offset.z == z and cube.offset != Vector3i(0, 0, z):
				tank.damage_cube(track, cube, 1000.0)
	_expect(tank.get_modules().has(track) and not track.is_cut() and track.state() == RobotModule.State.DAMAGED
		and scraps.is_empty() and tank.get_mobility() > 0.0,
		"most of a track's cubes gone but none of its slices, it stops by the usual states, and the tank drives on the other (%d of 48 cubes, mobility %.2f)" % [
			track.cubes.size(), tank.get_mobility()])
	tank.free()
	await _clear_debris()


## The four cubes of one slice break the track at once: the rest of it comes off
## as scrap, and the tank loses its drive.
func _check_a_track_is_destroyed_by_a_cut_slice() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3(40, 0, -40))
	await _physics_frames(2)
	var scraps: Array[Debris] = []
	var states: Array[RobotModule.State] = []
	var destroyed: Array[RobotModule] = []
	tank.scrap_detached.connect(func(debris: Debris) -> void: scraps.append(debris))
	tank.module_destroyed.connect(func(module: RobotModule) -> void: destroyed.append(module))
	var track := _tracks(tank)[0]
	tank.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		if module == track:
			states.append(state))
	var full := tank.get_mobility()
	var slice := track.cubes.filter(func(cube: RobotModule.Cube) -> bool: return cube.offset.z == 6)
	for cube: RobotModule.Cube in slice.slice(0, 3):
		tank.damage_cube(track, cube, 1000.0)
	var three_lost_survives := tank.get_modules().has(track) and not track.is_cut() and scraps.is_empty()
	tank.damage_cube(track, slice[3], 1000.0)
	_expect(three_lost_survives and not tank.get_modules().has(track) and states.size() > 0
		and states[states.size() - 1] == RobotModule.State.DESTROYED and destroyed == [track],
		"three cubes of a slice leave the track standing, the fourth destroys it at once (states %s)" % [
			states.map(func(state: RobotModule.State) -> String: return RobotModule.State.keys()[state])])
	_expect(scraps.size() == 1 and scraps[0].cube_points.size() == 44 and scraps[0].scrap == 12 and scraps[0].module_types.is_empty(),
		"the 44 cubes it had left come off as one piece, worth 12 scrap (%d pieces, %d scrap)" % [
			scraps.size(), scraps[0].scrap if not scraps.is_empty() else 0])
	_expect(tank.alive and tank.get_mobility() < full and tank.get_mobility() > 0.0,
		"the tank's mobility drops, and it still has its other track (%.2f of %.2f)" % [tank.get_mobility(), full])
	tank.free()
	await _clear_debris()


## A dent in a wheel's cube leaves the wheel on; the loss of any one cube takes
## the whole wheel off as scrap.
func _check_a_wheel_breaks_with_one_cube() -> void:
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3(-40, 0, 40))
	await _physics_frames(2)
	var scraps: Array[Debris] = []
	var states := []
	vehicle.scrap_detached.connect(func(debris: Debris) -> void: scraps.append(debris))
	vehicle.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		states.append([module.type.id, state]))
	var wheels := _wheels(vehicle)
	var full := vehicle.get_mobility()
	var dented := wheels[0].cubes[0]
	vehicle.damage_cube(wheels[0], dented, 10.0)
	_expect(vehicle.get_modules().has(wheels[0]) and scraps.is_empty() and dented.health > 0.0
		and wheels[0].cubes.size() == 5,
		"a cannon shot of 10 only dents a wheel's cube, where it would take a chassis cube (%.2f of %.2f health left)" % [
			dented.health, wheels[0].max_cube_health()])
	var gone := 0
	for i in wheels.size():
		var cube := wheels[i].cubes[i] if i > 0 else dented
		vehicle.damage_cube(wheels[i], cube, cube.health)
		if not vehicle.get_modules().has(wheels[i]) and scraps.size() == i + 1 and scraps[i].cube_points.size() == 4 and scraps[i].scrap == 1:
			gone += 1
	var destroyed_states := states.filter(func(entry: Array) -> bool:
		return entry[0] == &"wheel" and entry[1] == RobotModule.State.DESTROYED)
	_expect(gone == wheels.size() and destroyed_states.size() == wheels.size() and vehicle.alive,
		"a wheel that loses one cube is destroyed at once and its other 4 cubes come off as scrap, for each of the %d wheels (%d did)" % [
			wheels.size(), gone])
	_expect(is_zero_approx(vehicle.get_mobility()) and full > 0.0,
		"with every wheel off the vehicle's mobility is 0 (%.2f before)" % full)
	vehicle.free()
	await _clear_debris()


func _check_which_vehicles_have_steering_wheels() -> void:
	var tank := _spawn_robot(load(TANK_DESIGN), Vector3(-40, 0, -40))
	var vehicle := _spawn_robot(load(VEHICLE_DESIGN), Vector3(-60, 0, -60))
	await _physics_frames(2)
	var results := {}
	results["whole"] = WheelMotion.has_steering_wheels(vehicle)
	results["tank"] = WheelMotion.has_steering_wheels(tank)
	var wheels := _wheels(vehicle)
	var rear := wheels.filter(func(wheel: RobotModule) -> bool: return wheel.footprint_center().z > 0.0)
	var front := wheels.filter(func(wheel: RobotModule) -> bool: return wheel.footprint_center().z < 0.0)
	for wheel in rear:
		vehicle.destroy_module(wheel)
	results["rear off"] = WheelMotion.has_steering_wheels(vehicle)
	vehicle.destroy_module(front[0])
	results["one front off"] = WheelMotion.has_steering_wheels(vehicle)
	vehicle.destroy_module(front[1])
	results["both fronts off"] = WheelMotion.has_steering_wheels(vehicle)
	_expect(results == {"whole": true, "tank": false, "rear off": true, "one front off": true, "both fronts off": false},
		"a robot has steering wheels while a wheel ahead of its centre of mass is left, and the tank has none (%s)" % [results])
	tank.free()
	vehicle.free()
	await _clear_debris()


## Driven at speed with the key held for a second, in the district: the vehicle
## with both front wheels gone goes straight, as it does when they are lost in
## the middle of a turn; with one front wheel left it still turns.
func _check_no_steering_without_front_wheels() -> void:
	var lost_both := await _full_steer_after(func(wheel: RobotModule) -> bool: return wheel.footprint_center().z < 0.0)
	var lost_one := await _full_steer_after(func(wheel: RobotModule) -> bool:
		return wheel.footprint_center().z < 0.0 and wheel.footprint_center().x < 0.0)
	var lost_in_a_turn := await _full_steer_after(func(wheel: RobotModule) -> bool: return wheel.footprint_center().z < 0.0, true)
	_expect(lost_both["speed"] > 3.0 and absf(lost_both["turned"]) < 1.0,
		"with both front wheels destroyed, a second of full steer at %.1f m/s turns the vehicle %.2f degrees" % [
			lost_both["speed"], lost_both["turned"]])
	_expect(lost_in_a_turn["speed"] > 3.0 and absf(lost_in_a_turn["turned"]) < 1.0,
		"with both front wheels lost in the middle of a turn, it goes straight at once: a second more of full steer at %.1f m/s turns it %.2f degrees" % [
			lost_in_a_turn["speed"], lost_in_a_turn["turned"]])
	_expect(lost_one["speed"] > 3.0 and lost_one["turned"] > 10.0,
		"with one front wheel left it still steers: a second of full steer at %.1f m/s turns it %.1f degrees" % [
			lost_one["speed"], lost_one["turned"]])


## In the district, a wheel of the player's vehicle that loses the cube at its
## hub is gone at once, and the vehicle picks up the scrap its other 4 cubes
## give, as it does with anything that close.
func _check_the_players_wheel_comes_off_as_scrap() -> void:
	var arena := await _district_with(VEHICLE_DESIGN)
	var vehicle := arena.player
	var wheel := _wheels(vehicle)[0]
	var before := arena.inventory.scrap
	vehicle.damage_cube(wheel, _cube_at(wheel, Vector3i(0, 1, 1)), 1000.0)
	await _physics_frames(5)
	_expect(vehicle.alive and not vehicle.get_modules().has(wheel) and _wheels(vehicle).size() == 3
		and arena.inventory.scrap == before + 1,
		"the player's vehicle loses a wheel with the cube at its hub and collects the 1 scrap its other 4 cubes give (%d to %d)" % [
			before, arena.inventory.scrap])
	arena.free()
	await _physics_frames(2)


## An enemy siege tank, in the M1 arena: a shot that goes through a slice of
## its track takes the track off as scrap, and cubes lost from a slice of its
## other track do the same; the tank loses its drive step by step.
func _check_an_enemy_tank_loses_a_track() -> void:
	Arena.enemies_enabled = true
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load(M1_SCENE).instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	await _physics_frames(10)
	var enemy := arena.keep_only_enemy(&"siege_tank")
	enemy.attacks_enabled = false
	arena.stage_enemy(enemy)
	await _physics_frames(30)
	var tracks := _tracks(enemy)
	tracks.sort_custom(func(a: RobotModule, b: RobotModule) -> bool: return a.footprint_center().x < b.footprint_center().x)
	var left := tracks[0]
	var right := tracks[1]
	var full := enemy.get_mobility()
	var salvage_before := arena.salvage.size()
	# From its left, across the centre of one slice of the left track, at the
	# height of its lower row of cubes.
	var from := enemy.to_global(Vector3(-6.0, RobotModule.cell_center(Vector3i.ZERO).y, RobotModule.cell_center(Vector3i.ZERO).z))
	arena.projectiles.spawn(from, enemy.global_basis * Vector3(70.0, 0.0, 0.0), Layers.PLAYER_SHOTS, SLICE_SHOT_DAMAGE)
	await _physics_frames(15)
	var after_shot := enemy.get_mobility()
	_expect(enemy.alive and not enemy.get_modules().has(left) and enemy.get_modules().has(right)
		and arena.salvage.size() == salvage_before + 1 and after_shot < full and after_shot > 0.0,
		"an enemy siege tank whose track is shot through one slice loses that track, as scrap to salvage, and drives on its other (mobility %.2f of %.2f)" % [
			after_shot, full])
	for cube in right.cubes.duplicate():
		if cube.offset.z == 6:
			enemy.damage_cube(right, cube, 1000.0)
	_expect(enemy.alive and not enemy.get_modules().has(right) and is_zero_approx(enemy.get_mobility()),
		"and with a slice of the other track gone too it has no drive left, still alive (mobility %.2f)" % enemy.get_mobility())
	arena.free()
	await _physics_frames(2)
	Arena.enemies_enabled = false


## Drives the player's vehicle in a new district after the wheels the filter
## picks are destroyed: W for a second, then A for a second more (with the
## wheels lost 15 ticks into that turn when asked). Returns the speed and how
## far it turned in degrees over the second, both from the moment of the last
## loss, or of A going down.
func _full_steer_after(lose: Callable, in_the_turn := false) -> Dictionary:
	var arena := await _district_with(VEHICLE_DESIGN)
	var vehicle := arena.player
	if not in_the_turn:
		for wheel in _wheels(vehicle).filter(lose):
			vehicle.destroy_module(wheel)
		await _physics_frames(30)
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(60)
	Input.action_press(InputActions.MOVE_LEFT)
	if in_the_turn:
		await _physics_frames(15)
		for wheel in _wheels(vehicle).filter(lose):
			vehicle.destroy_module(wheel)
	var speed := Vector3(vehicle.velocity.x, 0.0, vehicle.velocity.z).length()
	var start_yaw := vehicle.rotation.y
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_LEFT)
	Input.action_release(InputActions.MOVE_FORWARD)
	var turned := rad_to_deg(angle_difference(start_yaw, vehicle.rotation.y))
	arena.free()
	await _physics_frames(2)
	return {"speed": speed, "turned": turned}


static func _cube_at(module: RobotModule, offset: Vector3i) -> RobotModule.Cube:
	for cube in module.cubes:
		if cube.offset == offset:
			return cube
	return null


static func _tracks(robot: RobotBody) -> Array[RobotModule]:
	var tracks: Array[RobotModule] = []
	for module in robot.get_modules():
		if module.type.id == &"track":
			tracks.append(module)
	return tracks


static func _wheels(robot: RobotBody) -> Array[RobotModule]:
	var wheels: Array[RobotModule] = []
	for module in robot.get_modules():
		if module.type.id == &"wheel":
			wheels.append(module)
	return wheels


func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "TestWorld"
	root.add_child(_world)
	_world.add_child(Graybox.static_box("Floor", Vector3(300, 1, 300), Vector3(0, -0.5, 0), Color.GRAY))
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
