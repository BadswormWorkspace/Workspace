extends SceneTree

## Below 60% of its cubes a module stops completely, the player's and an
## enemy's (issue #289): the state the design calls incapacitated and the code
## DAMAGED. It stays on and holds its neighbours, but does not fire, drive or
## turn. Checked on the game's own machines in the district. Run from the game
## folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_stopped_module.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran.

const DISTRICT := "res://scenes/district.tscn"
const PLAYER_AT := Vector3(0.0, 0.05, 18.0)
const TANK_AT := Vector3(0.0, 0.05, -4.0)
const STOPPED := RobotModule.State.DAMAGED
const EXPECTED_CHECKS := 19

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = true
	BonusRules.enabled = false
	await _check_a_stopped_gun_does_not_fire("vehicle")
	await _check_a_stopped_gun_does_not_fire("tank")
	await _check_a_stopped_ring_does_not_turn()
	await _check_stopped_tracks_do_not_drive()
	await _check_a_wheel_never_just_stops()
	await _check_an_enemy_whose_gun_stops_rams()
	await _check_a_gun_that_stops_in_the_warning_does_not_fire()
	await _check_an_enemy_with_stopped_tracks_stands_and_fires()
	await _check_an_enemy_with_both_stopped_is_defeated()
	await _check_an_enemy_aims_a_stuck_gun_with_its_hull()
	await _check_it_first_drives_to_where_it_can_fire(0.0, 90.0)
	await _check_it_first_drives_to_where_it_can_fire(3.0, 45.0)
	await _check_a_stuck_gun_on_stopped_tracks()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("stopped module: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The player's only weapon: at 60% and over it fires as often as whole, below
## it not at all, and the HUD counts it no more.
func _check_a_stopped_gun_does_not_fire(design: String) -> void:
	var arena := await _arena(design)
	var player := arena.player
	var gun := player.get_weapons()[0]
	var whole := gun.fire_interval()
	_wear(player, gun, RobotModule.State.WORKING)
	while gun.cubes.size() - 1 >= ceili(gun.footprint.size() * gun.type.working_threshold):
		player.damage_cube(gun, gun.cubes[0], gun.cubes[0].health)
	var ahead := player.to_global(gun.pose() * gun.muzzle_local()) - player.global_basis.z * 20.0
	var worn := player.fire_weapons_at(ahead, Layers.PLAYER_SHOTS, true)
	_expect(gun.state() == RobotModule.State.WORKING and worn == 1 and is_equal_approx(gun.fire_interval(), whole),
		"the %s's gun with %d of %d cubes fires, every %.2f s as whole" % [design, gun.cubes.size(), gun.footprint.size(), gun.fire_interval()])
	_wear(player, gun, STOPPED)
	gun.cooldown = 0.0
	var fired := player.fire_weapons_at(ahead, Layers.PLAYER_SHOTS) + player.fire_weapons_at(ahead, Layers.PLAYER_SHOTS, true)
	_expect(fired == 0 and player.get_weapons().is_empty() and player.get_modules().has(gun)
		and player.get_status_text().contains("Weapons 0") and player.get_status_text().ends_with("1 stopped"),
		"with %d it does not fire (%d shots), stays on, and counts as no weapon (%s)" % [gun.cubes.size(), fired, player.get_status_text()])
	arena.free()


func _check_a_stopped_ring_does_not_turn() -> void:
	var arena := await _arena("tank")
	var player := arena.player
	var ring := player.get_joints()[0]
	player.controls = RobotControls.new()
	var at_side := player.global_position + player.global_basis.x * 20.0 + Vector3.UP * 2.0
	for i in 30:
		player.aim_joints_at(at_side, 1.0 / 60.0)
	var turned := ring.yaw
	_wear(player, ring, STOPPED)
	ring.yaw = turned
	for i in 30:
		player.aim_joints_at(player.global_position - player.global_basis.z * 20.0, 1.0 / 60.0)
	var gun := player.get_weapons()[0]
	var along := player.global_basis * (gun.pose().basis * Vector3(gun.facing))
	var fired := player.fire_weapons_at(player.to_global(gun.pose() * gun.muzzle_local()) + along * 20.0, Layers.PLAYER_SHOTS, true)
	_expect(absf(turned) > 0.1 and ring.yaw == turned and fired == 1,
		"a stopped turret ring stays where it was, %.0f deg aside, and its gun still fires that way" % rad_to_deg(turned))
	arena.free()


func _check_stopped_tracks_do_not_drive() -> void:
	var arena := await _arena("tank")
	var player := arena.player
	var tracks := player.get_modules().filter(func(module: RobotModule) -> bool: return module.type.is_locomotion())
	var whole := player.get_mobility()
	_wear(player, tracks[0], STOPPED)
	var one := player.get_mobility()
	_expect(tracks.size() == 2 and whole > one and is_equal_approx(one, minf(tracks[1].type.thrust / player.get_mass(), 1.0)),
		"with one track stopped the tank drives on the other's thrust alone: mobility %.2f, %.2f whole" % [one, whole])
	_wear(player, tracks[1], STOPPED)
	player.controls = RobotControls.new()
	player.controls.move = Vector2(1.0, -1.0)
	await _physics_frames(20)
	var at := player.global_position
	var heading := player.rotation.y
	await _physics_frames(60)
	_expect(player.alive and player.get_mobility() == 0.0 and at.distance_to(player.global_position) < 0.01 and player.rotation.y == heading,
		"with both stopped it neither drives nor turns (%.3f m in 1 s)" % at.distance_to(player.global_position))
	_expect(player.get_weapons().size() == 1, "and it still has its gun")
	arena.free()


## A wheel is cut at the first of its cubes that goes, before it can stop.
func _check_a_wheel_never_just_stops() -> void:
	var arena := await _arena()
	var player := arena.player
	var wheel: RobotModule = WheelMotion.wheels_of(player)[0]
	var cubes := wheel.cubes.size()
	player.damage_cube(wheel, wheel.cubes[0], wheel.cubes[0].health)
	_expect(cubes == 5 and not player.get_modules().has(wheel), "a wheel comes off with the first of its %d cubes, so it is never stopped and on" % cubes)
	arena.free()


func _check_an_enemy_whose_gun_stops_rams() -> void:
	seed(1)
	var arena := await _arena()
	var tank := _staged(arena)
	var shots := [0]
	var blows := [0]
	tank.shot_fired.connect(func(_enemy: EnemyRobot, _weapon: RobotModule, _velocity: Vector3) -> void: shots[0] += 1)
	tank.rammed.connect(func(_collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3, _blow: float) -> void: blows[0] += 1)
	_wear(tank, tank.get_weapons()[0], STOPPED)
	_expect(tank.alive and tank.is_disarmed(), "an enemy whose only gun has stopped is disarmed, not defeated")
	var ticks := 0
	while blows[0] == 0 and ticks < 30 * 60 and arena.player.alive:
		await physics_frame
		ticks += 1
	_expect(blows[0] == 1 and shots[0] == 0, "it rams the player after %.1f s and fires no shot (%d)" % [ticks / 60.0, shots[0]])
	arena.free()


func _check_a_gun_that_stops_in_the_warning_does_not_fire() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	var shots := [0]
	tank.shot_fired.connect(func(_enemy: EnemyRobot, _weapon: RobotModule, _velocity: Vector3) -> void: shots[0] += 1)
	var ticks := 0
	while tank.phase != EnemyRobot.Phase.TELEGRAPH and ticks < 10 * 60:
		await physics_frame
		ticks += 1
	var warned := tank.phase == EnemyRobot.Phase.TELEGRAPH
	await _physics_frames(30)
	_wear(tank, tank.get_weapons()[0], STOPPED)
	await _physics_frames(90)
	_expect(warned and shots[0] == 0, "a gun that stops 0.5 s into the warning of its shot does not fire it (%d)" % shots[0])
	arena.free()


func _check_an_enemy_with_stopped_tracks_stands_and_fires() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	var shots := [0]
	tank.shot_fired.connect(func(_enemy: EnemyRobot, _weapon: RobotModule, _velocity: Vector3) -> void: shots[0] += 1)
	_stop_tracks(tank)
	await _physics_frames(20)
	var at := tank.global_position
	var ticks := 0
	while shots[0] == 0 and ticks < 15 * 60:
		await physics_frame
		ticks += 1
	_expect(tank.alive and tank.get_mobility() == 0.0 and shots[0] == 1 and at.distance_to(tank.global_position) < 0.01,
		"an enemy whose tracks have stopped stands where it is and fires (%.3f m, %d shot)" % [at.distance_to(tank.global_position), shots[0]])
	arena.free()


func _check_an_enemy_with_both_stopped_is_defeated() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	_stop_tracks(tank)
	var before := tank.alive
	_wear(tank, tank.get_weapons()[0], STOPPED)
	_expect(before and not tank.alive, "with its gun stopped too it is defeated")
	arena.free()


## With its turret ring stopped, however far aside, the hull turns on the spot
## to aim the gun, follows the player until the aim locks and then holds still
## (docs/scrap-arena/disarmed-enemy-design.md). The player stands still.
func _check_an_enemy_aims_a_stuck_gun_with_its_hull() -> void:
	var late: Array[String] = []
	var slowest := 0.0
	var fastest_turn := 0.0
	var turned_locked := 0.0
	var moved := 0.0
	var unannounced := 0
	for aside: float in [15.0, -15.0, 45.0, -45.0, 90.0, -90.0, 180.0]:
		var arena := await _arena()
		var tank := _staged(arena)
		_stick_ring(tank, aside)
		var from := tank.global_position
		var ticks := 0
		while tank.shots_fired == 0 and ticks < 10 * 60:
			var heading := tank.rotation.y
			var locked := tank.is_locked()
			await physics_frame
			ticks += 1
			var turn := absf(rad_to_deg(angle_difference(heading, tank.rotation.y)))
			fastest_turn = maxf(fastest_turn, turn * 60.0)
			if locked and tank.is_locked():
				turned_locked = maxf(turned_locked, turn)
		if tank.shots_fired == 0:
			late.append("%.0f deg" % aside)
		slowest = maxf(slowest, ticks / 60.0)
		moved = maxf(moved, Vector3(from.x - tank.global_position.x, 0.0, from.z - tank.global_position.z).length())
		unannounced += tank.unannounced_shots
		arena.free()
	_expect(late.is_empty() and unannounced == 0,
		"an enemy whose turret has stopped 15 to 180 deg aside turns its hull and fires, after %.1f s at most, each shot announced (not in 10 s: %s)" % [slowest, late])
	_expect(moved < 0.1 and turned_locked == 0.0 and fastest_turn > 50.0 and fastest_turn <= 60.1,
		"it turns where it stands (%.2f m) at its tracks' rate (%.0f deg/s), and not once its aim has locked (%.2f deg)" % [moved, fastest_turn, turned_locked])


## A wall stands between them: it drives round it, hull first, and aims there.
## Beside the wall's end the middle of its hull, which is off the axis it turns
## about, can see the player when the axis cannot, and the other way round.
func _check_it_first_drives_to_where_it_can_fire(wall_x: float, aside: float) -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	_stick_ring(tank, aside)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.add_child(Graybox.box_collider(Vector3(8.0, 6.0, 1.0)))
	body.position = Vector3(wall_x, 3.0, 6.0)
	arena.add_child(body)
	var from := tank.global_position
	var ticks := 0
	while tank.shots_fired == 0 and ticks < 40 * 60:
		await physics_frame
		ticks += 1
	_expect(tank.shots_fired == 1 and from.distance_to(tank.global_position) > 0.5 and tank.unannounced_shots == 0,
		"with a wall %.0f m to the side between them it drives %.1f m to a clear line and fires after %.1f s" % [wall_x, from.distance_to(tank.global_position), ticks / 60.0])
	arena.free()


## Nothing can aim the gun, but it is still a weapon: the enemy is not defeated.
func _check_a_stuck_gun_on_stopped_tracks() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	_stick_ring(tank, 90.0)
	_stop_tracks(tank)
	var heading := tank.rotation.y
	await _physics_frames(5 * 60)
	_expect(tank.alive and not tank.is_disarmed() and tank.shots_fired == 0 and is_zero_approx(angle_difference(tank.rotation.y, heading)),
		"with its tracks stopped too it stays alive, its gun fixed 90 deg aside, and fires at nothing outside its arc")
	arena.free()


# --- Staging.

## Stops an enemy's turret ring with the turret turned that far aside.
func _stick_ring(enemy: EnemyRobot, degrees: float) -> void:
	var ring := enemy.get_joints()[0]
	_wear(enemy, ring, STOPPED)
	ring.yaw = deg_to_rad(degrees)
	for module in enemy.get_modules():
		if module.mount == ring:
			module.view.place()


func _stop_tracks(robot: RobotBody) -> void:
	for module in robot.get_modules():
		if module.type.is_locomotion():
			_wear(robot, module, STOPPED)


## Takes cubes off a module until it is in a state, none whose loss would cut
## it (RobotModule.is_cut).
func _wear(robot: RobotBody, module: RobotModule, state: RobotModule.State) -> void:
	while module.state() != state and robot.get_modules().has(module):
		var sections := {}
		for cube in module.cubes:
			var section := cube.offset * module.type.section_axes
			sections[section] = sections.get(section, 0) + 1
		var loose := module.cubes.filter(func(cube: RobotModule.Cube) -> bool:
			return module.type.section_axes == Vector3i.ZERO or sections[cube.offset * module.type.section_axes] > 1)
		if loose.is_empty():
			return
		robot.damage_cube(module, loose[0], loose[0].health)


## One siege tank down the yard from the player, facing it, soon to attack.
func _staged(arena: Arena) -> EnemyRobot:
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(PLAYER_AT, 0.0)
	tank.global_position = TANK_AT
	tank.rotation.y = atan2(TANK_AT.x - PLAYER_AT.x, TANK_AT.z - PLAYER_AT.z)
	tank.velocity = Vector3.ZERO
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	return tank


## The district with the player in a design, its first wave all there.
func _arena(design := "vehicle") -> Arena:
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	while arena.get_enemies().size() < arena.wave_types().size():
		await physics_frame
	return arena


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])
