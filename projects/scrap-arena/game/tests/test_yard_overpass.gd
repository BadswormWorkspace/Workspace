extends "yard_checks.gd"

## The overpass yard (issue #218): a slab on four pillars over a street. Run
## from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_yard_overpass.gd

const SCENE := "res://scenes/yards/overpass.tscn"


func _run() -> void:
	await _check_common(SCENE, 1, _cut_the_south_pillars)
	await _check_the_tank_stops_under_the_deck()
	await _check_the_deck_is_a_weapon()
	await _check_the_ways_round()
	_done("yard overpass")


func _cut_the_south_pillars(arena: Arena) -> void:
	var overpass := arena.get_node("Overpass") as Building
	for piece_name: String in ["PillarSW", "PillarSE"]:
		overpass.break_piece(overpass.find_piece(piece_name))


func _check_the_tank_stops_under_the_deck() -> void:
	var arena := await _yard(SCENE)
	arena.teleport_player(Vector3(0.0, 0.05, 26.0), 0.0)
	await _frames(900)
	var tank := arena.get_enemies()[0]
	_expect(absf(tank.global_position.z) <= 5.0 and absf(tank.global_position.x) <= 5.0,
		"the tank stops under the deck (%s)" % tank.global_position)
	arena.free()


func _check_the_deck_is_a_weapon() -> void:
	var arena := await _yard(SCENE)
	var tank := arena.get_enemies()[0]
	arena.teleport_player(Vector3(0.0, 0.05, 22.0), 0.0)
	_stage(tank, Vector3(0.0, 0.05, 0.0), PI)
	await _frames(10)
	var overpass := arena.get_node("Overpass") as Building
	var before := _health(tank)
	_cut_the_south_pillars(arena)
	await _frames(360)
	_expect(overpass.find_piece("Deck") == null, "two south pillars cut, the deck falls")
	var lost := before - _health(tank)
	_expect(lost > 0.0, "it strikes the tank under it (%.0f of %.0f)" % [lost, before])
	arena.free()


func _check_the_ways_round() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	var lane: Array[Vector3] = [Vector3(0, 0, 30), Vector3(-14, 0, 26), Vector3(-14, 0, -18), Vector3(-6, 0, -18)]
	_expect(_route_clear(arena, lane, 3.0), "the vehicle gets round by the west")
	_expect(not _clear_line(arena, Vector3(-16.0, 1.75, 0.0), Vector3(0.0, 1.5, 0.0)), "the containers hide the approach")
	_expect(_reachable(arena, Vector3(0, 0, 30), Vector3(0, 0, 0), 3.0), "the vehicle drives in under the deck")
	arena.free()
