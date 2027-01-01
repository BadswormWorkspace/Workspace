class_name FallingPiece
extends RigidBody3D

## A building piece that lost its support, or a part of one. It falls as a
## physics body and crushes what it lands on: a robot or a standing
## piece takes damage in proportion to the falling piece's mass and the speed
## of the point that strikes (see CRUSH_PER_MASS_SPEED), through the same
## take_hit a shot uses. A floor swinging down on its back pillars strikes
## hardest with its front edge. Once at rest it freezes into static debris
## that blocks robots and shots like a wall, but not where it rests on
## something that can move away (see _rests_on_something_moving): at rest on a
## robot, a vehicle or a loose body it is held instead, a body the physics
## engine lets sleep, so it falls or slides off when what holds it goes, dies
## or drives away, and never hangs frozen over a robot (see SUPPORT_SHIFT). A
## whole piece found lying on a live robot, or on a piece lying so, moves to
## Layers.ON_ROBOTS until it freezes, so robots drive out from under it and
## through it, while shots still stop on it (see _ride_robots). One smaller
## than SMALL_DEBRIS rests on DEBRIS instead of WORLD once settled, where only
## falling pieces meet it: small debris never traps a robot, and it stops no
## shot.
##
## It reports each strike on anything, the ground and other debris too, with
## struck, for the dust and the camera shake of a heavy fall (see
## ImpactEffects.on_struck); only a standing piece or a robot takes the
## damage, never another falling or settled piece (D9a).
##
## A hard landing breaks it (D9b of docs/scrap-arena/landing-damage-design.md):
## when it loses LANDING_MIN_SPEED or more within LANDING_WINDOW, whatever
## stops it, its building breaks its glass and opens cracks in it, by its mass
## and the speed lost (Building.break_on_landing). That is once a fall: neither
## it nor the parts it broke into break again until they have settled and been
## woken. A softer landing leaves every cube as it was.
##
## Nor does a landing throw it up: the physics engine throws up the parts of a
## stack that lands, and it keeps at most MAX_REBOUND of that (D9c of
## docs/scrap-arena/landing-damage-design.md). What the game itself sends up
## says so with sent_up, and rises.
##
## A piece with cubes keeps them as it falls (cubes), with their health and
## its origin_id: a shot digs it, falling or settled, as it digs a standing
## piece (take_hit, CubeHits). Its
## building runs what follows a change to its cubes (Building.batch): with
## none left it is freed (Building.part_broken); come apart, it splits, each
## group after the first a new FallingPiece (split_off), and a settled one
## wakes to fall again (wake, D10). It weighs its share of its piece as built
## (D6). A piece without cubes (the M1 boxes, D12) has none, and takes no hit.
## Nothing falls as a pre-cut fragment any more (cube structures 1b, task 5):
## a broken kit piece's cubes fly off as CubeFragments, which touch only the
## world.

signal settled(piece: FallingPiece)
## It struck something at a point with that much damage, as a robot or a
## standing piece would take it: once a body struck, at the middle of the
## contacts, as often as STRIKE_COOLDOWN lets it strike that body.
signal struck(position: Vector3, damage: float)

## Damage per unit of mass and metre per second of speed at the impact: the
## speed of the point that strikes. Against a robot only its speed towards
## the robot along the contact counts, and no more than the speed at which
## it closes on the robot's own point there: so a piece the robot pushes,
## drives into or out from under does not strike it, and one that falls on it
## strikes it as before. A held piece does not strike what it is held on, the
## robot under it included, however it rocks there (from M2 stage 7).
const CRUSH_PER_MASS_SPEED := 0.1
## Slower impacts do no damage, so a piece resting on something does not grind it.
const MIN_CRUSH_SPEED := 2.0
const MAX_CRUSH := 300.0
## The same body is struck again only after this long, and only if the piece
## has gathered speed again.
const STRIKE_COOLDOWN := 0.5
## Below this speed and spin for REST_SECONDS, a piece is at rest.
const REST_SPEED := 0.2
const REST_SECONDS := 0.5
## A piece still moving after this long freezes where it is, unless it rests
## on something that can move away; a held piece counts this from when it fell
## again. One faster than MAX_FREEZE_SPEED, in metres per second, such as one
## that slid off a heap late and is falling, first slows down below it, for as
## long again at most.
const MAX_FALL_SECONDS := 10.0
const MAX_FREEZE_SPEED := 0.5
## A piece at rest rests on whatever its colliders meet moved this far down,
## in metres: what is under it, and what it leans on (see _find_under).
const REST_PROBE := 0.05
## A piece that comes to rest on a robot, a vehicle, a loose body or a held
## piece, directly or through falling pieces under it, is held and not frozen:
## it stays a rigid body, which the physics engine lets sleep and wakes when a
## body it touches moves into it. As the engine does not wake it for a body
## that is freed, stops colliding, or is teleported away, it wakes itself for
## those too: when a body it rests on, as it was when the piece fell asleep, is
## gone, has another collision layer, or has moved or turned more than
## SUPPORT_SHIFT, in metres and radians, where the physics engine has it (see
## _placed). It stays held while anything it rests on can move, carried along
## or not; held pieces at rest on each other for REST_SECONDS, down to static
## things, freeze together. Once nothing it rests on can move: if the pieces it
## was held on froze where they were, it freezes too, at once if it is at
## rest; if they went, it falls again under the rules above, MAX_FALL_SECONDS
## from then, and freezes only after it has come to rest anew, so never at
## once where something was just taken from under it.
const SUPPORT_SHIFT := 0.02
## The most pieces, itself included, a piece coming to rest looks under for
## something that can move (see _rests_on_something_moving).
const HEAP_WALK := 16
## A body whose largest extent, in metres, is under this is small debris.
const SMALL_DEBRIS := 1.0
## A landing is hard when it takes at least this much of its speed, in metres
## per second, within this long, in seconds; it then deals the piece this much
## damage per unit of mass and metre per second lost, as an impact.
const LANDING_MIN_SPEED := 5.0
const LANDING_WINDOW := 0.1
const LANDING_PER_MASS_SPEED := 0.25
## The group of the falling pieces that have not settled.
const FALLING := &"falling_pieces"
## The scene tree group of the settled pieces, which a piece joins when it
## settles and leaves when it wakes (see wake_what_rests_on).
const SETTLED_GROUP := &"settled_falling_pieces"
## The most upward speed, in metres per second, it keeps after a physics step,
## but for what it was sent up at (D9c).
const MAX_REBOUND := 0.3

var kind: StringName
var is_settled := false
## Whether it is at rest on something that can move, held there unfrozen
## (see SUPPORT_SHIFT).
var is_held := false
## Damage dealt so far, summed over everything it struck.
var damage_dealt := 0.0
## Its mesh.
var view: MeshInstance3D
## Its largest extent, in metres.
var extent := 0.0
## Its cubes, taken over from the piece it fell as (replace) or split off
## from another falling piece (split_off); null for a piece without cubes
## (D12).
var cubes: PieceView
## The piece_id of the piece as built it comes from (BuildingPiece.origin_id),
## shared by every part of it; -1 until it is set.
var origin_id := -1
## Its building, which runs what follows a change to its cubes; null for a
## body that no building made.
var building: Building
## Where its piece stood (BuildingPiece.rest_frame): its wear is pinned
## there, and so is that of a cube that flies off it.
var rest_frame := Transform3D.IDENTITY

## Its piece's mass as built (BuildingPiece.built_mass), whatever cubes it has
## lost since: it weighs its standing cubes' share of it.
var _built_mass := 0.0

var _previous_velocity := Vector3.ZERO
var _previous_spin := Vector3.ZERO
var _last_strike := {}
var _pending: Array = []
## Strikes to report, as [point, damage].
var _strikes: Array = []
var _rest_time := 0.0
var _age := 0.0
## When its latest fall began, by its age: 0, or when it last left where it
## was held.
var _fall_start := 0.0
## What it rested on when it last looked, while awake, by instance id (see
## REST_PROBE).
var _under: Array[int] = []
## The bodies it is held on that can move, by instance id, each with its
## transform and collision layer as they were while the piece was awake.
var _supports := {}
## Whether a live robot was among the bodies it touched in the latest physics
## step (see _ride_robots).
var _touched_robot := false
## The upward speed the game gave it, less what gravity has taken since.
var _sent_up := 0.0
## Its speed after each of the latest steps, LANDING_WINDOW of them and the one
## before; the most it has lost within them in the landing under way, 0 with
## none; and whether it has landed hard in this fall.
var _speeds: Array[float] = []
var _speed_lost := 0.0
var _landed_hard := false


## A falling body in place of a standing piece, taking over its mesh and
## colliders, its cubes, origin_id, building and rest frame. The piece itself
## is left to free. A piece with no standing cube, one emptied in the batch
## that let it fall, keeps the engine's default mass until its building frees
## it (Building._after_fall_change): the engine takes no mass of 0.
static func replace(piece: BuildingPiece) -> FallingPiece:
	var body := FallingPiece.new()
	var piece_name := piece.name
	piece.name = "%sStanding" % piece_name
	body.name = piece_name
	body.kind = piece.type.id
	body.cubes = piece.cubes
	body.origin_id = piece.origin_id
	body.building = piece.building
	body.rest_frame = piece.rest_frame
	body._built_mass = piece.built_mass()
	var piece_mass := piece.mass()
	if piece_mass > 0.0:
		body.mass = piece_mass
	body.extent = body._cubes_extent() if body.cubes else maxf(piece.size.x, maxf(piece.size.y, piece.size.z))
	body.view = piece.view
	body._fall_on_layers()
	piece.get_parent().add_child(body)
	body.global_transform = piece.global_transform
	for child in piece.get_children():
		child.reparent(body, false)
	body.reset_physics_interpolation()
	return body


## A new falling piece of the standing cubes of this one at cells, named
## part_name, beside it: it holds them with the health each has left, and
## this one stops holding them (PieceView.split_off). It has this one's kind,
## origin_id, building, rest frame, wear and transform, and moves as its
## cubes' centre did: this one's linear velocity plus its spin crossed with
## the offset of that centre from its centre of mass, with the same spin.
## It does not strike again what this one has just struck, nor break on
## landing if this one has in this fall.
## Neither is drawn again, nor collided anew, until show_cubes.
func split_off(cells: Array[Vector3i], part_name: String) -> FallingPiece:
	var velocity := point_velocity(global_transform * centre_of(cells))
	var part := FallingPiece.new()
	part.name = part_name
	part.kind = kind
	part.origin_id = origin_id
	part.building = building
	part.rest_frame = rest_frame
	part._built_mass = _built_mass
	part.cubes = cubes.split_off(cells, part)
	part.view = part.cubes.mesh
	part.extent = part._cubes_extent()
	part._fall_on_layers()
	get_parent().add_child(part)
	part.global_transform = global_transform
	BuildingPiece.pin_wear(part.view, rest_frame * part.view.transform)
	part.linear_velocity = velocity
	part.angular_velocity = angular_velocity
	part._sent_up = _sent_up
	part._landed_hard = _landed_hard and not is_settled
	for id: int in _last_strike:
		part._last_strike[id] = float(_last_strike[id]) - _age
	part.reset_physics_interpolation()
	return part


## Something in the game, as a ram, a shot or a blast, gives it that much more
## upward speed, in metres per second: it may rise at it (see MAX_REBOUND).
func sent_up(speed: float) -> void:
	_sent_up = maxf(_sent_up, 0.0) + maxf(speed, 0.0)


## How fast a point of it, in the world, moves now: its linear velocity plus
## its spin crossed with the point's offset from its centre of mass.
func point_velocity(point: Vector3) -> Vector3:
	var centre := global_position
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	if state:
		centre += state.center_of_mass
	return linear_velocity + angular_velocity.cross(point - centre)


## Takes a hit of damage at hit_position, in the world, travelling at
## velocity, in its cubes, by the hole rule (CubeHits.take_hit), as a shot
## does: falling or settled. A body without cubes takes none, nor one on its
## way out.
func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
	if cubes == null or damage <= 0.0 or cubes.standing_count() == 0 or is_queued_for_deletion():
		return
	CubeHits.take_hit(self, cubes, damage, hit_position, velocity)
	_cubes_changed()


## Takes up to amount of the health of its cube at a cell, and returns how
## much it took (B1). A cube it destroys flies off, pushed by push; its
## building then runs what follows (Building.batch).
func damage_cell(cell: Vector3i, amount: float, push := Vector3.ZERO) -> float:
	if cubes == null or is_queued_for_deletion():
		return 0.0
	var used := cubes.damage(cell, amount)
	if used <= 0.0:
		return 0.0
	if not cubes.is_standing(cell):
		CubeHits.fly_off(self, cubes, [cell], push)
	_cubes_changed()
	return used


## Draws its cubes as they are now, as a standing piece does
## (BuildingPiece.show_cubes): its mesh drawn again and its colliders rebuilt
## if a cube went since, its cracks as its health share gives them. It then
## weighs its standing cubes' share (D6), and its extent is theirs: settled,
## it rests on the layer that extent gives.
func show_cubes() -> void:
	var redraws := cubes.redraws
	cubes.refresh()
	if cubes.redraws != redraws and cubes.standing_count() > 0:
		cubes.rebuild_colliders()
	view.set_instance_shader_parameter(&"crack", BuildingPiece.crack_of(cubes.health_share()))
	if cubes.standing_count() == 0:
		return
	mass = BuildingPiece.share_of(_built_mass, cubes)
	extent = _cubes_extent()
	if is_settled:
		collision_layer = _settled_layer()


## Its piece's mass as built: what CubeHits gives each fragment a cube's
## share of.
func built_mass() -> float:
	return _built_mass


## Undoes settle: a settled piece that split falls again (D10), as does one
## whose support lost cubes or went (wake_what_rests_on), under every rest
## rule afresh, from where it lies.
func wake() -> void:
	if not is_settled:
		return
	is_settled = false
	remove_from_group(SETTLED_GROUP)
	freeze = false
	_fall_on_layers()
	_fall_again()
	_under.clear()
	_previous_velocity = Vector3.ZERO
	_previous_spin = Vector3.ZERO
	_sent_up = 0.0


## Knocks a settled piece over whole, as a vehicle ramming it does (see
## RamRule.gives_way): it wakes and falls again, moving at push, and what
## rested on it wakes too.
func knock_over(push: Vector3) -> void:
	if not is_settled:
		return
	wake()
	linear_velocity = push
	sent_up(push.y)
	wake_what_rests_on(get_tree(), [get_instance_id()] as Array[int])


## How high it stands and its thinner side across, in metres, by the box of its
## standing cubes along its own axes, the one nearest upright as its height;
## zero without cubes.
func stance() -> Vector2:
	if cubes == null:
		return Vector2.ZERO
	var size := cubes.cell_bounds().size
	var up := (global_basis.inverse() * Vector3.UP).abs().max_axis_index()
	return Vector2(size[up], minf(size[(up + 1) % 3], size[(up + 2) % 3]))


## Whether something that stands, or a robot, is in its way within reach of it
## along a level direction, so it cannot go over that way: the floor it stands
## on and what it touches beside it are not. except is left out.
func is_held_from(direction: Vector3, reach: float, except: RID) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [get_rid(), except]
	query.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.ENEMIES
	var space := get_world_3d().direct_space_state
	for child in get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled or not collider.shape is BoxShape3D:
			continue
		var box := BoxShape3D.new()
		box.size = (collider.shape as BoxShape3D).size - Vector3.ONE * 2.0 * REST_PROBE
		query.shape = box
		for share: float in [0.5, 1.0]:
			query.transform = collider.global_transform.translated(direction * reach * share)
			for hit: Dictionary in space.intersect_shape(query):
				if hit["collider"] is RobotBody or _is_static(hit["collider"]):
					return true
	return false


## Wakes every settled piece that rests on one of the bodies with these
## instance ids, standing pieces or fallen ones, as it found them under it
## when it settled (_under), and every settled piece resting on those in turn:
## each falls again and comes to rest anew (wake). A building calls it when
## such a body lost cubes, goes, or falls, so nothing stays frozen in the air
## where that body held it.
static func wake_what_rests_on(tree: SceneTree, bodies: Array[int]) -> void:
	var found := {}
	for id in bodies:
		found[id] = true
	var settled := tree.get_nodes_in_group(SETTLED_GROUP)
	var waking: Array[FallingPiece] = []
	var grew := true
	while grew:
		grew = false
		for node in settled:
			var piece := node as FallingPiece
			if piece == null or not piece.is_settled or found.has(piece.get_instance_id()):
				continue
			for id in piece._under:
				if found.has(id):
					found[piece.get_instance_id()] = true
					waking.append(piece)
					grew = true
					break
	for piece in waking:
		piece.wake()


## Its cubes changed: its building runs what follows, at the end of the batch
## or at once (Building.note_changed); a body in no building only shows them,
## and goes with its last cube.
func _cubes_changed() -> void:
	if building:
		Building.note_changed(self)
		return
	show_cubes()
	if cubes.standing_count() == 0:
		queue_free()


## The longest side of the box round its standing cubes' cells.
func _cubes_extent() -> float:
	return cubes.cell_bounds().get_longest_axis_size()


## The mean of the centres of its cubes at cells, in its own space.
func centre_of(cells: Array[Vector3i]) -> Vector3:
	var sum := Vector3.ZERO
	for cell in cells:
		sum += PieceType.cell_center(cell, cubes.type.size)
	return sum / maxf(cells.size(), 1.0)


## The layer it rests on once settled: DEBRIS for small debris, WORLD
## otherwise.
func _settled_layer() -> int:
	return Layers.DEBRIS if extent < SMALL_DEBRIS else Layers.WORLD


## A falling piece falls among the props and meets the world, robots,
## props, debris and pieces on robots.
func _fall_on_layers() -> void:
	add_to_group(FALLING)
	contact_monitor = true
	max_contacts_reported = 8
	collision_layer = Layers.PROPS
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES | Layers.DEBRIS | Layers.ON_ROBOTS


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_settled:
		return
	# Contacts come from the step that just ran, so the speed of the impact is
	# the one seen before it, at the point of contact; against a robot, the
	# part of it towards the robot along the contact normal, which points from
	# the robot into the piece, at most the speed at which the two close.
	var centre := state.transform.origin + state.center_of_mass
	var touched := {}
	var touched_robot := false
	# How fast what it touched may send it up: a robot at the upward part of the
	# speed it moves into the piece with, along the contact normal; another
	# falling piece at the speed that one was sent up.
	var push := 0.0
	for i in state.get_contact_count():
		var collider := state.get_contact_collider_object(i)
		if collider == null:
			continue
		if collider is RobotBody and (collider as RobotBody).alive:
			touched_robot = true
			var up := state.get_contact_local_normal(i)
			push = maxf(push, maxf(state.get_contact_collider_velocity_at_position(i).dot(up), 0.0) * up.y)
		elif collider is FallingPiece and not (collider as FallingPiece).is_settled:
			push = maxf(push, (collider as FallingPiece)._sent_up)
		var key := collider.get_instance_id()
		if _age - float(_last_strike.get(key, -INF)) < STRIKE_COOLDOWN or is_held and _supports.has(key):
			continue
		var point := state.get_contact_collider_position(i)
		var point_velocity := _previous_velocity + _previous_spin.cross(point - centre)
		var speed := point_velocity.length()
		if collider is RobotBody:
			var normal := state.get_contact_local_normal(i)
			var closing := -(point_velocity - state.get_contact_collider_velocity_at_position(i)).dot(normal)
			speed = maxf(minf(-point_velocity.dot(normal), closing), 0.0)
		if not touched.has(key):
			touched[key] = {"collider": collider, "points": [], "fastest": Vector3.ZERO, "speed": 0.0}
		touched[key]["points"].append(point)
		if speed > float(touched[key]["speed"]):
			touched[key]["fastest"] = point_velocity
			touched[key]["speed"] = speed
	for key: int in touched:
		var fastest: Vector3 = touched[key]["fastest"]
		var speed: float = touched[key]["speed"]
		if speed < MIN_CRUSH_SPEED:
			continue
		_last_strike[key] = _age
		var damage := minf(mass * speed * CRUSH_PER_MASS_SPEED, MAX_CRUSH)
		var points: Array = touched[key]["points"]
		var middle := Vector3.ZERO
		for point: Vector3 in points:
			middle += point
		_strikes.append([middle / points.size(), damage])
		var collider: Object = touched[key]["collider"]
		if not (collider is BuildingPiece or collider is RobotBody):
			continue
		for point: Vector3 in points:
			_pending.append([collider, damage / points.size(), point, fastest])
	_limit_rebound(state, push)
	_previous_velocity = state.linear_velocity
	_previous_spin = state.angular_velocity
	_watch_landing(state.linear_velocity.length())
	_touched_robot = touched_robot


## Takes from it, after a step, the upward speed over MAX_REBOUND that neither
## the game gave it nor what it touched, which may send it up at push. A held
## piece moves with what it is held on, and has no limit.
func _limit_rebound(state: PhysicsDirectBodyState3D, push: float) -> void:
	_sent_up = maxf(_sent_up + minf(state.total_gravity.y, 0.0) * state.step, 0.0)
	_sent_up = maxf(_sent_up, minf(push, state.linear_velocity.y))
	if is_held:
		return
	var velocity := state.linear_velocity
	velocity.y = minf(velocity.y, maxf(MAX_REBOUND, _sent_up))
	state.linear_velocity = velocity
	# What it was sent up at and has lost, to what it struck, does not come back.
	_sent_up = clampf(velocity.y, 0.0, _sent_up)


## Finds a hard landing in its speed after each step. It is over, and its
## building breaks it, once it stops losing speed or LANDING_WINDOW ends.
func _watch_landing(speed: float) -> void:
	if _landed_hard or cubes == null or building == null:
		return
	var steps := roundi(LANDING_WINDOW * Engine.physics_ticks_per_second)
	var slowing := not _speeds.is_empty() and speed < _speeds[-1]
	_speeds.append(speed)
	if _speeds.size() > steps + 1:
		_speeds.pop_front()
	var fastest: float = _speeds.max()
	if fastest - speed >= LANDING_MIN_SPEED:
		_speed_lost = maxf(_speed_lost, fastest - speed)
	var window_over := _speeds.size() > steps and _speeds[0] == fastest
	if _speed_lost > 0.0 and (not slowing or window_over):
		_landed_hard = true
		building.break_on_landing(self, mass * _speed_lost * LANDING_PER_MASS_SPEED)


# Damage is dealt, and strikes reported, here rather than during the physics
# step, since it can free colliders. The hits of a step, one for each point
# of contact, are dealt as one batch (Building.batch): a piece struck at
# several points is drawn, collided and passed for support once.
func _physics_process(delta: float) -> void:
	_age += delta
	var hits := _pending
	_pending = []
	if not hits.is_empty():
		Building.batch(func() -> void:
			for hit: Array in hits:
				if is_instance_valid(hit[0]):
					hit[0].call(&"take_hit", hit[1], hit[2], hit[3])
					damage_dealt += hit[1])
	var strikes := _strikes
	_strikes = []
	for strike: Array in strikes:
		struck.emit(strike[0], strike[1])
	if is_settled:
		return
	# Asleep, nothing under it has moved, or it would be awake.
	if not sleeping and (is_held or _touched_robot and collision_layer != Layers.ON_ROBOTS):
		_find_under()
		_ride_robots()
	if is_held:
		# A body it was held on that it no longer rests on, one that died or
		# drove off, was taken from under it: it comes to rest anew before it
		# may freeze on what is left.
		if _supports.keys().any(func(id: int) -> bool: return not _under.has(id)):
			_rest_time = 0.0
		if _under.any(func(id: int) -> bool: return not _is_static(instance_from_id(id))):
			if linear_velocity.length() < REST_SPEED and angular_velocity.length() < REST_SPEED:
				_rest_time += delta
			else:
				_rest_time = 0.0
			if _rest_time >= REST_SECONDS and _settle_if_grounded():
				return
			_watch_supports()
			return
		# Nothing under it can move any more. If that is because what held it
		# froze where it was, it is at rest on static things already.
		if _supports_froze() and linear_velocity.length() < REST_SPEED \
				and angular_velocity.length() < REST_SPEED and _settle_if_grounded():
			return
		_fall_again()
	if linear_velocity.length() < REST_SPEED and angular_velocity.length() < REST_SPEED:
		_rest_time += delta
	else:
		_rest_time = 0.0
	var fallen_for := _age - _fall_start
	var out_of_time := fallen_for >= MAX_FALL_SECONDS and linear_velocity.length() < MAX_FREEZE_SPEED \
		or fallen_for >= 2.0 * MAX_FALL_SECONDS
	if (_rest_time >= REST_SECONDS and _age > REST_SECONDS) or out_of_time:
		_find_under()
		_ride_robots()
		if _rests_on_something_moving():
			_hold()
		else:
			settle()


## Whether it rests on a robot, a loose body or a held piece, directly or
## through falling pieces under it: what it rests on then can move away from
## under it. Falling pieces alone do not count, so the pieces of a collapse
## freeze as they come to rest on each other, as before M2 stage 7. It looks
## under at most HEAP_WALK falling pieces.
func _rests_on_something_moving() -> bool:
	var seen := {get_instance_id(): true}
	var queue: Array[FallingPiece] = [self]
	var i := 0
	while i < queue.size():
		for id: int in queue[i]._under:
			if seen.has(id):
				continue
			seen[id] = true
			var body := instance_from_id(id)
			if body == null or _is_static(body):
				continue
			var under := body as FallingPiece
			if under == null or under.is_held:
				return true
			if queue.size() < HEAP_WALK:
				under._find_under()
				queue.append(under)
		i += 1
	return false


## Holds it on what it rests on that can move.
func _hold() -> void:
	is_held = true
	_rest_time = 0.0
	_supports.clear()
	_watch_supports()


## A falling piece moves to Layers.ON_ROBOTS once a live robot, or a piece
## already there, is among what it rests on (see _find_under), and stays there
## until it freezes: while it rests on the robot, and while it slides or falls
## off it, or lies against it, at rest or not. It still rests on the robot,
## and is pushed by it, through its own mask, but no robot's moves meet it, so
## a robot it was found on drives out from under it and through it rather
## than stopping against it, and through the pieces lying on it too; shots and
## the aim still stop on it. It looks under it for that, while awake, when it
## is held, when it comes to rest, and in any physics step in which it touched
## a live robot.
func _ride_robots() -> void:
	if collision_layer == Layers.ON_ROBOTS:
		return
	for id: int in _under:
		var body := instance_from_id(id)
		if body is RobotBody and (body as RobotBody).alive \
				or body is FallingPiece and (body as FallingPiece).collision_layer == Layers.ON_ROBOTS:
			collision_layer = Layers.ON_ROBOTS
			return


## Freezes it, and every piece under it that is at rest itself, held or not,
## when all it rests on is static: the level's static bodies, standing pieces,
## pieces already frozen, or pieces at rest that rest on such things in turn,
## so a heap of pieces at rest on each other freezes together. With a robot, a
## loose body or a piece still moving anywhere under it, it does not; nor
## with a held piece that has not been at rest on what is under it now for
## REST_SECONDS, as when the robot under it just died. A held piece goes by
## what it saw under it when it last looked; one not held looks again (see
## _find_under). Returns whether it froze.
func _settle_if_grounded() -> bool:
	var heap: Array[FallingPiece] = [self]
	var seen := {get_instance_id(): true}
	var i := 0
	while i < heap.size():
		for id: int in heap[i]._under:
			var body := instance_from_id(id)
			if seen.has(id) or _is_static(body):
				continue
			var under := body as FallingPiece
			if under == null or not under._is_at_rest():
				return false
			if not under.is_held:
				under._find_under()
			seen[id] = true
			heap.append(under)
		i += 1
	for piece in heap:
		piece.settle()
	return true


## Whether it has spent REST_SECONDS hardly moving or turning, and still does.
func _is_at_rest() -> bool:
	return _rest_time >= REST_SECONDS and linear_velocity.length() < REST_SPEED \
		and angular_velocity.length() < REST_SPEED


## Notes what it rests on: every body its colliders meet moved REST_PROBE
## down, among those its layers collide with. A body it has a collision
## exception with counts too: a standing piece it was let through is static,
## and a vehicle it was knocked over by holds it only until it drives away.
func _find_under() -> void:
	_under.clear()
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	for child in get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled or collider.shape == null:
			continue
		query.shape = collider.shape
		query.transform = collider.global_transform.translated(Vector3.DOWN * REST_PROBE)
		for hit: Dictionary in space.intersect_shape(query):
			var body := hit["collider"] as CollisionObject3D
			var id: int = hit["collider_id"]
			if body and (body.collision_layer & collision_mask or body.collision_mask & collision_layer) \
					and not _under.has(id):
				_under.append(id)


## Whether a body never moves: one of the level's static bodies, a standing
## piece, or a falling piece or another rigid body frozen static. A body gone
## is not.
static func _is_static(body: Object) -> bool:
	if body is FallingPiece:
		return (body as FallingPiece).is_settled
	if body is RigidBody3D:
		return (body as RigidBody3D).freeze and (body as RigidBody3D).freeze_mode == RigidBody3D.FREEZE_MODE_STATIC
	return body is StaticBody3D and not body is AnimatableBody3D


## For a held piece: while it is awake, notes where each body it rests on that
## can move is; while it sleeps, wakes it once one of them is gone, collides
## on another layer, or has moved or turned more than SUPPORT_SHIFT since.
func _watch_supports() -> void:
	if not sleeping or _supports.is_empty():
		_supports.clear()
		for id: int in _under:
			var body := instance_from_id(id) as CollisionObject3D
			if _is_static(body):
				continue
			if body == null:
				_rest_time = 0.0
				sleeping = false
				return
			_supports[id] = [_placed(body), body.collision_layer]
		return
	for id: int in _supports:
		var body := instance_from_id(id) as CollisionObject3D
		var was: Array = _supports[id]
		if body == null or not body.is_inside_tree() or body.collision_layer != was[1] \
				or _shifted(_placed(body), was[0]):
			_rest_time = 0.0
			sleeping = false
			return


## Where a body is in the physics engine. A robot moved by hand, as by a
## teleport, is at its new place on the node at once, but in the engine, and
## so to the shape query under a piece (see _find_under), only from the next
## physics step: noting it by its node, a piece held on it that fell asleep in
## that step would note it where it went, look under it where it was, and
## never wake (from M2 stage 7, the review's first round).
static func _placed(body: CollisionObject3D) -> Transform3D:
	return PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)


## Whether every body it was held on is a falling piece that has frozen since,
## rather than one that went, moved off or was something else.
func _supports_froze() -> bool:
	if _supports.is_empty() or _under.is_empty():
		return false
	for id: int in _supports:
		var piece := instance_from_id(id) as FallingPiece
		if piece == null or not piece.is_settled:
			return false
	return true


## Whether a transform has moved or turned more than SUPPORT_SHIFT from another.
static func _shifted(now: Transform3D, was: Transform3D) -> bool:
	var turn := now.basis.get_rotation_quaternion() * was.basis.get_rotation_quaternion().inverse()
	return now.origin.distance_to(was.origin) > SUPPORT_SHIFT or turn.get_angle() > SUPPORT_SHIFT


## A held piece rests on nothing that can move any more: it falls again, under
## every rest rule afresh, on the layer it is on (see _ride_robots).
func _fall_again() -> void:
	is_held = false
	sleeping = false
	_supports.clear()
	_fall_start = _age
	_rest_time = 0.0
	_landed_hard = false
	_speed_lost = 0.0
	_speeds.clear()


func settle() -> void:
	if is_settled:
		return
	is_settled = true
	remove_from_group(FALLING)
	add_to_group(SETTLED_GROUP)
	is_held = false
	_supports.clear()
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	collision_layer = _settled_layer()
	contact_monitor = false
	settled.emit(self)
