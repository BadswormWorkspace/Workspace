class_name Arena
extends Node3D

## Graybox arena: floor, walls, cover, a tall pillar for camera-collision checks,
## loose crates to shoot at and a two-storey house that collapses, plus the
## player robot, a target dummy robot standing under the house, one enemy of
## each type, the third-person camera and the HUD. Built in code while it is a
## graybox.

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
## The enemy types, one enemy of each, and where each first appears. The walker
## and the siege tank start behind the player, who faces -Z.
const ENEMY_TYPES: Array[String] = [
	"res://data/enemies/gunner.tres",
	"res://data/enemies/walker.tres",
	"res://data/enemies/siege_tank.tres",
]
const ENEMY_SPAWNS: Array[Vector3] = [
	Vector3(-20.0, 0.05, -6.0), Vector3(-22.0, 0.05, 20.0), Vector3(20.0, 0.05, 20.0),
]
## Where stage_enemy puts the player: from the first an enemy ahead has a
## clear line at any range, from the second an enemy behind.
const ENEMY_VIEW_SPOT := Vector3(-1.0, 0.05, 21.0)
const ENEMY_BEHIND_VIEW_SPOT := Vector3(-1.0, 0.05, 6.0)
## A destroyed enemy is replaced after this long, near where the first one
## appeared.
const ENEMY_RESPAWN_SECONDS := 6.0
const ENEMY_SPOT_OFFSETS: Array[Vector3] = [
	Vector3.ZERO, Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6),
]
## Each enemy's first attack waits this much longer than the one before.
const ENEMY_ATTACK_STAGGER := 0.7
## How many enemies may telegraph or fire at the same time.
const MAX_ATTACKING_ENEMIES := 1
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
## Whether this arena brings enemies. With them the dummy stands as a target
## and does not fire.
var enemies_on := false
## The current enemy of each type, alive or not, in the order of ENEMY_TYPES.
var enemies: Array[EnemyRobot] = []
var threat_indicator: ThreatIndicator
## The projectile system of each enemy type, by type id.
var enemy_projectiles_by_type := {}
## The player's design; it survives the restart that choosing one triggers.
static var player_design_path := PLAYER_DESIGNS[0]
## The checks of the stages before enemies run the arena without them.
static var enemies_enabled := true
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

	enemies_on = enemies_enabled and (dev_options == null or dev_options.wants_enemies())
	_spawn_dummy()
	if enemies_on:
		for i in ENEMY_TYPES.size():
			enemies.append(null)
			_spawn_enemy(i, ENEMY_SPAWNS[i])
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
	if not enemies.is_empty():
		text += "   |   Enemies %d/%d" % [get_enemies().size(), enemies.size()]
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


## Removes every enemy but the first of a type and returns that one. Used by
## checks and captures.
func keep_only_enemy(id: StringName) -> EnemyRobot:
	var kept: EnemyRobot
	for i in enemies.size():
		var enemy := enemies[i]
		if enemy and enemy.enemy_type.id == id and kept == null:
			kept = enemy
		elif enemy:
			enemy.free()
			enemies[i] = null
	return kept


## Puts the player at a clear stretch of floor facing -Z and an enemy at its
## range, a little right of straight ahead, or straight behind, facing the
## player and about to attack. Used by checks and captures.
func stage_enemy(enemy: EnemyRobot, behind := false) -> void:
	var spot := ENEMY_BEHIND_VIEW_SPOT if behind else ENEMY_VIEW_SPOT
	teleport_player(spot, 0.0)
	var heading := PI if behind else deg_to_rad(-10.0)
	var place := spot + Vector3.FORWARD.rotated(Vector3.UP, heading) * enemy.enemy_type.preferred_range
	enemy.global_position = place
	var to_player := spot - place
	enemy.rotation.y = atan2(-to_player.x, -to_player.z)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()
	enemy.attack_after(1.0)


## Moves the player without interpolating from the old position.
func teleport_player(to: Vector3, facing_yaw: float) -> void:
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.rotation.y = facing_yaw
	player.reset_physics_interpolation()
	camera_rig.yaw = facing_yaw


## The enemies still alive.
func get_enemies() -> Array[EnemyRobot]:
	var alive: Array[EnemyRobot] = []
	for enemy in enemies:
		if enemy and is_instance_valid(enemy) and enemy.alive:
			alive.append(enemy)
	return alive


## A new enemy of a type at a spot, facing the player.
func _spawn_enemy(index: int, at: Vector3) -> void:
	var type: EnemyType = load(ENEMY_TYPES[index])
	var enemy := EnemyRobot.new()
	enemy.name = String(type.display_name).replace(" ", "")
	enemy.enemy_type = type
	enemy.projectiles = _projectiles_for(type)
	enemy.target = player
	enemy.first_attack_delay = EnemyRobot.FIRST_ATTACK_DELAY + index * ENEMY_ATTACK_STAGGER
	enemy.may_attack = _enemy_may_attack
	enemy.position = at
	var to_player := player.global_position - at
	enemy.rotation.y = atan2(-to_player.x, -to_player.z)
	enemy.destroyed.connect(_on_enemy_destroyed.bind(index, enemy))
	enemies[index] = enemy
	add_child(enemy)


## True while fewer than MAX_ATTACKING_ENEMIES enemies are attacking.
func _enemy_may_attack(_enemy: EnemyRobot) -> bool:
	var attacking := get_enemies().filter(func(other: EnemyRobot) -> bool:
		return other.phase != EnemyRobot.Phase.WAITING)
	return attacking.size() < MAX_ATTACKING_ENEMIES


## One projectile system per enemy type, in its colour and size.
func _projectiles_for(type: EnemyType) -> ProjectileSystem:
	if not enemy_projectiles_by_type.has(type.id):
		var system := ProjectileSystem.new()
		system.name = "%sProjectiles" % String(type.display_name).replace(" ", "")
		system.color = type.color
		system.radius = type.projectile_radius
		add_child(system)
		enemy_projectiles_by_type[type.id] = system
	return enemy_projectiles_by_type[type.id]


func _on_enemy_destroyed(index: int, old: EnemyRobot) -> void:
	await get_tree().create_timer(ENEMY_RESPAWN_SECONDS).timeout
	var spot: Vector3 = await _clear_enemy_spot(index)
	old.queue_free()
	_spawn_enemy(index, spot)


## The first spot near where an enemy type first appeared with room for it.
## Waits and looks again while every spot is taken.
func _clear_enemy_spot(index: int) -> Vector3:
	var type: EnemyType = load(ENEMY_TYPES[index])
	var room := _room_for(type.design)
	while true:
		for offset in ENEMY_SPOT_OFFSETS:
			if _has_room(ENEMY_SPAWNS[index] + offset, room):
				return ENEMY_SPAWNS[index] + offset
		await get_tree().create_timer(1.0).timeout
	return ENEMY_SPAWNS[index]


## Room a robot of a design needs at any heading: as wide and deep as its
## longest horizontal reach, as tall as it is.
static func _room_for(design: RobotDesign) -> Vector3:
	var low := Vector3.INF
	var high := -Vector3.INF
	for entry: Dictionary in design.modules:
		var module := RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING))
		for cell in module.footprint:
			low = low.min(Vector3(cell) * RobotModule.CELL_SIZE)
			high = high.max((Vector3(cell) + Vector3.ONE) * RobotModule.CELL_SIZE)
	var reach := maxf(Vector2(low.x, low.z).length(), Vector2(high.x, high.z).length())
	return Vector3(reach * 2.0, high.y, reach * 2.0)


## A new dummy at a spot, facing the player.
func _spawn_dummy(at := DUMMY_SPAWN) -> void:
	dummy = DummyRobot.new()
	dummy.name = "Dummy"
	dummy.design = load(DUMMY_DESIGN)
	dummy.projectiles = enemy_projectiles
	dummy.target = player
	dummy.fire_enabled = not enemies_on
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
	return _has_room(spot, DUMMY_ROOM)


## True when a box of that size, standing on the floor at the spot, overlaps
## nothing.
func _has_room(spot: Vector3, room: Vector3) -> bool:
	var box := BoxShape3D.new()
	box.size = room
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.1 + room.y * 0.5, 0.0))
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
	threat_indicator = ThreatIndicator.new()
	threat_indicator.name = "ThreatIndicator"
	threat_indicator.arena = self
	hud.add_child(threat_indicator)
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
