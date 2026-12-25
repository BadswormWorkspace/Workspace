class_name Arena
extends Node3D

## Graybox arena: floor, walls, cover, a tall pillar for camera-collision checks,
## loose crates to shoot at and a two-storey house that collapses, plus the
## player robot, a target dummy robot standing under the house, the
## third-person camera and the HUD. Built in code while it is a graybox.

const ARENA_SIZE := 60.0
const WALL_HEIGHT := 4.0
const WALL_THICKNESS := 1.0
const PILLAR_POSITION := Vector3(6.0, 0.0, -6.0)
const PILLAR_SIZE := Vector3(2.0, 10.0, 2.0)
const PLAYER_SPAWN := Vector3(0.0, 0.05, 0.0)
const CRATE_ORIGIN := Vector3(-6.0, 0.0, -10.0)
const CRATE_COUNT := 6
const DUMMY_SPAWN := Vector3(12.0, 0.05, -20.0)
## The floor point under the house's back left pillar. The house's left bay is
## centred on DUMMY_SPAWN, so the dummy stands under its floor.
const HOUSE_ORIGIN := Vector3(7.0, 0.0, -25.0)
const DUMMY_DESIGN := "res://data/robots/target_dummy.tres"
## The designs keys 1, 2 and 3 choose.
const PLAYER_DESIGNS: Array[String] = [
	"res://data/robots/player_starter.tres",
	"res://data/robots/strider.tres",
	"res://data/robots/tank.tres",
]
const DUMMY_RESPAWN_SECONDS := 3.0
## After the player's core is destroyed, the pieces fall for this long before
## the game stops.
const LOSS_PAUSE_SECONDS := 2.0
## Room a dummy needs, around its origin and above the floor, at any heading:
## its arm and barrels reach about 4 m from the centre, its armour 4 m up.
const DUMMY_ROOM := Vector3(8.0, 4.5, 8.0)
## Where a new dummy may appear, around DUMMY_SPAWN, in order of preference.
## The last three lie outside the house, for when its fallen left bay covers
## the nearer ones.
const DUMMY_SPOT_OFFSETS: Array[Vector3] = [
	Vector3.ZERO, Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7),
	Vector3(0, 0, -7), Vector3(7, 0, 7), Vector3(-7, 0, 7), Vector3(-7, 0, -7),
	Vector3(0, 0, 14), Vector3(-14, 0, 0), Vector3(-14, 0, 14),
]

var player: PlayerRobot
var camera_rig: CameraRig
var projectiles: ProjectileSystem
var enemy_projectiles: ProjectileSystem
var dummy: DummyRobot
## The player's design; it survives the restart that choosing one triggers.
static var player_design_path := PLAYER_DESIGNS[0]
static var _command_line_design_read := false
var pillar: StaticBody3D
var crates: Array[RigidBody3D] = []
var house: Building
var dev_options: DevRunOptions
## True once the player's core is destroyed.
var lost := false
var _status: Label
var _loss_message: Label


## R and the design keys, which also work while the game is stopped after a loss.
class RestartKeys extends Node:
	var arena: Arena

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(InputActions.RESTART):
			arena.restart()
		for i in InputActions.CHOOSE_DESIGN.size():
			if event.is_action_pressed(InputActions.CHOOSE_DESIGN[i]):
				arena.choose_design(i)


func _ready() -> void:
	InputActions.ensure()
	dev_options = DevRunOptions.from_command_line()
	if not _command_line_design_read:
		_command_line_design_read = true
		var chosen := DevRunOptions.chosen_design()
		if chosen > 0:
			player_design_path = PLAYER_DESIGNS[chosen - 1]
	_build_environment()
	_build_level()

	projectiles = ProjectileSystem.new()
	projectiles.name = "Projectiles"
	add_child(projectiles)
	enemy_projectiles = ProjectileSystem.new()
	enemy_projectiles.name = "EnemyProjectiles"
	enemy_projectiles.color = Color(1.0, 0.25, 0.3)
	add_child(enemy_projectiles)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.capture_mouse_on_start = dev_options == null

	player = PlayerRobot.new()
	player.name = "Player"
	player.position = PLAYER_SPAWN
	player.design = load(player_design_path)
	player.camera_rig = camera_rig
	player.projectiles = projectiles
	player.destroyed.connect(_on_player_destroyed)
	add_child(player)
	# A taller robot needs a higher camera to see over itself.
	camera_rig.pivot_height = maxf(camera_rig.pivot_height, player.get_bounds().end.y)

	camera_rig.target = player
	add_child(camera_rig)

	_spawn_dummy()
	_build_hud()
	var keys := RestartKeys.new()
	keys.name = "RestartKeys"
	keys.arena = self
	keys.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keys)

	if dev_options:
		dev_options.arena = self
		add_child(dev_options)


func _process(_delta: float) -> void:
	var text := player.get_status_text()
	if dummy and dummy.alive:
		text += "   |   Dummy weapons %d" % dummy.get_weapons().size()
	else:
		text += "   |   Dummy destroyed, a new one is coming"
	_status.text = text


## Starts the arena again, running if the game was stopped after a loss.
func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Restarts the arena with one of PLAYER_DESIGNS.
func choose_design(index: int) -> void:
	player_design_path = PLAYER_DESIGNS[index]
	restart()


## The player's core is gone: say so, free the mouse, let the pieces fall, then
## stop the game until a restart.
func _on_player_destroyed() -> void:
	lost = true
	_loss_message.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().create_timer(LOSS_PAUSE_SECONDS).timeout.connect(_stop_after_loss)


func _stop_after_loss() -> void:
	if is_inside_tree() and lost:
		get_tree().paused = true


## World-space box of the pillar, used by checks.
func get_pillar_aabb() -> AABB:
	return AABB(PILLAR_POSITION + Vector3(-PILLAR_SIZE.x * 0.5, 0.0, -PILLAR_SIZE.z * 0.5), PILLAR_SIZE)


## A spot just in front of the pillar where, facing -Z, the pillar sits right on
## the camera's spring-arm line. Used by checks and captures.
func get_spot_in_front_of_pillar() -> Vector3:
	return PILLAR_POSITION + Vector3(-camera_rig.shoulder_offset, 0.05, -2.6)


## Moves the player without interpolating from the old position.
func teleport_player(to: Vector3, facing_yaw: float) -> void:
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.rotation.y = facing_yaw
	player.reset_physics_interpolation()
	camera_rig.yaw = facing_yaw


## A new dummy at a spot, facing the player.
func _spawn_dummy(at := DUMMY_SPAWN) -> void:
	dummy = DummyRobot.new()
	dummy.name = "Dummy"
	dummy.design = load(DUMMY_DESIGN)
	dummy.projectiles = enemy_projectiles
	dummy.target = player
	dummy.position = at
	var to_player := player.global_position - at
	dummy.rotation.y = atan2(-to_player.x, -to_player.z)
	dummy.destroyed.connect(_on_dummy_destroyed.bind(dummy))
	add_child(dummy)


func _on_dummy_destroyed(old: DummyRobot) -> void:
	await get_tree().create_timer(DUMMY_RESPAWN_SECONDS).timeout
	var spot: Vector3 = await _clear_dummy_spot()
	old.queue_free()
	_spawn_dummy(spot)


## The first spot near the dummy's spawn with room for a dummy. Debris from the
## last one, or the house fallen on it, usually lies on the spawn itself, and a
## robot that appears inside a body gets stuck in it. Waits and looks again
## while every spot is taken.
func _clear_dummy_spot() -> Vector3:
	while true:
		for offset in DUMMY_SPOT_OFFSETS:
			if _has_room_for_dummy(DUMMY_SPAWN + offset):
				return DUMMY_SPAWN + offset
		await get_tree().create_timer(1.0).timeout
	return DUMMY_SPAWN


func _has_room_for_dummy(spot: Vector3) -> bool:
	var box := BoxShape3D.new()
	box.size = DUMMY_ROOM
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.1 + DUMMY_ROOM.y * 0.5, 0.0))
	# The box starts above the floor, so walls and cover count but the floor does not.
	query.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)


func _build_level() -> void:
	var half := ARENA_SIZE * 0.5
	add_child(Graybox.static_box("Floor", Vector3(ARENA_SIZE, 1.0, ARENA_SIZE), Vector3(0.0, -0.5, 0.0), Color(0.32, 0.34, 0.36)))
	_build_floor_grid(half)

	var wall_color := Color(0.55, 0.57, 0.6)
	var wall_y := WALL_HEIGHT * 0.5
	var long := ARENA_SIZE + WALL_THICKNESS * 2.0
	add_child(Graybox.static_box("WallNorth", Vector3(long, WALL_HEIGHT, WALL_THICKNESS), Vector3(0.0, wall_y, -half - WALL_THICKNESS * 0.5), wall_color))
	add_child(Graybox.static_box("WallSouth", Vector3(long, WALL_HEIGHT, WALL_THICKNESS), Vector3(0.0, wall_y, half + WALL_THICKNESS * 0.5), wall_color))
	add_child(Graybox.static_box("WallWest", Vector3(WALL_THICKNESS, WALL_HEIGHT, ARENA_SIZE), Vector3(-half - WALL_THICKNESS * 0.5, wall_y, 0.0), wall_color))
	add_child(Graybox.static_box("WallEast", Vector3(WALL_THICKNESS, WALL_HEIGHT, ARENA_SIZE), Vector3(half + WALL_THICKNESS * 0.5, wall_y, 0.0), wall_color))

	pillar = Graybox.static_box("Pillar", PILLAR_SIZE, PILLAR_POSITION + Vector3(0.0, PILLAR_SIZE.y * 0.5, 0.0), Color(0.62, 0.5, 0.42))
	add_child(pillar)

	var cover_color := Color(0.5, 0.52, 0.46)
	add_child(Graybox.static_box("CoverA", Vector3(4.0, 1.8, 1.0), Vector3(-10.0, 0.9, 6.0), cover_color))
	add_child(Graybox.static_box("CoverB", Vector3(1.0, 1.8, 4.0), Vector3(12.0, 0.9, 8.0), cover_color))
	add_child(Graybox.static_box("CoverC", Vector3(3.0, 3.0, 3.0), Vector3(-14.0, 1.5, -14.0), cover_color))

	for i in CRATE_COUNT:
		var center := CRATE_ORIGIN + Vector3(i * 1.6, 0.5, 0.0)
		var crate := Graybox.rigid_box("Crate%d" % i, Vector3.ONE, center, Color(0.35, 0.55, 0.75), 10.0)
		add_child(crate)
		crates.append(crate)

	house = Building.new()
	house.name = "House"
	add_child(house)
	house.build_house(HOUSE_ORIGIN)


## Thin floor lines every 5 m, so movement is easy to read.
func _build_floor_grid(half: float) -> void:
	var line_material := Graybox.make_material(Color(0.42, 0.45, 0.48))
	var grid := Node3D.new()
	grid.name = "FloorGrid"
	add_child(grid)
	var steps := int(ARENA_SIZE / 5.0)
	for i in range(1, steps):
		var offset := -half + i * 5.0
		var along_x := Graybox.box_mesh_instance(Vector3(ARENA_SIZE, 0.02, 0.06), line_material)
		along_x.position = Vector3(0.0, 0.011, offset)
		grid.add_child(along_x)
		var along_z := Graybox.box_mesh_instance(Vector3(0.06, 0.02, ARENA_SIZE), line_material)
		along_z.position = Vector3(offset, 0.011, 0.0)
		grid.add_child(along_z)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	hud.add_child(Crosshair.new())
	var hint := Label.new()
	hint.text = "WASD move | Mouse aim | Left click fire | 1 starter, 2 robot, 3 tank | R restart | Esc release mouse"
	hint.position = Vector2(16.0, 12.0)
	hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.8))
	hud.add_child(hint)
	_status = Label.new()
	_status.position = Vector2(16.0, 38.0)
	_status.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	hud.add_child(_status)
	_loss_message = Label.new()
	_loss_message.name = "LossMessage"
	_loss_message.text = "Your robot is destroyed\nR to restart, 1 2 3 to choose a robot"
	_loss_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loss_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loss_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loss_message.add_theme_font_size_override("font_size", 40)
	_loss_message.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_loss_message.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_loss_message.add_theme_constant_override("outline_size", 8)
	_loss_message.visible = false
	hud.add_child(_loss_message)
