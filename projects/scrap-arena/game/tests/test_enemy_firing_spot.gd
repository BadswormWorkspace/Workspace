extends SceneTree

## An enemy that cannot fire from where it is goes to find a place it can fire
## from (issue #143). Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_enemy_firing_spot.gd
##
## The places are those of the play test's stalemate (#142): the player beside
## a container of the south approach, the tanks round the east fence.

const PLAYER_AT := Vector3(37.0, 0.05, 41.0)
## The longest an enemy may take to its first shot, or first hit, in seconds.
const LIMIT := 30.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_it_finds_a_line("a tank at the range it likes, a container in the way", Vector3(23.3, 0.05, 20.4), 0.0)
	await _check_it_finds_a_line("a tank with its side against a fence", Vector3(27.3, 0.05, 12.7), 0.0)
	await _check_it_finds_a_line("a tank across that fence", Vector3(27.3, 0.05, 12.7), PI / 2.0)
	await _check_it_finds_a_line("a tank beside the yard", Vector3(16.5, 0.05, 17.5), PI / 2.0)
	await _check_it_leaves_a_spot_its_attacks_are_called_off_at()
	await _check_it_closes_in_on_a_player_walled_in()
	await _check_it_goes_round_a_wreck()
	print("enemy firing spot: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## turn is added to the heading that faces the player.
func _check_it_finds_a_line(what: String, at: Vector3, turn: float) -> void:
	var arena := await _arena()
	var tank := _tank_at(arena, at, turn)
	await _physics_frames(5)
	var blocked := not tank._clear_line()
	var hits := [0]
	tank.projectiles.hit.connect(func(collider: Object, _at: Vector3, _n: Vector3, _v: Vector3) -> void:
		if collider == arena.player:
			hits[0] += 1)
	var ticks := 0
	while hits[0] == 0 and ticks < LIMIT * 60:
		await physics_frame
		ticks += 1
	var moved := tank.global_position.distance_to(at)
	_expect(blocked and hits[0] > 0, "%s: no line at first (%s), it hits the player after %.1f s, %.1f m from there" % [
		what, blocked, ticks / 60.0, moved])
	arena.free()


## The middle of the hull sees the player under a beam that the cannon is
## behind: each attack begins and is called off.
func _check_it_leaves_a_spot_its_attacks_are_called_off_at() -> void:
	var arena := await _arena()
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(Vector3(0.0, 0.05, 18.0), 0.0)
	tank.global_position = Vector3(0.0, 0.05, -4.0)
	tank.rotation.y = PI
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	await _physics_frames(2)
	var muzzle := tank.muzzle_global(tank.get_weapons()[0])
	_wall(arena, Vector3(6.0, 0.6, 0.5), muzzle + Vector3(0.0, 0.0, 1.5))
	await _physics_frames(2)
	var called_off := tank._clear_line() and not tank._has_clear_shot(tank.get_weapons()[0])
	var ticks := 0
	while tank.attacks_made == 0 and ticks < LIMIT * 60:
		await physics_frame
		ticks += 1
	_expect(called_off and tank.attacks_made > 0, "a tank whose cannon is behind a beam fires after %.1f s, from another place" % [ticks / 60.0])
	arena.free()


## No place has a line: it comes as near as it can, does not fire, and the
## search stays within its share of a step.
func _check_it_closes_in_on_a_player_walled_in() -> void:
	var arena := await _arena()
	var tank := arena.keep_only_enemy(&"siege_tank")
	var spot := Vector3(0.0, 0.05, 18.0)
	arena.teleport_player(spot, 0.0)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_wall(arena, Vector3(11.0, 6.0, 0.5) if side.x == 0.0 else Vector3(0.5, 6.0, 11.0), spot + side * 5.5 + Vector3.UP * 3.0)
	tank.global_position = Vector3(0.0, 0.05, -4.0)
	tank.rotation.y = PI
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	var nearest := INF
	for i in 20 * 60:
		await physics_frame
		nearest = minf(nearest, tank.global_position.distance_to(spot))
	_expect(tank.attacks_made == 0 and nearest < 14.0, "a player walled in on all sides: it comes from 22 m to %.1f m and does not fire" % nearest)
	arena.free()


## The wreck of another tank between them stops its shells (issue #372): it
## goes where they reach the player, and the wreck stays as cover.
func _check_it_goes_round_a_wreck() -> void:
	var arena := await _arena()
	var spot := Vector3(0.0, 0.05, 18.0)
	arena.teleport_player(spot, 0.0)
	arena.jump_to_wave(2)
	await _physics_frames(10)
	var tanks := arena.get_enemies().filter(func(enemy: EnemyRobot) -> bool: return enemy.enemy_type.id == &"siege_tank")
	_expect(tanks.size() > 1, "the second wave has two tanks")
	var lost: EnemyRobot = tanks.back()
	lost.global_position = Vector3(0.0, 0.05, 8.0)
	lost.rotation.y = PI / 2.0
	lost.reset_physics_interpolation()
	await _physics_frames(2)
	lost.destroy_module(lost.get_core())
	var tank := arena.keep_only_enemy(&"siege_tank")
	tank.global_position = Vector3(0.0, 0.05, -4.0)
	tank.rotation.y = PI
	tank.reset_physics_interpolation()
	tank.attacks_enabled = false
	await _physics_frames(90)
	var at := tank.global_position
	var query := PhysicsRayQueryParameters3D.create(tank.muzzle_global(tank.get_weapons()[0]), arena.player.get_core_global(), Layers.PROPS)
	var wreck := tank.get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Debris
	var hits := {"player": 0, "wreck": 0}
	tank.projectiles.hit.connect(func(collider: Object, _at: Vector3, _n: Vector3, _v: Vector3) -> void:
		if collider == arena.player:
			hits["player"] += 1
		elif collider is Debris:
			hits["wreck"] += 1)
	tank.attacks_enabled = true
	tank.attack_after(0.1)
	var ticks := 0
	while hits["player"] == 0 and ticks < LIMIT * 60:
		await physics_frame
		ticks += 1
	_expect(wreck != null and tank.global_position.distance_to(at) > 2.0 and hits["player"] > 0 and hits["wreck"] == 0,
		"a wreck in the way: it hits the player after %.1f s, %.1f m from there, and the wreck %d times" % [
			ticks / 60.0, tank.global_position.distance_to(at), hits["wreck"]])
	_expect(is_instance_valid(wreck), "the wreck is still there, for cover")
	arena.free()


func _wall(arena: Arena, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = at
	arena.add_child(body)


func _tank_at(arena: Arena, at: Vector3, turn: float) -> EnemyRobot:
	var tank := arena.keep_only_enemy(&"siege_tank")
	arena.teleport_player(PLAYER_AT, 0.0)
	tank.global_position = at
	var to_player := PLAYER_AT - at
	tank.rotation.y = atan2(-to_player.x, -to_player.z) + turn
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	return tank


func _arena() -> Arena:
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
