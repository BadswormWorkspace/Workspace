extends SceneTree

## The enemy the player aims at has a mark over its core and a line with how
## much of it is left (issue #144,
## docs/scrap-arena/enemy-core-readout-design.md). Run headless from the game
## folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_aimed_enemy.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
## A straight line down the yard, clear of buildings, and where the player is.
const PLAYER_AT := Vector3(0.0, 0.05, 18.0)
const ENEMY_AT := Vector3(0.0, 0.05, -7.0)

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Headless the window is a few pixels wide, too few to tell two cubes apart.
	root.size = Vector2i(1280, 720)
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	BonusRules.enabled = false
	await _check_the_mark_and_the_line()
	await _check_a_building_hides_it()
	await _check_with_the_leader()
	print("aimed enemy: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_mark_and_the_line() -> void:
	var arena := await _arena(1)
	var tank := await _only(arena, &"siege_tank")
	var aimed := arena.aimed_enemy
	_look_at(arena, tank.global_position + Vector3(12.0, 1.0, 0.0))
	await _ticks(3)
	_expect(aimed.enemy == null and aimed.get_mark().is_empty() and not aimed.line.visible,
		"an enemy in view that the player does not aim at has no mark and no line")

	_look_at(arena, tank.get_center_global())
	await _ticks(3)
	_expect(aimed.enemy == tank and _off_the_core(arena, tank) < 1.0, "aimed at, it has the mark over its core (%.2f px off)" % _off_the_core(arena, tank))
	_expect(aimed.line.visible and aimed.line.text == "SIEGE TANK   |   Core 80/80   |   Weapons 1" and aimed.line.offset_top == AimedEnemy.LINE_TOP,
		"and its line at the top of the screen (%s)" % aimed.line.text)
	_expect(aimed.get_mark()["width"] >= AimedEnemy.LEAST_WIDTH * aimed.size.y / 720.0 and not aimed.get_mark()["filled"],
		"the mark is not too small to see, and hollow (%.1f px)" % aimed.get_mark()["width"])

	var armour: RobotModule = tank.get_modules().filter(func(module: RobotModule) -> bool: return module.type.id == &"glacis")[0]
	tank.damage_cube(armour, armour.cubes[0], 1.0)
	await _ticks(1)
	_expect(not aimed.get_mark()["filled"], "a hit on its armour does not fill the mark")

	var before := tank.get_core_global()
	var core := tank.get_core()
	for cube in core.cubes.duplicate():
		if tank.to_global(core.pose() * RobotModule.cell_center(cube.cell)).is_equal_approx(before):
			tank.damage_cube(core, cube, cube.health)
	await _ticks(1)
	var filled: bool = aimed.get_mark()["filled"]
	await _ticks(2)
	_expect(tank.get_core_global().distance_to(before) > 0.4 and _off_the_core(arena, tank) < 1.0,
		"with the cube under it destroyed the mark moves to one that stands (%.2f m away)" % tank.get_core_global().distance_to(before))
	_expect(filled and aimed.line.text.contains("Core 70/80"), "the hit on the core fills it, and the line counts it (%s)" % aimed.line.text)
	await _ticks(8)
	_expect(not aimed.get_mark()["filled"], "for a moment only")

	tank.destroy_module(tank.get_weapons()[0])
	await _ticks(2)
	_expect(aimed.line.text.ends_with("Weapons 0"), "with its cannon lost the line says so (%s)" % aimed.line.text)

	_look_at(arena, tank.global_position + Vector3(12.0, 1.0, 0.0))
	await _ticks(int(AimedEnemy.HOLD_SECONDS * 60) - 6)
	var held := not aimed.get_mark().is_empty() and aimed.line.visible
	await _ticks(12)
	_expect(held and aimed.get_mark().is_empty() and not aimed.line.visible, "both stay for 2 s after the crosshair leaves it, and then go")

	_look_at(arena, tank.get_center_global())
	await _ticks(3)
	held = aimed.enemy == tank
	# Another tank, so that the wave goes on.
	arena.jump_to_wave(1)
	tank.destroy_module(tank.get_core())
	await _ticks(2)
	_expect(held and aimed.enemy == null and aimed.get_mark().is_empty() and not aimed.line.visible, "a wreck has neither")
	arena.free()
	await _ticks(2)


## A wall stands between them; then it comes between while the tank is still the
## aimed one.
func _check_a_building_hides_it() -> void:
	var arena := await _arena(1)
	var tank := await _only(arena, &"siege_tank")
	var aimed := arena.aimed_enemy
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(20.0, 12.0, 1.0)
	wall.add_child(shape)
	arena.add_child(wall)
	wall.global_position = ENEMY_AT + Vector3(0.0, 6.0, 8.0)
	await _ticks(2)
	_look_at(arena, tank.get_center_global())
	var ever := false
	for i in 60:
		await _ticks(1)
		ever = ever or aimed.enemy != null or not aimed.get_mark().is_empty() or aimed.line.visible
	_expect(not ever, "an enemy behind a building, aimed at through it, never has them")

	wall.global_position.x = 60.0
	await _ticks(3)
	var seen := not aimed.get_mark().is_empty()
	wall.global_position.x = 0.0
	await _ticks(3)
	_expect(seen and aimed.get_mark().is_empty() and not aimed.line.visible, "nor does the aimed one once a building comes between")
	arena.free()
	await _ticks(2)


func _check_with_the_leader() -> void:
	var arena := await _arena(Arena.run_waves.size())
	var leader := arena.leader
	var tank: EnemyRobot = arena.get_enemies().filter(func(enemy: EnemyRobot) -> bool: return enemy != leader)[0]
	arena.teleport_player(PLAYER_AT, 0.0)
	_place(leader, ENEMY_AT + Vector3(-8.0, 0.0, 0.0))
	_place(tank, ENEMY_AT + Vector3(8.0, 0.0, 0.0))
	await _ticks(20)
	var aimed := arena.aimed_enemy
	_look_at(arena, tank.get_center_global())
	await _ticks(3)
	_expect(aimed.enemy == tank and arena._leader_label.visible and arena._leader_label.text == AimedEnemy.text_of(leader)
		and aimed.line.visible and aimed.line.text == AimedEnemy.text_of(tank) and aimed.line.offset_top == AimedEnemy.LINE_TOP_UNDER_LEADER,
		"with the leader alive its line stays, and the aimed tank's is under it (%s; %s)" % [arena._leader_label.text, aimed.line.text])
	var under := arena._leader_label.get_theme_font("font").get_height(arena._leader_label.get_theme_font_size("font_size")) + arena._leader_label.offset_top
	_expect(under <= AimedEnemy.LINE_TOP_UNDER_LEADER, "the two do not overlap (the leader's ends at %.0f)" % under)
	_look_at(arena, leader.get_center_global())
	await _ticks(3)
	_expect(aimed.enemy == leader and _off_the_core(arena, leader) < 1.0 and arena._leader_label.visible and not aimed.line.visible,
		"aiming at the leader moves the mark to it at once, with no second line")
	arena.free()
	await _ticks(2)


## How far the mark is from the enemy's core on the screen, in pixels.
func _off_the_core(arena: Arena, enemy: EnemyRobot) -> float:
	var mark := arena.aimed_enemy.get_mark()
	return INF if mark.is_empty() else (mark["position"] as Vector2).distance_to(arena.camera_rig.camera.unproject_position(enemy.get_core_global()))


## Turns the camera so its view ray passes through a point.
func _look_at(arena: Arena, point: Vector3) -> void:
	var rig := arena.camera_rig
	for i in 4:
		var to_point := point - rig.camera.global_position
		rig.yaw = atan2(-to_point.x, -to_point.z)
		rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())
		rig._process(0.0)


## The district at a wave, its enemies all there and still.
func _arena(wave: int) -> Arena:
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	arena.camera_rig.force_aim = true
	await _ticks(2)
	arena.jump_to_wave(wave)
	var ticks := 0
	while arena.get_enemies().size() < arena.wave_types().size() and ticks < 600:
		await _ticks(1)
		ticks += 1
	for enemy in arena.get_enemies():
		enemy.target = null
	return arena


func _only(arena: Arena, id: StringName) -> EnemyRobot:
	var enemy := arena.keep_only_enemy(id)
	arena.teleport_player(PLAYER_AT, 0.0)
	_place(enemy, ENEMY_AT)
	await _ticks(20)
	return enemy


func _place(enemy: EnemyRobot, at: Vector3) -> void:
	enemy.global_position = at
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


## Physics ticks, each with a frame drawn after it.
func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
