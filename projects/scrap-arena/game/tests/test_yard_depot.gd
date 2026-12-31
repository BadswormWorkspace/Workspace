extends "yard_checks.gd"

## The depot tower yard (issue #218): the district's water tower in the middle
## of a yard with four container stacks, and two siege tanks. Run from the game
## folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_yard_depot.gd

const SCENE := "res://scenes/yards/depot.tscn"
## The legs of the tower's east side.
const EAST_LEGS: Array[String] = ["Leg0", "Leg2"]


func _run() -> void:
	await _check_common(SCENE, 2, _cut_the_east_legs)
	await _check_the_tower_is_a_blow()
	await _check_the_cover()
	_done("yard depot")


func _cut_the_east_legs(arena: Arena) -> void:
	var tower := arena.get_node("Tower") as Building
	for piece_name in EAST_LEGS:
		tower.break_piece(tower.find_piece(piece_name))


## The water tank does not topple far: it comes down nearly where it stood,
## leaning to the cut side. So the blow is for a tank under the tower. How much
## it takes off varies widely with where and how the tank stands (measured in
## evidence/encounters-218.md), so only that it strikes is checked.
func _check_the_tower_is_a_blow() -> void:
	var arena := await _yard(SCENE)
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(Vector3(2.0, 0.05, 22.0), 0.0)
	_stage(tank, Vector3(2.0, 0.05, 0.0), PI)
	await _frames(10)
	var tower := arena.get_node("Tower") as Building
	var before := _health(tank)
	_cut_the_east_legs(arena)
	await _frames(480)
	_expect(tower.find_piece("Tank") == null, "two legs of one side cut, the tower falls")
	var water_tank := tower.get_node_or_null(^"Tank") as FallingPiece
	_expect(water_tank != null and water_tank.global_position.x > 0.5, "its water tank comes down towards the cut side (%s)" % [
		water_tank.global_position if water_tank else Vector3.ZERO])
	var lost := before - _health(tank)
	_expect(lost > 0.0, "it strikes a siege tank under it (%.0f of %.0f)" % [lost, before])
	arena.free()


func _check_the_cover() -> void:
	var arena := await _yard(SCENE, "vehicle", false)
	_expect(not _clear_line(arena, Vector3(12.0, 1.5, 14.0), Vector3(12.0, 1.5, -24.0)), "a container stack breaks the enemy's line")
	_expect(_reachable(arena, Vector3(0, 0, 26), Vector3(0, 0, -20), 4.0), "the tower and the stacks leave room to move")
	arena.free()
