class_name AutoplayEnemies
extends Autoplay

## A scripted session for stage 4, through the same input actions a player
## uses. The starter lets the enemies come and fights them one at a time,
## nearest first, logging every attack: how long it was announced, whether its
## attacker was in view or marked on the ring round the crosshair, and how many
## of its shots hit. It dodges as a player would: when an aim locks, it steps
## sideways, the other way each time. It keeps on until it loses or the time
## runs out, presses R and checks the restarted arena has its enemies again.
## Started by DevRunOptions with --autoplay=<folder> --autoplay-session=enemies.

## Seconds it waits, firing at nothing, before it fights back.
const WATCH_SECONDS := 6.0
## Seconds it fights before it gives up and presses R.
const FIGHT_SECONDS := 60.0
## Seconds of each sideways step.
const DODGE_SECONDS := 0.6

var _shots_by_type := {}
var _attacks_by_type := {}
var _captured_types := {}
var _hits_by_type := {}
var _destroyed := 0
var _dodge_ticks := 0
var _dodge_right := true
var _was_locked := {}


func _ready() -> void:
	_started_usec = Time.get_ticks_usec()
	if _restart_requested:
		_after_restart.call_deferred()
	else:
		_session.call_deferred()


func _session() -> void:
	_log("start: %s | %s" % [arena.player.get_status_text(), _enemies_text()])
	for enemy in arena.enemies:
		_watch_enemy(enemy)
	arena.player.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		_log("player %s at %s is now %s" % [module.type.id, module.origin, _state_name(state)]))
	for id: StringName in arena.enemy_projectiles_by_type:
		var system: ProjectileSystem = arena.enemy_projectiles_by_type[id]
		system.hit.connect(func(collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3) -> void:
			if collider == arena.player:
				_hits_by_type[id] = _hits_by_type.get(id, 0) + 1)
	await _ticks(30)
	await _capture("start")

	# 1. Let the enemies come and attack, dodging but not firing back.
	var ticks := 0
	while ticks < WATCH_SECONDS * 60.0 and arena.player.alive:
		_dodge()
		await _ticks(1)
		ticks += 1
	_log("after %.0f s: %s | %s" % [ticks / 60.0, arena.player.get_status_text(), _enemies_text()])

	# 2. Fight the nearest enemy until it falls, then the next.
	var started := ticks
	var seen := arena.enemies.duplicate()
	Input.action_press(InputActions.FIRE)
	while arena.player.alive and ticks - started < FIGHT_SECONDS * 60.0:
		for enemy in arena.enemies:
			if enemy and not seen.has(enemy):
				seen.append(enemy)
				_watch_enemy(enemy)
				_log("a new %s came in at %s" % [enemy.enemy_type.display_name, _flat_text(enemy.global_position)])
		var target := _nearest_enemy()
		if target:
			_aim_at(target.get_core_global())
		_dodge()
		await _ticks(1)
		ticks += 1
	Input.action_release(InputActions.FIRE)
	Input.action_release(InputActions.MOVE_LEFT)
	Input.action_release(InputActions.MOVE_RIGHT)
	_log("fight over after %.0f s: player %s, %d enemies destroyed | %s | %s" % [
		(ticks - started) / 60.0, "alive" if arena.player.alive else "destroyed", _destroyed,
		arena.player.get_status_text(), _enemies_text()])
	for id: StringName in _attacks_by_type:
		_log("%s: %d attacks, %d shots, %d hits" % [id, _attacks_by_type[id], _shots_by_type.get(id, 0), _hits_by_type.get(id, 0)])
	await _capture("fight-over")

	# 3. Press R, as the player would, once the loss pause is over.
	await _ticks(30)
	_log("pressing R")
	_restart_requested = true
	var press := InputEventAction.new()
	press.action = InputActions.RESTART
	press.pressed = true
	Input.parse_input_event(press)


func _after_restart() -> void:
	await _ticks(30)
	var player_full := arena.player.get_modules().size() == arena.player.design.modules.size()
	_log("after restart: player %s | %s" % ["complete" if player_full else "NOT complete", _enemies_text()])
	await _capture("after-restart")
	_log("autoplay finished")
	get_tree().quit(0)


## Steps sideways for a moment each time an enemy's aim locks.
func _dodge() -> void:
	for enemy in arena.get_enemies():
		var locked := enemy.is_telegraphing() and enemy.is_locked()
		if locked and not _was_locked.get(enemy, false):
			_dodge_ticks = int(DODGE_SECONDS * 60.0)
			_dodge_right = not _dodge_right
		_was_locked[enemy] = locked
	var right := _dodge_ticks > 0 and _dodge_right
	var left := _dodge_ticks > 0 and not _dodge_right
	if right:
		Input.action_press(InputActions.MOVE_RIGHT)
	else:
		Input.action_release(InputActions.MOVE_RIGHT)
	if left:
		Input.action_press(InputActions.MOVE_LEFT)
	else:
		Input.action_release(InputActions.MOVE_LEFT)
	_dodge_ticks = maxi(_dodge_ticks - 1, 0)


func _watch_enemy(enemy: EnemyRobot) -> void:
	var id := enemy.enemy_type.id
	enemy.attack_started.connect(func(_e: EnemyRobot) -> void:
		_attacks_by_type[id] = _attacks_by_type.get(id, 0) + 1
		_log("%s telegraphs at %.1f m, %s, with %d weapons" % [
			enemy.enemy_type.display_name, enemy.global_position.distance_to(arena.player.global_position),
			_where(enemy), enemy.attack_weapons().size()])
		if not _captured_types.has(id):
			_captured_types[id] = true
			_capture_when_locked(enemy))
	enemy.shot_fired.connect(func(_e: EnemyRobot, _weapon: RobotModule, _velocity: Vector3) -> void:
		_shots_by_type[id] = _shots_by_type.get(id, 0) + 1)
	enemy.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		if state == RobotModule.State.DESTROYED:
			_log("%s lost its %s" % [enemy.enemy_type.display_name, module.type.id]))
	enemy.destroyed.connect(func() -> void:
		_destroyed += 1
		_log("%s destroyed (%d shots fired, shortest warning %.2f s, unannounced %d)" % [
			enemy.enemy_type.display_name, enemy.shots_fired, enemy.shortest_warning, enemy.unannounced_shots]))


func _capture_when_locked(enemy: EnemyRobot) -> void:
	while is_instance_valid(enemy) and enemy.is_telegraphing() and not enemy.is_locked():
		await _ticks(1)
	if is_instance_valid(enemy) and enemy.is_telegraphing():
		await _capture("telegraph-%s" % enemy.enemy_type.id)


## "in view" or the side of the crosshair its marker points to.
func _where(enemy: EnemyRobot) -> String:
	for marker in arena.threat_indicator.get_markers():
		if marker["enemy"] == enemy:
			var direction: Vector2 = marker["direction"]
			return "out of view, marked at %.0f degrees from ahead" % rad_to_deg(atan2(direction.x, -direction.y))
	return "in view"


func _nearest_enemy() -> EnemyRobot:
	var best: EnemyRobot
	var best_distance := INF
	for enemy in arena.get_enemies():
		var distance := enemy.global_position.distance_to(arena.player.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _enemies_text() -> String:
	var parts: Array[String] = []
	for enemy in arena.enemies:
		if enemy and is_instance_valid(enemy) and enemy.alive:
			parts.append("%s %d modules at %.0f m" % [enemy.enemy_type.display_name, enemy.get_modules().size(),
				enemy.global_position.distance_to(arena.player.global_position)])
	return "enemies: %s" % (", ".join(parts) if not parts.is_empty() else "none")


static func _flat_text(at: Vector3) -> String:
	return "(%.0f, %.0f)" % [at.x, at.z]
