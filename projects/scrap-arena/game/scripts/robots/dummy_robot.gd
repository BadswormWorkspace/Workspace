class_name DummyRobot
extends RobotBody

## A stationary target robot. Each weapon whose arc covers the target fires
## once per volley interval, so a lost weapon leaves its side uncovered and a
## damaged one fires more slowly.

## The node to shoot at.
var target: Node3D
var fire_enabled := true
## Seconds between shots of an undamaged weapon.
var volley_interval := 1.0
## Aim this far above the target's origin, unless it is a robot: then aim at
## its middle.
var aim_height := 1.0


func _ready() -> void:
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	super._ready()
	# The first volley comes one interval after it appears.
	for weapon in get_weapons():
		weapon.cooldown = volley_interval


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	drive(Vector3.ZERO, delta)
	if fire_enabled and target and is_instance_valid(target):
		var point := target.global_position + Vector3.UP * aim_height
		if target is RobotBody and (target as RobotBody).alive:
			point = (target as RobotBody).get_center_global()
		fire_weapons_at(point, Layers.ENEMY_SHOTS, false, volley_interval)
