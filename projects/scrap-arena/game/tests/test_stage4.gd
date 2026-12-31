extends SceneTree

## Stage 4 checks: enemy robots built from modules, each with an attack of its
## own that is announced before it fires, marked at the crosshair when it comes
## from out of view, and limited to the arcs of the weapons the enemy still
## has. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage4.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
const TYPES: Array[StringName] = [&"gunner", &"walker", &"siege_tank"]
## Longest wait for an enemy's attack, in seconds.
const ATTACK_LIMIT := 8.0
## Longest a tank may take to go round the pillar and attack, in seconds.
const WAY_ROUND_LIMIT := 20.0
## One physics tick, the margin of every timing check.
const TICK := 1.0 / 60.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = true
	# The bonuses of stage 5 are not part of these checks.
	BonusRules.enabled = false
	await _check_the_arena_brings_one_enemy_of_each_type()
	for id in TYPES:
		await _check_an_attack(id)
	await _check_attacks_from_out_of_view_are_marked()
	await _check_a_lost_weapon_leaves_its_arc()
	await _check_an_enemy_without_weapons_charges()
	await _check_attacks_need_a_clear_line()
	await _check_a_dodge_after_the_lock_avoids_the_shots()

	print("stage 4: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_arena_brings_one_enemy_of_each_type() -> void:
	var arena := await _arena(false)
	var found := arena.enemies.map(func(enemy: EnemyRobot) -> String:
		return "%s with %s" % [enemy.enemy_type.id, enemy.get_weapons().map(func(w: RobotModule) -> StringName: return w.type.id)])
	_expect(found == ["gunner with [&\"cannon\", &\"cannon\"]", "walker with [&\"cannon\", &\"cannon\"]",
		"siege_tank with [&\"heavy_cannon\"]"], "the arena brings a gunner, a walker and a siege tank: %s" % [found])
	var looks := {}
	for enemy in arena.enemies:
		var type := enemy.enemy_type
		looks["%s %s %.1f %s" % [type.telegraph, type.color, type.telegraph_seconds, type.spread_degrees > 0.0]] = true
	var colours := arena.enemies.map(func(enemy: EnemyRobot) -> Color: return enemy.projectiles.color)
	_expect(looks.size() == 3 and colours[0] != colours[1] and colours[1] != colours[2] and colours[0] != colours[2]
		and arena.enemies.all(func(enemy: EnemyRobot) -> bool: return enemy.projectiles != arena.enemy_projectiles),
		"each type has its own telegraph, colour and shots")
	_expect(arena.enemies.all(func(enemy: EnemyRobot) -> bool:
		return enemy.collision_layer == Layers.ENEMIES and enemy.design.tint == enemy.enemy_type.tint),
		"enemies are on the enemy layer, in their own tint")
	var attacked_by := {}
	var most_at_once := 0
	var ticks := 0
	while ticks < 12 * 60 and arena.player.alive:
		await physics_frame
		ticks += 1
		var attacking := arena.get_enemies().filter(func(enemy: EnemyRobot) -> bool:
			return enemy.phase != EnemyRobot.Phase.WAITING)
		most_at_once = maxi(most_at_once, attacking.size())
		for enemy: EnemyRobot in attacking:
			attacked_by[enemy.enemy_type.id] = true
	_expect(attacked_by.size() == 3 and most_at_once == 1,
		"all three attack in turn, never two at once (%d types in %.1f s%s, at most %d at once)" % [
			attacked_by.size(), ticks / 60.0,
			"" if arena.player.alive else ", when the player, standing still, was destroyed", most_at_once])
	_expect(arena.dummy.shots_fired == 0, "with enemies in the arena the dummy stands as a target and does not fire")
	arena.free()


## One enemy alone attacks the player standing still: its telegraph shows for
## its whole time, its aim stops in the lock, and its shots form its pattern.
func _check_an_attack(id: StringName) -> void:
	var arena := await _arena()
	var enemy := arena.keep_only_enemy(id)
	arena.stage_enemy(enemy)
	var type := enemy.enemy_type
	var view: TelegraphView = enemy.get_node("Telegraph")
	var shots: Array[Dictionary] = []
	enemy.shot_fired.connect(func(_e: EnemyRobot, weapon: RobotModule, velocity: Vector3) -> void:
		shots.append({"tick": Engine.get_physics_frames(), "weapon": weapon, "velocity": velocity}))
	var hits := [0]
	enemy.projectiles.hit.connect(func(collider: Object, _at: Vector3, _n: Vector3, _v: Vector3) -> void:
		if collider == arena.player:
			hits[0] += 1)
	var telegraph_ticks := 0
	var ticks_without_marks := 0
	var lock_aims := {}
	var still_in_lock := true
	var start_position := Vector3.ZERO
	var ring_yaws := {}
	var ticks := 0
	while enemy.attacks_made == 0 and ticks < ATTACK_LIMIT * 60:
		await physics_frame
		ticks += 1
		if enemy.phase != EnemyRobot.Phase.TELEGRAPH:
			continue
		if telegraph_ticks == 0:
			start_position = enemy.global_position
		telegraph_ticks += 1
		view._process(0.0)
		if view.shown_marks() != enemy.attack_weapons().size() or view.shown_marks() == 0:
			ticks_without_marks += 1
		if enemy.is_locked():
			lock_aims[enemy.aim_point.snapped(Vector3.ONE * 0.001)] = true
			for joint in enemy.get_joints():
				ring_yaws[snappedf(joint.yaw, 0.0001)] = true
	await _physics_frames(40)
	var weapons := enemy.get_weapons()
	_expect(enemy.attacks_made == 1 and telegraph_ticks >= int(type.telegraph_seconds * 60) - 1 and ticks_without_marks == 0,
		"%s: its telegraph shows a mark at each of its %d weapons for all %.2f s before it fires" % [
			id, weapons.size(), telegraph_ticks / 60.0])
	_expect(enemy.unannounced_shots == 0 and enemy.shortest_warning >= type.telegraph_seconds - TICK,
		"%s: no shot leaves before its telegraph is over (the first after %.2f s)" % [id, enemy.shortest_warning])
	_expect(lock_aims.size() == 1, "%s: its aim stays put in the last %.1f s" % [id, type.lock_seconds])
	match id:
		&"gunner":
			var by_tick := _group_by_tick(shots)
			var first: int = by_tick.keys()[0]
			var last: int = by_tick.keys()[-1]
			var spacing := (last - first) / 60.0 / maxi(by_tick.size() - 1, 1)
			_expect(shots.size() == 3 * weapons.size() and by_tick.size() == 3
				and absf(spacing - type.shot_spacing) <= TICK
				and by_tick.values().all(func(group: Array) -> bool: return group.size() == weapons.size()),
				"gunner: a burst of 3 rounds from each cannon, %.2f s apart" % spacing)
		&"walker":
			var widest := 0.0
			for weapon in weapons:
				var mine := shots.filter(func(shot: Dictionary) -> bool: return shot["weapon"] == weapon)
				for a: Dictionary in mine:
					for b: Dictionary in mine:
						var flat_a := Vector2((a["velocity"] as Vector3).x, (a["velocity"] as Vector3).z)
						var flat_b := Vector2((b["velocity"] as Vector3).x, (b["velocity"] as Vector3).z)
						widest = maxf(widest, rad_to_deg(absf(flat_a.angle_to(flat_b))))
			_expect(shots.size() == 3 * weapons.size() and _group_by_tick(shots).size() == 1
				and absf(widest - type.spread_degrees) < 1.0,
				"walker: a fan of 3 shots from each cannon at once, %.0f degrees wide" % widest)
		&"siege_tank":
			_expect(shots.size() == 1 and (shots[0]["weapon"] as RobotModule).type.id == &"heavy_cannon"
				and enemy.projectiles.radius > 0.2,
				"siege tank: one heavy shell, of %.0f damage, larger than the other shots" % (
					(shots[0]["weapon"] as RobotModule).type.damage if shots.size() > 0 else 0.0))
			_expect(start_position.distance_to(enemy.global_position) < 0.05 and ring_yaws.size() == 1,
				"siege tank: it stops and its turret holds still while it telegraphs")
	_expect(hits[0] > 0, "%s: a player who stands still is hit (%d of %d shots)" % [id, hits[0], shots.size()])
	arena.free()


func _check_attacks_from_out_of_view_are_marked() -> void:
	var arena := await _arena()
	var enemy := arena.keep_only_enemy(&"gunner")
	arena.stage_enemy(enemy, true)
	arena.camera_rig.yaw = 0.0
	await _physics_frames(5)
	var before := _marker_for(arena, enemy)
	var during := {}
	var ticks := 0
	while not enemy.is_telegraphing() and ticks < ATTACK_LIMIT * 60:
		await physics_frame
		ticks += 1
	await _physics_frames(int(enemy.enemy_type.telegraph_seconds * 30))
	during = _marker_for(arena, enemy)
	_expect(not before.is_empty() and not before["threat"] and (before["direction"] as Vector2).y > 0.95,
		"an enemy behind the camera gets a small marker pointing straight down, behind")
	_expect(not during.is_empty() and during["threat"] and (during["progress"] as float) > 0.3,
		"while it telegraphs, its marker is a threat that fills as the attack nears")
	arena.stage_enemy(enemy)
	await _physics_frames(5)
	_expect(_marker_for(arena, enemy).is_empty(), "an enemy in view gets no marker")
	arena.free()


## A legless target-dummy enemy cannot turn, so each of its four cannons covers
## its own side.
func _check_a_lost_weapon_leaves_its_arc() -> void:
	var arena := await _arena()
	for enemy in arena.enemies:
		enemy.free()
	arena.enemies.clear()
	var type: EnemyType = load("res://tests/fixtures/prototypes/enemies/gunner.tres").duplicate()
	type.design = load(DUMMY_DESIGN)
	type.strafe_seconds = 0.0
	var turret := EnemyRobot.new()
	turret.enemy_type = type
	turret.projectiles = arena.enemy_projectiles
	turret.target = arena.player
	turret.position = Vector3(-12.0, 0.05, 20.0)
	arena.add_child(turret)
	for leg in turret.get_modules().filter(func(m: RobotModule) -> bool: return m.type.is_locomotion()):
		turret.destroy_module(leg)
	await _physics_frames(30)
	var east: RobotModule = turret.get_weapons().filter(func(w: RobotModule) -> bool: return w.facing == Vector3i(1, 0, 0))[0]
	# The player stands straight east of it.
	arena.teleport_player(turret.global_position + Vector3(12.0, 0.0, 0.0), 0.0)
	turret.attack_after(0.1)
	var weapons_used := await _next_attack_weapons(turret)
	_expect(weapons_used == [east], "it attacks a target to the east with its east cannon only")
	turret.destroy_module(east)
	turret.attack_after(0.1)
	var shots_before := turret.shots_fired
	var telegraphed := await _telegraphs_within(turret, 3.0)
	_expect(not telegraphed and turret.shots_fired == shots_before,
		"with that cannon gone, it neither telegraphs nor fires to the east")
	arena.teleport_player(turret.global_position + Vector3(0.0, 0.0, -12.0), 0.0)
	weapons_used = await _next_attack_weapons(turret)
	_expect(weapons_used.size() == 1 and weapons_used[0].facing == Vector3i(0, 0, -1),
		"it still attacks to the north, with its north cannon")
	arena.free()


func _check_an_enemy_without_weapons_charges() -> void:
	var arena := await _arena()
	var enemy := arena.keep_only_enemy(&"gunner")
	arena.stage_enemy(enemy)
	for weapon in enemy.get_weapons():
		enemy.destroy_module(weapon)
	var ticks := 0
	while enemy.ram.charges_made == 0 and ticks < ATTACK_LIMIT * 60:
		await physics_frame
		ticks += 1
	_expect(enemy.alive and enemy.shots_fired == 0 and enemy.ram.charges_made > 0,
		"a gunner, on legs, that lost both cannons fires no more and charges the player (after %.1f s)" % (ticks / 60.0))
	arena.free()


## The siege tank holds its ground at its range until its patience is over, so
## only the pillar decides till then. After that it goes round the pillar
## (test_enemy_firing_spot.gd) and may attack once it has a line.
func _check_attacks_need_a_clear_line() -> void:
	var arena := await _arena()
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(Vector3(6.0, 0.05, 8.0), PI)
	tank.global_position = Vector3(6.0, 0.05, -14.0)
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	var blocked := await _telegraphs_within(tank, EnemyRobot.PATIENCE)
	_expect(not blocked and tank.shots_fired == 0, "it does not attack through the pillar")
	var attacks := await _telegraphs_within(tank, WAY_ROUND_LIMIT)
	_expect(attacks and tank._clear_line(), "it goes round the pillar and attacks, with a clear line")
	tank.global_position = Vector3(6.0, 0.05, -14.0)
	tank.attack_after(0.1)
	arena.teleport_player(Vector3(14.0, 0.05, 8.0), PI)
	var clear := await _telegraphs_within(tank, 4.0)
	_expect(clear, "it attacks once the player steps out from behind it")
	arena.free()


## The gunner's burst against a player standing still, then against one who
## steps sideways the moment the aim locks.
func _check_a_dodge_after_the_lock_avoids_the_shots() -> void:
	var standing := await _gunner_hits(false)
	var dodging := await _gunner_hits(true)
	_expect(standing >= 3 and dodging < standing,
		"stepping sideways when the gunner's aim locks avoids its burst: %d hits standing, %d dodging" % [standing, dodging])


func _gunner_hits(dodge: bool) -> int:
	var arena := await _arena()
	var enemy := arena.keep_only_enemy(&"gunner")
	arena.stage_enemy(enemy)
	var hits := [0]
	enemy.projectiles.hit.connect(func(collider: Object, _at: Vector3, _n: Vector3, _v: Vector3) -> void:
		if collider == arena.player:
			hits[0] += 1)
	var ticks := 0
	while enemy.attacks_made == 0 and ticks < ATTACK_LIMIT * 60:
		if dodge and enemy.is_telegraphing() and enemy.is_locked():
			Input.action_press(InputActions.MOVE_RIGHT)
		await physics_frame
		ticks += 1
	await _physics_frames(40)
	Input.action_release(InputActions.MOVE_RIGHT)
	arena.free()
	return hits[0]


## The arena with enemies; the dummy is silenced as well, unless asked not to,
## so a check can see what the arena itself does with it.
func _arena(silence_dummy := true) -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	if silence_dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


func _marker_for(arena: Arena, enemy: EnemyRobot) -> Dictionary:
	for marker in arena.threat_indicator.get_markers():
		if marker["enemy"] == enemy:
			return marker
	return {}


## The weapons of the enemy's next telegraph, or none within the limit.
func _next_attack_weapons(enemy: EnemyRobot) -> Array[RobotModule]:
	if await _telegraphs_within(enemy, ATTACK_LIMIT):
		return enemy.attack_weapons()
	return []


func _telegraphs_within(enemy: EnemyRobot, seconds: float) -> bool:
	var ticks := 0
	while ticks < seconds * 60:
		await physics_frame
		ticks += 1
		if enemy.is_telegraphing():
			return true
	return false


static func _group_by_tick(shots: Array[Dictionary]) -> Dictionary:
	var by_tick := {}
	for shot in shots:
		if not by_tick.has(shot["tick"]):
			by_tick[shot["tick"]] = []
		by_tick[shot["tick"]].append(shot)
	return by_tick


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
