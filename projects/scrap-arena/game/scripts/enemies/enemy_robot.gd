class_name EnemyRobot
extends RobotBody

## An enemy robot driven by its EnemyType. It moves to hold its distance from
## the target, or closes in, steering round what stands in its way, and turns
## to face the target; a rotating joint aims for it. It attacks in three steps:
## a telegraph shown for the type's whole telegraph time, in whose last part
## the aim stops following the target and the enemy holds still; its shots;
## then a pause. Only weapons whose arc covers the target take part, so a lost
## weapon, or one that has stopped (RobotModule.works), leaves its arc
## unthreatened, and an enemy with no weapon that can reach the target, or none
## with a clear line to it, shows no telegraph at all. A weapon whose line to
## the aim is blocked when the telegraph ends does not fire; if none can, the
## attack is called off.
##
## An enemy that has weapons but cannot fire from where it is, for PATIENCE
## seconds, looks for the nearest place it can fire from (FiringSpotSearch) and
## drives there, whatever its range, until it has fired.
##
## When the joint that carries its weapon has stopped, its hull aims instead:
## where it could fire from, it stops and turns on the spot until the weapon
## points at the target (docs/scrap-arena/disarmed-enemy-design.md).
##
## With no working weapon left it is disarmed: it rams its target (RamAttack),
## and once it cannot move either it is defeated, as if shot in the core.

signal attack_started(enemy: EnemyRobot)
signal shot_fired(enemy: EnemyRobot, weapon: RobotModule, velocity: Vector3)
## Disarmed, it rammed its target; as PlayerRobot.rammed.
signal rammed(collider: Object, at: Vector3, normal: Vector3, velocity: Vector3, blow: float)

enum Phase { WAITING, TELEGRAPH, FIRING }

## The first attack comes no sooner than this after it appears.
const FIRST_ATTACK_DELAY := 2.5
## When it cannot attack, it looks again after this long.
const RETRY_SECONDS := 0.3
## How often it picks its way round what stands in front of it.
const STEER_INTERVAL := 0.25
## How far ahead it looks for something in its way, in metres.
const LOOK_AHEAD := 2.0
## Directions it tries, in degrees from where it wants to go, when that way is
## blocked.
const DETOURS: Array[float] = [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0]
## How fast a robot on legs turns to face its target, at full mobility. One
## without working locomotion does not turn.
const TURN_RATE := 5.0
## Tracks drive only when the hull points within this angle of the way to go.
const TRACK_ALIGN_DEGREES := 45.0
## Tracks reverse when the way to go lies more than this behind the hull.
const TRACK_REVERSE_DEGREES := 110.0
## How far off its way a tank with a track on one side only lets itself be
## pulled before it turns back.
const SWAY_DEGREES := 15.0
## How long it puts up with a place it cannot fire from, in seconds.
const PATIENCE := 2.0
## What a weapon needs out of its line: loose pieces too, such as a wreck, which
## stop a shell as a wall does (#372). Not those that lie on a robot: they move
## with it, and a shell that stops on them has reached it.
const STOPS_SHOTS := Layers.WORLD | Layers.PROPS
## Cells of the search for a better place that it looks at in a step.
const SEARCH_CELLS := 4
## It has reached a place on its way when nearer than this, in metres.
const ARRIVED := 1.0
## A place it comes no nearer to for this long, in seconds, cannot be reached.
const GIVE_UP := 3.0

var enemy_type: EnemyType
var target: RobotBody
var attacks_enabled := true
var phase := Phase.WAITING
## Seconds into the current telegraph.
var telegraph_time := 0.0
## Where the current attack goes, in world space.
var aim_point := Vector3.ZERO
var first_attack_delay := FIRST_ATTACK_DELAY
## Asked before each attack whether it may begin, with this enemy; the arena
## lets only so many enemies attack at once. Unset, it always may.
var may_attack: Callable
## Attacks finished so far.
var attacks_made := 0
## Shots that left less than a full telegraph after it began. Stays 0.
var unannounced_shots := 0
## The shortest time from a telegraph's start to one of its shots.
var shortest_warning := INF
## How it rams once it is disarmed.
var ram := RamAttack.new(self)
## The horizontal velocity its last move was made at, before what it met.
var driven := Vector3.ZERO

var _wait := 0.0
var _time := 0.0
var _telegraph_started := 0.0
var _attack_weapons: Array[RobotModule] = []
var _rounds_left := 0
var _round_timer := 0.0
var _strafe_sign := 1.0
var _strafe_timer := 0.0
var _steer_timer := 0.0
var _steer := Vector3.ZERO
# With a track on one side only: turning back to its way (see _is_pulled_off).
var _turns_back := false
# Seconds since it could last fire from where it was.
var _no_shot_time := 0.0
var _look_timer := 0.0
var _search: FiringSpotSearch
var _path: Array[Vector3] = []
# Places it could not get to since it last fired, as FiringSpotSearch's cells.
var _unreachable := {}
var _nearest_yet := INF
var _no_nearer_time := 0.0
var _defeated := false


func _ready() -> void:
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	if design == null and enemy_type:
		design = enemy_type.design.duplicate()
		design.tint = enemy_type.tint
	super._ready()
	_wait = first_attack_delay
	_strafe_timer = enemy_type.strafe_seconds
	add_child(TelegraphView.new(self))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_time += delta
	var engaged := alive and target != null and is_instance_valid(target) and target.alive
	_look_for_a_spot(delta, engaged)
	if is_disarmed():
		if engaged and attacks_enabled and get_mobility() > 0.0:
			phase = Phase.WAITING
			ram.step(delta)
			return
		ram.stop()
	_move(delta, engaged)
	if not engaged or not attacks_enabled:
		phase = Phase.WAITING
		telegraph_time = 0.0
		_wait = maxf(_wait, RETRY_SECONDS)
		return
	match phase:
		Phase.WAITING:
			aim_point = lead_point()
			aim_joints_at(aim_point, delta)
			_wait -= delta
			if _wait <= 0.0:
				_try_to_attack()
		Phase.TELEGRAPH:
			telegraph_time += delta
			if not is_locked():
				aim_point = lead_point()
				aim_joints_at(aim_point, delta)
			if telegraph_time >= enemy_type.telegraph_seconds:
				_attack_weapons = _covering(aim_point, attack_weapons()).filter(_has_clear_shot)
				if _attack_weapons.is_empty():
					_finish(RETRY_SECONDS)
				else:
					phase = Phase.FIRING
					_rounds_left = 1 if enemy_type.spread_degrees > 0.0 else enemy_type.shots_per_weapon
					_round_timer = 0.0
		Phase.FIRING:
			_round_timer -= delta
			while _round_timer <= 0.0 and _rounds_left > 0:
				_fire_round()
				_rounds_left -= 1
				_round_timer += enemy_type.shot_spacing
			if _rounds_left == 0:
				attacks_made += 1
				_stop_looking()
				_unreachable.clear()
				_finish(_cooldown())


## Makes the next attack wait that long, from now.
func attack_after(seconds: float) -> void:
	phase = Phase.WAITING
	telegraph_time = 0.0
	_wait = seconds


func is_telegraphing() -> bool:
	return alive and (phase == Phase.TELEGRAPH or is_warning_of_ram())


## Whether it warns of a charge: disarmed, before it rams.
func is_warning_of_ram() -> bool:
	return alive and ram.phase == RamAttack.Phase.WARNING


## Whether no weapon that works is left on it. One whose weapon only has no
## line, or no arc, is not disarmed.
func is_disarmed() -> bool:
	return alive and get_weapons().is_empty()


## 0 when a telegraph begins, 1 when the shots leave or the charge starts.
func telegraph_progress() -> float:
	if not is_telegraphing():
		return 0.0
	return clampf(telegraph_time / enemy_type.telegraph_seconds, 0.0, 1.0)


## True once the aim has stopped following the target, until the shots are out.
func is_locked() -> bool:
	return phase == Phase.FIRING or (is_telegraphing()
		and telegraph_time >= enemy_type.telegraph_seconds - enemy_type.lock_seconds)


## The weapons of the current attack that still work.
func attack_weapons() -> Array[RobotModule]:
	var standing := get_weapons()
	var weapons: Array[RobotModule] = []
	for weapon in _attack_weapons:
		if standing.has(weapon):
			weapons.append(weapon)
	return weapons


## A weapon's muzzle in world space.
func muzzle_global(weapon: RobotModule) -> Vector3:
	return to_global(weapon.pose() * weapon.muzzle_local())


## The target's core where it will be when a shot arrives.
func lead_point() -> Vector3:
	var point := target.get_core_global()
	var weapons := get_weapons()
	if weapons.is_empty():
		return point
	var speed := weapons[0].type.projectile_speed
	var from := get_center_global()
	var lead := point
	for i in 2:
		lead = point + target.velocity * (from.distance_to(lead) / speed)
	return lead


func _try_to_attack() -> void:
	_wait = RETRY_SECONDS
	if global_position.distance_to(target.global_position) > enemy_type.max_attack_range or not _clear_line():
		return
	if may_attack.is_valid() and not may_attack.call(self):
		return
	_attack_weapons = _covering(aim_point, get_weapons())
	if not _attack_weapons.any(_has_clear_shot):
		return
	phase = Phase.TELEGRAPH
	telegraph_time = 0.0
	_telegraph_started = _time
	attack_started.emit(self)


## The pause after an attack, shortened while its weapons are in a
## fire-control circuit, as a player's weapons fire faster.
func _cooldown() -> float:
	var controlled := get_weapons().any(func(weapon: RobotModule) -> bool:
		return weapon.has_bonus(RobotModule.FIRE_CONTROL))
	return enemy_type.attack_cooldown * (BonusRules.FIRE_CONTROL_INTERVAL if controlled else 1.0)


func _finish(wait: float) -> void:
	phase = Phase.WAITING
	telegraph_time = 0.0
	_wait = wait


## The weapons whose arc covers the point, as fire_weapons_at checks them.
func _covering(point: Vector3, weapons: Array[RobotModule]) -> Array[RobotModule]:
	var covering: Array[RobotModule] = []
	for weapon in weapons:
		if _in_arc(weapon, muzzle_global(weapon).direction_to(point)):
			covering.append(weapon)
	return covering


func _in_arc(weapon: RobotModule, direction: Vector3) -> bool:
	return WeaponArc.contains(weapon, weapon.pose().basis.inverse() * (global_basis.inverse() * direction))


## Nothing of the world between it and the target's core.
func _clear_line() -> bool:
	return _clear_between(_sight_from(global_position), target.get_core_global())


## Where it looks at its target from when it stands at a place: the middle of
## its hull; the axis it turns about when its hull aims, or beside a corner it
## would gain and lose sight of the target as it turns.
func _sight_from(at: Vector3) -> Vector3:
	var middle := get_center_global() - global_position
	return at + (Vector3.UP * middle.y if _stuck_weapon() else middle)


func _has_clear_shot(weapon: RobotModule) -> bool:
	return _clear_between(muzzle_global(weapon), aim_point, STOPS_SHOTS)


func _clear_between(from: Vector3, to: Vector3, mask := Layers.WORLD) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## One round from every weapon of the attack: a single shot each, or a fan.
func _fire_round() -> void:
	var count := enemy_type.shots_per_weapon if enemy_type.spread_degrees > 0.0 else 1
	var warning := _time - _telegraph_started
	for weapon in attack_weapons():
		var muzzle := muzzle_global(weapon)
		var aim := muzzle.direction_to(aim_point)
		for i in count:
			var turn := 0.0
			if count > 1:
				turn = deg_to_rad(lerpf(-0.5, 0.5, float(i) / (count - 1)) * enemy_type.spread_degrees)
			var direction := aim.rotated(Vector3.UP, turn)
			if not _in_arc(weapon, direction):
				continue
			var velocity_out := direction * weapon.type.projectile_speed
			if projectiles.spawn(muzzle, velocity_out, Layers.ENEMY_SHOTS, weapon.hit_damage(), weapon.blast()):
				shots_fired += 1
				shortest_warning = minf(shortest_warning, warning)
				if warning < enemy_type.telegraph_seconds - 0.001:
					unannounced_shots += 1
				shot_fired.emit(self, weapon, velocity_out)
				weapon_fired.emit(weapon, muzzle, direction)


## Whether a shot at the target from a place on the ground would have a clear
## line, from where it looks (_sight_from) and from the height of its weapons.
func can_fire_from(at: Vector3) -> bool:
	if is_disarmed():
		return can_charge_from(at)
	var core := target.get_core_global()
	if at.distance_to(target.global_position) > enemy_type.max_attack_range:
		return false
	if not _clear_between(_sight_from(at), core):
		return false
	return get_weapons().any(func(weapon: RobotModule) -> bool:
		return _clear_between(Vector3(at.x, muzzle_global(weapon).y, at.z), core, STOPS_SHOTS))


## Searches for a place to fire from once it has had none for PATIENCE seconds.
func _look_for_a_spot(delta: float, engaged: bool) -> void:
	if not engaged or not attacks_enabled or get_mobility() <= 0.0:
		_stop_looking()
		return
	if _search:
		if _search.advance(SEARCH_CELLS):
			_path = _search.path
			_search = null
			_nearest_yet = INF
			_no_nearer_time = 0.0
			_no_shot_time = 0.0
			if _path.is_empty():
				_unreachable.clear()
		return
	if phase != Phase.WAITING or (is_disarmed() and ram.phase != RamAttack.Phase.APPROACHING):
		return
	_look_timer -= delta
	if _look_timer > 0.0:
		return
	_look_timer = STEER_INTERVAL
	if not _path.is_empty():
		return
	if not _has_an_attack() or _is_held_out_of_range():
		_no_shot_time += STEER_INTERVAL
		if _no_shot_time >= PATIENCE:
			_search = FiringSpotSearch.new(self, _unreachable)
	else:
		_no_shot_time = 0.0


## Whether it could attack from where it is, but for the range.
func _has_an_attack() -> bool:
	if is_disarmed():
		return can_charge_from(global_position)
	# Until its hull has aimed a stuck weapon, the line from its muzzle means nothing.
	var stuck := _stuck_weapon()
	if stuck and _covering(aim_point, [stuck]).is_empty():
		return _clear_line()
	return _clear_line() and get_weapons().any(_has_clear_shot)


## Too far to attack and getting nowhere.
func _is_held_out_of_range() -> bool:
	return global_position.distance_to(target.global_position) > enemy_type.max_attack_range and velocity.length() < 0.3


func _stop_looking() -> void:
	_search = null
	_path.clear()
	_no_shot_time = 0.0


## The way to the next place of its path, flat and of length 1; zero at its end.
func _along_path(delta: float) -> Vector3:
	while not _path.is_empty():
		var offset := _path[0] - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < ARRIVED:
			_path.pop_front()
			_nearest_yet = INF
			_no_nearer_time = 0.0
			continue
		if distance < _nearest_yet - 0.1:
			_nearest_yet = distance
			_no_nearer_time = 0.0
		else:
			_no_nearer_time += delta
			if _no_nearer_time > GIVE_UP:
				_unreachable[FiringSpotSearch.cell_of(_path[0])] = true
				_path.clear()
				_search = FiringSpotSearch.new(self, _unreachable)
				return Vector3.ZERO
		return offset / distance
	return Vector3.ZERO


func _move(delta: float, engaged: bool) -> void:
	var stuck := _stuck_weapon() if engaged and phase != Phase.FIRING and _path.is_empty() else null
	if stuck and global_position.distance_to(target.global_position) <= enemy_type.max_attack_range and _clear_line():
		drive(Vector3.ZERO, delta)
		if not is_locked():
			_aim_with_hull(stuck, delta)
		return
	var wish := Vector3.ZERO
	var may_move := engaged and not is_locked() and (phase == Phase.WAITING or enemy_type.moves_while_attacking)
	if may_move and not _path.is_empty():
		wish = _along_path(delta)
	elif may_move:
		wish = _steered(_wanted_direction(delta), delta)
	if get_handling() == ModuleType.Handling.TRACKS:
		_drive_tracks(wish, delta, enemy_type.speed_scale)
		return
	drive(wish * enemy_type.speed_scale, delta)
	if engaged and not is_locked() and get_mobility() > 0.0:
		turn_towards(target.global_position - global_position, delta)


## A working weapon whose joint has stopped, when the hull can still turn to aim
## it; null without one.
func _stuck_weapon() -> RobotModule:
	if get_mobility() <= 0.0:
		return null
	for weapon in get_weapons():
		if weapon.mount and not weapon.mount.works():
			return weapon
	return null


## Turns the hull a step towards where a weapon, at the angle its joint is stuck
## at, points at the aim. Measured from the joint, as aim_joints_at does.
func _aim_with_hull(weapon: RobotModule, delta: float) -> void:
	var along := weapon.pose().basis * Vector3(weapon.facing)
	var aside := atan2(-along.x, -along.z)
	turn_towards((aim_point - to_global(weapon.mount.footprint_center())).rotated(Vector3.UP, -aside), delta)


## The way to go, round what stands in it; looked at every STEER_INTERVAL.
func _steered(wish: Vector3, delta: float) -> Vector3:
	_steer_timer -= delta
	if wish != Vector3.ZERO and (_steer_timer <= 0.0 or _steer == Vector3.ZERO):
		_steer_timer = STEER_INTERVAL
		_steer = _way_round(wish)
	return _steer if wish != Vector3.ZERO else Vector3.ZERO


## Turns it, where it stands, a step towards a direction: a robot on tracks at
## their rate, one on legs faster the further it has to turn.
func turn_towards(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length_squared() <= 0.01:
		return
	var want := atan2(-direction.x, -direction.z)
	if get_handling() == ModuleType.Handling.TRACKS:
		_turn_hull(want, delta)
	else:
		rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-TURN_RATE * get_mobility() * delta))


## The way straight to its target, flat and of length 1.
func toward_target() -> Vector3:
	return RamRule.side_of(target.global_position - global_position)


## Drives a step that way, round what stands in it, at a share of its top
## speed. On tracks it may be told not to go backwards.
func steer_along(wish: Vector3, delta: float, share: float, may_reverse := true) -> void:
	_drive_along(_steered(wish, delta), delta, share, may_reverse)


## Drives a step along the path it has found; false when it has none.
func follow_path(delta: float) -> bool:
	if _path.is_empty():
		return false
	_drive_along(_along_path(delta), delta, enemy_type.speed_scale, true)
	return true


func _drive_along(wish: Vector3, delta: float, share: float, may_reverse: bool) -> void:
	if get_handling() == ModuleType.Handling.TRACKS:
		_drive_tracks(wish, delta, share, may_reverse)
		return
	drive(wish * share, delta)
	turn_towards(toward_target(), delta)


## Counts down the wait before its next attack; true once it is over.
func ready_to_attack(delta: float) -> bool:
	_wait -= delta
	return _wait <= 0.0


func has_clear_line() -> bool:
	return _clear_line()


## Whether its hull has a clear way straight to the target from a place on the
## ground: in range, in sight, and nothing standing between as wide as it is.
func can_charge_from(at: Vector3) -> bool:
	var way := target.global_position - at
	way.y = 0.0
	if way.length() > enemy_type.max_attack_range \
			or not _clear_between(at + (get_center_global() - global_position), target.get_core_global()):
		return false
	var bounds := get_bounds()
	var other := target.get_bounds()
	var shape := CylinderShape3D.new()
	shape.radius = minf(bounds.size.x, bounds.size.z) * 0.5
	shape.height = maxf(bounds.size.y - FiringSpotSearch.LIFT, 0.1)
	# Up to where the two touch, so what stands beside the target is no matter.
	var length := way.length() - shape.radius - minf(other.size.x, other.size.z) * 0.5
	if length <= 0.0:
		return true
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.transform.origin = Vector3(at.x, global_position.y + FiringSpotSearch.LIFT + shape.height * 0.5, at.z)
	query.motion = way.normalized() * length
	return get_world_3d().direct_space_state.cast_motion(query)[0] >= 1.0


## Searches at once for another place to attack from.
func look_for_another_way() -> void:
	if _search == null:
		_path.clear()
		_search = FiringSpotSearch.new(self, _unreachable)


func move_with(horizontal: Vector3, delta: float) -> void:
	driven = horizontal
	super.move_with(horizontal, delta)


## Disarmed and unable to move, it is defeated at once: its core shuts down.
func _update_function() -> void:
	super._update_function()
	if is_node_ready() and not _defeated and is_disarmed() and get_mobility() <= 0.0:
		_defeated = true
		destroy_module(get_core())


## Whether it ended for having neither weapons nor mobility: its core shut down
## and was not destroyed, which counts for what its blocks give.
func is_taken_apart() -> bool:
	return _defeated


## Where it wants to go, flat and of length 1, or zero to stay.
func _wanted_direction(delta: float) -> Vector3:
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.01:
		return Vector3.ZERO
	var toward := to_target / distance
	var wish := Vector3.ZERO
	if distance > enemy_type.preferred_range + enemy_type.range_slack:
		wish = toward
	elif distance < enemy_type.preferred_range - enemy_type.range_slack and enemy_type.movement == EnemyType.Movement.KEEP_DISTANCE:
		wish = -toward
	if enemy_type.strafe_seconds > 0.0:
		_strafe_timer -= delta
		if _strafe_timer <= 0.0:
			_strafe_timer = enemy_type.strafe_seconds
			_strafe_sign = -_strafe_sign
		wish += toward.cross(Vector3.UP) * _strafe_sign * 0.8
	return wish.normalized() if wish.length_squared() > 0.0001 else Vector3.ZERO


## The first direction near the wanted one with nothing in the way; zero when
## every one is blocked, and it then circles the other way.
func _way_round(wish: Vector3) -> Vector3:
	for detour in DETOURS:
		var direction := wish.rotated(Vector3.UP, deg_to_rad(detour * _strafe_sign))
		var met := KinematicCollision3D.new()
		if not test_move(global_transform.translated(Vector3.UP * 0.2), direction * LOOK_AHEAD, met):
			return direction
		# What it rams is not in its way.
		if is_disarmed() and met.get_collider() == target:
			return direction
	_strafe_sign = -_strafe_sign
	return Vector3.ZERO


## Tracks turn the hull towards the way to go, or away from it to reverse, and
## drive once the hull points near enough, at a share of their top speed.
func _drive_tracks(wish: Vector3, delta: float, share: float, may_reverse := true) -> void:
	var drive_along := 0.0
	if wish != Vector3.ZERO and alive:
		var want := atan2(-wish.x, -wish.z)
		var reverse := may_reverse and absf(angle_difference(rotation.y, want)) > deg_to_rad(TRACK_REVERSE_DEGREES)
		if reverse:
			want = wrapf(want + PI, -PI, PI)
		var difference := angle_difference(rotation.y, want)
		if get_pull().drags:
			if _is_pulled_off(want, difference, reverse, delta):
				drive_along = -1.0 if reverse else 1.0
			drive(-global_basis.z * drive_along * share, delta)
			return
		_turn_hull(want, delta)
		if absf(difference) < deg_to_rad(TRACK_ALIGN_DEGREES):
			drive_along = (-1.0 if reverse else 1.0) * cos(difference)
	drive(-global_basis.z * drive_along * share, delta)


## With a track on one side only it cannot hold its way: it turns to the far
## side of it, lets itself be pulled across, and turns back again. True while it
## is to drive and be pulled; otherwise it has turned a step.
func _is_pulled_off(want: float, difference: float, reverse: bool, delta: float) -> bool:
	var pulls := signf(get_pull().curvature) * (-1.0 if reverse else 1.0)
	var sway := deg_to_rad(SWAY_DEGREES)
	if -difference * pulls > sway or absf(difference) > deg_to_rad(TRACK_ALIGN_DEGREES):
		_turns_back = true
	if _turns_back:
		_turn_hull(want - pulls * sway, delta)
		_turns_back = absf(angle_difference(rotation.y, want - pulls * sway)) > deg_to_rad(2.0)
	return not _turns_back


## Turns the hull a step towards a heading, at its tracks' rate.
func _turn_hull(want: float, delta: float) -> void:
	var step := deg_to_rad(get_hull_turn_rate_degrees()) * get_mobility() * delta
	turn_on_tracks(clampf(angle_difference(rotation.y, want), -step, step), delta)
