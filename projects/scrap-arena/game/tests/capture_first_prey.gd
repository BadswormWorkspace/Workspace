extends SceneTree

## Stills of the first prey for the evidence of #304: the marks on a tank at
## three distances, the line on what came off, the panel of a cleared wave and
## the workshop after it. Run from the game folder with a window (rendering
## needs one):
##   godot --path . --resolution 1600x900 -s res://tests/capture_first_prey.gd -- <folder>
## It is not part of the test suite, and never changes the player's unlocks.

const TANK := "res://data/enemies/siege_tank.tres"
const PLACE := Vector3(0.0, 0.05, 20.0)

var _folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var wave: Array[String] = [TANK]
	Arena.run_waves = [wave, wave]
	Arena.player_design_path = DistrictLevel.PLAYER_DESIGNS[0]
	Unlocks.forget()
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	arena.camera_rig.capture_mouse_on_start = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arena.camera_rig.force_aim = true
	while arena.get_enemies().is_empty():
		await physics_frame
	var tank := arena.get_enemies()[0]
	tank.target = null
	arena.teleport_player(PLACE, 0.0)
	await _seconds(4.0)
	var ring: RobotModule = tank.get_joints()[0]
	for distance: int in [45, 25, 10]:
		tank.global_position = PLACE + Vector3.FORWARD * distance
		tank.rotation.y = PI * 0.8
		tank.reset_physics_interpolation()
		for i in 30:
			_look_at(arena, tank.to_global(ring.pose() * ring.footprint_center()))
			await physics_frame
		await _still("neck-%d-m" % distance)
		if distance == 25:
			tank.damage_cube(ring, ring.cubes[0], 1.0)
			await _seconds(0.1)
			await _still("neck-hit")
	tank.global_position = PLACE + Vector3.FORWARD * 20.0
	tank.reset_physics_interpolation()
	await _seconds(0.5)
	tank.destroy_module(ring)
	await _seconds(1.5)
	await _still("neck-broken")
	tank.destroy_module(tank.get_core())
	await _seconds(1.0)
	await _still("panel-parts-on-the-floor")
	arena._unhandled_input(_enter())
	await _seconds(0.1)
	await _still("panel-asks-again")
	for piece: Debris in arena.salvage.duplicate():
		arena._collect(piece)
	await _seconds(5.5)
	await _still("panel-collected")
	arena.open_workshop()
	await _seconds(0.5)
	arena.unlock_pick.choose(0)
	await _seconds(3.5)
	await _still("workshop-new-cannon")
	quit()


func _enter() -> InputEvent:
	var event := InputEventAction.new()
	event.action = InputActions.CONTINUE
	event.pressed = true
	return event


func _look_at(arena: Arena, point: Vector3) -> void:
	var rig := arena.camera_rig
	var to_point := point - rig.camera.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


func _seconds(duration: float) -> void:
	await create_timer(duration).timeout


func _still(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(_folder.path_join("%s.png" % label))
	print("%s: %s" % [label, error_string(error)])
