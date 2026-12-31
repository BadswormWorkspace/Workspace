extends "../opening-145/opening_bot.gd"
## The bot of opening-145, counting what each wave would take from the stocks
## of docs/scrap-arena/ammunition-plan.md (issue #198). It changes no game
## code: nothing limits its guns, it only counts the shots they fire. Prints,
## at the end of each wave, the shots of each weapon and the seconds its FIRE
## was held.

var _shots := {}
var _held := 0
var _counted: Object
var _wave := 1


func _physics_process(delta: float) -> bool:
	var ended := super(delta)
	if arena == null:
		return ended
	var player: Object = arena.get("player")
	if player and player != _counted:
		_counted = player
		player.weapon_fired.connect(func(module: RobotModule, _at: Vector3, _along: Vector3) -> void:
			_shots[module.type.id] = _shots.get(module.type.id, 0) + 1)
	if Input.is_action_pressed(&"fire"):
		_held += 1
	if ended or (arena.phase != 0 and not _shots.is_empty()):
		_log("AMMO wave=%d shots=%s fire_held=%.1fs %s" % [_wave, _shots, _held / 60.0, "cleared" if arena.phase == 1 or arena.won else "not cleared"])
		_shots.clear()
		_held = 0
	_wave = arena.wave
	return ended
