extends SceneTree

## A native capture, with its sound, of the heavy cannon's shot, for the
## evidence of #103: the player's tank fires at the annex from the game's own
## camera, then seen from the side; then the leader tank, an enemy, fires its
## bursts at the player's vehicle. Run from the game folder with a window
## (rendering needs one); Godot's movie writer records picture and sound, at
## its own 1152 x 648:
##   godot --path . --fixed-fps 60 --write-movie <file.avi> -s res://tests/capture_cannon_shot.gd -- --sound
## It prints when each part starts and each shot leaves, in seconds of the
## movie. It is not part of the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const LEADER := preload("res://data/enemies/tank_leader.tres")
const PLACE := Vector3(7.0, 0.05, -24.0)
const AIM_SECONDS := 1.5
const FIRE_SECONDS := 5.0
const TAIL_SECONDS := 3.0
## Where the side view looks from and at, from the tank.
const SIDE_FROM := Vector3(8.5, 2.6, -3.5)
const SIDE_AT := Vector3(0.0, 1.9, -2.6)
const ENEMY_SECONDS := 9.0
const ENEMY_AHEAD := 20.0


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
	Arena.player_design_path = TANK_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.camera_rig.force_aim = false
	# So that the mouse neither turns the turret nor fires.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _own_shots(arena, "the player's tank, the game's camera", null)
	var side := Camera3D.new()
	arena.add_child(side)
	side.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	side.fov = 55.0
	Look.add_outlines(side)
	side.look_at_from_position(PLACE + SIDE_FROM, PLACE + SIDE_AT)
	await _own_shots(arena, "the player's tank, from the side", side)
	side.queue_free()
	arena.camera_rig.camera.make_current()
	await _enemy_shots(arena)
	quit()


func _own_shots(arena: Arena, what: String, view: Camera3D) -> void:
	arena.effects.clear()
	arena.replace_player(load(TANK_DESIGN) as RobotDesign, Transform3D(Basis.IDENTITY, PLACE))
	arena.player.weapon_fired.connect(_told)
	if view:
		view.make_current()
	var pillar := (arena.get_node("Annex") as Building).find_piece("PillarFrontLeft")
	var point := pillar.global_transform * Vector3(0.0, 0.1, 0.5 * pillar.type.size.z)
	_say(what)
	var ticks := Engine.physics_ticks_per_second
	var aim := roundi(AIM_SECONDS * ticks)
	var fire := roundi(FIRE_SECONDS * ticks)
	for i in aim + fire + roundi(TAIL_SECONDS * ticks):
		_turn_camera_to(arena.camera_rig, point)
		arena.player.aim_joints_at(point, 1.0 / ticks)
		if i >= aim and i < aim + fire:
			arena.player.fire_weapons_at(point, Layers.PLAYER_SHOTS)
		await physics_frame


func _enemy_shots(arena: Arena) -> void:
	arena.effects.clear()
	arena.replace_player(load(VEHICLE_DESIGN) as RobotDesign, Transform3D(Basis.IDENTITY, PLACE + Vector3(-5.0, 0.0, 14.0)))
	var enemy := EnemyRobot.new()
	enemy.enemy_type = LEADER
	enemy.projectiles = arena._projectiles_for(LEADER)
	enemy.target = arena.player
	enemy.position = arena.player.position + Vector3(2.0, 0.0, -ENEMY_AHEAD)
	enemy.rotation.y = PI
	enemy.weapon_fired.connect(arena.effects.on_fired.bind(enemy))
	enemy.weapon_fired.connect(_told)
	arena.add_child(enemy)
	_say("the leader tank, at the player")
	for i in roundi(ENEMY_SECONDS * Engine.physics_ticks_per_second):
		_turn_camera_to(arena.camera_rig, enemy.get_center_global())
		await physics_frame


func _told(weapon: RobotModule, _muzzle: Vector3, _direction: Vector3) -> void:
	_say("shot of %s" % weapon.type.id)


func _turn_camera_to(rig: CameraRig, point: Vector3) -> void:
	var to_point := point - rig.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


static func _say(what: String) -> void:
	print("%.3f s, frame %d: %s" % [Engine.get_process_frames() / 60.0, Engine.get_process_frames(), what])
