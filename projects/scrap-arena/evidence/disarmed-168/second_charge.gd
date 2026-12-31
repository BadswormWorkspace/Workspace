extends SceneTree

## The second charge of a disarmed tank (issue #168): the player stands still
## across its way, is hit, and drives off 0.5 s after the next warning starts.
## Prints how each second charge ended. From projects/scrap-arena:
##   godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/disarmed-168/second_charge.gd

const REACTION := 0.5
const PLAYER_AT := Vector3(0.0, 0.05, 18.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = true
	BonusRules.enabled = false
	for design: String in ["vehicle", "tank"]:
		for way: float in [-1.0, 1.0]:
			for off: float in [16.0, 22.0, 26.0]:
				await _charge(design, way, off)
	quit()


## way: forwards (-1) or in reverse (1); off: how far the tank starts.
func _charge(design: String, way: float, off: float) -> void:
	seed(1)
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	for i in 10:
		await physics_frame
	while arena.get_enemies().size() < arena.wave_types().size():
		await physics_frame
	var tank := arena.keep_only_enemy(&"siege_tank")
	var player := arena.player
	arena.teleport_player(PLAYER_AT, -PI * 0.5)
	player.controls = RobotControls.new()
	tank.global_position = PLAYER_AT + Vector3.FORWARD * off
	tank.rotation.y = PI
	tank.velocity = Vector3.ZERO
	tank.reset_physics_interpolation()
	tank.attack_after(0.1)
	for weapon in tank.get_weapons():
		tank.destroy_module(weapon)
	var blows: Array[float] = []
	tank.rammed.connect(func(_collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3, blow: float) -> void:
		blows.append(blow))
	await _until(tank, func() -> bool: return tank.ram.charges_made == 1)
	await _until(tank, func() -> bool: return tank.ram.phase == RamAttack.Phase.WARNING)
	var first := blows.size()
	var gap := tank.global_position.distance_to(player.global_position)
	for i in int(REACTION * Engine.physics_ticks_per_second):
		await physics_frame
	player.controls.move = Vector2(0.0, way)
	await _until(tank, func() -> bool: return tank.ram.phase == RamAttack.Phase.CHARGING)
	var set_off := player.velocity.length()
	await _until(tank, func() -> bool: return tank.ram.phase != RamAttack.Phase.CHARGING)
	var ended := "blow of %.1f" % blows[-1] if blows.size() > first else "touched, no blow" if tank.ram.charges_made > 1 else "missed"
	print("%s %s, from %.0f m: first charge %d blow, second warning at %.1f m, player at %.1f m/s as it charges: %s" % [
		design, "forwards" if way < 0.0 else "in reverse", off, first, gap, set_off, ended])
	arena.free()
	paused = false
	for i in 2:
		await physics_frame


func _until(_tank: EnemyRobot, done: Callable) -> void:
	for i in 20 * 60:
		if done.call():
			return
		await physics_frame
	print("gave up waiting")
