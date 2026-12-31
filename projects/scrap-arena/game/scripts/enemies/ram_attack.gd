class_name RamAttack
extends RefCounted

## What an enemy with no weapon left does, step by step: it finds a clear way
## to its target, warns for its type's telegraph time, standing still with a
## line along the ground, charges at full speed, and backs off for the next
## one. A charge ends when it touches the target, with a blow by the rule the
## player's vehicle has (RamRule), or when it has missed: the target is behind
## it, out of its sight, or it hardly comes nearer. So no blow comes without a
## whole warning before it. It takes no turn to attack
## (docs/scrap-arena/disarmed-enemy-design.md).

enum Phase { APPROACHING, WARNING, CHARGING, BACKING_OFF }

## How far it backs off after a charge that touched the target, in metres.
const BACK_OFF := 6.0
## It backs off no longer than this, in seconds, when something is behind it.
const BACK_OFF_SECONDS := 3.0
## A charge that comes less than NEARER metres nearer to the target in this
## long is over: it has missed, and only follows it.
const NO_NEARER_SECONDS := 1.0
const NEARER := 1.0
## Slower than this, in metres per second, it does not yet drive past anything.
const PASSING_SPEED := 1.0
## Slower than this, in metres per second, it stands still and may warn.
const STANDING_SPEED := 0.1

var phase := Phase.APPROACHING
## How many of its charges touched the target, and how many with a blow.
var charges_made := 0
var blows_made := 0

var _enemy: EnemyRobot
var _nearest := INF
var _no_nearer_time := 0.0
var _backed_from := Vector3.ZERO
var _back_off_time := 0.0


func _init(enemy: EnemyRobot) -> void:
	_enemy = enemy


## One physics step; the enemy has a living target, no weapon, and can move.
func step(delta: float) -> void:
	match phase:
		Phase.APPROACHING:
			_approach(delta)
		Phase.WARNING:
			_warn(delta)
		Phase.CHARGING:
			_charge(delta)
		Phase.BACKING_OFF:
			_back_off(delta)


## Forgets the charge under way, as when its target is gone.
func stop() -> void:
	if phase == Phase.APPROACHING:
		return
	phase = Phase.APPROACHING
	_enemy.telegraph_time = 0.0


func _approach(delta: float) -> void:
	var ready := _enemy.ready_to_attack(delta)
	if _enemy.follow_path(delta):
		return
	if not _enemy.can_charge_from(_enemy.global_position):
		_enemy.steer_along(_enemy.toward_target(), delta, _enemy.enemy_type.speed_scale)
	elif ready and _enemy.velocity.length() < STANDING_SPEED:
		phase = Phase.WARNING
		_enemy.telegraph_time = 0.0
		_enemy.attack_started.emit(_enemy)
	else:
		_enemy.drive(Vector3.ZERO, delta)


func _warn(delta: float) -> void:
	_enemy.telegraph_time += delta
	if not _enemy.is_locked():
		_enemy.aim_point = _enemy.target.global_position
		_enemy.turn_towards(_enemy.toward_target(), delta)
	_enemy.drive(Vector3.ZERO, delta)
	if _enemy.telegraph_time >= _enemy.enemy_type.telegraph_seconds:
		phase = Phase.CHARGING
		_nearest = INF
		_no_nearer_time = 0.0


func _charge(delta: float) -> void:
	_enemy.steer_along(_enemy.toward_target(), delta, 1.0, false)
	if _strike():
		charges_made += 1
		phase = Phase.BACKING_OFF
		_backed_from = _enemy.global_position
		_back_off_time = 0.0
		return
	var moving := Vector3(_enemy.velocity.x, 0.0, _enemy.velocity.z)
	if moving.length() > PASSING_SPEED and moving.dot(_enemy.toward_target()) < 0.0:
		stop()
		return
	var distance := _enemy.global_position.distance_to(_enemy.target.global_position)
	if distance < _nearest - NEARER:
		_nearest = distance
		_no_nearer_time = 0.0
	else:
		_no_nearer_time += delta
	if _no_nearer_time > NO_NEARER_SECONDS or not _enemy.has_clear_line():
		stop()
		_enemy.look_for_another_way()


func _back_off(delta: float) -> void:
	_back_off_time += delta
	_enemy.steer_along(-_enemy.toward_target(), delta, _enemy.enemy_type.speed_scale)
	var braking := _enemy.velocity.length_squared() / (2.0 * _enemy.get_acceleration())
	if _enemy.global_position.distance_to(_backed_from) + braking >= BACK_OFF or _back_off_time >= BACK_OFF_SECONDS:
		stop()


## Whether the last move touched the target; at speed the target takes the
## blow, and the enemy's own cubes where it touched their share.
func _strike() -> bool:
	var target := _enemy.target
	for i in _enemy.get_slide_collision_count():
		var contact := _enemy.get_slide_collision(i)
		if contact.get_collider() != target:
			continue
		var at := contact.get_position()
		var normal := RamRule.side_of(contact.get_normal())
		if normal == Vector3.ZERO:
			normal = RamRule.side_of(_enemy.get_center_global() - target.get_center_global())
		var relative := _enemy.driven - Vector3(target.velocity.x, 0.0, target.velocity.z)
		var closing := relative.dot(-normal)
		var blow := RamRule.damage(_enemy.get_mass(), closing)
		if blow > 0.0:
			blows_made += 1
			target.take_hit(blow, at, -normal * closing)
			_enemy.rammed.emit(target, at, normal, relative, blow)
			_enemy.take_ram_share(blow, at, normal, closing)
		return true
	return false
