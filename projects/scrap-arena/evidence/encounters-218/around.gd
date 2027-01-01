extends "front.gd"
## Under front.gd's rule, the overpass tank flanked by a driver that goes round
## to its side at 22 m and then shoots. Run with yard=overpass way=flank log=1;
## ANG says the angle off the tank's nose and the distance.

func _initialize() -> void:
	super()
	way = {"steps": [["drive", Vector3(-13, 0, 27)], ["drive", Vector3(-21, 0, 12)], ["side"]], "stations": []}


func _act(player: PlayerRobot, target: EnemyRobot, keys: Dictionary, delta: float) -> void:
	var nose := -target.global_basis.z
	var to := player.global_position - target.global_position
	var angle := absf(rad_to_deg(Vector2(nose.x, nose.z).angle_to(Vector2(to.x, to.z))))
	if step == 2:
		# Round the tank, on the side the vehicle is, 22 m from it.
		var side := target.global_basis.x * (1.0 if target.global_basis.x.dot(to) > 0.0 else -1.0)
		var goal := target.global_position + (side * 0.95 - nose * 0.3).normalized() * 22.0
		goal.x = clampf(goal.x, -27.0, 27.0)
		goal.z = clampf(goal.z, -37.0, 37.0)
		if angle > 75.0 and _drive(player, goal, keys):
			pass
		elif angle <= 75.0:
			_drive(player, goal, keys)
		_aim_and_fire(target.get_core_global(), keys, delta)
		gun.damage = full * (0.1 if angle < 60.0 else 1.0)
		if opt.log == "1" and ticks % 120 == 0:
			print("ANG %5.1f angle=%.0f dist=%.0f core=%.0f" % [t, angle, to.length(), target.core_health()])
		step_started = t
		return
	super(player, target, keys, delta)
