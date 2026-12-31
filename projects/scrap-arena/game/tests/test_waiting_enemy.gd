extends SceneTree

## An enemy with no free spot to appear at says so (#283): once it has found no
## room at two looks, a line names it and a marker on the ground shows the spot
## it looks at first, as wide as the room it needs, until it appears or the run
## ends. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_waiting_enemy.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const LEADER := "res://data/enemies/tank_leader.tres"
const LINE := "Siege tank waiting: make room at the marker"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The waves are started by hand, once what blocks the spots stands.
	Arena.enemies_enabled = false
	Arena.enemies_hold_fire = true
	Arena.run_waves = [[SIEGE_TANK, LEADER]]
	await _check_no_sign_with_room_at_once()
	await _check_the_sign_stays_until_the_enemy_appears()
	await _check_the_sign_goes_when_the_run_ends()
	Arena.run_waves = []
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = false

	print("waiting enemy: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_no_sign_with_room_at_once() -> void:
	var arena := await _arena()
	arena._start_wave()
	var shown := false
	for i in _ticks(2.5):
		await physics_frame
		shown = shown or arena.waiting_line().visible or not _markers(arena).is_empty()
	_expect(arena.get_enemies().size() == 2 and not shown, "with room at once, both enemies appear (%d) and neither line nor marker shows (shown: %s)"
		% [arena.get_enemies().size(), shown])
	arena.free()


func _check_the_sign_stays_until_the_enemy_appears() -> void:
	var arena := await _arena()
	var blocks := _block_every_spot(arena)
	await _physics_frames(2)
	arena._start_wave()
	await _physics_frames(_ticks(0.5))
	var early := arena.waiting_line().visible or not _markers(arena).is_empty()
	await _physics_frames(_ticks(1.5))
	var line := arena.waiting_line()
	var markers := _markers(arena)
	var at := markers[0].global_position if not markers.is_empty() else Vector3.INF
	var spawn: Vector3 = arena.layout.enemy_spawns[0]
	var room := Arena._room_for((load(SIEGE_TANK) as EnemyType).design)
	var size := markers[0].size if not markers.is_empty() else Vector2.ZERO
	_expect(not early and line.visible and line.text == LINE,
		"with every spot taken, nothing shows after the first look (%s), and within 2 s one line does: \"%s\"" % [not early, line.text])
	_expect(markers.size() == 1 and Vector2(at.x - spawn.x, at.z - spawn.z).length() < 0.01 and absf(at.y - spawn.y) < 0.2
		and size.is_equal_approx(Vector2(room.x, room.z)),
		"with two enemies waiting there is one marker (%d), for the first: at %s, where it looks first (%s), %s m wide, the room it needs (%.1f x %.1f)"
			% [markers.size(), at, spawn, size, room.x, room.z])
	# The usual message goes after its time; the line does not.
	await _physics_frames(_ticks(3.0))
	_expect(arena.waiting_line().visible and _markers(arena).size() == 1 and arena.phase == Arena.Phase.FIGHT and arena.waves_cleared == 0,
		"3 s later both are still there, and the wave is not cleared")
	for block in blocks:
		block.free()
	await _physics_frames(_ticks(Arena.SPOT_RETRY_SECONDS + 0.2))
	_expect(arena.get_enemies().size() == 2 and not arena.waiting_line().visible and _markers(arena).is_empty(),
		"once there is room, both enemies appear (%d), and line and marker go (line: %s, markers: %d)"
			% [arena.get_enemies().size(), arena.waiting_line().visible, _markers(arena).size()])
	arena.free()


func _check_the_sign_goes_when_the_run_ends() -> void:
	var arena := await _arena()
	_block_every_spot(arena)
	await _physics_frames(2)
	arena._start_wave()
	await _physics_frames(_ticks(2.0))
	var before := arena.waiting_line().visible and _markers(arena).size() == 1
	arena.player.destroy_module(arena.player.get_core())
	await _physics_frames(5)
	_expect(before and arena.lost and not arena.waiting_line().visible and _markers(arena).is_empty(),
		"while one waits (%s) the player is destroyed: the run is lost (%s), and line and marker go" % [before, arena.lost])
	paused = false
	arena.free()


## Something standing on every spot an enemy can appear at.
func _block_every_spot(arena: Arena) -> Array[StaticBody3D]:
	var blocks: Array[StaticBody3D] = []
	for spawn in arena.layout.enemy_spawns:
		var block := StaticBody3D.new()
		block.collision_layer = Layers.PROPS
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(22.0, 2.0, 22.0)
		shape.shape = box
		block.add_child(shape)
		block.position = spawn + Vector3(0.0, 1.5, 0.0)
		arena.add_child(block)
		blocks.append(block)
	return blocks


func _markers(arena: Arena) -> Array[WaitingMarker]:
	var found: Array[WaitingMarker] = []
	for node in arena.get_children():
		if node is WaitingMarker and not node.is_queued_for_deletion():
			found.append(node)
	return found


func _arena() -> Arena:
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(5)
	return arena


func _ticks(seconds: float) -> int:
	return int(seconds * Engine.physics_ticks_per_second)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
