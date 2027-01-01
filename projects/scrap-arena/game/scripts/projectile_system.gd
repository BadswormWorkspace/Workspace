class_name ProjectileSystem
extends Node3D

## Projectiles handled in bulk. Positions and velocities live in packed arrays
## and one MultiMesh draws them all. Every physics tick casts a ray along each
## projectile's path, so fast shots cannot pass through thin geometry. One with
## a blast, a shell, explodes where it lands, on whatever that is.

## Emitted when a projectile hits something. While it is, hit_damage is the
## damage of the projectile's hit, without its blast.
signal hit(collider: Object, hit_position: Vector3, hit_normal: Vector3, projectile_velocity: Vector3)
## Emitted after a shell's blast has done its damage.
signal blasted(at: Vector3, blast: Reaction)

## How long a projectile flies before it is dropped, in seconds: the default
## of lifetime, a constant so the stand-in field can read it without a node
## (StandInField.real_radius, plan 1c, D2).
const LIFETIME := 3.0

@export var max_projectiles := 4096
@export var lifetime := LIFETIME
## Impulse applied to a rigid body per hit, per m/s of projectile speed.
@export var impulse_per_speed := 0.15
@export var radius := 0.12
@export var color := Color(1.0, 0.72, 0.2)

## What the shells' blasts go off in; without one they do not explode.
var reactor: Reactor
## Duration of the last physics update of all projectiles, in microseconds.
var last_physics_usec := 0
## The damage of the projectile that hit is telling of, before what it hit has
## its say. It is 0 again once hit has been emitted: read it during the signal.
var hit_damage := 0.0

var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()
var _ages := PackedFloat32Array()
var _masks := PackedInt32Array()
var _damages := PackedFloat32Array()
var _blasts: Array[Reaction] = []
var _multimesh: MultiMesh
var _query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = Graybox.make_material(color, 4.0)

	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.mesh = mesh
	_multimesh.instance_count = max_projectiles
	_multimesh.visible_instance_count = 0

	var instance := MultiMeshInstance3D.new()
	instance.name = "ProjectileMeshes"
	instance.multimesh = _multimesh
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	instance.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 400, 1000))
	add_child(instance)

	_query.collide_with_areas = false
	_query.hit_back_faces = false


## Adds a projectile. Returns false when the pool is full.
## A hit object with a take_hit(damage, position, velocity) method receives the
## damage. With a blast, that goes off after the hit, in the reactor.
func spawn(from: Vector3, velocity: Vector3, collision_mask: int, damage := 0.0, blast: Reaction = null) -> bool:
	if _positions.size() >= max_projectiles:
		return false
	_positions.append(from)
	_velocities.append(velocity)
	_ages.append(0.0)
	_masks.append(collision_mask)
	_damages.append(damage)
	_blasts.append(blast)
	return true


func count() -> int:
	return _positions.size()


func clear() -> void:
	_positions.clear()
	_velocities.clear()
	_ages.clear()
	_masks.clear()
	_damages.clear()
	_blasts.clear()


func _physics_process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	_step(delta)
	last_physics_usec = Time.get_ticks_usec() - started


func _step(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var i := 0
	while i < _positions.size():
		_ages[i] += delta
		var from := _positions[i]
		var to := from + _velocities[i] * delta
		_query.from = from
		_query.to = to
		_query.collision_mask = _masks[i]
		var result := space.intersect_ray(_query)
		if not result.is_empty():
			_apply_hit(result, _velocities[i], _damages[i], _blasts[i])
			_remove_at(i)
			continue
		if _ages[i] >= lifetime:
			_remove_at(i)
			continue
		_positions[i] = to
		i += 1


func _process(_delta: float) -> void:
	# Draw each projectile ahead of its last physics position by the part of the
	# tick that has elapsed, so motion stays smooth above the physics rate.
	var n := _positions.size()
	_multimesh.visible_instance_count = n
	var lead := Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
	for i in n:
		_multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _positions[i] + _velocities[i] * lead))


func _apply_hit(result: Dictionary, velocity: Vector3, damage: float, blast: Reaction = null) -> void:
	var collider: Object = result["collider"]
	var hit_position: Vector3 = result["position"]
	var hit_normal: Vector3 = result["normal"]
	var body := collider as RigidBody3D
	if body:
		body.apply_impulse(velocity * impulse_per_speed, hit_position - body.global_position)
		if body is FallingPiece:
			(body as FallingPiece).sent_up(velocity.y * impulse_per_speed / body.mass)
	hit_damage = damage
	hit.emit(collider, hit_position, hit_normal, velocity)
	hit_damage = 0.0
	if damage > 0.0 and collider.has_method(&"take_hit"):
		collider.call(&"take_hit", damage, hit_position, velocity)
	if blast and reactor:
		# The hit may have freed what it struck.
		var struck := collider as Node3D if is_instance_valid(collider) else null
		reactor.blast_at(hit_position, blast, struck, velocity.normalized())
		blasted.emit(hit_position, blast)


func _remove_at(i: int) -> void:
	var last := _positions.size() - 1
	_positions[i] = _positions[last]
	_velocities[i] = _velocities[last]
	_ages[i] = _ages[last]
	_masks[i] = _masks[last]
	_damages[i] = _damages[last]
	_blasts[i] = _blasts[last]
	_positions.resize(last)
	_velocities.resize(last)
	_ages.resize(last)
	_masks.resize(last)
	_damages.resize(last)
	_blasts.resize(last)
