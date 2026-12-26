class_name Arena
extends Node3D

## Graybox arena: floor, walls, cover, a tall pillar for camera-collision checks,
## loose crates to shoot at and a two-storey house that collapses, plus the
## player robot, a target dummy robot standing under the house, the enemies,
## the third-person camera and the HUD. Built in code while it is a graybox.
##
## With enemies the arena runs a run of waves. A wave brings one enemy of each
## type it lists and ends when all are destroyed; then the player collects what
## is left and presses Enter for the workshop, where the robot is repaired and
## edited (see Workshop), and Enter again brings the next wave. The final wave
## brings the leader: destroying it wins the run, and losing the core loses it.
## Either way an end screen offers to play again. Modules that come off the
## enemies or the player's robot, and the scrap of destroyed modules, are
## salvage: driving close to it collects it into the inventory.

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
## The waves of a run, as the enemy types each brings, one enemy of each. The
## final wave brings the leader, the Warlord, with a gunner.
const WAVE_1: Array[String] = [
	"res://data/enemies/gunner.tres",
	"res://data/enemies/walker.tres",
	"res://data/enemies/siege_tank.tres",
]
const FINAL_WAVE: Array[String] = [
	"res://data/enemies/warlord.tres",
	"res://data/enemies/gunner.tres",
]
## Where the enemy in each place of a wave first appears. In wave 1 the walker
## and the siege tank start behind the player, who faces -Z.
const ENEMY_SPAWNS: Array[Vector3] = [
	Vector3(-20.0, 0.05, -6.0), Vector3(-22.0, 0.05, 20.0), Vector3(20.0, 0.05, 20.0),
]
## Where stage_enemy puts the player: from the first an enemy ahead has a
## clear line at any range, from the second an enemy behind.
const ENEMY_VIEW_SPOT := Vector3(-1.0, 0.05, 21.0)
const ENEMY_BEHIND_VIEW_SPOT := Vector3(-1.0, 0.05, 6.0)
## Where the enemies of a wave appear: the first free spot near where their
## type first appeared.
const ENEMY_SPOT_OFFSETS: Array[Vector3] = [
	Vector3.ZERO, Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6),
]
## Each enemy's first attack waits this much longer than the one before.
const ENEMY_ATTACK_STAGGER := 0.7
## How many enemies may telegraph or fire at the same time.
const MAX_ATTACKING_ENEMIES := 1
## Salvage with a piece this close to the middle of the player's robot,
## across the floor and in height, is collected.
const PICKUP_RADIUS := 2.5
const PICKUP_HEIGHT := 3.0
## How often an enemy with no free spot to appear at looks again, in seconds.
const SPOT_RETRY_SECONDS := 1.0
## How long a message about salvage or a new wave stays on screen.
const MESSAGE_SECONDS := 3.0
## The designs keys 1, 2 and 3 choose.
const PLAYER_DESIGNS: Array[String] = [
	"res://data/robots/player_starter.tres",
	"res://data/robots/strider.tres",
	"res://data/robots/tank.tres",
]
const DUMMY_RESPAWN_SECONDS := 3.0
## Once the run is won or lost, the pieces fall for this long before the game
## stops.
const END_PAUSE_SECONDS := 2.0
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
## The current enemy of each type of the wave, alive or not, in the order of
## wave_types().
var enemies: Array[EnemyRobot] = []
## The leader of the final wave while it is in the arena.
var leader: EnemyRobot
var threat_indicator: ThreatIndicator
## The projectile system of each enemy type, by type id.
var enemy_projectiles_by_type := {}

enum Phase { FIGHT, CLEARED, WORKSHOP, OVER }
var phase := Phase.FIGHT
var wave := 1
## The waves of the run, in order; the last is brought again once reached. The
## checks of stage 5 run wave 1 over and over.
static var run_waves: Array = [WAVE_1, FINAL_WAVE]
## What the run came to, for the end screen.
var waves_cleared := 0
var enemies_destroyed := 0
var modules_collected := 0
## Seconds in the arena, not counting the workshop.
var run_seconds := 0.0
var inventory := Inventory.new()
## Debris that can be collected.
var salvage: Array[Debris] = []
## The workshop while it is open.
var workshop: Workshop
var _banner: Label
var _message: Label
var _message_left := 0.0
var _crosshair: Crosshair
var _hint: Label
## Enemies of the wave still waiting for a free spot to appear at.
var _pending_enemies := 0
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
## True once the leader is destroyed.
var won := false
var end_screen: EndScreen
var _status: Label
var _leader_label: Label


## R and the design keys, and Enter once the run is over, which also work
## while the game is stopped at the end.
class RestartKeys extends Node:
	var arena: Arena

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(InputActions.RESTART) or (arena.is_over() and event.is_action_pressed(InputActions.CONTINUE)):
			get_viewport().set_input_as_handled()
			arena.restart()
			return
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

	_spawn_player(load(player_design_path), Transform3D(Basis.IDENTITY, PLAYER_SPAWN))
	add_child(camera_rig)

	enemies_on = enemies_enabled and (dev_options == null or dev_options.wants_enemies())
	_spawn_dummy()
	_build_hud()
	if enemies_on:
		_start_wave()
	var keys := RestartKeys.new()
	keys.name = "RestartKeys"
	keys.arena = self
	keys.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keys)

	if dev_options:
		dev_options.arena = self
		add_child(dev_options)


func _process(delta: float) -> void:
	_message_left -= delta
	_message.visible = _message_left > 0.0
	if not is_over() and phase != Phase.WORKSHOP:
		run_seconds += delta
	_update_leader_label()
	if player == null:
		_status.text = ""
		return
	var text := player.get_status_text()
	if dummy and dummy.alive:
		text += "   |   Dummy weapons %d" % dummy.get_weapons().size()
	else:
		text += "   |   Dummy destroyed, a new one is coming"
	if enemies_on:
		var wave_name := "Final wave" if is_final_wave() else "Wave %d" % wave
		text += "   |   %s: enemies %d/%d" % [wave_name, get_enemies().size(), enemies.size()]
		var bonus_counts := {}
		for module in player.get_modules():
			for bonus_name in BonusRules.names(module):
				bonus_counts[bonus_name] = bonus_counts.get(bonus_name, 0) + 1
		var bonus_parts := PackedStringArray()
		for bonus_name: String in bonus_counts:
			bonus_parts.append("%s %d" % [bonus_name, bonus_counts[bonus_name]])
		var held := inventory.module_count()
		text += "\nSalvage: %d module%s, scrap %d   |   Bonuses: %s" % [held, "" if held == 1 else "s", inventory.scrap,
			", ".join(bonus_parts) if not bonus_parts.is_empty() else "none"]
	_status.text = text


func _physics_process(_delta: float) -> void:
	if player == null or not player.alive:
		return
	var center := player.get_center_global()
	for debris in salvage.duplicate():
		if not is_instance_valid(debris):
			salvage.erase(debris)
			continue
		var offset: Vector3 = debris.nearest_cube_global(center) - center
		if Vector2(offset.x, offset.z).length() <= PICKUP_RADIUS and absf(offset.y) <= PICKUP_HEIGHT:
			_collect(debris)


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.CLEARED and player and player.alive and event.is_action_pressed(InputActions.CONTINUE):
		get_viewport().set_input_as_handled()
		open_workshop()


## Starts the arena again, running if the game was stopped after a loss.
func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Restarts the arena with one of PLAYER_DESIGNS.
func choose_design(index: int) -> void:
	player_design_path = PLAYER_DESIGNS[index]
	restart()


## True once the run is won or lost.
func is_over() -> bool:
	return won or lost


## The player's core is gone: the run is lost, unless it was already won.
func _on_player_destroyed() -> void:
	if won:
		return
	lost = true
	_end_run()


## The leader is gone: the run is won. The other enemies stop where they are.
func _win() -> void:
	if is_over():
		return
	won = true
	waves_cleared += 1
	for enemy in get_enemies():
		enemy.target = null
	_end_run()


## Shows the end screen in place of the fight's HUD and the salvage markers,
## frees the mouse, lets the pieces fall, then stops the game until a restart.
func _end_run() -> void:
	phase = Phase.OVER
	_set_fight_hud(false)
	for child in get_children():
		if child is SalvageMarker:
			child.queue_free()
	var lines := PackedStringArray()
	if enemies_on:
		lines.append("Waves cleared %d of %d   |   Enemies destroyed %d" % [waves_cleared, run_waves.size(), enemies_destroyed])
		lines.append("Modules collected %d   |   Time in the arena %d:%02d" % [modules_collected, int(run_seconds) / 60, int(run_seconds) % 60])
	if won:
		var leader_name := String(leader.enemy_type.display_name) if leader else "leader"
		end_screen.show_result(true, "Victory", "The %s is destroyed" % leader_name, lines)
	else:
		end_screen.show_result(false, "Defeat", "Your robot is destroyed" + (" in wave %d" % wave if enemies_on else ""), lines)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().create_timer(END_PAUSE_SECONDS).timeout.connect(_stop_at_end)


func _stop_at_end() -> void:
	if is_inside_tree() and is_over():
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


## Brings a wave of the run at once, in place of the current one. Used by
## checks and captures.
func jump_to_wave(wave_number: int) -> void:
	wave = wave_number
	_start_wave()


## Moves the player without interpolating from the old position.
func teleport_player(to: Vector3, facing_yaw: float) -> void:
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.rotation.y = facing_yaw
	player.reset_physics_interpolation()
	camera_rig.yaw = facing_yaw


## A new player robot of a design, standing where the transform says, watched
## for the pieces it loses.
func _spawn_player(robot_design: RobotDesign, at: Transform3D) -> void:
	player = PlayerRobot.new()
	player.name = "Player"
	player.transform = at
	player.design = robot_design
	player.camera_rig = camera_rig
	player.projectiles = projectiles
	player.destroyed.connect(_on_player_destroyed)
	_watch_for_salvage(player)
	add_child(player)
	# A taller robot needs a higher camera to see over itself.
	camera_rig.pivot_height = maxf(camera_rig.pivot_height, player.get_bounds().end.y)
	camera_rig.target = player
	camera_rig.yaw = at.basis.get_euler().y
	for enemy in get_enemies():
		enemy.target = player
	if dummy:
		dummy.target = player


## Brings one enemy of each type, each at the first free spot near where its
## type first appears, or near where another type does.
func _start_wave() -> void:
	phase = Phase.FIGHT
	for enemy in enemies:
		if enemy and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	leader = null
	for i in wave_types().size():
		enemies.append(null)
		_spawn_enemy_when_free(i)
	_banner.visible = false
	var leader_type := _leader_type(wave)
	if leader_type:
		show_message("Final wave: destroy the %s" % leader_type.display_name)
	else:
		show_message("Wave %d" % wave)


## The enemy types of the current wave.
func wave_types() -> Array[String]:
	return _types_of(wave)


func _types_of(wave_number: int) -> Array[String]:
	var types: Array[String] = []
	types.assign(run_waves[clampi(wave_number, 1, run_waves.size()) - 1])
	return types


## True when the current wave brings the leader.
func is_final_wave() -> bool:
	return _leader_type(wave) != null


## The leader a wave brings, or null.
func _leader_type(wave_number: int) -> EnemyType:
	for path in _types_of(wave_number):
		var type: EnemyType = load(path)
		if type.leader:
			return type
	return null


## Spawns an enemy as soon as there is a free spot for it, looking again every
## SPOT_RETRY_SECONDS while every spot is taken: a robot that appears inside a
## loose body climbs it without end (see RobotBody).
func _spawn_enemy_when_free(index: int) -> void:
	_pending_enemies += 1
	var spot: Variant = _free_enemy_spot(index)
	var starting_wave := wave
	while spot == null:
		await get_tree().create_timer(SPOT_RETRY_SECONDS).timeout
		if not is_inside_tree() or wave != starting_wave:
			_pending_enemies -= 1
			return
		spot = _free_enemy_spot(index)
	_pending_enemies -= 1
	_spawn_enemy(index, spot)


## Opens the workshop where the player's robot stands: the robot as it is now,
## whole again, without the modules it lost.
func open_workshop() -> void:
	if phase != Phase.CLEARED or player == null:
		return
	phase = Phase.WORKSHOP
	var robot_design := DesignRules.design_of(player)
	var at := Transform3D(Basis(Vector3.UP, player.rotation.y), player.global_position)
	camera_rig.target = null
	camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	if dummy:
		dummy.target = null
	player.queue_free()
	player = null
	_set_fight_hud(false)
	var left_behind := 0
	for debris in salvage:
		if is_instance_valid(debris):
			debris.queue_free()
			left_behind += 1
	salvage.clear()
	workshop = Workshop.new(robot_design, inventory, at)
	workshop.next_wave = wave + 1
	var next_leader := _leader_type(wave + 1)
	if next_leader:
		workshop.next_leader = next_leader.display_name
	if left_behind > 0:
		workshop.last_message = "%d piece%s of salvage left on the floor %s lost" % [
			left_behind, "" if left_behind == 1 else "s", "was" if left_behind == 1 else "were"]
	workshop.finished.connect(_close_workshop)
	add_child(workshop)


## Ends the workshop: the edited robot takes the field and the next wave comes.
func _close_workshop(robot_design: RobotDesign) -> void:
	var at := workshop.place
	workshop.queue_free()
	workshop = null
	camera_rig.process_mode = Node.PROCESS_MODE_INHERIT
	camera_rig.camera.current = true
	_set_fight_hud(true)
	_spawn_player(robot_design, at)
	if camera_rig.capture_mouse_on_start and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	wave += 1
	_start_wave()


## Shows or hides what the HUD shows during a fight; the workshop has its own.
func _set_fight_hud(shown: bool) -> void:
	for control: Control in [_crosshair, threat_indicator, _hint, _status]:
		control.visible = shown
	_banner.visible = false
	_message_left = 0.0
	_message.visible = false


## Makes a robot's lost pieces salvage.
func _watch_for_salvage(robot: RobotBody) -> void:
	robot.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void: _add_salvage(debris))
	robot.scrap_detached.connect(_add_salvage)


func _add_salvage(debris: Debris) -> void:
	if is_over() or (debris.module_types.is_empty() and debris.scrap_cubes <= 0):
		return
	debris.salvage = true
	salvage.append(debris)
	add_child(SalvageMarker.new(debris))


## Moves a piece of salvage into the inventory.
func _collect(debris: Debris) -> void:
	salvage.erase(debris)
	var names := PackedStringArray()
	for i in debris.module_types.size():
		var level: int = debris.module_levels[i] if i < debris.module_levels.size() else 1
		inventory.add(debris.module_types[i].id, level)
		modules_collected += 1
		names.append(debris.module_types[i].display_name)
	inventory.scrap += debris.scrap_cubes
	if debris.scrap_cubes > 0:
		names.append("%d scrap" % debris.scrap_cubes)
	show_message("Collected %s" % ", ".join(names))
	debris.queue_free()


## A short message in the middle of the screen.
func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
	_message.visible = true


## The enemies still alive.
func get_enemies() -> Array[EnemyRobot]:
	var alive: Array[EnemyRobot] = []
	for enemy in enemies:
		if enemy and is_instance_valid(enemy) and enemy.alive:
			alive.append(enemy)
	return alive


## A new enemy of a type at a spot, facing the player.
func _spawn_enemy(index: int, at: Vector3) -> void:
	var type: EnemyType = load(wave_types()[index])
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
	_watch_for_salvage(enemy)
	enemies[index] = enemy
	if type.leader:
		leader = enemy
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


## A destroyed enemy is gone for the wave; once all are, the wave is cleared.
## The leader's end wins the run.
func _on_enemy_destroyed(_index: int, old: EnemyRobot) -> void:
	old.queue_free()
	if is_over():
		return
	enemies_destroyed += 1
	if old.enemy_type.leader:
		_win()
		return
	if phase == Phase.FIGHT and get_enemies().is_empty() and _pending_enemies == 0:
		phase = Phase.CLEARED
		waves_cleared += 1
		_banner.text = "Wave %d cleared\nCollect the salvage, then press Enter for the workshop" % wave
		_banner.visible = true


## The first spot with room for an enemy type: near where it first appears,
## then near where the other types do. Null when every one is taken.
func _free_enemy_spot(index: int) -> Variant:
	var type: EnemyType = load(wave_types()[index])
	var room := _room_for(type.design)
	for i in ENEMY_SPAWNS.size():
		var spawn: Vector3 = ENEMY_SPAWNS[(index + i) % ENEMY_SPAWNS.size()]
		for offset in ENEMY_SPOT_OFFSETS:
			if _has_room(spawn + offset, room):
				return spawn + offset
	return null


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
	_crosshair = Crosshair.new()
	hud.add_child(_crosshair)
	threat_indicator = ThreatIndicator.new()
	threat_indicator.name = "ThreatIndicator"
	threat_indicator.arena = self
	hud.add_child(threat_indicator)
	_hint = Label.new()
	_hint.text = "WASD move | Mouse aim | Left click fire | 1 starter, 2 robot, 3 tank | R restart | Esc release mouse"
	_hint.position = Vector2(16.0, 12.0)
	_hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.8))
	hud.add_child(_hint)
	_status = Label.new()
	_status.position = Vector2(16.0, 38.0)
	_status.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	hud.add_child(_status)
	_leader_label = _centred_label(26, Color(1.0, 1.0, 1.0))
	_leader_label.name = "LeaderLabel"
	_leader_label.offset_top = 100.0
	_leader_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_leader_label.visible = false
	hud.add_child(_leader_label)
	_banner = _centred_label(30, Color(0.55, 1.0, 0.65))
	_banner.name = "WaveBanner"
	_banner.offset_top = 120.0
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_banner.visible = false
	hud.add_child(_banner)
	_message = _centred_label(24, Color(1.0, 0.95, 0.75))
	_message.name = "Message"
	_message.offset_bottom = -140.0
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_message.visible = false
	hud.add_child(_message)
	end_screen = EndScreen.new()
	end_screen.restart_requested.connect(restart)
	hud.add_child(end_screen)


## The leader's name, core and weapons at the top of the screen while it fights.
func _update_leader_label() -> void:
	var shown := leader != null and is_instance_valid(leader) and leader.alive and phase == Phase.FIGHT
	_leader_label.visible = shown
	if shown:
		_leader_label.text = "%s   |   Core %d/%d   |   Weapons %d" % [String(leader.enemy_type.display_name).to_upper(),
			ceili(leader.core_health()), roundi(leader.core_max_health()), leader.get_weapons().size()]
		_leader_label.add_theme_color_override("font_color", leader.enemy_type.color)


static func _centred_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
