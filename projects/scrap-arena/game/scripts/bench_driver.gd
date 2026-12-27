class_name BenchDriver
extends Node

## Drives the player's vehicle during the fight bench, through the input
## actions a player uses, so the bench measures a fight with driving and
## ramming in it: full throttle at the nearest enemy, steering towards it, and
## backing out with the wheels turned for BACK_SECONDS when it has been
## stuck, slower than STUCK_SPEED for STUCK_SECONDS. Its cubes are made very
## tough first, so its own share of each ram (see RamRule) runs through
## take_hit without destroying it and ending the bench. Counts the rams by
## what was rammed. Started by DevRunOptions with --bench-drive.

## How hard its cubes are, so that no ram and no shot destroys one.
const TOUGH_HEALTH := 1.0e7
## How far off straight ahead the enemy must be, as the sine of the angle,
## before it steers.
const STEER_DEAD_ZONE := 0.08
const STUCK_SPEED := 1.0
const STUCK_SECONDS := 0.8
const BACK_SECONDS := 1.2
## Where it drives when no enemy is left.
const NO_ENEMY_TARGET := Vector3(0.0, 0.0, -10.0)

var arena: Arena
## The rams counted so far, by what was rammed: robot, piece (a standing
## building piece), knocked (a prop knocked over, still falling) or other.
var rams := {}

var _stuck := 0.0
var _backing := 0.0
var _made_tough := false


func _physics_process(delta: float) -> void:
	var player := arena.player
	if player == null or not player.alive:
		return
	if not _made_tough:
		_made_tough = true
		for module in player.get_modules():
			for cube in module.cubes:
				cube.health = TOUGH_HEALTH
		player.rammed.connect(_count_ram)
	var target := NO_ENEMY_TARGET
	var nearest := INF
	for enemy in arena.get_enemies():
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance < nearest:
			nearest = distance
			target = enemy.global_position
	var forward := -player.global_basis.z
	var side := forward.cross(Vector3.UP).dot(player.global_position.direction_to(target))
	for action in [InputActions.MOVE_FORWARD, InputActions.MOVE_BACK, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT]:
		Input.action_release(action)
	if _backing > 0.0:
		_backing -= delta
		Input.action_press(InputActions.MOVE_BACK)
		Input.action_press(InputActions.MOVE_LEFT if side > 0.0 else InputActions.MOVE_RIGHT)
		return
	Input.action_press(InputActions.MOVE_FORWARD)
	if side > STEER_DEAD_ZONE:
		Input.action_press(InputActions.MOVE_RIGHT)
	elif side < -STEER_DEAD_ZONE:
		Input.action_press(InputActions.MOVE_LEFT)
	if absf(player.car.forward_speed) < STUCK_SPEED:
		_stuck += delta
		if _stuck > STUCK_SECONDS:
			_stuck = 0.0
			_backing = BACK_SECONDS
	else:
		_stuck = 0.0


## The rams counted, as a line for the bench's report.
func report() -> String:
	var parts := PackedStringArray()
	for kind: String in ["robot", "piece", "knocked", "other"]:
		parts.append("%s %d" % [kind, rams.get(kind, 0)])
	return ", ".join(parts)


func _count_ram(collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3, _blow: float) -> void:
	var kind := "other"
	if collider is RobotBody:
		kind = "robot"
	elif collider is FallingPiece:
		kind = "knocked"
	elif collider is BuildingPiece:
		kind = "piece"
	rams[kind] = rams.get(kind, 0) + 1
