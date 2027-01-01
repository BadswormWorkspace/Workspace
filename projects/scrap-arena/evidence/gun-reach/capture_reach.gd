extends SceneTree
## Captures the gun's reach (#351) in the district, as JPEG: what the crosshair
## says from behind the robot, and from the side how far the gun tilts. It turns
## the view and aims the gun itself to reach each state; it is not a person
## playing. Changes nothing in the game.
##
##   godot --path game --resolution 1600x900 -s <absolute path>/capture_reach.gd -- shots=<absolute folder>

## Each capture's name, the player's machine and the view's pitch in degrees.
const VIEWS := [
	["01-tank-level", "tank", -3.0],
	["02-tank-too-low", "tank", -35.0],
	["03-tank-too-high", "tank", 25.0],
	["04-vehicle-too-low", "vehicle", -50.0],
]

## Seen from the right side: each capture's name, the machine, and where its
## gun is aimed, as (height, metres ahead).
const SIDE_VIEWS := [
	["05-tank-side-up", "tank", Vector2(14.0, 20.0)],
	["06-tank-side-down", "tank", Vector2(0.0, 8.0)],
	["07-vehicle-side-up", "vehicle", Vector2(30.0, 16.0)],
	["08-vehicle-side-down", "vehicle", Vector2(0.0, 4.0)],
]

var shots := ""


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			shots = argument.trim_prefix("shots=")
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	for view in VIEWS:
		var arena := await _arena(view[1])
		arena.camera_rig.force_aim = true
		arena.camera_rig.pitch = deg_to_rad(view[2])
		await _frames(120)
		await _shot(view[0])
		print("%s: \"%s\"" % [view[0], arena._crosshair.warning.text])
		arena.free()
	for view in SIDE_VIEWS:
		var arena := await _arena(view[1])
		var player := arena.player
		var controls := RobotControls.new()
		controls.aiming = true
		controls.aim_point = player.global_position + player.global_basis * Vector3(0.0, 0.0, -view[2].y) \
			+ Vector3.UP * view[2].x
		player.controls = controls
		await _frames(120)
		for layer in arena.find_children("*HUD", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = false
		var camera := Camera3D.new()
		camera.fov = 45.0
		arena.add_child(camera)
		var middle := player.global_position + Vector3.UP * 2.5 - player.global_basis.z * 2.0
		camera.look_at_from_position(middle + player.global_basis.x * 11.0, middle)
		camera.current = true
		await _frames(10)
		await _shot(view[0])
		var gun := player.get_weapons()[0]
		print("%s: tilted %.1f degrees" % [view[0], rad_to_deg(gun.elevation)])
		arena.free()
	quit()


func _arena(design: String) -> Arena:
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = (load("res://scenes/district.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _frames(30)
	return arena


func _shot(state: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [shots, state], 0.82)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
