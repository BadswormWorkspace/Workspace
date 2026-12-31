extends SceneTree
## The wall of #284 in the square yard (issue #218): the vehicle's gun cuts the
## lowest row of one east-run panel, then the vehicle drives at it for 5 s.
## Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s <this file> -- Panel0 -12.5 20 20
## Args: panel, its z, the x to shoot from, the x to start the run at, then
## `nojambs` to take the east jambs away. Either x west of the run is inside the
## square.

const RUN_X := 9.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var panel_name := args[0]
	var z := float(args[1])
	var cut_x := float(args[2])
	var ram_x := float(args[3])
	Arena.enemies_enabled = false
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	var arena: Arena = load("res://scenes/yards/square.tscn").instantiate()
	root.add_child(arena)
	for i in 10:
		await physics_frame
	if args.size() > 4 and args[4] == "nojambs":
		for jamb: String in ["EastJambNorth", "EastJambMiddle", "EastJambSouth"]:
			arena.get_node(jamb).free()
	var building := arena.get_node("EastRun") as Building
	_face(arena, cut_x, z)
	arena.player.controls = RobotControls.new()
	arena.player.controls.aiming = true
	arena.player.controls.fire = true
	var ticks := 0
	while ticks < 60 * 60:
		var panel := building.find_piece(panel_name)
		if panel == null:
			break
		var low: Array[Vector3] = []
		for cell in panel.cubes.standing_cells():
			var at: Vector3 = panel.global_transform * PieceType.cell_center(cell, panel.cubes.type.size)
			if at.y < 0.5:
				low.append(at)
		if low.is_empty():
			break
		arena.player.controls.aim_point = low[0]
		await physics_frame
		ticks += 1
	arena.player.controls.fire = false
	for i in 240:
		await physics_frame
	_face(arena, ram_x, z)
	for i in 30:
		await physics_frame
	arena.player.controls.move = Vector2(0.0, -1.0)
	var from_outside := ram_x > RUN_X
	var top := 0.0
	var ahead := Vector3(-60.0 if from_outside else 60.0, 0.0, 0.0)
	for i in 300:
		# The gun looks where the vehicle drives: left on the last cube shot, it
		# turns sideways while passing and catches on the gap's sides.
		arena.player.controls.aim_point = Vector3(arena.player.global_position.x, 3.0, z) + ahead
		await physics_frame
		top = maxf(top, absf(arena.player.car.forward_speed))
		if (arena.player.global_position.x < 6.0) if from_outside else (arena.player.global_position.x > 13.0):
			break
	var pos := arena.player.global_position
	var past := pos.x < 8.0 if from_outside else pos.x > 11.0
	print("RAM %s cut from x=%.0f (%.1f s), run from x=%.0f: top speed %.1f, the vehicle is %s, at %s" % [
		panel_name, cut_x, ticks / 60.0, ram_x, top, "past" if past else "NOT past", pos.snappedf(0.1)])
	quit()


## Puts the vehicle at x, z, facing the run.
func _face(arena: Arena, x: float, z: float) -> void:
	arena.teleport_player(Vector3(x, 0.05, z), PI / 2.0 if x > RUN_X else -PI / 2.0)
