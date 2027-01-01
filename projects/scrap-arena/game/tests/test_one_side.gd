extends SceneTree

## What a robot does with nothing left to drive it on one side (issue #365):
## the side that is left pushes and the other drags, so a tank without a track
## and a vehicle without the wheels of one side pull round towards it, and can
## still be driven. Also that tracks are seen to move, each with its own side.
## Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_one_side.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran.

const TICK := 1.0 / 60.0
const LEFT := -1.0
const RIGHT := 1.0
const FORWARD := Vector2(0.0, -1.0)
const BACK := Vector2(0.0, 1.0)
const EXPECTED_CHECKS := 31

var _failures := 0
var _checks_run := 0
var _floor: StaticBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BonusRules.enabled = false
	_floor = StaticBody3D.new()
	_floor.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(400.0, 1.0, 400.0)
	shape.position.y = -0.5
	_floor.add_child(shape)
	root.add_child(_floor)
	await physics_frame
	for design: String in ["tank", "vehicle"]:
		await _check_whole_goes_straight(design)
		for side: float in [LEFT, RIGHT]:
			await _check_it_pulls_to_the_lost_side(design, side)
			await _check_it_can_still_reach_salvage(design, side)
	await _check_one_wheel_less_goes_straight()
	await _check_a_stopped_track_drags_too()
	await _check_levels_do_not_pull()
	await _check_it_swings_round_the_lost_track()
	await _check_the_tracks_move()
	await _check_a_stopped_track_stands_still()
	await _check_links_follow_the_loop()
	await _check_an_enemy_without_a_track()
	_floor.free()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("one side: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_whole_goes_straight(design: String) -> void:
	var robot := await _robot(design)
	var turned := await _drive(robot, FORWARD, 120)
	_expect(absf(turned) < 0.1 and robot.velocity.length() > 6.0,
		"a whole %s drives straight: %.1f deg in 2 s, %.1f m/s" % [design, turned, robot.velocity.length()])
	robot.free()


func _check_it_pulls_to_the_lost_side(design: String, side: float) -> void:
	var robot := await _robot(design)
	_lose(robot, side)
	# Turning left is positive.
	var ahead := -side * await _drive(robot, FORWARD, 120)
	var speed := robot.velocity.length()
	_expect(ahead > 20.0 and ahead < 200.0 and speed > 1.0 and speed < robot.get_top_speed() * 0.9,
		"a %s with nothing driving on its %s pulls that way: %.0f deg in 2 s, at %.1f m/s" % [design, _name(side), ahead, speed])
	await _drive(robot, Vector2.ZERO, 240)
	var still := await _drive(robot, Vector2.ZERO, 60)
	var back := -side * await _drive(robot, BACK, 120)
	_expect(back < -5.0 and absf(still) < 0.1, "backing up it pulls the other way (%.0f deg), and standing it does not turn (%.2f deg)" % [back, still])
	robot.free()


## Someone at the keys who steers at a piece and eases off when it turns away,
## from standing, all round: it must get within the distance that collects it.
## For a piece on the side it does not want to turn to, it backs up first, as
## the pull then turns it that way.
func _check_it_can_still_reach_salvage(design: String, side: float) -> void:
	var slowest := 0.0
	var missed := PackedStringArray()
	for degrees: int in range(0, 360, 45):
		var robot := await _robot(design)
		_lose(robot, side)
		var piece := Vector3(0.0, 0.0, -20.0).rotated(Vector3.UP, deg_to_rad(degrees))
		var seconds := 0.0
		var backs_up := false
		while seconds < 30.0 and Vector2(robot.global_position.x - piece.x, robot.global_position.z - piece.z).length() > Arena.PICKUP_RADIUS:
			var to := piece - robot.global_position
			var off := angle_difference(robot.rotation.y, atan2(-to.x, -to.z))
			var against := off * side
			backs_up = design == "vehicle" and against > (0.0 if backs_up else 0.6)
			if backs_up:
				robot.controls.move = Vector2(signf(off), 1.0)
				await physics_frame
				seconds += TICK
				continue
			robot.controls.move = Vector2(-signf(off) if absf(off) > 0.05 else 0.0, -1.0 if absf(off) < 0.3 or robot.velocity.length() < 2.5 else 0.0)
			await physics_frame
			seconds += TICK
		if seconds >= 30.0:
			missed.append("%d deg" % degrees)
		slowest = maxf(slowest, seconds)
		robot.free()
	_expect(missed.is_empty(), "without its %s side a %s still reaches a piece 20 m away in every direction, in %.0f s at most (missed: %s)" % [
		_name(side), design, slowest, ", ".join(missed)])


func _check_one_wheel_less_goes_straight() -> void:
	var robot := await _robot("vehicle")
	robot.destroy_module(_on_side(robot, LEFT)[0])
	var turned := await _drive(robot, FORWARD, 120)
	_expect(absf(turned) < 0.1, "a vehicle with a wheel left on each side drives straight (%.1f deg)" % turned)
	robot.free()


func _check_a_stopped_track_drags_too() -> void:
	var robot := await _robot("tank")
	_stop(robot, _on_side(robot, LEFT)[0])
	var turned := await _drive(robot, FORWARD, 120)
	_expect(_on_side(robot, LEFT).size() == 1 and turned > 20.0, "a track that has stopped but is still on drags as a lost one does (%.0f deg)" % turned)
	robot.free()


func _check_levels_do_not_pull() -> void:
	var robot := await _robot("tank")
	_on_side(robot, RIGHT)[0].level = RobotModule.MAX_LEVEL
	robot._update_function()
	var turned := await _drive(robot, FORWARD, 120)
	_expect(absf(turned) < 0.1, "a better track on one side does not pull while both work (%.1f deg)" % turned)
	robot.free()


func _check_it_swings_round_the_lost_track() -> void:
	for turn: float in [LEFT, RIGHT]:
		var robot := await _robot("tank")
		var lost := _on_side(robot, LEFT)[0].footprint_center()
		var kept := _on_side(robot, RIGHT)[0].footprint_center()
		_lose(robot, LEFT)
		await _drive(robot, Vector2.ZERO, 30)
		var lost_at := robot.to_global(lost)
		var kept_at := robot.to_global(kept)
		var turned := await _drive(robot, Vector2(turn, 0.0), 60)
		var lost_moved := lost_at.distance_to(robot.to_global(lost))
		var kept_moved := kept_at.distance_to(robot.to_global(kept))
		_expect(signf(turned) == -turn and absf(turned) > 20.0 and lost_moved < 0.4 and kept_moved > 1.0,
			"told to turn %s where it stands, a tank without its left track swings round that side: %.0f deg, the lost side moves %.2f m and the other %.2f m" % [
				_name(turn), turned, lost_moved, kept_moved])
		robot.free()


func _check_the_tracks_move() -> void:
	var robot := await _robot("tank")
	var left := _on_side(robot, LEFT)[0]
	var right := _on_side(robot, RIGHT)[0]
	var still := await _runs(robot, Vector2.ZERO, [left, right])
	_expect(still == Vector2.ZERO, "the tracks of a tank that stands do not move %s" % still)
	var from := robot.global_position
	var ahead := await _runs(robot, FORWARD, [left, right])
	var gone := from.distance_to(robot.global_position)
	_expect(gone > 3.0 and absf(ahead.x - gone) < 0.05 and absf(ahead.y - gone) < 0.05,
		"driving, both run as far as the tank goes: %.2f and %.2f m for %.2f" % [ahead.x, ahead.y, gone])
	await _drive(robot, Vector2.ZERO, 120)
	var back := await _runs(robot, BACK, [left, right])
	_expect(back.x < -1.0 and is_equal_approx(back.x, back.y), "backing up, backwards: %.1f and %.1f m" % [back.x, back.y])
	await _drive(robot, Vector2.ZERO, 120)
	var turning := await _runs(robot, Vector2(-1.0, 0.0), [left, right])
	_expect(turning.x < -0.5 and turning.y > 0.5, "turning left where it stands, the left one runs back and the right one forwards: %.1f and %.1f m" % [turning.x, turning.y])
	robot.free()


func _check_a_stopped_track_stands_still() -> void:
	var robot := await _robot("tank")
	var left := _on_side(robot, LEFT)[0]
	var right := _on_side(robot, RIGHT)[0]
	_stop(robot, left)
	var run := await _runs(robot, FORWARD, [left, right])
	_expect(run.x == 0.0 and run.y > 1.0, "a stopped track stands still while the other runs: %.1f and %.1f m" % [run.x, run.y])
	robot.free()


## The links run along their loop by up to half a link each way and start again
## a link behind: where one ends, the next must have begun, or they would jump.
func _check_links_follow_the_loop() -> void:
	var robot := await _robot("tank")
	for side: float in [LEFT, RIGHT]:
		var track := _on_side(robot, side)[0]
		var moving := 0
		var odd := 0
		var torn := 0
		var bottom_back := true
		var marked := {}
		var out_of_turn := 0
		var mesh := track.view.mesh.mesh
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			if arrays[Mesh.ARRAY_CUSTOM0] == null:
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ahead: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
			var back: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
			var first_link := NAN
			for i in vertices.size():
				var step := Vector3(ahead[i * 4], ahead[i * 4 + 1], ahead[i * 4 + 2])
				if step == Vector3.ZERO:
					continue
				moving += 1
				if absf(step.length() - track.type.tread_pitch * 0.5) > 0.025 or absf(step.x) > 0.001:
					odd += 1
				# Along the ground the track goes the other way than the tank,
				# as its facing counts: the right one is the left one turned round.
				if vertices[i].y < 0.05 and absf(vertices[i].z) < 1.0 and step.z * -track.facing.z < 0.0:
					bottom_back = false
				# Along the ground the links count up the way they run, or the
				# lighter ones would jump.
				if vertices[i].y < 0.05 and absf(vertices[i].z) < 1.0:
					var expected := back[i * 4 + 3] - vertices[i].z * -track.facing.z / track.type.tread_pitch
					if is_nan(first_link):
						first_link = expected
					out_of_turn += 1 if absf(expected - first_link) > 1.0 else 0
					marked[int(back[i * 4 + 3])] = true
			# A triangle with only some corners on a link would be pulled apart.
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for first in range(0, indices.size(), 3):
				var corners := 0
				for k in 3:
					var at := indices[first + k] * 4
					corners += 1 if ahead[at + 1] != 0.0 or ahead[at + 2] != 0.0 else 0
				torn += 1 if corners == 1 or corners == 2 else 0
		_expect(moving > 2000 and odd == 0 and torn == 0 and bottom_back,
			"the %s track's links, and nothing else, run half a link along their loop, backwards along the ground (%d points, %d not so, %d triangles torn)" % [_name(side), moving, odd, torn])
		_expect(marked.size() >= 12 and out_of_turn == 0 and 78 % TrackLoop.MARK_EVERY == 0,
			"its links are counted in the order they run, so the lighter ones move on with them (%d on the ground, %d points out of turn)" % [marked.size(), out_of_turn])
	robot.free()


## An enemy tank on one track weaves towards its target, and still gets there.
func _check_an_enemy_without_a_track() -> void:
	var strays := []
	var ran := []
	var left := []
	for cut: bool in [false, true]:
		var target := await _robot("tank")
		target.global_position = Vector3(0.0, 0.05, 90.0)
		var tank := EnemyRobot.new()
		tank.enemy_type = load("res://data/enemies/siege_tank.tres")
		tank.target = target
		tank.attacks_enabled = false
		tank.rotation.y = PI
		root.add_child(tank)
		await _frames(10)
		if cut:
			_lose(tank, LEFT)
		var stray := 0.0
		var track := _on_side(tank, RIGHT)[0]
		var run := 0.0
		for i in 15 * 60:
			var before := track.tread
			await physics_frame
			run += absf(wrapf(track.tread - before, -3.0, 3.0))
			var to := target.global_position - tank.global_position
			if to.length() > tank.enemy_type.max_attack_range:
				stray = maxf(stray, absf(rad_to_deg(angle_difference(tank.rotation.y, atan2(-to.x, -to.z)))))
		strays.append(stray)
		ran.append(run)
		left.append(tank.global_position.distance_to(target.global_position))
		tank.free()
		target.free()
	_expect(strays[0] < 2.0 and strays[1] > 10.0 and strays[1] < 40.0,
		"an enemy tank without a track is pulled off its way and turns back (%.0f deg off at most, %.0f whole)" % [strays[1], strays[0]])
	_expect(left[1] < 75.0, "and it still comes: %.0f m from its target after 15 s, %.0f whole, from 90" % [left[1], left[0]])
	_expect(ran[0] > 50.0 and ran[1] > 50.0, "an enemy's tracks run too (%.0f links whole, %.0f on one)" % [ran[0], ran[1]])


# --- Staging.

func _robot(design: String) -> PlayerRobot:
	_clear()
	var robot := PlayerRobot.new()
	robot.design = load("res://data/robots/%s.tres" % design)
	robot.controls = RobotControls.new()
	root.add_child(robot)
	robot.global_position = Vector3(0.0, 0.05, 0.0)
	await _frames(10)
	return robot


## Drives for some ticks and returns how far it turned, in degrees, left being positive.
func _drive(robot: PlayerRobot, move: Vector2, ticks: int) -> float:
	robot.controls.move = move
	var turned := 0.0
	for i in ticks:
		var before := robot.rotation.y
		await physics_frame
		turned += angle_difference(before, robot.rotation.y)
	return rad_to_deg(turned)


## How far two tracks run in a second of driving, in metres, forwards of the
## tank being positive.
func _runs(robot: PlayerRobot, move: Vector2, tracks: Array[RobotModule]) -> Vector2:
	robot.controls.move = move
	var run := Vector2.ZERO
	for i in 60:
		var before := Vector2(tracks[0].tread, tracks[1].tread)
		await physics_frame
		for k in 2:
			var step := wrapf(tracks[k].tread - before[k], -3.0, 3.0)
			run[k] += step * tracks[k].type.tread_pitch * -tracks[k].facing.z
	return run


func _on_side(robot: RobotBody, side: float) -> Array[RobotModule]:
	return robot.get_modules().filter(func(module: RobotModule) -> bool:
		return module.type.is_locomotion() and signf(module.footprint_center().x) == side)


func _lose(robot: RobotBody, side: float) -> void:
	for module in _on_side(robot, side):
		robot.destroy_module(module)
	_clear()


## Takes away what has come off, which would be in the way.
func _clear() -> void:
	for node in root.get_children():
		if node is Debris:
			node.free()


## Takes cubes off a module until it stops, none whose loss would cut it.
func _stop(robot: RobotBody, module: RobotModule) -> void:
	while module.works():
		var sections := {}
		for cube in module.cubes:
			var section := cube.offset * module.type.section_axes
			sections[section] = sections.get(section, 0) + 1
		var loose := module.cubes.filter(func(cube: RobotModule.Cube) -> bool:
			return sections[cube.offset * module.type.section_axes] > 1)
		robot.damage_cube(module, loose[0], loose[0].health)


func _name(side: float) -> String:
	return "left" if side < 0.0 else "right"


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])
