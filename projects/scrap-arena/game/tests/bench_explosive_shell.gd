extends SceneTree

## What the cannon's explosive shells cost a frame (#243): for FIGHT_SECONDS
## the player's tank fires without pause at the workshop and the annex, one
## standing piece after the other, while two siege tanks fire at it. Their
## shots pass through the tank, as in the benches of the waves, so that a loss
## does not end the run, and explode on what is behind. It runs on a checkout
## without the shell too, so the two can be compared. Run from the game folder
## with a window:
##   godot --path . --resolution 1600x900 -s res://tests/bench_explosive_shell.gd
## It prints the frame times, the shots each side fired and the most fragments
## there were at once. It is not part of the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const TANK_DESIGN := "res://data/robots/tank.tres"
const SIEGE_TANK := preload("res://data/enemies/siege_tank.tres")
const PLACE := Vector3(0.0, 0.05, -14.0)
const TANKS: Array[Vector3] = [Vector3(-9.0, 0.05, 4.0), Vector3(9.0, 0.05, 4.0)]
const WARMUP_SECONDS := 3.0
const FIGHT_SECONDS := 45.0
## Shots at one piece before the next.
const SHOTS_EACH := 2

var _shots := 0
var _enemy_shots := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Arena.player_design_path = TANK_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.camera_rig.force_aim = false
	# So that the mouse neither turns the turret nor fires.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arena.teleport_player(PLACE, 0.0)
	arena.player.collision_layer = 0
	arena.player.weapon_fired.connect(func(_weapon: RobotModule, _muzzle: Vector3, _along: Vector3) -> void: _shots += 1)
	for at in TANKS:
		var enemy := EnemyRobot.new()
		enemy.enemy_type = SIEGE_TANK
		enemy.projectiles = arena._projectiles_for(SIEGE_TANK)
		enemy.target = arena.player
		enemy.position = at
		enemy.weapon_fired.connect(arena.effects.on_fired.bind(enemy))
		enemy.weapon_fired.connect(func(_weapon: RobotModule, _muzzle: Vector3, _along: Vector3) -> void: _enemy_shots += 1)
		arena.add_child(enemy)
	await create_timer(WARMUP_SECONDS).timeout
	physics_frame.connect(_fire.bind(arena))
	var times := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	var began := last
	var fragments := 0
	while last - began < FIGHT_SECONDS * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		fragments = maxi(fragments, CubeFragment.count_alive())
	times.sort()
	var sum := 0.0
	for time in times:
		sum += time
	print("frame time ms (%d frames): mean %.3f | p50 %.3f | p95 %.3f | p99 %.3f | max %.3f" % [times.size(), sum / times.size(),
		times[times.size() / 2], times[int(times.size() * 0.95)], times[int(times.size() * 0.99)], times[-1]])
	print("shots: %d of the player's tank, %d of the siege tanks; %d fragments at once at most" % [_shots, _enemy_shots, fragments])
	quit()


func _fire(arena: Arena) -> void:
	var pieces: Array[BuildingPiece] = []
	for name: String in ["Workshop", "Annex"]:
		for piece in (arena.get_node(name) as Building).get_pieces():
			if piece.global_position.y < 5.0:
				pieces.append(piece)
	if pieces.is_empty():
		return
	var at := pieces[(_shots / SHOTS_EACH * 7) % pieces.size()].global_position
	var rig := arena.camera_rig
	var to_point := at - rig.global_position
	rig.yaw = lerp_angle(rig.yaw, atan2(-to_point.x, -to_point.z), 0.05)
	arena.player.aim_joints_at(at, 1.0 / Engine.physics_ticks_per_second)
	arena.player.fire_weapons_at(at, Layers.PLAYER_SHOTS)
