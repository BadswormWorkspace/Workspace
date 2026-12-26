extends SceneTree

## Stage 1 checks, run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage1.gd
## Prints one line per check and exits with code 0 only when all pass.

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The enemies of stage 4 are not part of these checks.
	Arena.enemies_enabled = false
	# The bonuses of stage 5 are not part of these checks.
	BonusRules.enabled = false
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	# The dummy would shoot the robot while movement and camera are measured.
	arena.dummy.fire_enabled = false
	await _physics_frames(60)

	_check_crosshair_covers_screen(arena)
	await _check_aim_line_clears_robot(arena)
	await _check_camera_relative_movement(arena)
	await _check_fire_input(arena)
	await _check_projectile_hits_crate(arena)
	await _check_camera_collision(arena)

	print("stage 1: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_crosshair_covers_screen(arena: Arena) -> void:
	var crosshair: Crosshair = null
	for node in arena.get_node("HUD").get_children():
		if node is Crosshair:
			crosshair = node
	var screen := root.get_visible_rect().size
	_expect(crosshair != null and crosshair.size.is_equal_approx(screen),
		"the crosshair control covers the screen, so it draws at the centre (%s on %s)" % [
			crosshair.size if crosshair else Vector2.ZERO, screen])


func _check_aim_line_clears_robot(arena: Arena) -> void:
	arena.teleport_player(Arena.PLAYER_SPAWN, 0.0)
	arena.camera_rig.pitch = deg_to_rad(-15.0)
	await _physics_frames(5)
	var camera := arena.camera_rig.camera
	var center := root.get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var far_point := origin + camera.project_ray_normal(center) * 100.0
	var query := PhysicsRayQueryParameters3D.create(origin, far_point, Layers.PLAYER)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	_expect(hit.is_empty(), "the line under the crosshair does not pass through the player's robot")


func _check_camera_relative_movement(arena: Arena) -> void:
	for case: Array in [[0.0, Vector3.FORWARD], [PI * 0.5, Vector3.LEFT]]:
		var yaw: float = case[0]
		var expected: Vector3 = case[1]
		arena.teleport_player(Arena.PLAYER_SPAWN, yaw)
		await _physics_frames(5)
		var start := arena.player.global_position
		Input.action_press(InputActions.MOVE_FORWARD)
		await _physics_frames(30)
		Input.action_release(InputActions.MOVE_FORWARD)
		var moved := arena.player.global_position - start
		moved.y = 0.0
		_expect(moved.length() > 2.0 and moved.normalized().dot(expected) > 0.98,
			"forward at camera yaw %.2f moves along %s (moved %s)" % [yaw, expected, moved])
	arena.teleport_player(Arena.PLAYER_SPAWN, 0.0)
	await _physics_frames(5)


func _check_fire_input(arena: Arena) -> void:
	arena.camera_rig.force_aim = true
	var before := arena.player.shots_fired
	Input.action_press(InputActions.FIRE)
	await _physics_frames(30)
	Input.action_release(InputActions.FIRE)
	var fired := arena.player.shots_fired - before
	_expect(fired >= 3, "holding fire shoots repeatedly (%d shots in 30 ticks)" % fired)
	arena.projectiles.clear()


func _check_projectile_hits_crate(arena: Arena) -> void:
	var crate := arena.crates[0]
	var start := crate.global_position
	var hits: Array[Object] = []
	var on_hit := func(collider: Object, _p: Vector3, _n: Vector3, _v: Vector3) -> void:
		hits.append(collider)
	arena.projectiles.hit.connect(on_hit)
	# Fire level with the crate, as the player's muzzle does. A shot from above
	# presses the crate into the floor and friction absorbs most of the push.
	var from := start + Vector3(0.0, 0.0, 4.0)
	arena.projectiles.spawn(from, from.direction_to(start) * 70.0, Layers.PLAYER_SHOTS)
	for i in 30:
		await physics_frame
		if hits.has(crate):
			break
	arena.projectiles.hit.disconnect(on_hit)
	_expect(hits.has(crate), "a projectile aimed at a crate hits it")
	await physics_frame
	var speed := crate.linear_velocity.length()
	var spin := crate.angular_velocity.length()
	_expect(speed > 0.3 or spin > 0.3,
		"the hit pushes the crate (speed %.2f m/s, spin %.2f rad/s)" % [speed, spin])


func _check_camera_collision(arena: Arena) -> void:
	var rig := arena.camera_rig
	# Open space: the arm keeps (almost) its full length.
	arena.teleport_player(Arena.PLAYER_SPAWN, PI)
	await _physics_frames(10)
	var open_length := rig.spring_arm.get_hit_length()
	_expect(open_length > rig.spring_length - 0.5,
		"in open space the camera stays at full distance (%.2f of %.2f)" % [open_length, rig.spring_length])

	# Pillar right behind the robot: the arm must shorten and the camera must
	# stay outside the pillar.
	arena.teleport_player(arena.get_spot_in_front_of_pillar(), 0.0)
	await _physics_frames(10)
	var blocked_length := rig.spring_arm.get_hit_length()
	var camera_position := rig.camera.global_position
	_expect(blocked_length < rig.spring_length - 2.0,
		"with the pillar behind, the arm shortens (%.2f of %.2f)" % [blocked_length, rig.spring_length])
	_expect(not arena.get_pillar_aabb().has_point(camera_position),
		"the camera stays outside the pillar (camera at %s)" % camera_position)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
