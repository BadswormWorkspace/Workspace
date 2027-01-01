extends SceneTree
## Captures the fight HUD (#324) in the district, as JPEG: the fight, a hit on
## the core, the wave cleared with the salvage collected, and the final wave. It
## places the robot and the enemies to reach each state; it is not a person
## playing. Changes nothing in the game.
##
##   godot --path game --resolution 1600x900 -s <absolute path>/capture_hud.gd -- shots=<absolute folder>

var shots := ""
var arena: Arena
var height := 0


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			shots = argument.trim_prefix("shots=")
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_hold_fire = false
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	arena = (load("res://scenes/district.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(20)
	height = int(root.get_visible_rect().size.y)

	var enemy := arena.get_enemies()[0]
	arena.camera_rig.force_aim = true
	arena.stage_enemy(enemy)
	for i in 900:
		await physics_frame
		_aim(enemy.get_core_global())
		if enemy.is_telegraphing() and i > 90:
			break
	await _frames(12)
	await _shot("01-fight")

	var core: RobotModule = arena.player._core
	arena.player.damage_cube(core, core.cubes[0], 8.0)
	await _frames(3)
	await _shot("02-core-hit")

	arena.camera_rig.force_aim = false
	_destroy_core(enemy)
	arena.teleport_player(DistrictLevel.PLAYER_SPAWN, PI)
	await _frames(240)
	var wreck: Debris = arena.salvage.filter(func(d: Debris) -> bool: return not d.module_types.is_empty())[0]
	var at := wreck.nearest_cube_global(arena.player.get_center_global())
	arena.teleport_player(Vector3(at.x, 0.05, at.z + 2.0), 0.0)
	await _frames(30)
	await _shot("03-cleared-collected")

	arena.jump_to_wave(Arena.run_waves.size())
	await _frames(240)
	await _shot("04-final-wave")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(state: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s-%d.jpg" % [shots, state, height], 0.82)


## Turns the camera towards a point, as the mouse would.
func _aim(point: Vector3) -> void:
	var camera := arena.camera_rig.camera
	var size := root.get_visible_rect().size
	var offset := camera.unproject_position(point) - size * 0.5
	var focal := size.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	var angle := Vector2(atan(offset.x / focal), atan(offset.y / focal)).limit_length(0.07)
	arena.camera_rig.turn_by(angle / arena.camera_rig.mouse_sensitivity)


func _destroy_core(robot: RobotBody) -> void:
	for module in robot.get_modules():
		if module.type.is_core():
			robot.destroy_module(module)
			return
