class_name PlayerRobot
extends RobotBody

## The player's robot. Every weapon whose arc covers the crosshair fires, and
## rotating joints turn towards it. How it moves depends on its locomotion:
## - legs: it moves relative to the camera. Without a joint it turns to the
##   view; with one it faces where it walks, or walks backwards when that is
##   nearer the view, and turns to the view only when the joint cannot reach.
## - tracks: forward and back move along the hull, left and right turn it on
##   the spot.
## - wheels: it drives like a car (see CarHandling). W speeds it up, S brakes
##   it, then backs it up; A and D steer the front wheels, so it turns only
##   while it moves, and not at all once it has lost them. It rams what it
##   drives into at speed (see RamRule).

## It rammed a collider at a point of a face whose normal is normal, pointing
## back at the robot, meeting it at velocity relative to it, with a blow that
## hard (see RamRule). A light prop knocked over is reported as the falling
## piece it became. The arena shows it (ImpactEffects.on_rammed).
signal rammed(collider: Object, at: Vector3, normal: Vector3, velocity: Vector3, blow: float)

## The design of a player robot given none: the game's first, the vehicle.
const DESIGN_PATH := "res://data/robots/vehicle.tres"
const GameMute := preload("res://scripts/sound_mute.gd")

## A cube the robot is inside by less than this, in metres, only touches it: the
## engine takes two boxes 0.02 m apart as meeting.
const TOUCH := 0.03
## How far from a part it broke through, in metres, it meets that part again.
const LET_GO := 1.0

@export var turn_rate := 8.0

var camera_rig: CameraRig
## What drives it in place of the player. Null, it reads the player's keys and
## its camera rig. Set, it moves, aims and fires by these alone: it ignores
## Input and the camera rig, and its own heading is its view.
var controls: RobotControls
## How it drives on wheels: its speed, its slide and its steering. The arena
## and the checks set its speeds to stage it.
var car := CarHandling.new()
var _wheel_motion := WheelMotion.new()
# Seconds driven on wheels, and when each collider was last rammed on that
# clock, by instance id (see RamRule.COOLDOWN).
var _ram_clock := 0.0
var _rammed_at := {}
# The pieces it knocked over that still let it through (see _let_go_of_settled).
var _knocked: Array[FallingPiece] = []
## Those of _knocked that were loose parts of a building, by instance id, and
## whether each is held up, so that it breaks where the robot meets it (see
## _break_through).
var _loose := {}


func _ready() -> void:
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.PROPS | Layers.ENEMIES
	if design == null:
		design = load(DESIGN_PATH)
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_let_go_of_settled()
	# Keys give at most length 1 (get_vector); scripted controls may not give more.
	var input := controls.move.limit_length(1.0) if controls else Input.get_vector(InputActions.MOVE_LEFT,
		InputActions.MOVE_RIGHT, InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
	var view_yaw := camera_rig.yaw if camera_rig and controls == null else rotation.y
	if get_handling() == ModuleType.Handling.TRACKS:
		_drive_tracks(input, delta)
	elif get_handling() == ModuleType.Handling.CAR:
		_drive_car(input, delta)
	else:
		_drive_free(input, view_yaw, delta)
	if alive and _is_aiming():
		var point := _aim_point()
		aim_joints_at(point, delta)
		if _is_firing():
			fire_weapons_at(point, Layers.PLAYER_SHOTS)


## Puts it where the transform says as it was built: at rest, its joints and
## wheels as designed, its weapons ready and its shots not counted, nothing
## rammed and no piece it knocked over let through any more. Its modules and
## their damage stay as they are. The debug hangar starts its preview loop
## again this way with a copy that is whole, instead of building it again.
func put_back(at: Transform3D) -> void:
	global_transform = at
	velocity = Vector3.ZERO
	car = CarHandling.new()
	_wheel_motion = WheelMotion.new()
	_track_motion = TrackMotion.new()
	_ram_clock = 0.0
	_rammed_at.clear()
	for i in _knocked.size():
		if is_instance_valid(_knocked[i]):
			remove_collision_exception_with(_knocked[i])
			_knocked[i].remove_collision_exception_with(self)
	_knocked.clear()
	_loose.clear()
	shots_fired = 0
	for module in get_modules():
		module.yaw = 0.0
		module.joint_speed = 0.0
		module.spin = 0.0
		module.steer = 0.0
		module.tread = 0.0
		module.view.run_tread(0.0)
		module.cooldown = 0.0
		module.view.motion = Transform3D.IDENTITY
		module.view.lean = Transform3D.IDENTITY
		module.view.place()
	reset_physics_interpolation()


func _drive_free(input: Vector2, view_yaw: float, delta: float) -> void:
	var wish := Basis(Vector3.UP, view_yaw) * Vector3(input.x, 0.0, input.y)
	drive(wish, delta)
	# With no thrust it cannot turn on the spot either.
	if not alive or get_mobility() <= 0.0:
		return
	var heading := view_yaw if get_joints().is_empty() else _heading_with_joint(wish, view_yaw)
	rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-turn_rate * delta))


## Where a robot on legs with a rotating joint faces.
func _heading_with_joint(wish: Vector3, view_yaw: float) -> float:
	if wish.length_squared() > 0.01:
		var walk_yaw := atan2(-wish.x, -wish.z)
		if absf(angle_difference(view_yaw, walk_yaw)) > PI * 0.5 + 0.01:
			walk_yaw = wrapf(walk_yaw + PI, -PI, PI) # walk backwards
		return walk_yaw
	var reach := PI
	for joint in get_joints():
		reach = minf(reach, deg_to_rad(joint.type.yaw_limit_degrees))
	if absf(angle_difference(rotation.y, view_yaw)) > reach - deg_to_rad(15.0):
		return view_yaw
	return rotation.y


func _drive_tracks(input: Vector2, delta: float) -> void:
	if alive:
		turn_on_tracks(-input.x * deg_to_rad(get_hull_turn_rate_degrees()) * get_mobility() * delta, delta)
	drive(-global_basis.z * -input.y, delta)


func _drive_car(input: Vector2, delta: float) -> void:
	if not alive:
		return
	# Without a wheel ahead of its centre of mass there is nothing to steer with.
	var steering := WheelMotion.has_steering_wheels(self)
	if not steering:
		car.steer_angle = 0.0
	var yaw := car.step(-input.y, -input.x if steering else 0.0, get_top_speed() * get_mobility(),
		get_acceleration(), WheelMotion.wheelbase(self), delta, get_pull().curvature)
	rotation.y = wrapf(rotation.y + yaw, -PI, PI)
	var wanted := car.velocity(global_basis)
	_break_through(wanted, delta)
	move_with(wanted, delta)
	_ram(wanted, delta)
	# What it hit, or what pushed it, changes how it moves on.
	var moving := global_basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
	car.forward_speed = -moving.z
	car.lateral_speed = moving.x
	_wheel_motion.update(self, car.steer_angle, car.forward_speed, delta)


## Rams what the last move, made at wanted, ran into at speed (see RamRule):
## robots and standing pieces take the blow, light props, and light parts
## standing loose, are knocked over and the robot drives on through them, or
## breaks through a part that is held up (_break_through), and its own cubes
## where it touched take their share. Floors and slopes it can drive on, loose bodies and whatever
## it rammed within the cooldown are not rammed. A contact is taken along its
## side (RamRule.side_of), which is the normal the blow and the signal carry;
## one on a face above or below the robot has none, and is taken along the
## level line from the other robot to this one, or, with anything else, is
## neither a ram nor in the way.
func _ram(wanted: Vector3, delta: float) -> void:
	_ram_clock += delta
	# The hardest contact with each collider, as [collider, at, side, relative velocity].
	var strikes := {}
	var blocked := false
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var collider := contact.get_collider()
		var normal := contact.get_normal()
		if collider == null or normal.angle_to(up_direction) <= floor_max_angle + 0.01:
			continue
		normal = RamRule.side_of(normal)
		if normal == Vector3.ZERO and collider is RobotBody:
			normal = RamRule.side_of(get_center_global() - (collider as RobotBody).get_center_global())
		if normal == Vector3.ZERO:
			continue
		var relative := wanted - _horizontal_velocity_of(collider)
		var closing := relative.dot(-normal)
		var id := collider.get_instance_id()
		var cooling := _ram_clock - float(_rammed_at.get(id, -INF)) < RamRule.COOLDOWN
		if closing < RamRule.MIN_RAM_SPEED or cooling or not _can_ram(collider):
			blocked = true
			continue
		if not strikes.has(id) or closing > (strikes[id][3] as Vector3).dot(-(strikes[id][2] as Vector3)):
			strikes[id] = [collider, contact.get_position(), normal, relative]
	if strikes.is_empty():
		return
	for id: int in _rammed_at.keys():
		if _ram_clock - float(_rammed_at[id]) >= RamRule.COOLDOWN:
			_rammed_at.erase(id)
	var mass := get_mass()
	var kept := 1.0
	var knocked := false
	for id: int in strikes:
		if not alive:
			return
		var collider: Object = strikes[id][0]
		var at: Vector3 = strikes[id][1]
		var normal: Vector3 = strikes[id][2]
		var relative: Vector3 = strikes[id][3]
		var closing := relative.dot(-normal)
		var blow := RamRule.damage(mass, closing)
		_rammed_at[id] = _ram_clock
		var piece := collider as BuildingPiece
		var part := collider as FallingPiece
		if part:
			var stance := part.stance()
			if not RamRule.gives_way(mass, part.mass, stance.x, stance.y):
				part = null
		if part:
			# A loose part standing upright gives way as a light prop does. Held
			# up, it is not thrown: it breaks where the robot meets it.
			var part_share := RamRule.speed_kept(mass, part.mass)
			kept *= part_share
			var held := part.is_held_from(RamRule.side_of(wanted), RamRule.HOLD_REACH, get_rid())
			part.knock_over(Vector3.ZERO if held else wanted * part_share * RamRule.KNOCK_SPEED)
			_drive_through(part)
			_loose[part.get_instance_id()] = held
			blow *= RamRule.LIGHT_SHARE
			knocked = true
		elif piece and piece.type.light and piece.building:
			# It gives way: thrown ahead, whole, at what is left of the speed.
			var parent := piece.get_parent()
			var piece_name := piece.name
			var prop_mass := piece.mass()
			kept *= RamRule.speed_kept(mass, prop_mass)
			piece.building.knock_over(piece, wanted * RamRule.speed_kept(mass, prop_mass) * RamRule.KNOCK_SPEED)
			var body := parent.get_node_or_null(NodePath(piece_name)) as FallingPiece
			if body:
				_drive_through(body)
				collider = body
			blow *= RamRule.LIGHT_SHARE
			knocked = true
		else:
			blocked = true
			if collider is RobotBody:
				(collider as RobotBody).take_hit(blow, at, -normal * closing)
			elif piece:
				piece.take_hit(blow, at, -normal * closing)
			elif collider is FallingPiece:
				# A settled part (only a frozen one can be rammed) takes the
				# blow at the contact, on its cubes, as a standing piece does.
				(collider as FallingPiece).take_hit(blow, at, -normal * closing)
		rammed.emit(collider, at, normal, relative, blow)
		take_ram_share(blow, at, normal, closing)
	if knocked and not blocked and alive:
		velocity.x = wanted.x * kept
		velocity.z = wanted.z * kept


## While a piece it knocked over falls, it neither stops this robot nor crushes
## it; at rest, clear of it, they collide again (_let_go_of_settled).
func _drive_through(body: FallingPiece) -> void:
	add_collision_exception_with(body)
	body.add_collision_exception_with(self)
	_knocked.append(body)


## Before a move at wanted: a loose part it rammed that still stands in its
## way, because something standing holds it up, breaks where the robot would
## meet it, and so do the parts it then comes apart into (#284). The price was
## paid at the ram. A part that goes over is left whole.
func _break_through(wanted: Vector3, delta: float) -> void:
	if _loose.is_empty() or wanted.is_zero_approx():
		return
	var ahead := RamRule.side_of(wanted)
	var met := {}
	var origins := {}
	for part in _knocked:
		if not is_instance_valid(part) or part.is_queued_for_deletion() or not _loose.has(part.get_instance_id()):
			continue
		var cells := _cells_met(part, wanted * delta)
		var id := part.get_instance_id()
		if not _loose[id] and not cells.is_empty():
			var stance := part.stance()
			_loose[id] = stance.x > stance.y * RamRule.UPRIGHT and part.is_held_from(ahead, RamRule.HOLD_REACH, get_rid())
		if _loose[id]:
			met[part] = cells
			origins[part.origin_id] = part.building
	Building.batch(func() -> void:
		for part: FallingPiece in met:
			for cell: Vector3i in met[part]:
				part.damage_cell(cell, INF, wanted))
	for origin: int in origins:
		if origins[origin] == null:
			continue
		for part: FallingPiece in (origins[origin] as Building).get_falling():
			if part.origin_id == origin and not _knocked.has(part):
				_drive_through(part)
				_loose[part.get_instance_id()] = true


## The standing cubes of a part that the robot's colliders meet where they are
## or moved by motion.
func _cells_met(part: FallingPiece, motion: Vector3) -> Array[Vector3i]:
	var met: Array[Vector3i] = []
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = collision_layer
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * (PieceType.CELL - 2.0 * TOUCH)
	query.shape = box
	for cell in _cells_near(part, PieceType.CELL + motion.length()):
		var at := part.global_transform * Transform3D(Basis.IDENTITY, PieceType.cell_center(cell, part.cubes.type.size))
		for back: Vector3 in [Vector3.ZERO, -motion]:
			query.transform = at.translated(back)
			if space.intersect_shape(query).any(func(hit: Dictionary) -> bool: return hit["collider"] == self):
				met.append(cell)
				break
	return met


## The standing cubes of a part whose centres are within reach of the box round
## the robot.
func _cells_near(part: FallingPiece, reach: float) -> Array[Vector3i]:
	var bounds := get_bounds().grow(reach)
	var to_robot := global_transform.affine_inverse() * part.global_transform
	return part.cubes.standing_cells().filter(func(cell: Vector3i) -> bool:
		return bounds.has_point(to_robot * PieceType.cell_center(cell, part.cubes.type.size)))


## Ends the collision exception with each piece it knocked over that has
## settled clear of it: from then on it meets that piece as it meets any
## settled debris. One that settled with the robot inside it keeps letting it
## through until the robot has driven out of it, checked each tick, so the
## robot is never trapped inside a piece; one that settled as small debris, on
## a layer the robot never meets, is let go at once. A part it breaks through
## is let go once the robot is LET_GO away, so it pays for that part once. A
## piece gone is forgotten.
func _let_go_of_settled() -> void:
	for i in range(_knocked.size() - 1, -1, -1):
		if not is_instance_valid(_knocked[i]):
			_knocked.remove_at(i)
			continue
		var body := _knocked[i]
		if _loose.get(body.get_instance_id(), false) and not _cells_near(body, LET_GO).is_empty():
			continue
		if body.is_settled and ((body.collision_layer & collision_mask) == 0 or not _overlaps(body)):
			_loose.erase(body.get_instance_id())
			remove_collision_exception_with(body)
			body.remove_collision_exception_with(self)
			_knocked.remove_at(i)


## Whether a body's colliders meet the robot's where they are.
func _overlaps(body: CollisionObject3D) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = collision_layer
	for child in body.get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled:
			continue
		query.shape = collider.shape
		query.transform = collider.global_transform
		for hit in space.intersect_shape(query):
			if hit["collider"] == self:
				return true
	return false


## Whether a collider can be rammed: anything standing, a robot or the world,
## but not a loose body such as salvage, a crate or a piece still falling.
func _can_ram(collider: Object) -> bool:
	if collider == self:
		return false
	if collider is RigidBody3D:
		return (collider as RigidBody3D).freeze
	return collider is CollisionObject3D


## How fast a collider moves over the ground: a robot as it drives, anything
## else as standing still.
static func _horizontal_velocity_of(collider: Object) -> Vector3:
	var robot := collider as RobotBody
	return Vector3(robot.velocity.x, 0.0, robot.velocity.z) if robot else Vector3.ZERO


## Fires every weapon covering the crosshair once, ignoring cooldowns.
func fire_once() -> void:
	if camera_rig:
		fire_weapons_at(_aim_point(), Layers.PLAYER_SHOTS, true)


## One-line state for the HUD.
func get_status_text() -> String:
	if not alive:
		return "Core destroyed - press R to restart"
	var states := count_states()
	return "%s | Core %d/%d | Weapons %d | Mobility %d%% | Modules: %d intact, %d working, %d stopped" % [
		design.display_name, ceili(core_health()), roundi(core_max_health()), get_weapons().size(),
		roundi(get_mobility() * 100.0), states.get(RobotModule.State.INTACT, 0),
		states.get(RobotModule.State.WORKING, 0), states.get(RobotModule.State.DAMAGED, 0)]


## Whether the robot aims: the controls say so, or the player's aim input counts.
func _is_aiming() -> bool:
	if controls:
		return controls.aiming
	return camera_rig != null and camera_rig.is_aim_active()


## Whether the robot fires, once it aims: the controls say so, or FIRE is held
## or was pressed since the last physics frame. A click shorter than a physics
## frame is pressed and released between two of them, so it is no longer held
## when they look; it still fires once. That includes the click that captures
## the mouse again (CameraRig), which the rig consumes as an event: the press
## still reaches Input, which this reads. So does a click on the sound button
## (SoundMute), which must not fire.
func _is_firing() -> bool:
	if controls:
		return controls.fire
	if GameMute.has_the_click():
		return false
	return Input.is_action_pressed(InputActions.FIRE) or Input.is_action_just_pressed(InputActions.FIRE)


## The world point it aims at: the controls', or where the camera rig looks.
func _aim_point() -> Vector3:
	if controls:
		return controls.aim_point
	var exclude: Array[RID] = [get_rid()]
	return camera_rig.get_aim_point(exclude)
