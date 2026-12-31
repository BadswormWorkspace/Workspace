extends "runs.gd"
## The window way of the square yard (issue #218): while the bot shoots, is the
## camera inside concrete, and when the crosshair rests on the core, is the
## gun's own line to it free? Same arguments as runs.gd.

var samples := 0
var camera_in_concrete := 0
var aimed_at_core := 0
var gun_line_free := 0


func _physics_process(delta: float) -> bool:
	if ticks > 10 and ticks % 30 == 0 and step >= (way["steps"] as Array).size() and not arena.get_enemies().is_empty():
		_sample()
	var ended := super(delta)
	if ended:
		print("WINDOW samples=%d camera_in_concrete=%d aimed_at_core=%d gun_line_free=%d" % [samples, camera_in_concrete, aimed_at_core, gun_line_free])
	return ended


func _sample() -> void:
	var player := arena.player
	var space := player.get_world_3d().direct_space_state
	var point := PhysicsPointQueryParameters3D.new()
	point.position = arena.camera_rig.camera.global_position
	point.collision_mask = Layers.WORLD
	samples += 1
	if not space.intersect_point(point, 1).is_empty():
		camera_in_concrete += 1
	var aim := arena.camera_rig.get_aim_point([player.get_rid()])
	if aim.distance_to(arena.get_enemies()[0].get_core_global()) >= 1.5:
		return
	aimed_at_core += 1
	var weapon := player.get_weapons()[0]
	var muzzle: Vector3 = player.global_transform * (weapon.pose() * weapon.muzzle_local())
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(muzzle, aim, Layers.WORLD)).is_empty():
		gun_line_free += 1
