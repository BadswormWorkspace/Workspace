class_name DummyRobot
extends RobotBody

## A stationary target robot. Each weapon whose arc covers the target fires
## once per volley interval, so a lost weapon leaves its side uncovered and a
## damaged one fires more slowly. It aims at a robot's core, ahead of it when
## it moves, so the modules in front of the core take the hits until they are
## gone.

## The node to shoot at.
var target: Node3D
var fire_enabled := true
## Seconds between shots of an undamaged weapon.
var volley_interval := 0.5
## Aim this far above the target's origin, unless it is a robot: then aim at
## its core.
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
		var robot := target as RobotBody
		if robot == null or robot.alive: # nothing left to shoot at a destroyed robot
			fire_weapons_at(get_aim_point(), Layers.ENEMY_SHOTS, false, volley_interval)


## Where the dummy shoots: a robot's core, where it will be when the shot
## arrives; any other target at aim_height above its origin.
func get_aim_point() -> Vector3:
	var robot := target as RobotBody
	if robot == null or not robot.alive:
		return target.global_position + Vector3.UP * aim_height
	var point := robot.get_core_global()
	var weapons := get_weapons()
	if weapons.is_empty():
		return point
	var speed := weapons[0].type.projectile_speed
	var from := get_center_global()
	var lead := point
	for i in 2:
		lead = point + robot.velocity * (from.distance_to(lead) / speed)
	return lead
