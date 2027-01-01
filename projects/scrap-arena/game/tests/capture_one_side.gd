extends SceneTree

## Stills for the evidence of #365: a tank's track a few frames apart while it
## drives, close by, and a tank and a vehicle that lost one side, from above,
## with the way they have gone. Run from the game folder with a window
## (rendering needs one):
##   godot --path . --resolution 1280x720 -s res://tests/capture_one_side.gd -- <folder>
## It is not part of the test suite.

const DISTRICT := "res://scenes/district.tscn"
const PLACE := Vector3(0.0, 0.05, 20.0)

var _folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	BonusRules.enabled = false
	var arena := await _arena("tank")
	var tank := arena.player
	var eye := Camera3D.new()
	eye.fov = 40.0
	arena.add_child(eye)
	eye.make_current()
	tank.controls.move = Vector2(0.0, -0.3)
	await _frames(60)
	for i in 4:
		await _frames(2)
		eye.global_position = tank.to_global(Vector3(-6.0, 1.3, -1.0))
		eye.look_at(tank.to_global(Vector3(-1.5, 0.5, -0.6)))
		eye.reset_physics_interpolation()
		await _still("track-%d" % i)
	arena.free()
	for design: String in ["tank", "vehicle"]:
		arena = await _arena(design)
		var robot := arena.player
		for module in robot.get_modules():
			if module.type.is_locomotion() and module.footprint_center().x < 0.0:
				robot.destroy_module(module)
		eye = Camera3D.new()
		eye.fov = 50.0
		arena.add_child(eye)
		eye.make_current()
		eye.global_position = PLACE + Vector3(-5.0, 26.0, 8.0)
		eye.look_at(PLACE + Vector3(-5.0, 0.0, -5.0))
		robot.controls.move = Vector2(0.0, -1.0)
		for i in 8:
			_mark(arena, robot.global_position)
			await _frames(15)
		await _still("%s-left-lost" % design)
		arena.free()
	quit()


## A flat disc where the robot has been.
func _mark(arena: Arena, at: Vector3) -> void:
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.25
	shape.bottom_radius = 0.25
	shape.height = 0.04
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.2, 1.0, 0.6)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shape.material = paint
	disc.mesh = shape
	disc.position = Vector3(at.x, 0.06, at.z)
	arena.add_child(disc)


func _arena(design: String) -> Arena:
	Arena.enemies_enabled = false
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	arena.camera_rig.capture_mouse_on_start = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arena.player.controls = RobotControls.new()
	arena.teleport_player(PLACE, 0.0)
	await _frames(60)
	return arena


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _still(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(_folder.path_join("%s.png" % label))
	print("%s: %s" % [label, error_string(error)])
