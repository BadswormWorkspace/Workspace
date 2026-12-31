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

## Seconds since it started; at seconds or over, it is not playing.
var _age := INF

@onready var _flash: OmniLight3D = $Flash
## The dust it raises off the ground, if its scene has any of its own.
@onready var _ground_dust: GPUParticles3D = get_node_or_null(^"GroundDust")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func _physics_process(delta: float) -> void:
	if not is_playing():
		return
	_age += delta
	_flash.light_energy = flash_energy * maxf(1.0 - _age / flash_seconds, 0.0)
	_flash.visible = _flash.light_energy > 0.0
	if not is_playing():
		stop()


## Starts it over at a point, turned as facing says. The dust off the ground
## starts at height ground, level, and not at all without one (NAN).
func start(at: Vector3, facing := Basis.IDENTITY, ground := NAN) -> void:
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
