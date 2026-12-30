class_name Blast
extends Node3D

## One explosion as it looks (scenes/effects/blast.tscn): a flash of light, a
## ball of fire, smoke, a ring of dust, sparks and scraps. It hurts nothing and
## makes no sound: ImpactEffects.blast starts one, with its sound and the shake
## of the camera, and keeps a few to use again.

## How long it lasts, in physics time, within ImpactEffects.MAX_CLOUD_SECONDS.
const SECONDS := 3.8
## The flash starts this bright and is over after FLASH_SECONDS.
const FLASH_ENERGY := 9.0
const FLASH_SECONDS := 0.28

## Seconds since it started; at SECONDS or over, it is not playing.
var _age := INF

@onready var _flash: OmniLight3D = $Flash


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func _physics_process(delta: float) -> void:
	if not is_playing():
		return
	_age += delta
	_flash.light_energy = FLASH_ENERGY * maxf(1.0 - _age / FLASH_SECONDS, 0.0)
	_flash.visible = _flash.light_energy > 0.0
	if not is_playing():
		stop()


## Starts it over at a point.
func start(at: Vector3) -> void:
	global_position = at
	visible = true
	_age = 0.0
	_flash.light_energy = FLASH_ENERGY
	_flash.visible = true
	for child in get_children():
		if child is GPUParticles3D:
			(child as GPUParticles3D).restart()


func stop() -> void:
	_age = INF
	visible = false
	for child in get_children():
		if child is GPUParticles3D:
			(child as GPUParticles3D).emitting = false


func is_playing() -> bool:
	return _age < SECONDS


func age() -> float:
	return _age
