class_name FallingPiece
extends RigidBody3D

## A building piece that lost its support. It falls as a physics body and
## crushes what it lands on: a robot or a standing piece takes damage in
## proportion to the falling piece's mass and the speed of the point that
## strikes, through the same take_hit a shot uses. A floor swinging down on
## its back pillars strikes hardest with its front edge. Once at rest it freezes into static debris that blocks robots
## and shots like a wall.

signal settled(piece: FallingPiece)

## Damage per unit of mass and metre per second of speed at the impact.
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
## A piece still moving after this long freezes where it is.
const MAX_FALL_SECONDS := 10.0

var kind: StringName
var is_settled := false
## Damage dealt so far, summed over everything it struck.
var damage_dealt := 0.0

var _previous_velocity := Vector3.ZERO
var _previous_spin := Vector3.ZERO
var _last_strike := {}
var _pending: Array = []
var _rest_time := 0.0
var _age := 0.0


## A falling body in place of a standing piece, taking over its mesh and
## collider. The piece itself is left to free.
static func replace(piece: BuildingPiece) -> FallingPiece:
	var body := FallingPiece.new()
	var piece_name := piece.name
	piece.name = "%sStanding" % piece_name
	body.name = piece_name
	body.kind = piece.type.id
	body.mass = piece.mass()
	body.collision_layer = Layers.PROPS
	body.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	body.contact_monitor = true
	body.max_contacts_reported = 8
	piece.get_parent().add_child(body)
	body.global_transform = piece.global_transform
	for child in piece.get_children():
		child.reparent(body, false)
	body.reset_physics_interpolation()
	return body


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_settled:
		return
	# Contacts come from the step that just ran, so the speed of the impact is
	# the one seen before it, at the point of contact.
	var centre := state.transform.origin + state.center_of_mass
	var struck := {}
	for i in state.get_contact_count():
		var collider := state.get_contact_collider_object(i)
		if collider == null or not collider.has_method(&"take_hit"):
			continue
		var key := collider.get_instance_id()
		if _age - float(_last_strike.get(key, -INF)) < STRIKE_COOLDOWN:
			continue
		var point := state.get_contact_collider_position(i)
		var point_velocity := _previous_velocity + _previous_spin.cross(point - centre)
		if not struck.has(key):
			struck[key] = {"collider": collider, "points": [], "fastest": Vector3.ZERO}
		struck[key]["points"].append(point)
		if point_velocity.length() > (struck[key]["fastest"] as Vector3).length():
			struck[key]["fastest"] = point_velocity
	for key: int in struck:
		var fastest: Vector3 = struck[key]["fastest"]
		if fastest.length() < MIN_CRUSH_SPEED:
			continue
		_last_strike[key] = _age
		var damage := minf(mass * fastest.length() * CRUSH_PER_MASS_SPEED, MAX_CRUSH)
		var points: Array = struck[key]["points"]
		for point: Vector3 in points:
			_pending.append([struck[key]["collider"], damage / points.size(), point, fastest])
	_previous_velocity = state.linear_velocity
	_previous_spin = state.angular_velocity


# Damage is dealt here rather than during the physics step, since it can free
# colliders.
func _physics_process(delta: float) -> void:
	_age += delta
	var hits := _pending
	_pending = []
	for hit: Array in hits:
		if is_instance_valid(hit[0]):
			hit[0].call(&"take_hit", hit[1], hit[2], hit[3])
			damage_dealt += hit[1]
	if is_settled:
		return
	if linear_velocity.length() < REST_SPEED and angular_velocity.length() < REST_SPEED:
		_rest_time += delta
	else:
		_rest_time = 0.0
	if (_rest_time >= REST_SECONDS and _age > REST_SECONDS) or _age >= MAX_FALL_SECONDS:
		settle()


func settle() -> void:
	if is_settled:
		return
	is_settled = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	collision_layer = Layers.WORLD
	contact_monitor = false
	settled.emit(self)
