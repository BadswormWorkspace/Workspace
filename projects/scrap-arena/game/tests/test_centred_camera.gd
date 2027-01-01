extends SceneTree

## The centred camera and looking round (issue #326, designed in
## docs/scrap-arena/camera-view-design.md):
## - at the starting pitch nothing of the player's robot is near the crosshair,
##   its hull and its turret turned any way;
## - under a low deck the pivot comes down instead of going into it;
## - holding the right mouse button turns the view and leaves the aim point, the
##   robot's heading and its fire alone; released, the crosshair is on the same
##   point again;
## - the crosshair is drawn where the point is, or as an arrow near the edge.
## Run headless from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_centred_camera.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const M1 := "res://scenes/arena.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const TANK := "res://data/robots/tank.tres"
const STRIDER := "res://tests/fixtures/prototypes/robots/strider.tres"
## Open ground in the district, nothing overhead.
const OPEN_GROUND := Vector3(0.0, 0.05, 24.0)
## How near the crosshair the robot may be, in pixels at 720 lines.
const CLEAR_PIXELS := 24.0
## A little longer than the view takes to come back (0.15 s).
const BACK_FRAMES := 12
const EXPECTED_CHECKS := 25

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	root.size = Vector2i(1280, 720)
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	for path: String in DistrictLevel.PLAYER_DESIGNS:
		await _check_the_robot_is_clear_of_the_crosshair(DISTRICT, path)
	for path: String in M1Level.PLAYER_DESIGNS.slice(0, 2):
		await _check_the_robot_is_clear_of_the_crosshair(M1, path)
	await _check_the_pivot_under_a_deck()
	await _check_looking_round()
	await _check_releasing_on_the_move()
	await _check_a_walker_keeps_its_heading()
	await _check_a_new_robot_looks_ahead()
	_expect(_checks == EXPECTED_CHECKS - 1, "every check ran (%d of %d)" % [_checks + 1, EXPECTED_CHECKS])
	print("centred camera: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_robot_is_clear_of_the_crosshair(scene: String, path: String) -> void:
	var arena := await _arena(scene, path)
	var player := arena.player
	player.set_physics_process(false)
	player.global_position = OPEN_GROUND if scene == DISTRICT else player.global_position
	player.reset_physics_interpolation()
	var start_pitch := arena.camera_rig.pitch
	await _frames(30)
	var screen := root.get_visible_rect().size
	var nearest := INF
	var nearest_at := ""
	for heading in range(0, 360, 30):
		player.rotation.y = deg_to_rad(heading)
		player.reset_physics_interpolation()
		for turned in range(0, 360, 30):
			for joint in player.get_joints():
				var limit := deg_to_rad(joint.type.yaw_limit_degrees)
				joint.yaw = clampf(wrapf(deg_to_rad(turned), -PI, PI), -limit, limit)
			await process_frame
			var away := _pixels_from_centre(arena) * 720.0 / screen.y
			if away < nearest:
				nearest = away
				nearest_at = "hull %d, turret %d" % [heading, turned]
			if player.get_joints().is_empty():
				break
	var camera := arena.camera_rig.camera
	var sideways := (camera.global_position - player.global_position).dot(camera.global_basis.x)
	_expect(absf(sideways) < 0.01, "%s: the camera is in the middle (%.2f m to the side)" % [player.design.display_name, sideways])
	_expect(is_equal_approx(start_pitch, deg_to_rad(-15.0)) and nearest >= CLEAR_PIXELS,
		"%s: looking down %.0f deg, its nearest cube is %.0f px from the crosshair at 720 lines (%s)" % [
			player.design.display_name, -rad_to_deg(start_pitch), nearest, nearest_at])
	arena.free()
	await _frames(1)


## How far the robot's cubes, as they stand now, are from the screen's centre,
## in pixels; 0 when one covers it.
func _pixels_from_centre(arena: Arena) -> float:
	var camera := arena.camera_rig.camera
	var centre := root.get_visible_rect().size * 0.5
	var nearest := INF
	for module in arena.player.get_modules():
		var pose := arena.player.global_transform * module.pose()
		for cube in module.cubes:
			var middle := RobotModule.cell_center(cube.cell)
			var corners := PackedVector2Array()
			for i in 8:
				var corner := Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1) - Vector3.ONE * 0.5
				corners.append(camera.unproject_position(pose * (middle + corner * RobotModule.CELL_SIZE)))
			var outline := Geometry2D.convex_hull(corners)
			if Geometry2D.is_point_in_polygon(centre, outline):
				return 0.0
			for i in outline.size() - 1:
				nearest = minf(nearest, centre.distance_to(
					Geometry2D.get_closest_point_to_segment(centre, outline[i], outline[i + 1])))
	return nearest


## A deck whose underside is as low as the workshop's, 4.5 m, over the vehicle:
## the pivot and the camera stay under it, and the view comes up again outside.
func _check_the_pivot_under_a_deck() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	arena.player.set_physics_process(false)
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(30)
	var in_the_open := rig.global_position.y
	var deck := StaticBody3D.new()
	deck.collision_layer = Layers.WORLD
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(20.0, 0.5, 20.0)
	collider.shape = shape
	deck.add_child(collider)
	deck.position = OPEN_GROUND * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 4.75
	arena.add_child(deck)
	await _frames(30)
	var top := arena.player.global_position.y + arena.player.get_bounds().end.y
	_expect(rig.global_position.y < 4.4 and rig.global_position.y > top - 0.01 and rig.camera.global_position.y < 4.5,
		"under a deck at 4.5 m the pivot is at %.2f m and the camera at %.2f m, the robot's top at %.2f m" % [
			rig.global_position.y, rig.camera.global_position.y, top])
	deck.free()
	await _frames(60)
	_expect(absf(rig.global_position.y - in_the_open) < 0.01,
		"with the deck gone the pivot is back up (%.2f m, %.2f m before)" % [rig.global_position.y, in_the_open])
	arena.free()
	await _frames(1)


func _check_looking_round() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	rig.force_aim = true
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(60)
	var player := arena.player
	var aim := rig.get_aim_point([player.get_rid()])
	var before := -rig.camera.global_basis.z
	_right_button(true)
	rig.turn_by(Vector2(PI / rig.mouse_sensitivity, 0.0))
	await _frames(30)
	var after := -rig.camera.global_basis.z
	var turned := rad_to_deg(Vector2(before.x, before.z).angle_to(Vector2(after.x, after.z)))
	_expect(absf(turned) > 179.0, "with the right button held the mouse turns the view half round (%.1f deg)" % absf(turned))
	_expect(rig.get_aim_point([player.get_rid()]).distance_to(aim) < 0.001,
		"the aim point stays where it was (%.3f m off)" % rig.get_aim_point([player.get_rid()]).distance_to(aim))
	_expect(is_zero_approx(rig.yaw), "what the keys and the robot go by has not turned (%.3f)" % rig.yaw)
	var shots: Array[float] = []
	player.weapon_fired.connect(func(_module: RobotModule, muzzle: Vector3, direction: Vector3) -> void:
		shots.append(rad_to_deg(direction.angle_to(muzzle.direction_to(aim)))))
	Input.action_press(InputActions.FIRE)
	await _frames(30)
	Input.action_release(InputActions.FIRE)
	_expect(not shots.is_empty() and shots.max() < 0.1, "the gun fires at the point meanwhile (%d shots)" % shots.size())

	# The crosshair, which has the point behind the view now.
	var crosshair := _crosshair_of(arena)
	var screen := root.get_visible_rect().size
	var mark := crosshair.get_mark()
	_expect(mark["arrow"] != Vector2.ZERO and _edge_distance(mark["position"], screen) >= 31.9
			and mark["position"].y >= 170.0,
		"with the point behind, an arrow shows near the edge, off the lines at the top (%s)" % [mark])
	# A part of the HUD at the bottom, as wide as the screen: the arrow goes over it.
	var panel := Control.new()
	panel.position = Vector2(0.0, screen.y - 150.0)
	panel.size = Vector2(screen.x, 150.0)
	crosshair.get_parent().add_child(panel)
	crosshair.keep_off.append(panel)
	mark = crosshair.get_mark()
	_expect(mark["position"].y <= panel.position.y - 31.9, "the arrow keeps off a part of the HUD there (%s)" % [mark])
	rig.turn_by(Vector2(-(PI - deg_to_rad(20.0)) / rig.mouse_sensitivity, 0.0))
	await _frames(2)
	mark = crosshair.get_mark()
	var at := rig.camera.unproject_position(aim)
	_expect(mark["arrow"] == Vector2.ZERO and at.distance_to(mark["position"]) < 1.0
			and at.distance_to(screen * 0.5) > 50.0,
		"with the point in view the crosshair is on it, off the centre (%s)" % [mark])

	_right_button(false)
	await _frames(3)
	var half_way := rad_to_deg((-rig.camera.global_basis.z).angle_to(before))
	await _frames(BACK_FRAMES)
	var back := rad_to_deg((-rig.camera.global_basis.z).angle_to(before))
	_expect(half_way > 1.0 and half_way < 19.0 and back < 0.1,
		"released, the view turns back behind the aim (%.1f deg off after 3 frames, %.2f after %d)" % [half_way, back, BACK_FRAMES + 3])
	mark = crosshair.get_mark()
	_expect(mark["position"].is_equal_approx(screen * 0.5) and mark["arrow"] == Vector2.ZERO,
		"and the crosshair is at the centre again (%s)" % [mark])
	rig.turn_by(Vector2(100.0, 0.0))
	await _frames(2)
	_expect(rig.get_aim_point([player.get_rid()]).distance_to(aim) > 0.5, "after that the mouse moves the aim again")
	arena.free()
	await _frames(1)


## The vehicle drives on while it is held: released, the crosshair is on the
## same point, seen from where the vehicle is now.
func _check_releasing_on_the_move() -> void:
	var arena := await _arena(DISTRICT, VEHICLE)
	var rig := arena.camera_rig
	rig.force_aim = true
	arena.teleport_player(OPEN_GROUND, 0.0)
	rig.yaw = deg_to_rad(50.0)
	await _frames(60)
	var exclude: Array[RID] = [arena.player.get_rid()]
	var aim := rig.get_aim_point(exclude)
	var start := arena.player.global_position
	_right_button(true)
	Input.action_press(InputActions.MOVE_FORWARD)
	rig.turn_by(Vector2(-900.0, 100.0))
	await _frames(60)
	Input.action_release(InputActions.MOVE_FORWARD)
	_expect(rig.get_aim_point(exclude).distance_to(aim) < 0.001, "driving, the aim stays on the place in the world")
	_right_button(false)
	await _frames(BACK_FRAMES)
	var off := rig.camera.unproject_position(aim).distance_to(root.get_visible_rect().size * 0.5)
	_expect(arena.player.global_position.distance_to(start) > 3.0 and off < 12.0,
		"released %.1f m further on, the crosshair is on the same point (%.1f px off)" % [
			arena.player.global_position.distance_to(start), off])
	arena.free()
	await _frames(1)


## A robot on legs faces where the view looks: not while it is only looked round.
func _check_a_walker_keeps_its_heading() -> void:
	var arena := await _arena(M1, STRIDER)
	var rig := arena.camera_rig
	rig.force_aim = true
	arena.dummy.fire_enabled = false
	arena.teleport_player(Arena.PLAYER_SPAWN, 0.0)
	Input.action_press(InputActions.MOVE_FORWARD)
	await _frames(15)
	var heading := arena.player.rotation.y
	_right_button(true)
	rig.turn_by(Vector2(PI * 0.5 / rig.mouse_sensitivity, 0.0))
	await _frames(30)
	var velocity := arena.player.velocity
	Input.action_release(InputActions.MOVE_FORWARD)
	_right_button(false)
	_expect(absf(angle_difference(arena.player.rotation.y, heading)) < 0.01
			and Vector3(velocity.x, 0.0, velocity.z).normalized().dot(Vector3.FORWARD) > 0.99,
		"a walker with W held goes on the same way (turned %.2f deg, going %s)" % [
			rad_to_deg(angle_difference(arena.player.rotation.y, heading)), velocity])
	arena.free()
	await _frames(1)


## A new robot, as after the workshop, starts with the view behind it, whatever
## the button did before.
func _check_a_new_robot_looks_ahead() -> void:
	var arena := await _arena(DISTRICT, TANK)
	var rig := arena.camera_rig
	rig.force_aim = true
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(10)
	_right_button(true)
	rig.turn_by(Vector2(500.0, 0.0))
	await _frames(5)
	arena.replace_player(load(TANK), Transform3D(Basis(Vector3.UP, PI * 0.5), OPEN_GROUND))
	await _frames(2)
	var forward := -rig.camera.global_basis.z
	_expect(Vector3(forward.x, 0.0, forward.z).normalized().dot(Vector3.LEFT) > 0.999,
		"a new robot has the view behind it, with the button still held (looking %s)" % forward)
	_right_button(false)
	arena.free()
	await _frames(1)


func _crosshair_of(arena: Arena) -> Crosshair:
	for node in arena.get_node("HUD").get_children():
		if node is Crosshair:
			return node
	return null


static func _edge_distance(at: Vector2, screen: Vector2) -> float:
	return minf(minf(at.x, screen.x - at.x), minf(at.y, screen.y - at.y))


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


func _expect(condition: bool, description: String) -> void:
	_checks += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame
