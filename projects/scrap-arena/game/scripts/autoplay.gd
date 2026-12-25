class_name Autoplay
extends Node

## A scripted play session in the real game, driven through the same input
## actions a player uses: it aims by turning the camera, moves with the movement
## actions and holds the fire action. It logs what happens and saves native
## captures at each step, then presses R and checks the restarted arena.
## Started by DevRunOptions with --autoplay=<folder>.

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
	arena.player.block_destroyed.connect(func(block: RobotBlock) -> void:
		_log("player lost %s at %s | %s" % [block.type.id, block.cell, arena.player.get_status_text()]))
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

	# 2. Shoot off the dummy's left arm through its link block.
	await _shoot_block(Vector3i(-1, 1, 0), 300)
	await _ticks(40)
	await _capture("left-arm-off")

	# 3. Shoot off the front cannon.
	await _shoot_block(Vector3i(0, 1, -1), 300)
	await _ticks(20)
	await _capture("front-cannon-off")

	# 4. Stand in front of the dummy without firing: no cannon covers the front.
	var shots_before := arena.dummy.shots_fired
	for i in 240:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
	_log("4 s in front of the dummy with its front cannon gone: %d dummy shots" % (arena.dummy.shots_fired - shots_before))

	# 5. Circle to the dummy's right side, aiming at it, without firing.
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

	# 6. Destroy the core, through whatever blocks are in the way.
	var old_dummy := arena.dummy
	await _shoot_block(Vector3i(0, 1, 0), 600)
	await _ticks(30)
	await _capture("dummy-destroyed")
	_log("dummy alive after core fire: %s" % old_dummy.alive)

	# 7. Wait for the new dummy.
	for i in 240:
		await _ticks(1)
		if arena.dummy != old_dummy:
			break
	await _ticks(20)
	_log("new dummy: %s | %s" % [arena.dummy != old_dummy, _dummy_text()])
	await _capture("respawn")

	# 8. Stand in its fire without shooting back.
	var blocks_before := arena.player.get_blocks().size()
	for i in 600:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))
		await _ticks(1)
		if arena.player.get_blocks().size() <= blocks_before - 2 or not arena.player.alive:
			break
	_log("after standing in its fire: %d of %d blocks left | %s" % [
		arena.player.get_blocks().size(), blocks_before, arena.player.get_status_text()])
	await _capture("player-hit")

	# 9. Press R, as the player would.
	_log("pressing R")
	_restart_requested = true
	var press := InputEventAction.new()
	press.action = InputActions.RESTART
	press.pressed = true
	Input.parse_input_event(press)


func _after_restart() -> void:
	await _ticks(30)
	var player_full := arena.player.get_blocks().size() == arena.player.design.blocks.size()
	_log("after restart: player %s, dummy %s | %s | %s" % [
		"complete" if player_full else "NOT complete",
		"present" if arena.dummy and arena.dummy.alive else "missing",
		arena.player.get_status_text(), _dummy_text()])
	await _capture("after-restart")
	_log("autoplay finished")
	get_tree().quit(0)


## Holds fire at a dummy block until it is destroyed or the time runs out.
func _shoot_block(cell: Vector3i, max_ticks: int) -> void:
	var dummy := arena.dummy
	var block := dummy.find_block_at(cell)
	if block == null:
		_log("no block at %s to shoot" % cell)
		return
	var shots_before := arena.player.shots_fired
	var ticks := 0
	Input.action_press(InputActions.FIRE)
	while ticks < max_ticks and dummy.alive and dummy.get_blocks().has(block):
		_aim_at(dummy.to_global(block.center_local()))
		await _ticks(1)
		ticks += 1
	Input.action_release(InputActions.FIRE)
	var gone := not dummy.alive or not dummy.get_blocks().has(block)
	_log("shooting %s at %s: %s after %.1f s and %d player shots" % [
		block.type.id, cell, "destroyed" if gone else "STILL THERE", ticks / 60.0, arena.player.shots_fired - shots_before])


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


func _dummy_point(cell: Vector3i) -> Vector3:
	return arena.dummy.to_global(Vector3(cell) + Vector3(0.0, 0.5, 0.0))


func _angle_from_dummy_front() -> float:
	var front := -arena.dummy.global_basis.z
	var to_player := arena.player.global_position - arena.dummy.global_position
	return rad_to_deg(Vector2(front.x, front.z).angle_to(Vector2(to_player.x, to_player.z)))


func _watch_dummy(dummy: DummyRobot) -> void:
	_watched_dummy = dummy
	dummy.block_destroyed.connect(func(block: RobotBlock) -> void:
		_log("dummy lost %s at %s" % [block.type.id, block.cell]))
	dummy.blocks_detached.connect(func(_debris: Debris, blocks: Array[RobotBlock]) -> void:
		var cells := blocks.map(func(b: RobotBlock) -> Vector3i: return b.cell)
		_log("dummy pieces came off: %s" % [cells]))
	dummy.destroyed.connect(func() -> void: _log("dummy destroyed"))


func _dummy_text() -> String:
	if arena.dummy == null or not arena.dummy.alive:
		return "dummy destroyed"
	return "dummy %d blocks, %d weapons" % [arena.dummy.get_blocks().size(), arena.dummy.get_weapons().size()]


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
