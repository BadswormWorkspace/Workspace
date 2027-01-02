extends SceneTree

## Plays scenarios.json with the game's own vehicle and writes what it did, for
## the Unreal trial to be measured against (issue #398). run.ps1 copies it into a
## copy of the game, never into the game itself:
##   godot --headless --fixed-fps 60 --path <copy> -s res://reference.gd -- <scenarios.json> <out folder>
## Writes <out>/<scenario>/frames.csv, <out>/facts.json and, for the shots, the cubes
## each one leaves in <out>/shots-<name>.txt. Exit code 0 only when all were written.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := OS.get_cmdline_user_args()
	var inputs: Variant = JSON.parse_string(FileAccess.get_file_as_string(options[0])) if options.size() == 2 else null
	if inputs == null:
		printerr("reference: give scenarios.json and a folder")
		quit(2)
		return
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(400.0, 1.0, 400.0)
	shape.position.y = -0.5
	ground.add_child(shape)
	root.add_child(ground)
	await physics_frame
	var facts := {}
	for scenario: Dictionary in inputs["scenarios"]:
		# The game's own walls break what rams them: the trial's only stop it.
		if scenario.get("wall", false):
			continue
		if not await _play(scenario, options[1], facts):
			printerr("reference: %s was not written" % scenario["name"])
			quit(1)
			return
	for volley: Dictionary in inputs["shots"]:
		if not _shoot(volley, options[1]):
			printerr("reference: the shots %s were not written" % volley["name"])
			quit(1)
			return
	ground.free()
	var file := FileAccess.open(options[1].path_join("facts.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(facts, "  ") + "\n")
	file.close()
	print("reference: %d scenarios written" % facts.size())
	quit(0)


func _play(scenario: Dictionary, out: String, facts: Dictionary) -> bool:
	var robot := PlayerRobot.new()
	robot.design = _design(scenario["cannon"])
	robot.controls = RobotControls.new()
	root.add_child(robot)
	robot.global_position = Vector3(0.0, 0.05, 0.0)
	for i in 10:
		await physics_frame
	var lines := PackedStringArray(["frame,phase,x_m,z_m,yaw_rad"])
	var frame := 0
	for phase: Dictionary in scenario["phases"]:
		for i in int(phase["frames"]):
			if scenario["lose"] != "" and frame == int(scenario["lose_at"]):
				_lose(robot, scenario["lose"])
			robot.controls.move = Vector2(-phase["steer"], -phase["throttle"])
			# The signal comes before the nodes move, so the next one shows this step.
			await physics_frame
			lines.append("%d,%s,%.6f,%.6f,%.7f" % [frame, phase["name"], robot.global_position.x, robot.global_position.z, robot.rotation.y])
			frame += 1
	var pull := robot.get_pull()
	facts[scenario["name"]] = {
		"mass": robot.get_mass(), "mobility": robot.get_mobility(), "curvature": pull.curvature, "drags": pull.drags,
		"wheelbase": WheelMotion.wheelbase(robot), "steers": WheelMotion.has_steering_wheels(robot), "modules": robot.get_modules().size(),
	}
	_clear()
	robot.free()
	var folder := out.path_join(scenario["name"])
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("frames.csv"), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("\n".join(lines) + "\n")
	file.close()
	return true


## Strikes a machine at rest as the game's shots do, and writes what each one leaves.
func _shoot(volley: Dictionary, out: String) -> bool:
	var robot := PlayerRobot.new()
	robot.design = load("res://data/robots/%s.tres" % volley["machine"])
	robot.controls = RobotControls.new()
	root.add_child(robot)
	robot.global_transform = Transform3D.IDENTITY
	robot.process_mode = Node.PROCESS_MODE_DISABLED
	var lines := PackedStringArray()
	var direction := Vector3(volley["direction"][0], volley["direction"][1], volley["direction"][2])
	for time in int(volley["times"]):
		for at: Array in volley["at"]:
			robot.take_hit(volley["damage"], Vector3(at[0], at[1], at[2]), direction * 90.0)
			var left := PackedStringArray()
			for module in robot.get_modules():
				left.append("%s:%d" % [module.type.id, module.cubes.size()])
			lines.append(" ".join(left))
	_clear()
	robot.free()
	var file := FileAccess.open(out.path_join("shots-%s.txt" % volley["name"]), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("\n".join(lines) + "\n")
	file.close()
	return true


## The vehicle, with the heavy cannon in the place of its gun when asked.
func _design(cannon: bool) -> RobotDesign:
	var design: RobotDesign = load("res://data/robots/vehicle.tres").duplicate(true)
	for entry in design.modules:
		if cannon and entry["type"] == &"vehicle_gun":
			entry["type"] = &"heavy_cannon"
	return design


func _lose(robot: RobotBody, side: String) -> void:
	for module in robot.get_modules():
		var x := module.footprint_center().x
		if module.type.is_locomotion() and (side == "all" or (x < 0.0) == (side == "left")):
			robot.destroy_module(module)
	_clear()


## What came off would be in the way: the trial's own loose parts are not.
func _clear() -> void:
	for node in root.get_children():
		if node is Debris:
			node.free()
