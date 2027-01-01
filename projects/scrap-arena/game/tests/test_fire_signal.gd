extends SceneTree

## What presentation code hears of a shot: RobotBody.weapon_fired once for each
## projectile that leaves, the player's and every enemy's, and the damage of a
## projectile while ProjectileSystem.hit tells of it. Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_fire_signal.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const ENEMY_TYPES: Array[StringName] = [&"gunner", &"walker", &"siege_tank"]
## Longest wait for an enemy's attack, in seconds.
const ATTACK_LIMIT := 8.0
const SHOT_SPEED := 70.0


## Keeps what each projectile was made with, so the signals are compared with
## the projectiles themselves.
class RecordingProjectiles extends ProjectileSystem:
	var made: Array[Dictionary] = []

	func spawn(from: Vector3, velocity: Vector3, collision_mask: int, damage := 0.0, blast: Reaction = null) -> bool:
		if not super.spawn(from, velocity, collision_mask, damage, blast):
			return false
		# D2 of explosive-shell-plan.md: a shell's damage is its hit and its blast.
		made.append({"from": from, "velocity": velocity, "damage": damage + (blast.blast_damage if blast else 0.0)})
		return true


## Something to shoot at, which keeps the damage it takes.
class Target extends StaticBody3D:
	var taken: Array[float] = []

	func take_hit(damage: float, _at: Vector3, _velocity: Vector3) -> void:
		taken.append(damage)


var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = true
	BonusRules.enabled = false
	await _check_the_players_shots()
	for id in ENEMY_TYPES:
		await _check_an_enemys_shots(id)
	await _check_the_damage_of_a_hit()

	print("fire signal: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_players_shots() -> void:
	var arena := await _arena()
	for enemy in arena.get_enemies():
		enemy.attacks_enabled = false
	var projectiles := _record(arena, arena.player)
	var fired := _listen(arena.player)
	arena.camera_rig.force_aim = true
	Input.action_press(InputActions.FIRE)
	await _physics_frames(30)
	Input.action_release(InputActions.FIRE)
	await _physics_frames(2)
	_expect(fired.size() >= 3 and _tells_of(fired, projectiles.made),
		"holding fire tells of each of the player's shots once, with its weapon, muzzle and direction (%d told, %d made)" % [
			fired.size(), projectiles.made.size()])

	projectiles.max_projectiles = 0
	var told := fired.size()
	arena.player.fire_once()
	_expect(fired.size() == told, "a shot the full pool refuses is not told of (%d told)" % (fired.size() - told))
	arena.free()


func _check_an_enemys_shots(id: StringName) -> void:
	var arena := await _arena()
	var enemy := arena.keep_only_enemy(id)
	arena.stage_enemy(enemy)
	var projectiles := _record(arena, enemy)
	var fired := _listen(enemy)
	var ticks := 0
	while enemy.attacks_made == 0 and ticks < ATTACK_LIMIT * 60:
		await physics_frame
		ticks += 1
	_expect(not fired.is_empty() and _tells_of(fired, projectiles.made),
		"%s: an attack tells of each of its shots once, with its weapon, muzzle and direction (%d told, %d made)" % [
			id, fired.size(), projectiles.made.size()])
	arena.free()


## Shots of different damages, in the air together, at something that takes
## damage: a listener reads each one's own.
func _check_the_damage_of_a_hit() -> void:
	var projectiles := ProjectileSystem.new()
	root.add_child(projectiles)
	var target := Target.new()
	target.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(10.0, 10.0, 1.0)
	target.add_child(shape)
	root.add_child(target)
	await _physics_frames(2)
	var read: Array[float] = []
	projectiles.hit.connect(func(_collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3) -> void:
		read.append(projectiles.hit_damage))
	var damages: Array[float] = [12.0, 90.0, 0.0, 34.5]
	for i in damages.size():
		projectiles.spawn(Vector3(i, 0.0, 4.0 + 3.0 * i), Vector3.FORWARD * SHOT_SPEED, Layers.WORLD, damages[i])
	await _physics_frames(30)
	_expect(read == damages, "a listener of a hit reads the damage of the shot that hit: %s of %s" % [read, damages])
	_expect(target.taken == ([12.0, 90.0, 34.5] as Array[float]), "which is the damage the target takes, if any: %s" % [target.taken])
	_expect(projectiles.hit_damage == 0.0, "outside a hit there is none (%.1f)" % projectiles.hit_damage)
	projectiles.free()
	target.free()


## The robot's shots go to a projectile system that keeps them.
func _record(arena: Arena, robot: RobotBody) -> RecordingProjectiles:
	var projectiles := RecordingProjectiles.new()
	arena.add_child(projectiles)
	robot.projectiles = projectiles
	return projectiles


func _listen(robot: RobotBody) -> Array[Dictionary]:
	var fired: Array[Dictionary] = []
	robot.weapon_fired.connect(func(weapon: RobotModule, muzzle: Vector3, direction: Vector3) -> void:
		fired.append({"weapon": weapon, "muzzle": muzzle, "direction": direction,
			"mine": robot.get_weapons().has(weapon), "at": robot.to_global(weapon.pose() * weapon.muzzle_local())}))
	return fired


## One signal for each projectile, in order, with where it left and which way,
## from a weapon of the robot that has that muzzle and that damage.
func _tells_of(fired: Array[Dictionary], made: Array[Dictionary]) -> bool:
	if fired.size() != made.size():
		return false
	for i in fired.size():
		var weapon: RobotModule = fired[i]["weapon"]
		var direction: Vector3 = fired[i]["direction"]
		if not (fired[i]["mine"] and direction.is_normalized()
				and (fired[i]["muzzle"] as Vector3).is_equal_approx(made[i]["from"])
				and (fired[i]["at"] as Vector3).is_equal_approx(made[i]["from"])
				and (direction * weapon.type.projectile_speed).is_equal_approx(made[i]["velocity"])
				and is_equal_approx(weapon.damage(), made[i]["damage"])):
			return false
	return true


func _arena() -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
