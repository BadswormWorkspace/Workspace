extends SceneTree
## What a collapse does to a siege tank staged at a place in an encounter yard
## (issue #218). Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s <this file> -- depot Leg0,Leg2 2 0 180
## Args: -- <depot|overpass> <pieces, comma separated> <x> <z> <yaw degrees>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Arena.enemies_hold_fire = true
	var arena: Arena = load("res://scenes/yards/%s.tscn" % args[0]).instantiate()
	root.add_child(arena)
	for i in 10:
		await physics_frame
	var tank := arena.keep_only_enemy(&"siege_tank")
	var at := Vector3(float(args[2]), 0.05, float(args[3]))
	arena.teleport_player(Vector3(at.x, 0.05, at.z + 22.0), 0.0)
	tank.global_position = at
	tank.rotation.y = deg_to_rad(float(args[4]))
	tank.reset_physics_interpolation()
	for i in 10:
		await physics_frame
	var before := _by_type(tank)
	var mobility := tank.get_mobility()
	var building := arena.get_node("Tower" if args[0] == "depot" else "Overpass") as Building
	for piece: String in args[1].split(","):
		building.break_piece(building.find_piece(piece))
	for i in 600:
		await physics_frame
	if not is_instance_valid(tank) or not tank.alive:
		print("BLOW %s at (%s, %s) yaw %s: DESTROYED" % [args[0], args[2], args[3], args[4]])
		quit()
		return
	var after := _by_type(tank)
	var lost := PackedStringArray()
	var total := 0.0
	var whole := 0.0
	for key in before:
		var d: float = before[key] - after.get(key, 0.0)
		total += d
		whole += before[key]
		if d > 0.0:
			lost.append("%s %.0f/%.0f" % [key, d, before[key]])
	# Can it drive on? It follows a player far to the south for 10 s.
	var from := tank.global_position
	arena.teleport_player(Vector3(arena.layout.bounds.position.x + 4.0, 0.05, arena.layout.bounds.end.z - 4.0), 0.0)
	for i in 600:
		await physics_frame
	var moved := from.distance_to(tank.global_position) if is_instance_valid(tank) else -1.0
	print("BLOW %s at (%s, %s) yaw %s: lost %.0f of %.0f, weapons %d, core %.0f, mobility %.2f->%.2f, then drove %.1f m; %s" % [
		args[0], args[2], args[3], args[4], total, whole, tank.get_weapons().size(), tank.core_health(), mobility, tank.get_mobility(), moved, ", ".join(lost)])
	quit()


func _by_type(robot: RobotBody) -> Dictionary:
	var sums := {}
	for module: RobotModule in robot.get_modules():
		for cube in module.cubes:
			var key := String(module.type.id)
			sums[key] = sums.get(key, 0.0) + cube.health
	return sums
