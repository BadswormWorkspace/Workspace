class_name DummyRobot
extends RobotBody

## A stationary target robot for stage 2. Every volley it fires each weapon
## whose arc covers its target, so a lost weapon leaves that side uncovered.

## The node to shoot at.
var target: Node3D
var fire_enabled := true
## Seconds between volleys.
var volley_interval := 1.0
## Aim this far above the target's origin.
var aim_height := 1.0

var _until_volley := 0.0


func _ready() -> void:
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	_until_volley = volley_interval
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	drive(Vector3.ZERO, delta)
	_until_volley -= delta
	if _until_volley > 0.0:
		return
	_until_volley = volley_interval
	if fire_enabled and target and is_instance_valid(target):
		fire_weapons_at(target.global_position + Vector3.UP * aim_height, Layers.ENEMY_SHOTS, true)
