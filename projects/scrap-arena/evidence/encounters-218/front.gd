extends "runs.gd"
## The yard runs with a front-armour rule that the game does not have, emulated
## in memory: fired from within 60 degrees of a siege tank's nose, the vehicle's
## gun does f= of its damage (0.1 when not given). Cutting, opening and shooting
## off a weapon keep it all. Same args as runs.gd; FRONT says what share of the
## firing was from the front. Only a measure for the issue it led to (#218).

var gun: ModuleType
var full := 0.0
var shots := 0
var shots_front := 0


func _initialize() -> void:
	super()
	gun = load("res://data/modules/vehicle_gun.tres")
	full = gun.damage


func _act(player: PlayerRobot, target: EnemyRobot, keys: Dictionary, delta: float) -> void:
	super(player, target, keys, delta)
	var steps: Array = way["steps"]
	var kind: String = steps[step][0] if step < steps.size() else "core"
	var nose := -target.global_basis.z
	var to := player.global_position - target.global_position
	var front := Vector2(nose.x, nose.z).angle_to(Vector2(to.x, to.z))
	var blunted := absf(front) < deg_to_rad(60.0) and not kind in ["cut", "open", "cannon"]
	if keys["fire"]:
		shots += 1
		shots_front += int(blunted)
	gun.damage = full * (float(opt.get("f", "0.1")) if blunted else 1.0)


func _end(result: String) -> bool:
	print("FRONT share=%.2f of_full=%.1f" % [float(shots_front) / maxi(shots, 1), full])
	return super(result)
