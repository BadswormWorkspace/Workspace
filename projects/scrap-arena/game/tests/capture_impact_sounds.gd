extends SceneTree

## A native capture, with its sound, of shots hitting concrete and steel, for
## the evidence of #100. In the district, without enemies, the tank with its
## heavy cannon and then the vehicle with its turret gun each fire at the
## annex's front pillar and at a container, at their own rate of fire, the
## camera kept on what they shoot. Run from the game folder with a window
## (rendering needs one); Godot's movie writer records picture and sound:
##   godot --path . --resolution 1280x720 --fixed-fps 60 --write-movie <file.avi> -s res://tests/capture_impact_sounds.gd -- --sound
## It prints when each part starts and each hit lands, in seconds of the movie.
## It is not part of the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
## What each part is: the machine, where it stands and its heading in degrees,
## the building and the piece shot at, the point as a share of its size, and
## how long it fires, in seconds.
const PARTS := [
	["tank on concrete", "res://data/robots/tank.tres", Vector3(7.0, 0.05, -24.0), 0.0, "Annex", "PillarFrontLeft", Vector3(0.0, 0.1, 0.5), 5.0],
	["tank on steel", "res://data/robots/tank.tres", Vector3(-32.0, 0.05, 0.0), 90.0, "ContainerW3", "Container0", Vector3(0.5, 0.3, 0.0), 5.0],
	["vehicle on concrete", "res://data/robots/vehicle.tres", Vector3(7.0, 0.05, -24.0), 0.0, "Annex", "PillarFrontRight", Vector3(0.0, 0.1, 0.5), 3.0],
	["vehicle on steel", "res://data/robots/vehicle.tres", Vector3(-32.0, 0.05, 0.0), 90.0, "ContainerW3", "Container0", Vector3(0.5, 0.0, 0.0), 3.0],
]
## Seconds a machine aims before it fires, and the tail left after it stops.
const AIM_SECONDS := 1.5
const TAIL_SECONDS := 3.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if AudioServer.is_bus_mute(0):
		printerr("this records sound, and the game starts muted: add -- --sound")
		quit(2)
		return
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	Arena.player_design_path = PARTS[0][1]
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.camera_rig.force_aim = false
	arena.projectiles.hit.connect(func(collider: Object, at: Vector3, _normal: Vector3, _velocity: Vector3) -> void:
		print("hit %.3f %s at %s" % [_movie_seconds(), (collider as Node).name, at]))
	for part: Array in PARTS:
		await _play(arena, part)
	quit()


func _play(arena: Arena, part: Array) -> void:
	arena.effects.clear()
	var place := Transform3D(Basis(Vector3.UP, deg_to_rad(part[3])), part[2])
	arena.replace_player(load(part[1]) as RobotDesign, place)
	var piece := (arena.get_node(part[4]) as Building).find_piece(part[5])
	var point := piece.global_transform * ((part[6] as Vector3) * piece.type.size)
	print("part %.3f %s" % [_movie_seconds(), part[0]])
	var ticks := Engine.physics_ticks_per_second
	var aim := roundi(AIM_SECONDS * ticks)
	var fire := roundi(float(part[7]) * ticks)
	for i in aim + fire + roundi(TAIL_SECONDS * ticks):
		_turn_camera_to(arena.camera_rig, point)
		arena.player.aim_joints_at(point, 1.0 / ticks)
		if i >= aim and i < aim + fire:
			arena.player.fire_weapons_at(point, Layers.PLAYER_SHOTS)
		await physics_frame


func _turn_camera_to(rig: CameraRig, point: Vector3) -> void:
	var to_point := point - rig.camera.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


static func _movie_seconds() -> float:
	return Engine.get_process_frames() / 60.0
