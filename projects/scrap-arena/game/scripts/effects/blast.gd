class_name Blast
extends Node3D

## One explosion as it looks, or one shot of a heavy gun: a flash of light and
## the particles of its scene (scenes/effects/blast.tscn and
## muzzle_blast.tscn). It hurts nothing and makes no sound: ImpactEffects
## starts one, with its sound and the shake of the camera, and keeps a few to
## use again.

## How long it lasts, in physics time, within ImpactEffects.MAX_CLOUD_SECONDS.
@export var seconds := 3.8
## The flash starts this bright and is over after flash_seconds.
@export var flash_energy := 9.0
@export var flash_seconds := 0.28

## What grows with the size of a blast (start), in its particles' materials: the
## sizes as it does, and the speeds as its root, so that against the same
## damping they go as far. No damping slows the radial speeds, so they grow as
## the sizes.
const SIZES: Array[StringName] = [&"scale_min", &"scale_max", &"emission_sphere_radius", &"emission_ring_radius",
	&"emission_ring_inner_radius", &"emission_ring_height",
	&"radial_velocity_min", &"radial_velocity_max"]
const SPEEDS: Array[StringName] = [&"initial_velocity_min", &"initial_velocity_max"]

## Seconds since it started; at seconds or over, it is not playing.
var _age := INF
## The size and the length it was last started at, and what its scene gives:
## each child's place, and of its particles the material, the bounds and how
## long they live.
var _size := 1.0
var _longest := INF
var _places := {}
var _materials := {}
var _bounds := {}
var _lifetimes := {}
## The flash's reach at size 1.
var _reach := 0.0

@onready var _flash: OmniLight3D = $Flash
## The dust it raises off the ground, if its scene has any of its own.
@onready var _ground_dust: GPUParticles3D = get_node_or_null(^"GroundDust")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_reach = _flash.omni_range
	for child in get_children():
		_places[child] = (child as Node3D).position
		var particles := child as GPUParticles3D
		if particles:
			_materials[particles] = particles.process_material
			_bounds[particles] = particles.visibility_aabb
			_lifetimes[particles] = particles.lifetime
			# Its own, as each blast has its size.
			particles.process_material = particles.process_material.duplicate()


func _physics_process(delta: float) -> void:
	if not is_playing():
		return
	_age += delta
	_flash.light_energy = flash_energy * maxf(1.0 - _age / flash_seconds, 0.0)
	_flash.visible = _flash.light_energy > 0.0
	if not is_playing():
		stop()


## Starts it over at a point, turned as facing says. The dust off the ground
## starts at height ground, level, and not at all without one (NAN). size is
## how big it is beside its scene, and longest the most seconds any of it stays
## in the air.
func start(at: Vector3, facing := Basis.IDENTITY, ground := NAN, size := 1.0, longest := INF) -> void:
	_resize(size, longest)
	global_transform = Transform3D(facing, at)
	visible = true
	_age = 0.0
	_flash.light_energy = flash_energy
	_flash.visible = true
	for child in get_children():
		if child is GPUParticles3D and (child != _ground_dust or not is_nan(ground)):
			(child as GPUParticles3D).restart()
	if _ground_dust:
		_ground_dust.visible = not is_nan(ground)
		if _ground_dust.visible:
			_ground_dust.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.x, ground, at.z))


func _resize(size: float, longest: float) -> void:
	if size == _size and longest == _longest:
		return
	_size = size
	_longest = longest
	_flash.omni_range = _reach * size
	for child: Node3D in _places:
		child.position = _places[child] * size
	for particles: GPUParticles3D in _materials:
		particles.lifetime = minf(_lifetimes[particles], longest)
		for property in SIZES:
			particles.process_material.set(property, float(_materials[particles].get(property)) * size)
		for property in SPEEDS:
			particles.process_material.set(property, float(_materials[particles].get(property)) * sqrt(size))
		var bounds: AABB = _bounds[particles]
		var wider := maxf(size, 1.0)
		particles.visibility_aabb = AABB(bounds.position * wider, bounds.size * wider)


func stop() -> void:
	_age = INF
	visible = false
	for child in get_children():
		if child is GPUParticles3D:
			(child as GPUParticles3D).emitting = false


func is_playing() -> bool:
	return _age < seconds


func age() -> float:
	return _age
