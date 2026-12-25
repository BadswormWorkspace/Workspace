extends SceneTree

## Renders a robot design on its own to a PNG, to review a model in the game's
## renderer: whole, after a volley of shots, or with what its joint carries
## knocked off. Run from the game folder with a window (rendering needs one):
##   godot --path . --resolution 1600x900 -s res://tools/capture_design.gd -- <design.tres> <out.png> [options]
## Options:
##   --yaw=<degrees>   turn the robot under the camera, which looks at its front
##                     left at 0 (default 0)
##   --shots=<n>       fire n 45-damage shots at it from the front left
##   --drop-joint      destroy its first joint, so what it carries falls off
##   --wait=<frames>   physics frames before the capture (default 30)

const SHOT_DAMAGE := 45.0

var _robot: RobotBody
var _projectiles: ProjectileSystem


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <design.tres> <out.png> [--yaw=<degrees>] [--shots=<n>] [--drop-joint] [--wait=<frames>]")
		quit(2)
		return
	var options := {"yaw": 0.0, "shots": 0, "drop-joint": false, "wait": 30}
	for arg in args.slice(2):
		var parts := arg.trim_prefix("--").split("=")
		options[parts[0]] = true if parts.size() == 1 else parts[1].to_float()
	var world := _build_world()
	_robot = RobotBody.new()
	_robot.design = load(args[0])
	_robot.projectiles = _projectiles
	_robot.collision_layer = Layers.ENEMIES
	_robot.collision_mask = Layers.WORLD | Layers.PROPS
	_robot.rotation_degrees.y = options["yaw"]
	world.add_child(_robot)
	await _physics_frames(5)
	var bounds := _robot.get_bounds()
	_frame_camera(world, bounds)
	await _volley(int(options["shots"]), bounds)
	if options["drop-joint"] and not _robot.get_joints().is_empty():
		var joint := _robot.get_joints()[0]
		for cube in joint.cubes.duplicate():
			if _robot.get_modules().has(joint):
				_robot.damage_cube(joint, cube, cube.health)
	await _physics_frames(int(options["wait"]))
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(args[1])
	print("%s: %s" % [args[1], "saved" if error == OK else "failed with error %d" % error])
	quit(0 if error == OK else 1)


func _build_world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	world.add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	world.add_child(sun)
	world.add_child(Graybox.static_box("Floor", Vector3(400, 1, 400), Vector3(0, -0.5, 0), Color(0.32, 0.34, 0.36)))
	_projectiles = ProjectileSystem.new()
	world.add_child(_projectiles)
	return world


## A camera ahead and to the left of an unturned robot, high enough to see
## its top, far enough to fit it with a small margin.
func _frame_camera(world: Node3D, bounds: AABB) -> void:
	var camera := Camera3D.new()
	camera.fov = 40.0
	world.add_child(camera)
	var centre := _robot.to_global(bounds.get_center())
	var distance := bounds.size.length() * 0.9 / tan(deg_to_rad(camera.fov) * 0.5) * 0.5
	camera.look_at_from_position(centre + Vector3(-0.8, 0.6, -1.0).normalized() * distance, centre)
	camera.make_current()


## Shots from the front left at points spread over the robot, the same every run.
func _volley(count: int, bounds: AABB) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for shot in count:
		var target := bounds.position + bounds.size * Vector3(random.randf_range(0.15, 0.85), random.randf_range(0.2, 0.9), random.randf_range(0.0, 0.5))
		var aim := _robot.to_global(target)
		var from := aim + _robot.global_basis * Vector3(-0.4, 0.15, -1.0).normalized() * 12.0
		_projectiles.spawn(from, (aim - from).normalized() * 70.0, Layers.PLAYER_SHOTS, SHOT_DAMAGE)
		await _physics_frames(3)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
