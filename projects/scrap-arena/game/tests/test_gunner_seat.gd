extends SceneTree

## The gunner's seat (issue #338, designed in
## docs/scrap-arena/first-person-design.md):
## - V goes from behind the machine to the seat and back, and the crosshair
##   stays on the same point; with the shots going there, the damage is the same;
## - from the seat nothing of the machine is near the crosshair down to 25
##   degrees below level, the turret on the aim and the hull turned any way;
## - the eye is never in a wall, a deck or a cube;
## - with the turret off the eye stays and the cabin's edges go; destroyed, the
##   machine is seen from behind;
## - the edges stay in the outer 15% of the screen, and with the aim while the
##   player looks round;
## - every attack that warns has its arrow, in view or not;
## - jolts are half as strong, steps are smoothed, the choice is kept.
## Run headless from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_gunner_seat.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const M1 := "res://scenes/arena.tscn"
const HANGAR := "res://scenes/debug_hangar.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const TANK := "res://data/robots/tank.tres"
const OPEN_GROUND := Vector3(0.0, 0.05, 24.0)
## Places of the district with room for the vehicle: open ground, beside
## containers, tanks, fences and the buildings' corners.
const PLACES: Array[Vector3] = [
	Vector3(0.0, 0.05, 30.0), Vector3(0.0, 0.05, 0.0), Vector3(-16.0, 0.05, -24.0), Vector3(16.0, 0.05, -24.0),
	Vector3(-38.0, 0.05, -14.0), Vector3(38.0, 0.05, 22.0), Vector3(-22.0, 0.05, 30.0), Vector3(22.0, 0.05, 30.0),
	Vector3(0.0, 0.05, -38.0), Vector3(-34.0, 0.05, 6.0),
]
## How near the crosshair the machine may be, in pixels at 720 lines.
const CLEAR_PIXELS := 24.0
## The share of the screen, from each side, the cabin's edges may be in.
const OUTER := 0.15
const CHOICE_PATH := "user://test_gunner_seat.cfg"
const EXPECTED_CHECKS := 47

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	root.size = Vector2i(1280, 720)
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	await _check_v_keeps_the_point()
	for path: String in DistrictLevel.PLAYER_DESIGNS:
		await _check_the_machine_is_clear_of_the_crosshair(DISTRICT, path)
	for path: String in M1Level.PLAYER_DESIGNS.slice(0, 2):
		await _check_the_machine_is_clear_of_the_crosshair(M1, path)
	await _check_the_same_damage()
	await _check_the_eye_keeps_out_of_walls()
	await _check_losing_the_turret()
	await _check_the_edges()
	await _check_looking_round()
	await _check_jolts_and_steps()
	await _check_where_there_is_no_seat()
	await _check_the_choice_is_kept()
	await _check_the_arrows()
	_expect(_checks == EXPECTED_CHECKS - 1, "every check ran (%d of %d)" % [_checks + 1, EXPECTED_CHECKS])
	print("gunner's seat: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## At ten places, looking eight ways and at three heights, there and back.
func _check_v_keeps_the_point() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	var player := arena.player
	player.set_physics_process(false)
	var exclude: Array[RID] = [player.get_rid()]
	var worst := {true: 0.0, false: 0.0}
	var worst_at := {true: "", false: ""}
	var seen := {true: 0, false: 0}
	var hidden := 0
	var changed := true
	for place in PLACES:
		for heading in range(0, 360, 45):
			for down: float in [0.0, 8.0, 16.0]:
				arena.teleport_player(place, 0.0)
				rig.yaw = deg_to_rad(heading)
				rig.pitch = deg_to_rad(-down)
				await _frames(20)
				for to_seat: bool in [true, false]:
					var hit := rig.get_aim_hit(exclude)
					var before: Vector3 = hit["position"]
					_press_v()
					changed = changed and rig.in_gunner_seat() == to_seat
					await process_frame
					var after := rig.get_aim_point(exclude)
					if not hit.has("collider"):
						continue
					if not _in_sight(rig.camera.global_position, before, player) or rad_to_deg(rig.pitch) < -54.9:
						hidden += 1
						continue
					seen[to_seat] += 1
					var off := before.distance_to(after)
					if off > worst[to_seat]:
						worst[to_seat] = off
						worst_at[to_seat] = "%s, heading %d, %d down" % [place, heading, down]
	_expect(changed, "V goes to the seat and back")
	_expect(seen[true] >= 100 and seen[false] >= 100, "most points are in sight of both (%s, %d hidden)" % [seen, hidden])
	_expect(worst[true] < 0.1, "into the seat the crosshair's point moves %.3f m at most (%s)" % [worst[true], worst_at[true]])
	_expect(worst[false] < 0.1, "back behind it moves %.3f m at most (%s)" % [worst[false], worst_at[false]])
	arena.teleport_player(OPEN_GROUND, 0.0)
	rig.pitch = deg_to_rad(-10.0)
	await _frames(30)
	_press_v()
	await process_frame
	var eye := Basis(Vector3.UP, -rig.yaw) * (rig.camera.global_position - player.global_position)
	_expect(eye.distance_to(Vector3(-1.0, player.get_bounds().end.y + 1.0, 0.0)) < 0.01,
		"the eye is 1 m left of the turret's axis and 1 m over the top (%s)" % eye)
	rig.yaw = PI * 0.5
	await _frames(2)
	eye = player.to_local(rig.camera.global_position)
	_expect(eye.distance_to(Vector3(0.0, player.get_bounds().end.y + 1.0, 1.0)) < 0.01,
		"and turns about it with the aim (%s)" % eye)
	_press_v()
	var back := rig.camera.global_position.distance_to(rig.global_position)
	_expect(back > rig.spring_length - 0.3, "back behind, the camera is at its full length at once (%.2f m)" % back)
	await _end(arena)


func _check_the_machine_is_clear_of_the_crosshair(scene: String, path: String) -> void:
	var arena := await _arena(scene, path)
	var rig := arena.camera_rig
	var player := arena.player
	player.set_physics_process(false)
	player.global_position = OPEN_GROUND if scene == DISTRICT else player.global_position
	player.reset_physics_interpolation()
	_press_v()
	var covered := PackedStringArray()
	for down in range(0, 26, 5):
		rig.pitch = deg_to_rad(-down)
		# Without a turret the machine itself faces the aim.
		for heading: int in range(0, 360, 15) if not player.get_joints().is_empty() else [0]:
			player.rotation.y = deg_to_rad(heading)
			player.reset_physics_interpolation()
			# As aim_joints_at leaves them: on the aim, as far as they turn.
			for joint in player.get_joints():
				var limit := deg_to_rad(joint.type.yaw_limit_degrees)
				joint.yaw = clampf(wrapf(deg_to_rad(-heading), -PI, PI), -limit, limit)
			await process_frame
			if _machine_near_crosshair(arena):
				covered.append("%d down, hull %d" % [down, heading])
	_expect(rig.in_gunner_seat() and covered.is_empty(),
		"%s: from the seat nothing of it is within %d px of the crosshair down to 25 deg (%d times, first: %s)" % [
			player.design.display_name, CLEAR_PIXELS, covered.size(), covered[0] if not covered.is_empty() else "none"])
	await _end(arena)


## Whether a cube of the player's robot, as it stands now, is on one of the rays
## through the crosshair and round it.
func _machine_near_crosshair(arena: Arena) -> bool:
	var camera := arena.camera_rig.camera
	var screen := root.get_visible_rect().size
	var from := camera.global_position
	var rays: Array[Vector3] = [camera.project_ray_normal(screen * 0.5)]
	for i in 16:
		rays.append(camera.project_ray_normal(screen * 0.5 + Vector2.from_angle(i * TAU / 16.0) * CLEAR_PIXELS * screen.y / 720.0))
	for module in arena.player.get_modules():
		var to_module := (arena.player.global_transform * module.pose()).affine_inverse()
		for cube in module.cubes:
			var box := AABB(RobotModule.cell_center(cube.cell) - Vector3.ONE * 0.25, Vector3.ONE * 0.5)
			for ray in rays:
				if box.intersects_ray(to_module * from, to_module.basis * ray) != null:
					return true
	return false


## The same crosshair point, and one shot of each gun from each view.
func _check_the_same_damage() -> void:
	var taken: Array[float] = []
	var aims: Array[Vector3] = []
	for seated: bool in [false, true]:
		var arena := await _arena(M1, VEHICLE)
		var rig := arena.camera_rig
		rig.force_aim = true
		arena.dummy.fire_enabled = false
		arena.dummy.set_physics_process(false)
		arena.teleport_player(arena.dummy.global_position + Vector3(0.0, 0.0, 14.0), 0.0)
		await _frames(10)
		var direction := arena.dummy.get_core_global() - rig.camera.global_position
		rig.pitch = atan2(direction.y, -direction.z)
		await _frames(2)
		if seated:
			_press_v()
		await _frames(90)
		var before := _health(arena.dummy)
		aims.append(rig.get_aim_point([arena.player.get_rid()]))
		arena.player.fire_once()
		await _frames(60)
		taken.append(before - _health(arena.dummy))
		await _end(arena)
	_expect(aims[0].distance_to(aims[1]) < 0.1 and taken[0] > 0.0 and is_equal_approx(taken[0], taken[1]),
		"a shot at the same point does the same damage in both views (%.1f and %.1f, aims %.3f m apart)" % [
			taken[0], taken[1], aims[0].distance_to(aims[1])])


static func _health(robot: RobotBody) -> float:
	var health := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			health += cube.health
	return health


## Driving and turning by walls, and under and out of a deck: every frame.
func _check_the_eye_keeps_out_of_walls() -> void:
	for path: String in [VEHICLE, TANK]:
		var arena := await _arena(DISTRICT, path)
		var rig := arena.camera_rig
		rig.force_aim = true
		_press_v()
		var inside := PackedStringArray()
		# Along the yard's face of the western containers, scraping them.
		var half := -arena.player.get_bounds().position.x
		arena.teleport_player(Vector3(-43.0 + half + 0.1, 0.05, -6.0), 0.0)
		await _frames(5)
		Input.action_press(InputActions.MOVE_FORWARD)
		for step in 150:
			rig.yaw = wrapf(step * 0.05, -PI, PI)
			await _frames(1)
			if _in_a_wall(rig.camera.global_position):
				inside.append("containers, step %d" % step)
		Input.action_release(InputActions.MOVE_FORWARD)
		var along := arena.player.global_position.z
		# Under a deck half a metre over the machine, and out at its other side.
		var top := arena.player.get_bounds().end.y
		arena.add_child(_box(Vector3(14.0, 1.0, 10.0), Vector3(0.0, top + 0.05 + 0.5 + 0.5, 10.0)))
		# A gate just wider than the machine, after it.
		for side: float in [-1.0, 1.0]:
			arena.add_child(_box(Vector3(1.0, 8.0, 1.0), Vector3(side * (half + 0.8), 4.0, 2.0)))
		arena.teleport_player(Vector3(0.0, 0.05, 20.0), 0.0)
		await _frames(5)
		Input.action_press(InputActions.MOVE_FORWARD)
		var lowest := INF
		for step in 240:
			rig.yaw = sin(step * 0.07) * 1.5
			rig.pitch = deg_to_rad(-15.0 + 15.0 * sin(step * 0.11))
			await _frames(1)
			lowest = minf(lowest, rig.camera.global_position.y)
			if _in_a_wall(rig.camera.global_position):
				inside.append("deck and gate, step %d at %s" % [step, rig.camera.global_position])
		Input.action_release(InputActions.MOVE_FORWARD)
		_expect(along < -12.0 and arena.player.global_position.z < 0.0 and rig.in_gunner_seat(),
			"%s: it drove along the containers, under the deck and through the gate (%.1f, %.1f)" % [
				arena.player.design.display_name, along, arena.player.global_position.z])
		_expect(inside.is_empty() and lowest < top + 0.5,
			"%s: the eye, down to %.2f m, is never in a wall (%d steps, first: %s)" % [
				arena.player.design.display_name, lowest, inside.size(), inside[0] if not inside.is_empty() else "none"])
		await _end(arena)
	# A machine as narrow as the eye is aside, its left side by a wall.
	var arena := await _arena(M1, M1Level.PLAYER_DESIGNS[0])
	var rig := arena.camera_rig
	arena.player.set_physics_process(false)
	arena.teleport_player(Vector3(0.0, 0.05, 12.0), 0.0)
	var left := arena.player.get_bounds().position.x
	arena.add_child(_box(Vector3(1.0, 12.0, 6.0), Vector3(left - 0.55, 6.0, 12.0)))
	await _frames(5)
	_press_v()
	var hit := 0
	for step in 60:
		await _frames(1)
		hit += 1 if _in_a_wall(rig.camera.global_position) else 0
	_expect(hit == 0 and rig.in_gunner_seat() and rig.camera.global_position.x > left - 0.05,
		"a narrow machine by a wall: the eye comes in (%.2f m, the wall at %.2f)" % [rig.camera.global_position.x, left - 0.05])
	await _end(arena)


func _check_losing_the_turret() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	arena.teleport_player(OPEN_GROUND, 0.0)
	_press_v()
	await _frames(30)
	var eye := rig.camera.global_position
	_expect(rig.edges.is_visible_in_tree(), "in the seat the cabin's edges are there")
	arena.player.destroy_module(arena.player.get_joints()[0])
	await _frames(30)
	_expect(arena.player.alive and arena.player.get_joints().is_empty() and not rig.edges.is_visible_in_tree(),
		"with the turret off they are gone")
	_expect(rig.in_gunner_seat() and rig.camera.global_position.distance_to(eye) < 0.01,
		"and the eye has not moved (%.3f m)" % rig.camera.global_position.distance_to(eye))
	_press_v()
	await process_frame
	_press_v()
	await process_frame
	_expect(rig.camera.global_position.distance_to(eye) < 0.01 and not rig.edges.is_visible_in_tree(),
		"nor after going behind and back")
	arena.player.destroy_module(arena.player.get_core())
	await _frames(2)
	_expect(not arena.player.alive and not rig.in_gunner_seat()
			and rig.camera.global_position.distance_to(rig.global_position) > 3.0,
		"destroyed, the machine is seen from behind")
	_press_v()
	await process_frame
	_expect(not rig.in_gunner_seat(), "and V does nothing then")
	await _end(arena)


func _check_the_edges() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(5)
	_expect(not rig.edges.is_visible_in_tree(), "behind the machine there are no edges")
	_press_v()
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1680, 720)]:
		root.size = size
		for jolt: bool in [false, true]:
			await _frames(3)
			if jolt:
				rig.add_kick(1.0)
				rig.add_shake(1.0)
				await _frames(3)
			var inner := PackedStringArray()
			var bars := rig.edges.find_children("*", "MeshInstance3D", true, false)
			for bar: MeshInstance3D in bars:
				if not _in_the_outer_part(bar, rig.camera):
					inner.append(bar.name)
			_expect(bars.size() == 4 and inner.is_empty(), "at %d by %d%s the edges are in the outer 15%% (%d, not: %s)" % [
				size.x, size.y, ", jolted," if jolt else "", bars.size(), inner])
	root.size = Vector2i(1280, 720)
	var material := (rig.edges.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_expect(material != null and material.get_shader_parameter(&"albedo") == arena.player.get_joints()[0].type.color,
		"they are in the colour of the machine's turret")
	var casts := rig.edges.find_children("*", "MeshInstance3D", true, false).filter(func(bar: MeshInstance3D) -> bool:
		return bar.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_expect(casts.is_empty() and rig.edges.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"they cast no shadow and take no hits")
	await _end(arena)


## Whether all corners of a mesh are beyond the same side of the screen's
## middle part, so that the whole of it is.
func _in_the_outer_part(bar: MeshInstance3D, camera: Camera3D) -> bool:
	var screen := root.get_visible_rect().size
	var beyond := [true, true, true, true]
	for i in 8:
		var at := camera.unproject_position(bar.global_transform * bar.get_aabb().get_endpoint(i)) / screen
		beyond[0] = beyond[0] and at.x <= OUTER
		beyond[1] = beyond[1] and at.x >= 1.0 - OUTER
		beyond[2] = beyond[2] and at.y <= OUTER
		beyond[3] = beyond[3] and at.y >= 1.0 - OUTER
	return beyond.has(true)


## Looking round the head turns: the eye, the edges and the aim stay.
func _check_looking_round() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	rig.force_aim = true
	arena.teleport_player(OPEN_GROUND, 0.0)
	_press_v()
	await _frames(60)
	var exclude: Array[RID] = [arena.player.get_rid()]
	var aim := rig.get_aim_point(exclude)
	var eye := rig.camera.global_position
	var edges := rig.edges.global_basis.orthonormalized()
	_right_button(true)
	rig.turn_by(Vector2(-PI * 0.5 / rig.mouse_sensitivity, 0.0))
	await _frames(20)
	var turned := rad_to_deg((-rig.camera.global_basis.z).angle_to(-edges.z))
	_expect(turned > 80.0 and rig.camera.global_position.distance_to(eye) < 0.01, "looking round turns the head where it is (%.0f deg)" % turned)
	_expect(rig.edges.global_basis.orthonormalized().is_equal_approx(edges) and rig.get_aim_point(exclude).distance_to(aim) < 0.001,
		"the edges and the aim stay")
	Input.action_press(InputActions.MOVE_FORWARD)
	await _frames(60)
	Input.action_release(InputActions.MOVE_FORWARD)
	_right_button(false)
	await _frames(12)
	var off := rig.camera.unproject_position(aim).distance_to(root.get_visible_rect().size * 0.5)
	_expect(off < 12.0, "released further on, the crosshair is on the same point (%.1f px off)" % off)
	await _end(arena)


func _check_jolts_and_steps() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	arena.player.set_physics_process(false)
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(30)
	var widened: Array[float] = []
	var lifted: Array[float] = []
	var shaken: Array[float] = []
	for seated: bool in [false, true]:
		if seated:
			_press_v()
			await process_frame
		rig.add_kick(1.0)
		rig._process(CameraRig.KICK_IN_SECONDS)
		widened.append(rig.camera.fov - CameraRig.FOV)
		lifted.append(rig.camera.v_offset)
		await _frames(40)
		rig.shake = 1.0
		rig._shake_view(0.0)
		shaken.append(Vector2(rig.camera.h_offset, rig.camera.v_offset).length())
		await _frames(40)
	_expect(widened[0] > 7.9 and is_equal_approx(widened[1], widened[0] * 0.5) and is_equal_approx(lifted[1], lifted[0] * 0.5),
		"in the seat a kick is half as strong (%.1f and %.1f deg)" % widened)
	_expect(shaken[0] > 0.2 and is_equal_approx(shaken[1], shaken[0] * 0.5), "and so is a shake (%.2f and %.2f m)" % shaken)
	var before := rig.camera.global_position.y
	var biggest := 0.0
	var last := before
	arena.player.global_position.y += 0.3
	arena.player.reset_physics_interpolation()
	for step in 60:
		await process_frame
		biggest = maxf(biggest, rig.camera.global_position.y - last)
		last = rig.camera.global_position.y
	_expect(biggest < 0.1 and absf(last - before - 0.3) < 0.01, "a step of 0.3 m is climbed smoothly (%.2f m in a frame, %.2f m in all)" % [
		biggest, last - before])
	arena.player.rotation.z = deg_to_rad(12.0)
	arena.player.reset_physics_interpolation()
	await _frames(2)
	_expect(absf(rig.camera.global_basis.x.y) < 0.001 and absf(rig.camera.global_position.y - last) < 0.01,
		"the view stays level on a tilted machine")
	await _end(arena)


func _check_where_there_is_no_seat() -> void:
	var arena := await _arena(HANGAR, "")
	var drive := InputEventKey.new()
	drive.physical_keycode = KEY_T
	drive.pressed = true
	Input.parse_input_event(drive)
	Input.flush_buffered_events()
	await _frames(5)
	_press_v()
	await _frames(2)
	_expect(arena.camera_rig.can_process() and not arena.camera_rig.in_gunner_seat(), "a test drive in the debug hangar has no seat")
	await _end(arena)
	arena = await _arena(DISTRICT, VEHICLE)
	var button := (root.get_node("SoundMute/Indicator") as Control).get_global_rect()
	var line := arena._hint.get_global_rect()
	_expect("| V view |" in arena._hint.text and line.end.x < button.position.x,
		"the keys' line names V and ends before the sound button (%d and %d px)" % [line.end.x, button.position.x])
	_press_v()
	await _frames(2)
	arena.phase = Arena.Phase.CLEARED
	arena.open_workshop()
	await _frames(2)
	_press_v()
	arena.workshop.finished.emit(arena.workshop.design)
	await _frames(3)
	_expect(arena.camera_rig.in_gunner_seat() and arena.camera_rig.edges.is_visible_in_tree(),
		"V does nothing in the workshop, and after it the player is in the seat again")
	await _end(arena)


func _check_the_choice_is_kept() -> void:
	if FileAccess.file_exists(CHOICE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CHOICE_PATH))
	ViewChoice.keep_in(CHOICE_PATH)
	_expect(not ViewChoice.gunner_seat, "the first time the game starts behind the machine")
	var arena := await _arena(DISTRICT, VEHICLE)
	_press_v()
	await _end(arena, false)
	arena = await _arena(DISTRICT, VEHICLE)
	_expect(arena.camera_rig.in_gunner_seat(), "a restart keeps the seat")
	await _end(arena, false)
	ViewChoice.gunner_seat = false
	ViewChoice.keep_in(CHOICE_PATH)
	_expect(ViewChoice.gunner_seat, "and so does the next time the game starts")
	ViewChoice.keep_in("")
	ViewChoice.gunner_seat = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CHOICE_PATH))
	_expect(ViewChoice.is_for_play(PackedStringArray(["--path", "."]), false)
			and not ViewChoice.is_for_play(PackedStringArray(["--path", "."]), true)
			and not ViewChoice.is_for_play(PackedStringArray(["--path", ".", "-s", "res://tests/bench.gd"]), false),
		"checks, benches and captures neither read nor change it")


## An enemy ahead, beside and behind, from the start of its warning.
func _check_the_arrows() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	var enemy := arena.keep_only_enemy(arena.enemies[0].enemy_type.id)
	arena.stage_enemy(enemy)
	var spot := arena.player.global_position
	var away := enemy.enemy_type.preferred_range
	arena.player.set_physics_process(false)
	enemy.set_physics_process(false)
	for seated: bool in [false, true]:
		if seated:
			_press_v()
		var shown := PackedStringArray()
		for side in [0, 90, 180, 270]:
			enemy.global_position = spot + Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(side)) * away
			enemy.reset_physics_interpolation()
			for warning: bool in [false, true]:
				enemy.phase = EnemyRobot.Phase.TELEGRAPH if warning else EnemyRobot.Phase.WAITING
				enemy.telegraph_time = 0.0
				await process_frame
				for marker in arena.threat_indicator.get_markers():
					if warning == marker["threat"]:
						shown.append("%d%s" % [side, "!" if warning else ""])
		var expected := "90, 90!, 180, 180!, 270, 270!"
		_expect(", ".join(shown) == ("0!, " if seated else "") + expected,
			"%s the arrows are for %s" % ["in the seat" if seated else "behind the machine", ", ".join(shown)])
	await _end(arena)
	Arena.enemies_enabled = false


func _in_sight(from: Vector3, point: Vector3, player: PlayerRobot) -> bool:
	var short := point.move_toward(from, 0.1)
	var query := PhysicsRayQueryParameters3D.create(from, short, Layers.AIMABLE, [player.get_rid()])
	return root.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _in_a_wall(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.1
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = Layers.WORLD
	return not root.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


static func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	return body


func _press_v() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_V
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _right_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _arena(scene: String, path: String) -> Arena:
	Arena.player_design_path = path
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	await _frames(5)
	return arena


## Ends an arena, and the next starts behind the machine unless it is to keep
## the player's choice.
func _end(arena: Arena, forget := true) -> void:
	arena.free()
	if forget:
		ViewChoice.gunner_seat = false
	await _frames(1)


func _expect(condition: bool, description: String) -> void:
	_checks += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame
