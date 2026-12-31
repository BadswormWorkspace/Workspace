extends "yard_checks.gd"

## The old-town square yard (issue #218): a square a siege tank cannot leave,
## reached by an alley, a house's window or a breach in a wall. Run from the
## game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_yard_square.gd

const SCENE := "res://scenes/yards/square.tscn"
## A place in the open south east, and the middle of the square.
const OUTSIDE := Vector3(14.0, 0.0, 14.0)
const INSIDE := Vector3(0.0, 0.0, -10.0)


func _run() -> void:
	await _check_common(SCENE, 1, _wreck)
	await _check_the_geometry()
	await _check_the_alley_is_driven()
	await _check_the_window()
	await _check_the_breach()
	await _check_one_panel_keeps_the_tank_in()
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
	_break(arena, "EastRun", "Panel0")
	await _frames(360)
	_expect(_vehicle_passes_east(arena), "a broken panel lets the vehicle through")
	arena.free()


## The tank's own body, not a search by width: the pieces are narrowed by their
## joint, so the gap is a little over the tank's 4 m. It is pushed straight at
## the middle of the gap, which its own steering would not do as exactly.
func _check_one_panel_keeps_the_tank_in() -> void:
	var arena := await _yard(SCENE)
	var tank := arena.get_enemies()[0]
	arena.teleport_player(Vector3(0.0, 0.05, 26.0), 0.0)
	_break(arena, "EastRun", "Panel0")
	await _frames(360)
	_stage(tank, Vector3(3.0, 0.05, -12.5), -PI / 2.0)
	await _frames(2)
	var lifted := tank.global_transform.translated(Vector3.UP * 0.2)
	_expect(tank.test_move(lifted, Vector3(12.0, 0.0, 0.0)), "one broken panel does not let the tank through")
	arena.free()
