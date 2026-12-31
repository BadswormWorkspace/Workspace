extends SceneTree
## How long the vehicle gun takes to open a wall of the square yard (issue #218):
## it fires at the lowest standing cube, of the panel or of what fell of it,
## inside a lane and at or above a height, until none is left; then it
## drives at the wall for 5 s, to see whether the vehicle gets past. Run from the
## game folder:
##   godot --headless --fixed-fps 60 --path . -s <this file> -- EastRun Panel0 20 -12.5 0
## Args: building, piece, the player's x and z, lowest height, then half the
## lane's width (default 1.6) and the highest cube centre to shoot (default 3.6;
## the vehicle is 3.5 high), in metres. The player faces the wall from x.

const LIMIT := 90.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Arena.enemies_enabled = false
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	var arena: Arena = load("res://scenes/yards/square.tscn").instantiate()
	root.add_child(arena)
	for i in 10:
		await physics_frame
	var building := arena.get_node(args[0]) as Building
	var lane := float(args[3])
	var lowest := float(args[4])
	var half := float(args[5]) if args.size() > 5 else 1.6
	var highest := float(args[6]) if args.size() > 6 else 3.6
	var wall := building.find_piece(args[1])
	var x := float(args[2])
	var wall_x := wall.global_position.x
	arena.teleport_player(Vector3(x, 0.05, lane), PI / 2.0 if x > wall_x else -PI / 2.0)
	arena.player.controls = RobotControls.new()
	arena.player.controls.aiming = true
	arena.player.controls.fire = true
	var ticks := 0
	var detached := -1.0
	var left := 1
	while ticks < int(LIMIT * 60.0) and left > 0:
		var bodies: Array[Node3D] = []
		var panel := building.find_piece(args[1])
		if panel:
			bodies.append(panel)
		elif detached < 0.0:
			# What was cut off dropped and stands on as a body of its own.
			detached = ticks / 60.0
		for child in building.get_children():
			if child is FallingPiece and child.cubes and child.name.begins_with(args[1]):
				bodies.append(child)
		var best := INF
		left = 0
		for body in bodies:
			var cubes: PieceView = body.cubes
			for cell in cubes.standing_cells():
				var at := body.global_transform * PieceType.cell_center(cell, cubes.type.size)
				if absf(at.z - lane) > half or at.y < lowest or at.y > highest:
					continue
				left += 1
				var key := at.y * 10.0 + absf(at.z - lane)
				if key < best:
					best = key
					arena.player.controls.aim_point = at
		await physics_frame
		ticks += 1
	print("OPEN %s %s from x=%s at or above %.1f m: %s after %.1f s (the panel came loose at %.1f s, -1 = it did not), %d shots, %d cubes left in the lane" % [
		args[0], args[1], args[2], lowest, "clear" if left == 0 else "NOT clear", ticks / 60.0, detached,
		arena.player.shots_fired, left])
	arena.player.controls.fire = false
	arena.player.controls.move = Vector2(0.0, -1.0)
	var ahead := -60.0 if x > wall_x else 60.0
	for i in 300:
		# The gun looks where the vehicle drives: left on the last cube shot, it
		# turns sideways while passing and catches on the gap's sides.
		arena.player.controls.aim_point = Vector3(arena.player.global_position.x + ahead, 3.0, lane)
		await physics_frame
	var at := arena.player.global_position
	var past := at.x < wall_x if x > wall_x else at.x > wall_x
	print("OPEN drive: the vehicle is %s the wall line, at %s" % ["past" if past else "NOT past", at.snappedf(0.1)])
	quit()
