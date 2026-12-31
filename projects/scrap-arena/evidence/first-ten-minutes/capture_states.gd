extends SceneTree
## Captures the states of a player's first run in the district, each twice:
## "<state>-today.png" with the game's HUD and "<state>-clean.png" without it,
## as the background of the prototype's proposed screens. It also prints what
## the salvage of the first wave is, and what mounting one track on the vehicle
## does to its steering. Changes nothing in the game. It writes PNG;
## the files in captures/ beside this one were converted to JPEG (quality 82) by
## hand, with a step that is not in the repository.
##
##   godot --path game --resolution 1600x900 -s <absolute path>/capture_states.gd -- shots=<absolute folder>

var shots := ""
var arena: Arena


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			shots = argument.trim_prefix("shots=")
	_run.call_deferred()


func _run() -> void:
	_load()
	await _frames(20)
	await _shot("01-start")

	# Wave 1: the enemy ahead, its warning shown, the crosshair on its core.
	var enemy := arena.get_enemies()[0]
	arena.camera_rig.force_aim = true
	arena.stage_enemy(enemy)
	for i in 900:
		await physics_frame
		_aim(enemy.get_core_global())
		if enemy.is_telegraphing() and i > 90:
			break
	await _frames(12)
	await _shot("02-fight")

	_destroy_core(enemy)
	arena.teleport_player(DistrictLevel.PLAYER_SPAWN, PI)
	await _frames(240)
	await _shot("03-cleared")

	var wreck: Debris = arena.salvage.filter(func(d: Debris) -> bool: return not d.module_types.is_empty())[0]
	var at := wreck.nearest_cube_global(arena.player.get_center_global())
	print("salvage: %d piece(s), modules %s, %.1f m from the start" % [arena.salvage.size(),
		wreck.module_types.map(func(t: ModuleType) -> String: return String(t.id)), at.distance_to(DistrictLevel.PLAYER_SPAWN)])
	arena.teleport_player(Vector3(at.x, 0.05, at.z + 9.0), 0.0)
	arena.camera_rig.force_aim = false
	await _frames(40)
	await _shot("04-salvage")
	at = wreck.nearest_cube_global(arena.player.get_center_global())
	arena.teleport_player(Vector3(at.x, 0.05, at.z + 2.0), 0.0)
	await _frames(20)
	await _shot("05-collected")

	arena.open_workshop()
	var workshop := arena.workshop
	# The real mouse over the window would point at something else.
	workshop.set_process_unhandled_input(false)
	workshop._mouse = Vector2(-1.0, -1.0)
	await _frames(20)
	await _shot("06-workshop")
	workshop.select(&"heavy_cannon")
	_hover(workshop, true)
	await _frames(10)
	await _shot("07-fits")
	_hover(workshop, false)
	await _frames(10)
	await _shot("08-refused")
	_hover(workshop, true)
	workshop.place_selected()
	await _frames(10)
	await _shot("09-mounted")
	# The same without the ghost, as the proposal has it after a mount.
	workshop._point_at_nothing()
	await _frames(10)
	await _shot("09b-mounted-no-ghost")
	workshop.select(&"track")
	_hover(workshop, true)
	await _frames(10)
	await _shot("10-track")
	workshop.place_selected()
	workshop.finish()
	await _frames(90)
	await _shot("11-wave2")
	var stats := DesignStats.of(arena.player.design)
	print("after one track: handling %d (car is %d, tracks %d), top speed %s, hint \"%s\"" % [arena.player.get_handling(),
		ModuleType.Handling.CAR, ModuleType.Handling.TRACKS, stats["top_speed"], arena._hint.text])

	for module in arena.player.get_modules():
		if module.type.is_core():
			arena.player.destroy_module(module)
			break
	await _frames(int(Arena.END_PAUSE_SECONDS * 60.0) + 30)
	await _shot("12-defeat")

	# Wave 2 and a defeat with the vehicle unchanged, for the proposal's screens.
	paused = false
	arena.free()
	_load()
	await _frames(20)
	arena.jump_to_wave(2)
	await _frames(240)
	await _shot("13-wave2-unchanged")
	for module in arena.player.get_modules():
		if module.type.is_core():
			arena.player.destroy_module(module)
			break
	await _frames(int(Arena.END_PAUSE_SECONDS * 60.0) + 30)
	await _shot("14-defeat-unchanged")
	quit()


func _load() -> void:
	(load("res://scripts/arena.gd") as GDScript).player_design_path = "res://data/robots/vehicle.tres"
	arena = (load("res://scenes/district.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(state: String) -> void:
	for hud_shown: bool in [true, false]:
		for layer in arena.find_children("*HUD", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = hud_shown
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [shots, state, "today" if hud_shown else "clean"])
	for layer in arena.find_children("*HUD", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = true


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


## Points at the first face of the robot where the selected module fits, or
## does not.
func _hover(workshop: Workshop, fits: bool) -> void:
	var cells := {}
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			for cell in module.footprint:
				cells[cell] = true
	var keys := cells.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y > b.y if a.y != b.y else a.z > b.z)
	var normals: Array[Vector3i] = [Vector3i.UP, Vector3i.BACK, Vector3i.RIGHT, Vector3i.LEFT, Vector3i.FORWARD]
	if not fits:
		normals = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.BACK]
	for normal in normals:
		for cell: Vector3i in keys:
			if cells.has(cell + normal) or (fits and normal == Vector3i.UP and cell.z < 2):
				continue
			workshop.hover_face(cell, normal)
			if (workshop.candidate_reason == DesignRules.OK) == fits:
				return
