class_name AutoplayVehicles
extends Autoplay

## A scripted session for stage 2c, through the same input actions a player
## uses: it drives the tank and fires its turret at the dummy, presses 2 and
## walks the strider while its torso aims, then presses 1 to go back to the
## starter. It logs what happens and saves captures. Started by DevRunOptions
## with --autoplay=<folder> --autoplay-session=vehicles --design=3, in the M1
## arena (res://scenes/arena.tscn), which has the dummy and all four keys.

## Which part of the session the reloaded arena runs next.
static var _part := 0


func _ready() -> void:
	_started_usec = Time.get_ticks_usec()
	match _part:
		0:
			_drive_tank.call_deferred()
		1:
			_walk_strider.call_deferred()
		_:
			_back_to_starter.call_deferred()


func _drive_tank() -> void:
	var tank := arena.player
	_log("tank: %s | %s" % [tank.get_status_text(), _dummy_text()])
	await _ticks(30)
	await _capture("tank-start")

	# 1. A turns the hull left on the spot.
	var start := tank.global_position
	var start_yaw := tank.rotation.y
	Input.action_press(InputActions.MOVE_LEFT)
	await _ticks(60)
	Input.action_release(InputActions.MOVE_LEFT)
	_log("1 s of A: hull turned %+.0f degrees, moved %.2f m" % [
		rad_to_deg(angle_difference(start_yaw, tank.rotation.y)), _flat(tank.global_position - start).length()])

	# 2. W drives along the hull, wherever the camera looks.
	start = tank.global_position
	var hull_forward := -tank.global_basis.z
	arena.camera_rig.yaw += deg_to_rad(60.0)
	Input.action_press(InputActions.MOVE_FORWARD)
	await _ticks(90)
	var speed := _flat(tank.velocity).length()
	Input.action_release(InputActions.MOVE_FORWARD)
	var moved := _flat(tank.global_position - start)
	_log("1.5 s of W with the camera turned away: moved %.1f m, %.0f%% of it along the hull, at %.1f m/s" % [
		moved.length(), moved.normalized().dot(_flat(hull_forward).normalized()) * 100.0, speed])
	await _capture("tank-driven")

	# 3. Aim at the dummy and hold fire: the turret turns, the heavy cannon fires.
	var ring := tank.get_joints()[0]
	var shots_before := tank.shots_fired
	Input.action_press(InputActions.FIRE)
	for i in 480:
		_aim_at_dummy()
		await _ticks(1)
		if i == 90:
			_log("turret %+.0f degrees from the hull, the hull at %.0f degrees from the view" % [
				rad_to_deg(ring.yaw), rad_to_deg(angle_difference(arena.camera_rig.yaw, tank.rotation.y))])
			await _capture("tank-turret")
	Input.action_release(InputActions.FIRE)
	_log("8 s of fire at the dummy: %d heavy shells | %s" % [tank.shots_fired - shots_before, _dummy_text()])
	await _capture("tank-fired")
	_choose(1)


func _walk_strider() -> void:
	var strider := arena.player
	var waist := strider.get_joints()[0]
	_log("strider: %s | %s" % [strider.get_status_text(), _dummy_text()])
	await _ticks(30)
	await _capture("strider-start")

	# 1. Walk right while aiming at the dummy: the legs face the walk, the torso aims.
	Input.action_press(InputActions.MOVE_RIGHT)
	for i in 120:
		_aim_at_dummy()
		await _ticks(1)
	Input.action_release(InputActions.MOVE_RIGHT)
	_log("2 s walking right, aiming at the dummy: legs %.0f degrees from the view, torso %+.0f from the legs" % [
		rad_to_deg(angle_difference(arena.camera_rig.yaw, strider.rotation.y)), rad_to_deg(waist.yaw)])
	await _capture("strider-walking")

	# 2. Walk back while firing.
	var shots_before := strider.shots_fired
	Input.action_press(InputActions.MOVE_BACK)
	Input.action_press(InputActions.FIRE)
	for i in 120:
		_aim_at_dummy()
		await _ticks(1)
	var back_speed := _flat(strider.velocity).length()
	Input.action_release(InputActions.FIRE)
	Input.action_release(InputActions.MOVE_BACK)
	_log("2 s walking back and firing: %d shots, legs %.0f degrees from the view at %.1f m/s | %s" % [
		strider.shots_fired - shots_before, rad_to_deg(angle_difference(arena.camera_rig.yaw, strider.rotation.y)),
		back_speed, _dummy_text()])
	await _capture("strider-firing")

	# 3. Stand in the dummy's fire without shooting back.
	for i in 600:
		_aim_at_dummy()
		await _ticks(1)
	_log("10 s in the dummy's fire: %s" % strider.get_status_text())
	await _capture("strider-hit")
	_choose(0)


func _back_to_starter() -> void:
	await _ticks(30)
	_log("after pressing 1: %s" % arena.player.get_status_text())
	await _capture("starter-again")
	_log("autoplay finished")
	get_tree().quit(0)


## Presses the key for a design (0 for key 1), as the player would; the arena
## restarts and runs the next part.
func _choose(design: int) -> void:
	_part += 1
	_log("pressing %d" % (design + 1))
	var press := InputEventAction.new()
	press.action = InputActions.CHOOSE_DESIGN[design]
	press.pressed = true
	Input.parse_input_event(press)


func _aim_at_dummy() -> void:
	if arena.dummy and arena.dummy.alive:
		_aim_at(_dummy_point(Vector3i(0, 1, 0)))


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
