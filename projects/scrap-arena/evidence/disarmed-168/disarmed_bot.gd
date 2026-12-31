extends "../opening-145/opening_bot.gd"
## The bot of opening-145, which also counts how long the player faced only
## enemies with no weapon left (issue #168): in all, and at a stretch. It
## changes no game code. It prints one more line at the end.

var disarmed_time := 0.0
var longest := 0.0
var stretch := 0.0
var blows := 0
var where := ""
var _counted := {}


func _physics_process(delta: float) -> bool:
	var over := super(delta)
	if arena and is_instance_valid(arena):
		var left: Array = arena.get_enemies()
		if not left.is_empty() and left.all(func(e: EnemyRobot) -> bool: return e.is_disarmed()):
			disarmed_time += delta
			stretch += delta
			if stretch > longest:
				longest = stretch
				where = "enemy %s player %s" % [left[0].global_position.snappedf(0.1), arena.player.global_position.snappedf(0.1) if arena.player else ""]
		else:
			stretch = 0.0
		for e in left:
			_counted[e.get_instance_id()] = e.ram.blows_made
	if over:
		for id in _counted:
			blows += _counted[id]
		_log("DISARMED only=%.1f longest=%.1f blows=%d (%s)" % [disarmed_time, longest, blows, where])
	return over
