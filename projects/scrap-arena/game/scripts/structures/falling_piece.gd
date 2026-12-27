class_name FallingPiece
extends RigidBody3D

## A building piece that lost its support, or a fragment of a broken one. It
## falls as a physics body and crushes what it lands on: a robot or a standing
## piece takes damage in proportion to the falling piece's mass and the speed
## of the point that strikes, through the same take_hit a shot uses. A floor
## swinging down on its back pillars strikes hardest with its front edge. Once
## at rest it freezes into static debris that blocks robots and shots like a
## wall. A fragment falls on FRAGMENTS, which falling whole pieces pass
## through; one smaller than SMALL_DEBRIS rests on DEBRIS instead of WORLD,
## where only falling pieces meet it: small rubble never traps a robot, and it
## neither crushes robots nor stops shots.
##
## It reports each strike on anything, the ground and other debris too, with
## struck, for the dust and the camera shake of a heavy fall (see
## ImpactEffects.on_struck); only what has take_hit takes the damage.

signal settled(piece: FallingPiece)
## It struck something at a point with that much damage, as a robot or a
## standing piece would take it: once a body struck, at the middle of the
## contacts, as often as STRIKE_COOLDOWN lets it strike that body.
signal struck(position: Vector3, damage: float)

## Damage per unit of mass and metre per second of speed at the impact.
const CRUSH_PER_MASS_SPEED := 0.1
## Slower impacts do no damage, so a piece resting on something does not grind it.
const MIN_CRUSH_SPEED := 2.0
const MAX_CRUSH := 300.0
## The same body is struck again only after this long, and only if the piece
## has gathered speed again.
const STRIKE_COOLDOWN := 0.5
## Below this speed and spin for REST_SECONDS, a piece is at rest. A
## fragment is at rest too once it has moved and turned less than
## REST_SPEED * REST_SECONDS, in metres and radians, in REST_SECONDS: one
## that only trembles where it lies, on the rounded edge of another, is going
## nowhere. So is one that has stayed in place for STILL_WINDOWS such windows
## in a row, whatever its pose turned: in each it moved less than that, its
## spin averaged under JAMMED_SPIN radians per second, and it was slower than
## REST_SPEED at the end, so it was not passing back through where it was.
## That is a fragment jammed in debris, which the solver flips between two
## poses every tick while it corrects the overlap: its pose turns far more
## than its spin, which stays about REST_SPEED, above it on one tick and
## below it on another. A fragment at the foot of a wall still toppling over
## moves as little, but spins about twice as fast.
const REST_SPEED := 0.2
const REST_SECONDS := 0.5
const STILL_WINDOWS := 2
const JAMMED_SPIN := 0.25
## A piece still moving after this long freezes where it is.
const MAX_FALL_SECONDS := 10.0
## A body whose largest extent, in metres, is under this is small debris.
const SMALL_DEBRIS := 1.0
## A fragment weighs at least this, so a crumb does not jitter on its hull.
const MIN_FRAGMENT_MASS := 1.0

var kind: StringName
var is_settled := false
## Damage dealt so far, summed over everything it struck.
var damage_dealt := 0.0
## Its mesh.
var view: MeshInstance3D
## Its largest extent, in metres.
var extent := 0.0
## Whether it is a fragment of a broken piece rather than a whole piece.
var is_fragment := false

## Where a fragment was when its latest REST_SECONDS began, and how long ago.
var _window_start := Transform3D.IDENTITY
var _window_time := 0.0
## How far its spin has turned it since its latest REST_SECONDS began, in
## radians, and how many windows in a row, up to the latest, it stayed in place.
var _window_spin := 0.0
var _windows_in_place := 0
var _previous_velocity := Vector3.ZERO
var _previous_spin := Vector3.ZERO
var _last_strike := {}
var _pending: Array = []
## Strikes to report, as [point, damage].
var _strikes: Array = []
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
	body.extent = maxf(piece.size.x, maxf(piece.size.y, piece.size.z))
	body.view = piece.view
	body._fall_on_layers()
	piece.get_parent().add_child(body)
	body.global_transform = piece.global_transform
	for child in piece.get_children():
		child.reparent(body, false)
	body.reset_physics_interpolation()
	return body


## A fragment of a broken piece: a falling body drawn by mesh, which collides
## as its convex hull (hull_of), placed at place under parent and moving at
## velocity. kind is its piece's type.
static func spawn_fragment(parent: Node, mesh: Mesh, place: Transform3D, fragment_mass: float, velocity: Vector3,
		piece_kind: StringName) -> FallingPiece:
	var body := FallingPiece.new()
	body.kind = piece_kind
	body.is_fragment = true
	body.mass = maxf(fragment_mass, MIN_FRAGMENT_MASS)
	body.extent = mesh.get_aabb().get_longest_axis_size()
	body.view = MeshInstance3D.new()
	body.view.mesh = mesh
	body.add_child(body.view)
	var collider := CollisionShape3D.new()
	collider.shape = hull_of(mesh)
	body.add_child(collider)
	body._fall_on_layers()
	parent.add_child(body)
	body.global_transform = place
	body._window_start = place
	body.linear_velocity = velocity
	body.reset_physics_interpolation()
	return body


## The convex hull a fragment collides as, made once per mesh and kept on it.
## The hull keeps every point of it (Mesh.create_convex_shape's simplify is
## off), which takes milliseconds where simplifying takes seconds.
static func hull_of(mesh: Mesh) -> Shape3D:
	if not mesh.has_meta(&"hull"):
		mesh.set_meta(&"hull", mesh.create_convex_shape(true, false))
	return mesh.get_meta(&"hull")


## A whole piece falls among the props and meets robots, props and debris
## but no falling fragment. A fragment falls on FRAGMENTS and meets the world,
## debris and other fragments, and robots too unless it is small debris.
func _fall_on_layers() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	if not is_fragment:
		collision_layer = Layers.PROPS
		collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES | Layers.DEBRIS
	else:
		collision_layer = Layers.FRAGMENTS
		collision_mask = Layers.WORLD | Layers.DEBRIS | Layers.FRAGMENTS
		if extent >= SMALL_DEBRIS:
			collision_mask |= Layers.PLAYER | Layers.ENEMIES


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_settled:
		return
	# Contacts come from the step that just ran, so the speed of the impact is
	# the one seen before it, at the point of contact.
	var centre := state.transform.origin + state.center_of_mass
	var touched := {}
	for i in state.get_contact_count():
		var collider := state.get_contact_collider_object(i)
		if collider == null:
			continue
		var key := collider.get_instance_id()
		if _age - float(_last_strike.get(key, -INF)) < STRIKE_COOLDOWN:
			continue
		var point := state.get_contact_collider_position(i)
		var point_velocity := _previous_velocity + _previous_spin.cross(point - centre)
		if not touched.has(key):
			touched[key] = {"collider": collider, "points": [], "fastest": Vector3.ZERO}
		touched[key]["points"].append(point)
		if point_velocity.length() > (touched[key]["fastest"] as Vector3).length():
			touched[key]["fastest"] = point_velocity
	for key: int in touched:
		var fastest: Vector3 = touched[key]["fastest"]
		if fastest.length() < MIN_CRUSH_SPEED:
			continue
		_last_strike[key] = _age
		var damage := minf(mass * fastest.length() * CRUSH_PER_MASS_SPEED, MAX_CRUSH)
		var points: Array = touched[key]["points"]
		var middle := Vector3.ZERO
		for point: Vector3 in points:
			middle += point
		_strikes.append([middle / points.size(), damage])
		var collider: Object = touched[key]["collider"]
		if not collider.has_method(&"take_hit"):
			continue
		for point: Vector3 in points:
			_pending.append([collider, damage / points.size(), point, fastest])
	_previous_velocity = state.linear_velocity
	_previous_spin = state.angular_velocity


# Damage is dealt, and strikes reported, here rather than during the physics
# step, since it can free colliders.
func _physics_process(delta: float) -> void:
	_age += delta
	var hits := _pending
	_pending = []
	for hit: Array in hits:
		if is_instance_valid(hit[0]):
			hit[0].call(&"take_hit", hit[1], hit[2], hit[3])
			damage_dealt += hit[1]
	var strikes := _strikes
	_strikes = []
	for strike: Array in strikes:
		struck.emit(strike[0], strike[1])
	if is_settled:
		return
	if linear_velocity.length() < REST_SPEED and angular_velocity.length() < REST_SPEED:
		_rest_time += delta
	else:
		_rest_time = 0.0
	if (_rest_time >= REST_SECONDS and _age > REST_SECONDS) or _age >= MAX_FALL_SECONDS or _trembles_in_place(delta):
		settle()


## Whether a fragment has just spent REST_SECONDS hardly moving or turning,
## or STILL_WINDOWS of them in a row in place (see REST_SPEED).
func _trembles_in_place(delta: float) -> bool:
	if not is_fragment:
		return false
	_window_time += delta
	_window_spin += angular_velocity.length() * delta
	if _window_time < REST_SECONDS:
		return false
	var limit := REST_SPEED * REST_SECONDS
	var moved := global_position.distance_to(_window_start.origin)
	var turned := (global_basis.get_rotation_quaternion() * _window_start.basis.get_rotation_quaternion().inverse()).get_angle()
	var still := moved < limit and turned < limit and _age > REST_SECONDS
	var in_place := moved < limit and _window_spin < JAMMED_SPIN * REST_SECONDS and linear_velocity.length() < REST_SPEED \
		and _age > REST_SECONDS
	_windows_in_place = _windows_in_place + 1 if in_place else 0
	_window_start = global_transform
	_window_time = 0.0
	_window_spin = 0.0
	return still or _windows_in_place >= STILL_WINDOWS


func settle() -> void:
	if is_settled:
		return
	is_settled = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	collision_layer = Layers.DEBRIS if extent < SMALL_DEBRIS else Layers.WORLD
	contact_monitor = false
	settled.emit(self)
