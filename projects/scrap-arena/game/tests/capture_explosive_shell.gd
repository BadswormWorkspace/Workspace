extends SceneTree

## Native captures of the cannon's explosive shell, for the evidence of #243:
## the player's tank fires one at a brick wall of the workshop, from the game's
## own camera; a barrel's blast at the same place, to compare; one at a container
## of sheet metal (#337); then two siege tanks fire at the player's vehicle, a picture every UNDER_FIRE_EVERY. It runs
## on a checkout without the shell too, to compare the dust of a hit. Run from
## the game folder with a window (rendering needs one):
##   godot --path . --resolution 1600x900 --fixed-fps 60 -s res://tests/capture_explosive_shell.gd -- <folder for the PNGs>
## It is not part of the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const SIEGE_TANK := preload("res://data/enemies/siege_tank.tres")
const FROM := Vector3(1.0, 0.05, -39.25)
const WALL := "Bay1GroundWallRight0"
## Where the near view of the hole looks from, from the point struck.
const NEAR := Vector3(4.5, 0.6, 1.5)
const AIM_TICKS := 90
## Far enough for the cannon to point down at the middle of ContainerW3's near
## face, which the sun lights.
const CONTAINER_FROM := Vector3(-28.0, 0.05, 0.25)
const CONTAINER_POINT := Vector3(-43.0, 1.25, 0.25)
const YARD := Vector3(0.0, 0.05, 0.0)
const TANKS: Array[Vector3] = [Vector3(-7.0, 0.05, -20.0), Vector3(7.0, 0.05, -20.0)]
## How much later the second tank begins, so that it warns as the first's shell
## lands, in seconds.
const STAGGER := 0.7
const UNDER_FIRE_EVERY := 6
const UNDER_FIRE_PICTURES := 45

var _folder := ""
var _failures := 0
var _landed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <folder for the PNGs>")
		quit(2)
		return
	_folder = args[0]
	DirAccess.make_dir_recursive_absolute(_folder)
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
	await _shell_the_wall(arena)
	await _shell_the_container(arena)
	await _under_fire(arena)
	quit(_failures)


func _shell_the_wall(arena: Arena) -> void:
	arena.teleport_player(FROM, PI / 2.0)
	var wall := (arena.get_node("Workshop") as Building).find_piece(WALL)
	var point := wall.global_position + Vector3(0.25, 0.0, 0.25)
	arena.projectiles.hit.connect(func(collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3) -> void:
		_landed += 1
		if _landed == 1 and collider != wall:
			_failures += 1
			push_error("the shell met %s, not the wall" % collider))
	for i in AIM_TICKS:
		await _aim(arena, point)
	await _capture("wall-before")
	arena.player.fire_weapons_at(point, Layers.PLAYER_SHOTS, true)
	while _landed == 0:
		await _aim(arena, point)
	for i in 9:
		await _aim(arena, point)
	await _capture("wall-0.15s")
	for i in 171:
		await _aim(arena, point)
	await _capture("wall-3s")
	await _capture_near(arena, point, NEAR, "wall-3s-near")
	arena.effects.blast(point)
	for i in 9:
		await _aim(arena, point)
	await _capture("barrel-0.15s")
	for i in 171:
		await _aim(arena, point)


func _shell_the_container(arena: Arena) -> void:
	arena.teleport_player(CONTAINER_FROM, PI / 2.0)
	var container := (arena.get_node("ContainerW3") as Building).find_piece("Container0")
	for i in AIM_TICKS:
		await _aim(arena, CONTAINER_POINT)
	arena.player.fire_weapons_at(CONTAINER_POINT, Layers.PLAYER_SHOTS, true)
	for i in 180:
		await _aim(arena, CONTAINER_POINT)
	if container.cubes == null or container.type.cube_cells().all(container.cubes.is_standing):
		_failures += 1
		push_error("the container lost no cube")
	await _capture_near(arena, CONTAINER_POINT, NEAR, "container-3s-near")


## A picture of a hole from near: the tank hides part of it from the game's camera.
func _capture_near(arena: Arena, point: Vector3, from: Vector3, name: String) -> void:
	var near := Camera3D.new()
	arena.add_child(near)
	near.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Look.add_outlines(near)
	near.look_at_from_position(point + from, point)
	near.make_current()
	await _aim(arena, point)
	await _capture(name)
	near.queue_free()
	arena.camera_rig.camera.make_current()


func _under_fire(arena: Arena) -> void:
	arena.effects.clear()
	arena.replace_player(load(VEHICLE_DESIGN) as RobotDesign, Transform3D(Basis.IDENTITY, YARD))
	for i in TANKS.size():
		var enemy := EnemyRobot.new()
		enemy.enemy_type = SIEGE_TANK
		enemy.projectiles = arena._projectiles_for(SIEGE_TANK)
		enemy.target = arena.player
		enemy.first_attack_delay = 1.0 + i * STAGGER
		enemy.position = TANKS[i]
		enemy.rotation.y = PI
		enemy.weapon_fired.connect(arena.effects.on_fired.bind(enemy))
		arena.add_child(enemy)
	for i in 60:
		await _aim(arena, YARD + Vector3(0.0, 1.5, -20.0))
	for i in UNDER_FIRE_PICTURES:
		for tick in UNDER_FIRE_EVERY:
			await _aim(arena, YARD + Vector3(0.0, 1.5, -20.0))
		await _capture("under-fire-%02d" % i)


## One physics tick with the camera and the turret at a point.
func _aim(arena: Arena, point: Vector3) -> void:
	var rig := arena.camera_rig
	var to_point := point - rig.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())
	arena.player.aim_joints_at(point, 1.0 / Engine.physics_ticks_per_second)
	await physics_frame


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/explosive-shell-%s.png" % [_folder, name]
	if root.get_texture().get_image().save_png(path) != OK:
		_failures += 1
		push_error("could not save %s" % path)
