extends "runs.gd"
## A siege tank shooting into a wreck for good: the depot's disarm way with a
## scripted player that stays where it is once it shoots for the core. Run from
## the game folder:
##   godot --headless --fixed-fps 60 --path . -s <this file>
## STILL says how often the tank has attacked and the vehicle's health.

var attacks := 0
var hooked := false
var said := 0.0


func _initialize() -> void:
	opt.merge({"yard": "depot", "way": "disarm", "limit": "150"}, true)
	super()


func _physics_process(delta: float) -> bool:
	var end := super(delta)
	if not hooked and not arena.get_enemies().is_empty():
		hooked = true
		for enemy in arena.get_enemies():
			enemy.attack_started.connect(func(_who: Variant) -> void: attacks += 1)
	if t > said and arena.player:
		said = t + 10.0
		print("STILL t=%.0f attacks=%d health=%.0f enemies=%d player=%s" % [t, attacks, _health(arena.player),
			arena.get_enemies().size(), arena.player.global_position.snappedf(0.1)])
	return end


func _shoot_core(_player: PlayerRobot, target: EnemyRobot, keys: Dictionary, delta: float) -> void:
	_aim_and_fire(target.get_core_global(), keys, delta)
