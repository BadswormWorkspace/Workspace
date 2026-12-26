class_name Autoplay
extends Node

## A scripted play session in the real game, driven through the same input
## actions a player uses: it aims by turning the camera, moves with the movement
## actions and holds the fire action. It logs what happens and saves native
## captures at each step, then presses R and checks the restarted arena.
## Started by DevRunOptions with --autoplay=<folder>. It plays against the dummy,
## so it runs in the M1 arena (res://scenes/arena.tscn).

## Set before the restart, so the reloaded arena runs the after-restart check.
static var _restart_requested := false

var arena: Arena
var capture_dir := ""

var _started_usec := 0
var _watched_dummy: DummyRobot
var _step := 0


func _ready() -> void:
	_started_usec = Time.get_ticks_usec()
	if _restart_requested:
		_after_restart.call_deferred()
	else:
		_session.call_deferred()


func _physics_process(_delta: float) -> void:
	if arena.dummy != _watched_dummy and arena.dummy:
		_watch_dummy(arena.dummy)


func _session() -> void:
	_log("start: %s | %s" % [arena.player.get_status_text(), _dummy_text()])
	arena.player.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		_log("player %s at %s is now %s | %s" % [
			module.type.id, module.origin, _state_name(state), arena.player.get_status_text()]))
	await _ticks(30)
	await _capture("start")

	# 1. Drive towards the dummy, aiming at its core, until about 11 m away.
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in 360:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
		if arena.player.global_position.distance_to(arena.dummy.global_position) < 11.0:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	_log("approach done at %.1f m from the dummy" % arena.player.global_position.distance_to(arena.dummy.global_position))
	await _ticks(20)

	# 2. Shoot the dummy's armour plate until it is no longer intact.
	await _shoot_module(Vector3i(0, 4, 0), 300, RobotModule.State.WORKING)
	await _ticks(20)
	await _capture("armor-working")

	# 3. Shoot off the left cannon by destroying the rail that holds it.
	await _shoot_module(Vector3i(-2, 2, 0), 600)
	await _ticks(40)
	await _capture("left-cannon-off")

	# 4. Shoot off the front cannon.
	await _shoot_module(Vector3i(0, 2, -2), 300)
	await _ticks(20)
	await _capture("front-cannon-off")

	# 5. Stand in front of the dummy without firing: no cannon covers the front.
	var shots_before := arena.dummy.shots_fired
	for i in 240:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
	_log("4 s in front of the dummy with its front cannon gone: %d dummy shots" % (arena.dummy.shots_fired - shots_before))

	# 6. Circle to the dummy's right side, aiming at it, without firing.
	shots_before = arena.dummy.shots_fired
	Input.action_press(InputActions.MOVE_LEFT)
	for i in 300:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
		if i == 150:
			await _capture("circling")
	Input.action_release(InputActions.MOVE_LEFT)
	_log("5 s circling to its side: %d dummy shots, player at %.0f degrees from its front" % [
		arena.dummy.shots_fired - shots_before, _angle_from_dummy_front()])

	# 7. Destroy the core, through whatever modules are in the way.
	var old_dummy := arena.dummy
	await _shoot_module(Vector3i(0, 2, 0), 900)
	await _ticks(30)
	await _capture("dummy-destroyed")
	_log("dummy alive after core fire: %s" % old_dummy.alive)

	# 8. Wait for the new dummy.
	for i in 240:
		await _ticks(1)
		if arena.dummy != old_dummy:
			break
	await _ticks(20)
	_log("new dummy: %s | %s" % [arena.dummy != old_dummy, _dummy_text()])
	await _capture("respawn")

	# 9. Stand in its fire without shooting back.
	var modules_before := arena.player.get_modules().size()
	for i in 900:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
		if arena.player.get_modules().size() <= modules_before - 2 or not arena.player.alive:
			break
	_log("after standing in its fire: %d of %d modules left | %s" % [
		arena.player.get_modules().size(), modules_before, arena.player.get_status_text()])
	await _capture("player-hit")

	# 10. Press R, as the player would.
	_log("pressing R")
	_restart_requested = true
	var press := InputEventAction.new()
	press.action = InputActions.RESTART
	press.pressed = true
	Input.parse_input_event(press)


func _after_restart() -> void:
	await _ticks(30)
	var player_full := arena.player.get_modules().size() == arena.player.design.modules.size()
	_log("after restart: player %s, dummy %s | %s | %s" % [
		"complete" if player_full else "NOT complete",
		"present" if arena.dummy and arena.dummy.alive else "missing",
		arena.player.get_status_text(), _dummy_text()])
	await _capture("after-restart")
	_log("autoplay finished")
	get_tree().quit(0)


## Holds fire at a dummy module, aiming at its standing cubes in turn, until
## it reaches a state (destroyed by default) or the time runs out.
func _shoot_module(cell: Vector3i, max_ticks: int, until := RobotModule.State.DESTROYED) -> void:
	var dummy := arena.dummy
	var module := dummy.find_module_at(cell)
	if module == null:
		_log("no module at %s to shoot" % cell)
		return
	var shots_before := arena.player.shots_fired
	var ticks := 0
	Input.action_press(InputActions.FIRE)
	while ticks < max_ticks and dummy.alive and _shot_on(dummy, module, until):
		_aim_at(dummy.to_global(RobotModule.cell_center(module.cubes[0].cell)))
		await _ticks(1)
		ticks += 1
	Input.action_release(InputActions.FIRE)
	var done := not dummy.alive or not _shot_on(dummy, module, until)
	_log("shooting %s at %s until %s: %s after %.1f s and %d player shots, %d of %d cubes left" % [
		module.type.id, cell, _state_name(until), "done" if done else "NOT REACHED", ticks / 60.0,
		arena.player.shots_fired - shots_before, module.cubes.size(), module.footprint.size()])


## True while a module still has to be shot to reach a state.
func _shot_on(dummy: DummyRobot, module: RobotModule, until: RobotModule.State) -> bool:
	return dummy.get_modules().has(module) and module.state() < until and not module.cubes.is_empty()


static func _state_name(state: RobotModule.State) -> String:
	return RobotModule.State.keys()[state].to_lower()


## Turns the camera a step towards putting the crosshair on a world point.
func _aim_at(point: Vector3) -> void:
	var rig := arena.camera_rig
	var camera := rig.camera
	var want := camera.global_position.direction_to(point)
	var have := -camera.global_basis.z
	var yaw_error := wrapf(atan2(-want.x, -want.z) - atan2(-have.x, -have.z), -PI, PI)
	var pitch_error := asin(clampf(want.y, -1.0, 1.0)) - asin(clampf(have.y, -1.0, 1.0))
	rig.yaw += yaw_error * 0.4
	rig.pitch = clampf(rig.pitch + pitch_error * 0.4,
		deg_to_rad(rig.min_pitch_degrees), deg_to_rad(rig.max_pitch_degrees))


## The middle of the dummy's 1 m block at a cell of the 1 m grid, which is
## where its modules were drawn.
func _dummy_point(cell: Vector3i) -> Vector3:
	return arena.dummy.to_global(Vector3(cell) + Vector3(0.0, 0.5, 0.0))


func _angle_from_dummy_front() -> float:
	var front := -arena.dummy.global_basis.z
	var to_player := arena.player.global_position - arena.dummy.global_position
	return rad_to_deg(Vector2(front.x, front.z).angle_to(Vector2(to_player.x, to_player.z)))


func _watch_dummy(dummy: DummyRobot) -> void:
	_watched_dummy = dummy
	dummy.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		_log("dummy %s at %s is now %s (%d of %d cubes)" % [
			module.type.id, module.origin, _state_name(state), module.cubes.size(), module.footprint.size()]))
	dummy.modules_detached.connect(func(_debris: Debris, modules: Array[RobotModule]) -> void:
		var names := modules.map(func(m: RobotModule) -> String: return "%s at %s" % [m.type.id, m.origin])
		_log("dummy modules came off: %s" % [names]))
	dummy.destroyed.connect(func() -> void: _log("dummy destroyed"))


func _dummy_text() -> String:
	if arena.dummy == null or not arena.dummy.alive:
		return "dummy destroyed"
	return "dummy %d modules, %d weapons" % [arena.dummy.get_modules().size(), arena.dummy.get_weapons().size()]


func _capture(label: String) -> void:
	_step += 1
	await RenderingServer.frame_post_draw
	var path := capture_dir.path_join("%02d-%s.png" % [_step, label])
	var error := get_viewport().get_texture().get_image().save_png(path)
	_log("capture %s: %s" % [path.get_file(), "saved" if error == OK else "error %d" % error])


func _log(message: String) -> void:
	print("[%6.2f s] %s" % [(Time.get_ticks_usec() - _started_usec) / 1e6, message])


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
