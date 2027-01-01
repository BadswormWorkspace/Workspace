extends SceneTree

## Stills of the salvage rule for the evidence of #320: a turret that came off
## and is unlocked, the pick in the workshop with every type of a tank and with
## fewer, and the pick on the end screen. Run from the game folder with a window
## (rendering needs one):
##   godot --path . --resolution 1280x720 -s res://tests/capture_salvage_rule.gd -- <folder>
## It is not part of the test suite, and never changes the player's unlocks.

const DISTRICT := "res://scenes/district.tscn"
const TANK := "res://data/enemies/siege_tank.tres"
const PLACE := Vector3(0.0, 0.05, 20.0)

var _folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	for module in tank.get_joints():
		tank.destroy_module(module)
	await _seconds(1.5)
	await _still("unlocked-line")
	tank.destroy_module(tank.get_core())
	await _seconds(1.0)
	await _still("core-after-the-ring")
	arena.open_workshop()
	await _seconds(0.5)
	await _still("pick-four")
	arena.free()

	arena = await _arena()
	tank = arena.get_enemies()[0]
	tank.destroy_module(tank.get_core())
	await _seconds(1.0)
	await _still("core-at-once")
	arena.open_workshop()
	await _seconds(0.5)
	await _still("pick-seven")
	arena.unlock_pick.choose(0)
	await _seconds(0.5)
	await _still("after-the-pick")
	arena.free()

	arena = await _arena()
	tank = arena.get_enemies()[0]
	tank.destroy_module(tank.get_core())
	arena.player.destroy_module(arena.player.get_core())
	await _seconds(1.5)
	await _still("end-screen-pick")
	arena.unlock_pick.choose(0)
	await _seconds(0.2)
	await _still("end-screen")
	quit()


func _arena() -> Arena:
	Unlocks.forget()
	var wave: Array[String] = [TANK]
	Arena.run_waves = [wave, wave]
	Arena.player_design_path = DistrictLevel.PLAYER_DESIGNS[0]
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	arena.camera_rig.capture_mouse_on_start = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arena.camera_rig.force_aim = true
	while arena.get_enemies().is_empty():
		await physics_frame
	arena.stage_enemy(arena.get_enemies()[0])
	arena.camera_rig.pitch = deg_to_rad(-6.0)
	await _seconds(4.0)
	return arena


func _seconds(duration: float) -> void:
	await create_timer(duration).timeout


func _still(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(_folder.path_join("%s.png" % label))
	print("%s: %s" % [label, error_string(error)])
