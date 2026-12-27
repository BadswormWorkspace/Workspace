extends SceneTree

## Debug hangar robot controls: a PlayerRobot with RobotControls set is driven,
## aimed and fired by them alone. It reads neither the global Input (the
## editor's orbit camera reads the same WASD actions) nor the camera rig, and
## its own heading is its view. With controls null it is the robot the arena
## has always had: keys and camera rig. The checks run in the district, enemies
## off, on each way of moving (wheels, tracks, legs). Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_controls.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
## A prototype machine (test fixture, see tests/fixtures/prototypes/README.md):
## the walker, a robot on legs.
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
## How long a check drives or fires the robot, in seconds.
const SECONDS := 1.0
## What the vehicle covers from rest along its heading in SECONDS, at least.
const MIN_DISTANCE := 2.0
## How far a robot may be moved by keys it must ignore, in metres, and how far
## its heading may turn, in radians.
const STAY_TOLERANCE := 0.05
const TURN_TOLERANCE := 0.001
## How far a robot driven by keys has to go, in metres, or turn, in radians,
## for a check on keys it ignores to mean something.
const KEYS_MOVE := 0.5
const KEYS_TURN := 0.05
## How far ahead, and to the side, the checks aim, in metres.
const AIM_DISTANCE := 30.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The walker is a test fixture: its module types join the catalog for this run.
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	_check_the_default()
	await _check_controls_move_the_robot()
	await _check_keys_move_it_without_controls()
	await _check_keys_are_ignored()
	await _check_the_view_is_its_heading()
	await _check_a_diagonal_is_no_faster_than_keys()
	await _check_controls_aim_and_fire()
	await _check_fire_without_aiming()
	await _check_keys_and_camera_aim_without_controls()
	_release_keys()
	Arena.player_design_path = STARTER_DESIGN

	print("debug hangar controls: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## A robot has no controls until it is given some, and RobotControls starts
## still: no move, no fire, not aiming.
func _check_the_default() -> void:
	var robot := PlayerRobot.new()
	var controls := RobotControls.new()
	_expect(robot.controls == null and controls.move == Vector2.ZERO and not controls.fire and not controls.aiming
		and controls.aim_point == Vector3.ZERO,
		"a player robot has no controls (%s) and new controls are still: move %s, fire %s, aiming %s, aim point %s" % [
			robot.controls, controls.move, controls.fire, controls.aiming, controls.aim_point])
	robot.free()


## Controls push the robot ahead: move (0, -1), the Input.get_vector forward,
## for a second takes the vehicle more than MIN_DISTANCE along its heading, and
## fires nothing.
func _check_controls_move_the_robot() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var controls := RobotControls.new()
	vehicle.controls = controls
	controls.move = Vector2(0.0, -1.0)
	var shots := vehicle.shots_fired
	var went := await _drive(vehicle, SECONDS)
	controls.move = Vector2.ZERO
	_expect(went["ahead"] > MIN_DISTANCE and absf(went["aside"]) < went["ahead"] * 0.1 and vehicle.shots_fired == shots,
		"with move (0, -1) for %.0f s the vehicle goes %.2f m along its heading (more than %.1f), %.2f m aside, and fires %d shots" % [
			SECONDS, went["ahead"], MIN_DISTANCE, went["aside"], vehicle.shots_fired - shots])
	arena.free()
	await _physics_frames(2)


## Without controls the keys drive it as before: W takes the vehicle the same
## way, and the control run of the next check turns A into a turn.
func _check_keys_move_it_without_controls() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	_expect(vehicle.controls == null, "the arena's player robot has no controls")
	Input.action_press(InputActions.MOVE_FORWARD)
	var went := await _drive(vehicle, SECONDS)
	_release_keys()
	_expect(went["ahead"] > MIN_DISTANCE and absf(went["aside"]) < went["ahead"] * 0.1,
		"with controls null and W held for %.0f s the vehicle goes %.2f m along its heading (more than %.1f), %.2f m aside" % [
			SECONDS, went["ahead"], MIN_DISTANCE, went["aside"]])
	arena.free()
	await _physics_frames(2)


## With controls set and move zero, W and A held do nothing to a robot of each
## kind: it neither goes anywhere nor turns. Without controls the same keys
## move or turn it, so the stillness is the controls' doing. A wheeled robot
## turns only while it moves, hence W with A.
func _check_keys_are_ignored() -> void:
	for path: String in [VEHICLE_DESIGN, TANK_DESIGN, STRIDER_DESIGN]:
		var free := await _keys_effect(path, false)
		var ruled := await _keys_effect(path, true)
		var what: String = free["name"]
		_expect(ruled["moved"] < STAY_TOLERANCE and ruled["turned"] < TURN_TOLERANCE
			and (free["moved"] > KEYS_MOVE or free["turned"] > KEYS_TURN),
			"with W and A held for %.0f s a %s with controls (move zero) stays put (%.3f m, %.5f rad turned) where without them it goes %.2f m and turns %.3f rad" % [
				SECONDS, what, ruled["moved"], ruled["turned"], free["moved"], free["turned"]])


## Holds W and A for SECONDS on a robot of a design, with controls (move zero)
## or without, and answers how far it went, how far it turned (radians), and
## the design's name.
func _keys_effect(path: String, with_controls: bool) -> Dictionary:
	var arena := await _district(path)
	var robot := arena.player
	if with_controls:
		robot.controls = RobotControls.new()
	var start_yaw := robot.rotation.y
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.MOVE_LEFT)
	var went := await _drive(robot, SECONDS)
	_release_keys()
	var result := {"name": robot.design.display_name.to_lower(), "moved": Vector2(went["ahead"], went["aside"]).length(),
		"turned": absf(angle_difference(start_yaw, robot.rotation.y))}
	arena.free()
	await _physics_frames(2)
	return result


## A controlled walker faces and goes where it is heading, whichever way the
## camera looks: with the camera a quarter turn off, move (0, -1) takes it
## along its own heading. Without controls the same walker goes the camera's way.
func _check_the_view_is_its_heading() -> void:
	var arena := await _district(STRIDER_DESIGN)
	var walker := arena.player
	var controls := RobotControls.new()
	walker.controls = controls
	var start_yaw := walker.rotation.y
	arena.camera_rig.yaw = start_yaw + PI * 0.5
	controls.move = Vector2(0.0, -1.0)
	var went := await _drive(walker, SECONDS)
	var turned := absf(angle_difference(start_yaw, walker.rotation.y))
	_expect(went["ahead"] > MIN_DISTANCE * 0.5 and absf(went["aside"]) < went["ahead"] * 0.1 and turned < 0.05,
		"with the camera a quarter turn off and move (0, -1) for %.0f s, a controlled walker goes %.2f m along its heading and %.2f m aside, and turns %.3f rad" % [
			SECONDS, went["ahead"], went["aside"], turned])
	arena.free()
	await _physics_frames(2)

	arena = await _district(STRIDER_DESIGN)
	walker = arena.player
	arena.camera_rig.yaw = walker.rotation.y + PI * 0.5
	Input.action_press(InputActions.MOVE_FORWARD)
	went = await _drive(walker, SECONDS)
	_release_keys()
	_expect(absf(went["aside"]) > went["ahead"] * 2.0 and absf(went["aside"]) > MIN_DISTANCE * 0.5,
		"without controls the same walker, W held, goes the camera's way: %.2f m aside and %.2f m along its start heading" % [
			went["aside"], went["ahead"]])
	arena.free()
	await _physics_frames(2)


## The preview is the game: scripted input gives no more than keys can. A
## diagonal (1, -1), longer than 1, takes a controlled walker no further in a
## second than W and D held together take the same walker, whose keys give a
## vector of length 1. (Under controls a walker on legs faces where it goes and
## its view is its heading, so a strafe curves; the distance is the path it
## walks, not where it ends up.)
func _check_a_diagonal_is_no_faster_than_keys() -> void:
	var arena := await _district(STRIDER_DESIGN)
	var walker := arena.player
	var controls := RobotControls.new()
	walker.controls = controls
	controls.move = Vector2(1.0, -1.0)
	var start_yaw := walker.rotation.y
	var scripted := await _path_length(walker, SECONDS)
	var curved := absf(angle_difference(start_yaw, walker.rotation.y))
	arena.free()
	await _physics_frames(2)

	arena = await _district(STRIDER_DESIGN)
	walker = arena.player
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.MOVE_RIGHT)
	var keyed := await _path_length(walker, SECONDS)
	_release_keys()
	_expect(keyed > MIN_DISTANCE and scripted <= keyed * 1.02,
		"the diagonal (1, -1) under controls takes the walker %.2f m in %.0f s (it turned %.2f rad as it went), no further than W and D held, %.2f m" % [
			scripted, SECONDS, curved, keyed])
	arena.free()
	await _physics_frames(2)


## Aim and fire come from the controls: with the camera looking the other way,
## the mouse held (FIRE pressed, the rig's aim on) and the controls neither
## aiming nor firing, the vehicle fires nothing and its turret stays put; aiming
## at a point to its side turns the turret there without a shot while FIRE is
## held; aiming ahead and firing, the shots come, from a turret that kept
## facing ahead. The camera and the key are not what aimed or fired.
func _check_controls_aim_and_fire() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var controls := RobotControls.new()
	vehicle.controls = controls
	arena.camera_rig.force_aim = true
	arena.camera_rig.yaw = vehicle.rotation.y + PI
	var turret := vehicle.get_joints()[0]
	var ahead := -vehicle.global_basis.z
	var right := vehicle.global_basis.x
	var centre := vehicle.get_center_global()
	Input.action_press(InputActions.FIRE)

	var shots := vehicle.shots_fired
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	_expect(vehicle.shots_fired == shots and absf(turret.yaw) < TURN_TOLERANCE,
		"with FIRE held, the camera's aim on and looking back, and the controls not aiming, the vehicle fires %d shots and its turret stays at %.4f rad" % [
			vehicle.shots_fired - shots, turret.yaw])

	controls.aiming = true
	controls.aim_point = centre + right * AIM_DISTANCE
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	_expect(vehicle.shots_fired == shots and turret.yaw < -0.5,
		"aiming at a point %.0f m to its right with FIRE held but fire false, the vehicle's turret turns to it (%.2f rad) and fires %d shots" % [
			AIM_DISTANCE, turret.yaw, vehicle.shots_fired - shots])
	Input.action_release(InputActions.FIRE)

	controls.aim_point = centre + ahead * AIM_DISTANCE
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	controls.fire = true
	shots = vehicle.shots_fired
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	var fired := vehicle.shots_fired - shots
	controls.fire = false
	controls.aiming = false
	_expect(fired > 0 and absf(turret.yaw) < 0.05,
		"aiming %.0f m ahead with fire true, FIRE released and the camera looking back, shots_fired grows by %d in %.0f s and the turret faces ahead (%.3f rad)" % [
			AIM_DISTANCE, fired, SECONDS, turret.yaw])
	arena.free()
	await _physics_frames(2)


## Fire counts only while aiming, as the key counts only while the mouse is
## captured: with fire true and aiming false the vehicle fires nothing, aim
## point ahead and the camera's aim on and looking ahead; with aiming true as
## well, it fires.
func _check_fire_without_aiming() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var controls := RobotControls.new()
	vehicle.controls = controls
	arena.camera_rig.force_aim = true
	controls.aim_point = vehicle.get_center_global() - vehicle.global_basis.z * AIM_DISTANCE
	controls.fire = true
	var shots := vehicle.shots_fired
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	var without := vehicle.shots_fired - shots
	controls.aiming = true
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	var with := vehicle.shots_fired - shots - without
	_expect(without == 0 and with > 0,
		"with fire true and aiming false the vehicle fires %d shots in %.0f s; once aiming is true as well it fires %d in %.0f s" % [
			without, SECONDS, with, SECONDS])
	arena.free()
	await _physics_frames(2)


## Without controls the player's keys and camera still aim and fire: with the
## camera's aim on and FIRE held the vehicle fires; with the camera's aim off
## it does not.
func _check_keys_and_camera_aim_without_controls() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	arena.camera_rig.force_aim = false
	Input.action_press(InputActions.FIRE)
	var shots := vehicle.shots_fired
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	var off := vehicle.shots_fired - shots
	arena.camera_rig.force_aim = true
	await _physics_frames(int(SECONDS * Engine.physics_ticks_per_second))
	var on := vehicle.shots_fired - shots - off
	Input.action_release(InputActions.FIRE)
	_expect(off == 0 and on > 0,
		"with controls null and FIRE held, the vehicle fires %d shots while the camera's aim is off and %d in %.0f s once it is on" % [
			off, on, SECONDS])
	arena.free()
	await _physics_frames(2)


## Lets the robot run for seconds and answers how far it went along its heading
## at the start ("ahead") and to the right of it ("aside"), in metres.
func _drive(robot: PlayerRobot, seconds: float) -> Dictionary:
	var start := robot.global_position
	var forward := -robot.global_basis.z
	var right := robot.global_basis.x
	await _physics_frames(int(seconds * Engine.physics_ticks_per_second))
	var moved := robot.global_position - start
	return {"ahead": moved.dot(forward), "aside": moved.dot(right)}


## Lets the robot run for seconds and answers the length of the path it walked
## over the ground, in metres.
func _path_length(robot: PlayerRobot, seconds: float) -> float:
	var length := 0.0
	var last := Vector2(robot.global_position.x, robot.global_position.z)
	for i in int(seconds * Engine.physics_ticks_per_second):
		await physics_frame
		var now := Vector2(robot.global_position.x, robot.global_position.z)
		length += last.distance_to(now)
		last = now
	return length


## Lets go of every key the checks press, so that no check leaks into the next.
func _release_keys() -> void:
	for action: StringName in [InputActions.MOVE_FORWARD, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.FIRE]:
		Input.action_release(action)


## A new district arena with the player in a design, after a few physics frames.
func _district(path: String) -> Arena:
	Arena.player_design_path = path
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
