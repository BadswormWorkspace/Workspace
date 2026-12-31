extends "yard_checks.gd"

## The old-town square yard (issue #218): a square a siege tank cannot leave,
## reached by an alley, a house's window or a breach in a wall. Run from the
## game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_yard_square.gd

const SCENE := "res://scenes/yards/square.tscn"
## A place in the open south east, and the middle of the square.
const OUTSIDE := Vector3(14.0, 0.0, 14.0)
const INSIDE := Vector3(0.0, 0.0, -10.0)
## Each panel of the two breakable sides: its building, its name, its z, and
## the way out of the square through it along x.
const PANELS := [["EastRun", "Panel0", -12.5, 1.0], ["EastRun", "Panel1", -7.5, 1.0],
	["WestHouse", "WallRight0", -12.0, -1.0], ["WestHouse", "WallRight1", -8.0, -1.0]]


func _run() -> void:
	await _check_common(SCENE, 1, _wreck)
	await _check_the_geometry()
	await _check_the_alley_is_driven()
	await _check_the_window()
	await _check_the_breach()
	await _check_the_shots_through_the_openings()
	await _check_one_panel_keeps_the_tank_in()
	await _check_the_tank_stays_in_with_both_sides_down()
	await _check_the_second_wave_with_the_vehicle_in_the_square()
	_done("yard square")


func _wreck(arena: Arena) -> void:
	_break(arena, "EastRun", "Panel0")
	_break(arena, "WestHouse", "WallRight0")


func _break(arena: Arena, building_name: String, piece_name: String) -> void:
	var building := arena.get_node(building_name) as Building
	building.break_piece(building.find_piece(piece_name))


func _check_the_geometry() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	_expect(_reachable(arena, OUTSIDE, INSIDE, 3.0), "the vehicle gets into the square")
	_expect(not _reachable(arena, INSIDE, OUTSIDE, 4.0), "no way out of it is wide enough for a siege tank")
	_expect(_reachable(arena, OUTSIDE, Vector3(-14.0, 0.0, -10.0), 3.0), "the vehicle enters the house from the south")
	arena.free()


func _check_the_alley_is_driven() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	arena.teleport_player(Vector3(0.0, 0.05, 16.0), 0.0)
	arena.player.controls = RobotControls.new()
	arena.player.controls.move = Vector2(0.0, -1.0)
	await _frames(360)
	_expect(arena.player.global_position.z < -3.0, "the vehicle drives through the alley (%s)" % arena.player.global_position)
	arena.free()


func _check_the_window() -> void:
	var arena := await _yard(SCENE)
	var tank := arena.get_enemies()[0]
	arena.teleport_player(Vector3(-14.0, 0.05, -12.0), -PI / 2.0)
	_stage(tank, Vector3(0.0, 0.05, -12.0), PI / 2.0)
	arena.player.controls = RobotControls.new()
	arena.player.controls.aiming = true
	arena.player.controls.fire = true
	var before := _health(tank)
	var ticks := 0
	while _health(tank) == before and ticks < 600:
		arena.player.controls.aim_point = tank.get_core_global()
		await physics_frame
		ticks += 1
	_expect(_health(tank) < before, "it hits the tank through the window (after %.1f s)" % [ticks / 60.0])
	arena.free()


## Whether the vehicle gets from the east lane into the square at the north panel.
func _vehicle_passes_east(arena: Arena) -> bool:
	var line: Array[Vector3] = [Vector3(14.0, 0.0, -12.5), Vector3(6.0, 0.0, -12.5)]
	return _route_clear(arena, line, 3.0)


func _check_the_breach() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	_expect(not _vehicle_passes_east(arena), "the east run is closed")
	# Broken whole: shooting it open does not let the vehicle past
	# (evidence/encounters-218.md).
	_break(arena, "EastRun", "Panel0")
	await _frames(360)
	_expect(_vehicle_passes_east(arena), "a panel broken whole leaves room for the vehicle")
	arena.free()


## A shot from outside meets the wall while it stands, and the tank once the
## panel is gone: from the east lane, and from inside the west house.
func _check_the_shots_through_the_openings() -> void:
	for shot: Array in [["EastRun", "Panel0", Vector3(17.0, 0.05, -12.5), PI / 2.0, Vector3(2.0, 0.05, -12.5), "the breach"],
			["WestHouse", "WallRight1", Vector3(-14.0, 0.05, -8.0), -PI / 2.0, Vector3(0.0, 0.05, -8.0), "the house's brick wall"]]:
		var arena := await _yard(SCENE)
		var tank := arena.get_enemies()[0]
		tank.set_physics_process(false)
		arena.teleport_player(shot[2], shot[3])
		_stage(tank, shot[4], 0.0)
		arena.player.controls = RobotControls.new()
		arena.player.controls.aiming = true
		var before := _health(tank)
		arena.player.controls.aim_point = tank.get_core_global()
		arena.player.controls.fire = true
		await _frames(30)
		_expect(_health(tank) == before, "%s: standing, it stops the first shots" % shot[5])
		_break(arena, shot[0], shot[1])
		var ticks := 0
		while _health(tank) == before and ticks < 600:
			arena.player.controls.aim_point = tank.get_core_global()
			await physics_frame
			ticks += 1
		_expect(_health(tank) < before, "%s: broken, the tank is hit through it (after %.1f s)" % [shot[5], ticks / 60.0])
		arena.free()


## The tank's own body, not a search by width: the pieces are narrowed by their
## joint, and its own steering would not line up with a gap as exactly as this
## does. Its physics is off, so it stays as it is put, and it is pushed at each
## single broken panel a little to each side and a little askew.
func _check_one_panel_keeps_the_tank_in() -> void:
	for panel: Array in PANELS:
		var arena := await _yard(SCENE)
		var tank := arena.get_enemies()[0]
		tank.set_physics_process(false)
		arena.teleport_player(Vector3(0.0, 0.05, 26.0), 0.0)
		_break(arena, panel[0], panel[1])
		await _frames(360)
		_clear_the_fallen(arena)
		var way: float = panel[3]
		var through := 0
		for aside: float in [-0.1, 0.0, 0.1]:
			for askew: float in [-0.03, 0.0, 0.03]:
				_stage(tank, Vector3(2.0 * way, 0.05, panel[2] + aside), -PI / 2.0 * way + askew)
				await _frames(2)
				var lifted := tank.global_transform.translated(Vector3.UP * 0.2)
				if not tank.test_move(lifted, Vector3(13.0 * way, 0.0, 0.0)):
					through += 1
		_expect(through == 0, "%s %s broken does not let the tank through (%d of 9 pushes passed)" % [panel[0], panel[1], through])
		arena.free()


## Whatever the player brings down of the two sides, what stands holds the tank.
func _check_the_tank_stays_in_with_both_sides_down() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	for panel: Array in PANELS:
		_break(arena, panel[0], panel[1])
	for piece_name: String in ["Pillar0", "Pillar1", "Pillar2"]:
		_break(arena, "EastRun", piece_name)
	for piece_name: String in ["PillarBackRight", "PillarFrontRight"]:
		_break(arena, "WestHouse", piece_name)
	await _frames(360)
	_clear_the_fallen(arena)
	await _frames(2)
	_expect(not _reachable(arena, INSIDE, OUTSIDE, 4.0), "both sides down, still no way out for a siege tank")
	arena.free()


func _check_the_second_wave_with_the_vehicle_in_the_square() -> void:
	var arena := await _yard(SCENE)
	arena.teleport_player(Vector3(3.5, 0.05, -10.0), 0.0)
	var tank := arena.get_enemies()[0]
	for module in tank.get_modules():
		if module.type.id == &"core":
			tank.destroy_module(module)
			break
	await _frames(30)
	arena.open_workshop()
	arena.workshop.finish()
	await _frames(180)
	_expect(arena.get_enemies().size() == 1, "the second wave comes with the vehicle in the square (%d)" % arena.get_enemies().size())
	arena.free()


func _clear_the_fallen(arena: Arena) -> void:
	for building in _buildings(arena):
		for child in building.get_children():
			if child is FallingPiece:
				child.free()
