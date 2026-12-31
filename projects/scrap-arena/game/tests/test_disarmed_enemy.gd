extends SceneTree

## An enemy with no weapon left warns, charges and rams the player, and is
## defeated once it cannot move either (issue #168,
## docs/scrap-arena/disarmed-enemy-design.md). Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_disarmed_enemy.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const PLAYER_AT := Vector3(0.0, 0.05, 18.0)
const TANK_AT := Vector3(0.0, 0.05, -4.0)
const TICK := 1.0 / 60.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = true
	BonusRules.enabled = false
	await _check_it_warns_charges_hits_and_backs_off()
	await _check_its_body_warns_too()
	await _check_it_is_dodged()
	await _check_it_does_not_chase()
	await _check_it_hits_from_near_and_far()
	await _check_it_goes_round_a_building()
	await _check_a_wall_takes_no_blow()
	await _check_it_takes_no_turn()
	await _check_it_holds_fire()
	await _check_without_mobility_it_is_defeated()
	await _check_the_leader_too()
	print("disarmed enemy: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Two charges at a player who stands still. The first drives over the cannon it
## has lost: it once carried the tank along, faster and faster, with this seed.
func _check_it_warns_charges_hits_and_backs_off() -> void:
	seed(1)
	var arena := await _arena()
	var tank := _staged(arena)
	_disarm(tank)
	var type := tank.enemy_type
	var view := tank.get_node("Telegraph") as TelegraphView
	var blows: Array[Dictionary] = []
	# In arrays, for the lambda to change them.
	var warned := [0.0]
	var touched_at := [Vector3.ZERO]
	var moved_warning := 0.0
	var marks := true
	var fastest := 0.0
	var backed := 0.0
	tank.rammed.connect(func(collider: Object, _at: Vector3, _normal: Vector3, velocity: Vector3, blow: float) -> void:
		blows.append({"collider": collider, "speed": velocity.length(), "blow": blow, "warned": warned[0]})
		touched_at[0] = tank.global_position
		warned[0] = 0.0)
	var mass := tank.get_mass()
	var own := _health(tank)
	var theirs := _health(arena.player)
	var lost := []
	var ticks := 0
	while blows.size() < 2 and ticks < 30 * 60 and arena.player.alive:
		var before := tank.global_position
		var warning := tank.is_warning_of_ram()
		await physics_frame
		ticks += 1
		if warning:
			warned[0] += TICK
			if tank.is_warning_of_ram():
				moved_warning = maxf(moved_warning, before.distance_to(tank.global_position))
				view._process(0.0)
				marks = marks and view.shown_marks() == 1
		if tank.ram.phase == RamAttack.Phase.CHARGING:
			fastest = maxf(fastest, before.distance_to(tank.global_position) / TICK)
		if blows.size() == 1:
			if lost.is_empty():
				lost = [own - _health(tank), theirs - _health(arena.player)]
			backed = maxf(backed, tank.global_position.distance_to(touched_at[0]))
	_expect(blows.size() == 2 and blows.all(func(hit: Dictionary) -> bool:
		return hit["collider"] == arena.player and hit["warned"] >= type.telegraph_seconds - 2.0 * TICK),
		"it rams the player twice in %.1f s, each time after a whole warning (%s)" % [ticks / 60.0,
			", ".join(blows.map(func(hit: Dictionary) -> String: return "%.2f s" % hit["warned"]))])
	_expect(marks and moved_warning < 0.05, "while it warns it stands still (%.3f m a tick at most) and shows one line" % moved_warning)
	_expect(absf(fastest - tank.get_top_speed()) < 0.5,
		"it charges at its top speed (%.1f m/s), not at the share it keeps its distance at" % fastest)
	if blows.size() == 2:
		_expect(absf(blows[0]["blow"] - RamRule.damage(mass, blows[0]["speed"])) < 0.5 and absf(blows[0]["blow"] - 33.0) < 2.0,
			"its blow is the vehicle's rule: a mass of %.1f at %.1f m/s for %.1f" % [mass, blows[0]["speed"], blows[0]["blow"]])
		_expect(lost[1] > 20.0 and lost[0] > 10.0 and lost[0] <= blows[0]["blow"] * 0.5 + 0.1,
			"the player loses %.1f, the tank %.1f, half the blow at most" % [lost[1], lost[0]])
	_expect(absf(backed - RamAttack.BACK_OFF) < 0.8, "it backs off %.1f m before it warns again" % backed)
	arena.free()


## The player, standing, drives off across its way while it charges.
func _check_it_is_dodged() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	_disarm(tank)
	arena.player.controls = RobotControls.new()
	arena.player.rotation.y = -PI * 0.5
	var ticks := 0
	while ticks < 15 * 60 and not (tank.ram.phase == RamAttack.Phase.CHARGING
			and tank.global_position.distance_to(arena.player.global_position) < 16.0):
		await physics_frame
		ticks += 1
	var charged := tank.ram.phase == RamAttack.Phase.CHARGING
	arena.player.controls.move = Vector2(0.0, -1.0)
	var over := 0
	for i in 5 * 60:
		await physics_frame
		if tank.ram.phase != RamAttack.Phase.CHARGING:
			over = i
			break
	_expect(charged and over > 0 and tank.ram.charges_made == 0,
		"a player who sets off across its way when it is 16 m off is missed, and the charge is over after %.1f s" % (over / 60.0))
	arena.free()


## The player's tank, as fast as the enemy, is hit once and drives off across its
## way 0.5 s into the next warning, to the edge of the yard: the charge is over
## before the tank stops there.
func _check_it_does_not_chase() -> void:
	var arena := await _arena("tank")
	var tank := _staged(arena)
	_disarm(tank)
	arena.player.controls = RobotControls.new()
	arena.player.rotation.y = -PI * 0.5
	var ticks := 0
	while ticks < 15 * 60 and not (tank.ram.charges_made == 1 and tank.ram.phase == RamAttack.Phase.WARNING):
		await physics_frame
		ticks += 1
	var hit_once := tank.ram.blows_made == 1
	await _physics_frames(30)
	arena.player.controls.move = Vector2(0.0, -1.0)
	while ticks < 20 * 60 and tank.ram.phase != RamAttack.Phase.CHARGING:
		await physics_frame
		ticks += 1
	var charged := tank.ram.phase == RamAttack.Phase.CHARGING
	var lasted := 0
	while lasted < 10 * 60 and tank.ram.phase == RamAttack.Phase.CHARGING:
		await physics_frame
		lasted += 1
	var driving := arena.player.velocity.length() > 5.0
	_expect(hit_once and charged and tank.ram.blows_made == 1,
		"a player's tank that drives off across its way is not hit by the second charge")
	_expect(lasted < 3 * 60 and driving and tank.ram.phase == RamAttack.Phase.APPROACHING,
		"and that charge is over after %.1f s, while the player still drives (%.1f m/s)" % [lasted / 60.0, arena.player.velocity.length()])
	arena.free()


## Their middles are 5 m apart when they touch. Nearer than 9 m the cannon it
## has just lost can lie wedged between the two, and stop its first charges.
func _check_it_hits_from_near_and_far() -> void:
	for off: float in [9.0, 34.0]:
		var arena := await _arena()
		var tank := _staged(arena)
		arena.teleport_player(Vector3(0.0, 0.05, 20.0), 0.0)
		_place(tank, Vector3(0.0, 0.05, 20.0 - off), Vector3(0.0, 0.05, 20.0))
		_disarm(tank)
		var speeds: Array[float] = []
		tank.rammed.connect(func(_collider: Object, _at: Vector3, _normal: Vector3, velocity: Vector3, _blow: float) -> void:
			speeds.append(velocity.length()))
		var charges := 0
		var was := tank.ram.phase
		var ticks := 0
		while ticks < 20 * 60 and speeds.is_empty():
			await physics_frame
			ticks += 1
			if tank.ram.phase != was:
				was = tank.ram.phase
				charges += int(was == RamAttack.Phase.CHARGING)
		_expect(charges == 1 and not speeds.is_empty(),
			"from %.0f m its first charge hits a player who stands still, at %.1f m/s" % [off, speeds[0] if not speeds.is_empty() else 0.0])
		arena.free()


## The player beside a container, the tank round the east fence: where an armed
## one finds a line in test_enemy_firing_spot.
func _check_it_goes_round_a_building() -> void:
	for at: Vector3 in [Vector3(23.3, 0.05, 20.4), Vector3(27.3, 0.05, 12.7)]:
		var arena := await _arena()
		var player_at := Vector3(37.0, 0.05, 41.0)
		var tank := arena.keep_only_enemy(&"siege_tank")
		arena.teleport_player(player_at, 0.0)
		_place(tank, at, player_at)
		await _physics_frames(5)
		_disarm(tank)
		var clear := tank.can_charge_from(tank.global_position)
		var ticks := 0
		while tank.ram.blows_made == 0 and ticks < 40 * 60:
			await physics_frame
			ticks += 1
		_expect(not clear and tank.ram.blows_made > 0, "from (%.0f, %.0f), with no straight way, it rams the player after %.1f s" % [
			at.x, at.z, ticks / 60.0])
		arena.free()


## The player walled in low, seen over the wall: it cannot get there.
func _check_a_wall_takes_no_blow() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_wall(arena, Vector3(11.0, 1.0, 0.5) if side.x == 0.0 else Vector3(0.5, 1.0, 11.0), PLAYER_AT + side * 5.5 + Vector3.UP * 0.5)
	await _physics_frames(2)
	_disarm(tank)
	var own := _health(tank)
	var nearest := INF
	for i in 15 * 60:
		await physics_frame
		nearest = minf(nearest, tank.global_position.distance_to(PLAYER_AT))
	_expect(tank.ram.charges_made == 0 and is_equal_approx(_health(tank), own) and nearest < 14.0,
		"a player walled in: it comes to %.1f m, rams nothing and is not hurt" % nearest)
	arena.free()


## A tank about to charge leaves the only turn to attack to the other.
func _check_it_takes_no_turn() -> void:
	var arena := await _arena()
	arena.jump_to_wave(Arena.run_waves.size())
	while arena.get_enemies().size() < 2:
		await physics_frame
	var pair := arena.get_enemies()
	arena.teleport_player(PLAYER_AT, 0.0)
	_place(pair[0], TANK_AT + Vector3(-7.0, 0.0, 0.0), PLAYER_AT)
	_place(pair[1], TANK_AT + Vector3(7.0, 0.0, 0.0), PLAYER_AT)
	pair[1].attack_after(5.0)
	await _physics_frames(5)
	_disarm(pair[0])
	var ticks := 0
	while not pair[0].is_warning_of_ram() and ticks < 300:
		await physics_frame
		ticks += 1
	pair[1].attack_after(0.0)
	await _physics_frames(3)
	_expect(pair[0].is_warning_of_ram() and pair[1].phase == EnemyRobot.Phase.TELEGRAPH,
		"while it warns the other enemy may begin its attack")
	arena.free()


## Its whole body pulses in its colour while it warns of a charge, stays lit
## from the lock, and is never lit for a shot. What is knocked off it goes out.
func _check_its_body_warns_too() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	var view := tank.get_node("Telegraph") as TelegraphView
	var lit_for_a_shot := 0.0
	var telegraphed := false
	tank.attack_after(0.0)
	for i in 5 * 60:
		await physics_frame
		view._process(0.0)
		if tank.is_telegraphing():
			telegraphed = true
			lit_for_a_shot = maxf(lit_for_a_shot, _light_on(_views(tank)).max())
		elif telegraphed:
			break
	_expect(telegraphed and lit_for_a_shot == 0.0, "the warning of a shot does not light its body")
	_disarm(tank)
	await _until_it_warns(tank)
	var pulses := 0
	var steady := true
	var even := true
	var before := 0.0
	while tank.is_warning_of_ram():
		view._process(0.0)
		var lights := _light_on(_views(tank))
		even = even and lights.min() == lights.max()
		if tank.is_locked():
			steady = steady and lights.min() == TelegraphView.BODY_LIGHT
		elif lights.min() > 0.0 and before == 0.0:
			pulses += 1
		before = lights.min()
		await physics_frame
	view._process(0.0)
	_expect(even and pulses == 2 and steady and _light_on(_views(tank)).max() == 0.0,
		"before a charge its whole body pulses (%d times), stays lit once locked, and goes out as it sets off" % pulses)
	await _until_it_warns(tank)
	view._process(0.0)
	var views := _views(tank)
	var all_lit: bool = _light_on(views).min() > 0.0
	for module in tank.get_modules():
		if module.type.is_joint():
			tank.destroy_module(module)
	view._process(0.0)
	var gone := views.filter(func(each: ModuleView) -> bool:
		return is_instance_valid(each.mesh) and not each.mesh.is_queued_for_deletion() and each not in _views(tank))
	_expect(all_lit and gone.size() == 2 and _light_on(gone).max() == 0.0,
		"the turret and its ring, knocked off it while it is lit, go out (%d)" % gone.size())
	arena.free()


func _until_it_warns(tank: EnemyRobot) -> void:
	for i in 30 * 60:
		if tank.is_warning_of_ram():
			return
		await physics_frame


static func _views(tank: EnemyRobot) -> Array:
	return tank.get_modules().map(func(module: RobotModule) -> ModuleView: return module.view)


## How much of the enemy's colour covers each surface of the modules.
static func _light_on(views: Array) -> Array:
	var lights := []
	for view: ModuleView in views:
		for surface in view.mesh.mesh.get_surface_count():
			var strength: Variant = (view.mesh.mesh.surface_get_material(surface) as ShaderMaterial).get_shader_parameter(&"lit")
			lights.append(strength if strength != null else 0.0)
	return lights


func _check_it_holds_fire() -> void:
	var arena := await _arena()
	var tank := _staged(arena)
	tank.attacks_enabled = false
	_disarm(tank)
	var warned := false
	for i in 5 * 60:
		await physics_frame
		warned = warned or tank.is_telegraphing()
	_expect(not warned and tank.alive and tank.ram.charges_made == 0, "with its attacks off it neither warns nor charges")
	arena.free()


## Cannon then tracks, tracks then cannon.
func _check_without_mobility_it_is_defeated() -> void:
	for cannon_first: bool in [true, false]:
		var arena := await _arena()
		var tank := _staged(arena)
		var order := "cannon first" if cannon_first else "tracks first"
		if cannon_first:
			_disarm(tank)
			_expect(tank.alive, "%s: a tank with no cannon and its tracks is not defeated" % order)
			_lose_tracks(tank)
		else:
			_lose_tracks(tank)
			_expect(tank.alive, "%s: a tank with no tracks and its cannon is not defeated" % order)
			_disarm(tank)
		_expect(not tank.alive, "%s: with neither it is defeated in the same step" % order)
		await _physics_frames(3)
		var types := PackedStringArray()
		for debris in arena.salvage:
			for type in debris.module_types:
				types.append(type.id)
		_expect(types.has("hull") and types.has("turret_ring") and arena.phase == Arena.Phase.CLEARED and arena.enemies_destroyed == 1,
			"%s: what is left of it is salvage (%s) and the wave is cleared" % [order, ", ".join(types)])
		arena.free()


func _check_the_leader_too() -> void:
	var arena := await _arena()
	arena.jump_to_wave(Arena.run_waves.size())
	while arena.get_enemies().size() < arena.wave_types().size():
		await physics_frame
	var leader := arena.leader
	_lose_tracks(leader)
	_disarm(leader)
	_expect(arena.is_over() and arena.won, "a leader with no weapon and no tracks ends the run with a victory")
	arena.free()
	paused = false


func _disarm(enemy: EnemyRobot) -> void:
	for weapon in enemy.get_weapons():
		enemy.destroy_module(weapon)


func _lose_tracks(enemy: EnemyRobot) -> void:
	for module in enemy.get_modules():
		if module.type.is_locomotion():
			enemy.destroy_module(module)


func _health(robot: RobotBody) -> float:
	var health := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			health += cube.health
	return health


## One siege tank down the yard from the player, facing it, soon to attack.
func _staged(arena: Arena) -> EnemyRobot:
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(PLAYER_AT, 0.0)
	_place(tank, TANK_AT, PLAYER_AT)
	return tank


func _place(enemy: EnemyRobot, at: Vector3, facing: Vector3) -> void:
	enemy.global_position = at
	enemy.rotation.y = atan2(at.x - facing.x, at.z - facing.z)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()
	enemy.attack_after(0.1)


func _wall(arena: Arena, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = at
	arena.add_child(body)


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


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
