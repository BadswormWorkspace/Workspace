class_name Arena
extends Node3D

## Graybox arena: a level built in code, plus the player robot, a target dummy
## robot, the enemies, the third-person camera and the HUD. The level is one of
## three (see `level`): the industrial district, the game's main scene; the
## debug hangar, a development tool with no waves (see DebugHangarLevel and
## DebugHangar); or the M1 test bench (see M1Level), with its floor, walls,
## cover, a tall pillar for camera-collision checks, loose crates to shoot at
## and a two-storey house that collapses over the dummy, where the M1 checks
## run on the prototype machines, test fixtures outside the game's data. Each
## builds itself and returns an ArenaLayout, which says where the player, the
## dummy and the enemies start, which designs the player can choose, which
## waves a run has and whether there is a dummy: the district has none.
##
## With enemies the arena runs a run of waves. A wave brings one enemy for each
## entry it lists and ends when all are destroyed; then the player collects what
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
## Where the enemy in each place of a wave first appears. In wave 1 the walker
## and the siege tank start behind the player, who faces -Z. These are the M1
## level's places; a level's own are in its ArenaLayout.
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
## What the line on new parts ends with when they lie there to be taken, and how
## long it then stays.
const TAKE_THEM := ". Drive to the ◆ to take them"
const TAKE_THEM_SECONDS := 5.0
## How far from the bottom the line on what is unlocked is, at 900 lines, and how
## far above it a message is, and the size of their text.
const UNLOCK_LINE_BOTTOM := 135.0
const MESSAGE_ABOVE_IT := 35.0
const LINE_SIZE := 24
const DUMMY_RESPAWN_SECONDS := 3.0
## Once the run is won or lost, the pieces fall for this long before the game
## stops.
const END_PAUSE_SECONDS := 2.0
## What the movement keys do, for the hint, by how the player's robot moves.
const DRIVE_HINTS := {
	ModuleType.Handling.FREE: "WASD move",
	ModuleType.Handling.TRACKS: "W S drive, A D turn",
	ModuleType.Handling.CAR: "W S drive, A D steer",
}
## Room a dummy needs, around its origin and above the floor, at any heading:
## its arm and barrels reach about 4 m from the centre, its armour 4 m up.
const DUMMY_ROOM := Vector3(8.0, 4.5, 8.0)
## Where a new dummy may appear, around the layout's dummy spawn, in order of
## preference. In the M1 level the last three lie outside the house, for when
## its fallen left bay covers the nearer ones.
const DUMMY_SPOT_OFFSETS: Array[Vector3] = [
	Vector3.ZERO, Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7),
	Vector3(0, 0, -7), Vector3(7, 0, 7), Vector3(-7, 0, 7), Vector3(-7, 0, -7),
	Vector3(0, 0, 14), Vector3(-14, 0, 0), Vector3(-14, 0, 14),
]

## Which level the arena builds: "m1", the M1 test bench of the M1 checks,
## benches and captures, "district", the industrial district, or
## "debug_hangar", the debug hangar.
@export_enum("m1", "district", "debug_hangar") var level := "m1"
## Where things start in the level, once it is built.
var layout: ArenaLayout
var player: PlayerRobot
var camera_rig: CameraRig
## The sparks, dust, chips and shards of hits, the dust clouds of breaks and
## falls, and the camera shake of heavy strikes.
var effects: ImpactEffects
var projectiles: ProjectileSystem
var enemy_projectiles: ProjectileSystem
## What the shells of every side explode in: it knows the level's buildings.
var reactor: Reactor
## The target dummy; null in a level with no dummy.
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
var aimed_enemy: AimedEnemy
var prey_mark: PreyMark
## What the player got from the wave, shown once it is cleared.
var wave_panel: WavePanel
var combat_hud: CombatHud
## The projectile system of each enemy type, by type id.
var enemy_projectiles_by_type := {}

enum Phase { FIGHT, CLEARED, WORKSHOP, OVER }
var phase := Phase.FIGHT
var wave := 1
## The waves of the latest level built (the M1 bench's until one is), and the
## waves a check set.
static var _level_waves: Array = [M1Level.WAVE_1, M1Level.FINAL_WAVE]
static var _set_waves: Array = []
## The waves of the run, in order; the last is brought again once reached. They
## are the level's own unless a check sets others, as those of stage 5 do to run
## wave 1 over and over; setting an empty array goes back to the level's.
static var run_waves: Array:
	get:
		return _set_waves if not _set_waves.is_empty() else _level_waves
	set(value):
		_set_waves = value
## What the run came to, for the end screen.
var waves_cleared := 0
var enemies_destroyed := 0
var modules_collected := 0
## Seconds in the arena, not counting the workshop.
var run_seconds := 0.0
var inventory := Inventory.new()
## The question which block to unlock, while it is asked.
var unlock_pick: UnlockPick
## For each enemy killed at its core in this wave, the types still on it then,
## of which the player unlocks one.
var _picks: Array[Array] = []
## The same for the enemy that is being destroyed.
var _left_on_wreck: Array[StringName] = []
var _unlocked_in_run: Array[StringName] = []
## Whether the line on taking parts off first has been shown.
var _told_to_take_parts := false
var _unlock_line: Label
var _unlock_left := 0.0
## Whether the line on what the cannon's shells open has been shown.
var _told_of_shells := false
## A message that waits for the one on the screen to end.
var _next_message := ""
## The types the workshop has shown, or the player began with: others are new.
var _seen_types: Array[StringName] = []
## Above the workshop's own HUD.
var _pick_layer: CanvasLayer
var _pick_cover: Control
## Debris that can be collected.
var salvage: Array[Debris] = []
## Pieces of the same robots that give nothing: they lie there until the workshop.
var _remains: Array[Debris] = []
## The design the run began with, whose lost wheels the workshop offers.
var started_with: RobotDesign
## The workshop while it is open.
var workshop: Workshop
var _message: Label
var _message_left := 0.0
var _crosshair: Crosshair
var _hint: Label
## Enemies of the wave still waiting for a free spot to appear at.
var _pending_enemies := 0
## Those of them that found no room at two looks or more, by their place in the
## wave, first the one that has waited longest.
var _waiting: Array[int] = []
var _waiting_line: Label
var _waiting_marker: WaitingMarker
## Which of the wave the line and the marker are for; -1 for none.
var _marked := -1
## The player's design; it survives the restart that choosing one triggers. A
## path set by a check, or by --design, is used as it is; with none set the
## level's first design is.
static var player_design_path := ""
## The checks of the stages before enemies run the arena without them.
static var enemies_enabled := true
## Whether the enemies of the waves hold their fire: they appear and follow
## the player, and never attack. Set by -- --hold-fire (see DevRunOptions) or
## by a check.
static var enemies_hold_fire := false
static var _command_line_design_read := false
## The tall pillar, the crates and the house exist only in the M1 level; in the
## district the pillar and the house are null and there are no crates.
var pillar: StaticBody3D
var crates: Array[RigidBody3D] = []
var house: Building
var dev_options: DevRunOptions
## The editor and the driven test, in the debug hangar level only; null
## elsewhere. There the player is the copy of the design in the yard.
var debug_hangar: DebugHangar
## True once the player's core is destroyed.
var lost := false
## True once the leader is destroyed.
var won := false
var end_screen: EndScreen
var _leader_label: Label


## R and the design keys, and Enter once the run is over, which also work
## while the game is stopped at the end. The debug hangar has none of them: a
## reload would lose the developer's edits.
class RestartKeys extends Node:
	var arena: Arena

	func _unhandled_input(event: InputEvent) -> void:
		if arena.debug_hangar:
			return
		if event.is_action_pressed(InputActions.RESTART) or (arena.is_over() and event.is_action_pressed(InputActions.CONTINUE)):
			get_viewport().set_input_as_handled()
			arena.restart()
			return
		for i in InputActions.CHOOSE_DESIGN.size():
			if event.is_action_pressed(InputActions.CHOOSE_DESIGN[i]):
				arena.choose_design(i)


func _ready() -> void:
	InputActions.ensure()
	# -- --debug-hangar: this arena is not built, the hangar comes instead.
	if level != "debug_hangar" and DevRunOptions.open_debug_hangar(get_tree()):
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	dev_options = DevRunOptions.from_command_line()
	if dev_options == null and Unlocks.is_for_play(OS.get_cmdline_args(), DisplayServer.get_name() == "headless"):
		Unlocks.keep_in(Unlocks.PATH)
	_build_level()
	if dev_options and dev_options.is_bench() and not layout.bench_wave.is_empty():
		layout.waves = [layout.bench_wave]
	_level_waves = layout.waves
	if not _command_line_design_read:
		_command_line_design_read = true
		var chosen := DevRunOptions.chosen_design()
		# Key N of this level, if it has one.
		if chosen > 0 and chosen <= layout.player_designs.size():
			player_design_path = layout.player_designs[chosen - 1]

	reactor = Reactor.new()
	reactor.name = "Reactor"
	add_child(reactor)
	projectiles = ProjectileSystem.new()
	projectiles.name = "Projectiles"
	projectiles.reactor = reactor
	add_child(projectiles)
	enemy_projectiles = ProjectileSystem.new()
	enemy_projectiles.name = "EnemyProjectiles"
	enemy_projectiles.reactor = reactor
	enemy_projectiles.color = Color(1.0, 0.25, 0.3)
	add_child(enemy_projectiles)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.capture_mouse_on_start = dev_options == null
	effects = ImpactEffects.new()
	effects.name = "Effects"
	effects.camera_rig = camera_rig
	add_child(effects)
	_connect_effects(projectiles)
	_connect_effects(enemy_projectiles)
	for child in get_children():
		var building := child as Building
		if building:
			building.piece_broken.connect(effects.on_piece_broken)
			building.pieces_fell.connect(effects.on_pieces_fell)
			reactor.watch_building(building)

	if level == "debug_hangar":
		debug_hangar = DebugHangar.new(self)
		_spawn_player(debug_hangar.design.duplicate(true), Transform3D(Basis.IDENTITY, layout.player_spawn))
	else:
		var design_path := player_design_path if not player_design_path.is_empty() else layout.player_designs[0]
		started_with = load(design_path)
		_spawn_player(started_with, Transform3D(Basis.IDENTITY, layout.player_spawn))
	add_child(camera_rig)

	enemies_on = enemies_enabled and not layout.waves.is_empty() and (dev_options == null or dev_options.wants_enemies())
	if layout.has_dummy:
		_spawn_dummy(layout.dummy_spawn)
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
	if debug_hangar:
		add_child(debug_hangar)


func _process(delta: float) -> void:
	_message_left -= delta
	if _message_left <= 0.0 and not _next_message.is_empty():
		show_message(_next_message)
		_next_message = ""
	_message.visible = _message_left > 0.0
	_unlock_left -= delta
	_unlock_line.visible = _unlock_left > 0.0 and not is_over()
	if not is_over() and phase != Phase.WORKSHOP:
		run_seconds += delta
	_update_leader_label()
	_show_waiting()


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
		if wave_panel.may_leave():
			open_workshop()


## Starts the arena again, in the level that is running, and runs it if the game
## was stopped after a loss.
func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Restarts the arena with the design of a key of this level (0 for key 1). A
## key the level has no design for does nothing.
func choose_design(index: int) -> void:
	if index < 0 or index >= layout.player_designs.size():
		return
	player_design_path = layout.player_designs[index]
	restart()


## True once the run is won or lost.
func is_over() -> bool:
	return won or lost


## The player's core is gone: the run is lost, unless it was already won.
func _on_player_destroyed() -> void:
	# In the debug hangar a copy destroyed in a test ends nothing: T brings a new one.
	if won or debug_hangar:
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
	_unlock_line.visible = false
	if won:
		var leader_name := String(leader.enemy_type.display_name) if leader else "leader"
		end_screen.show_result(true, "Victory", "The %s is destroyed" % leader_name, _run_lines())
	else:
		end_screen.show_result(false, "Defeat", "Your robot is destroyed" + (" in wave %d" % wave if enemies_on else ""), _run_lines())
	_ask_next_pick()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().create_timer(END_PAUSE_SECONDS).timeout.connect(_stop_at_end)


## What the run came to, for the end screen.
func _run_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if enemies_on:
		lines.append("Waves cleared %d of %d   |   Enemies destroyed %d" % [waves_cleared, run_waves.size(), enemies_destroyed])
		lines.append("Modules collected %d   |   Time in the arena %d:%02d" % [modules_collected, int(run_seconds) / 60, int(run_seconds) % 60])
	if not _unlocked_in_run.is_empty():
		lines.append("Unlocked: %s" % _names_of(_unlocked_in_run))
	return lines


func _stop_at_end() -> void:
	if is_inside_tree() and is_over():
		get_tree().paused = true


## World-space box of the pillar, used by checks.
func get_pillar_aabb() -> AABB:
	return AABB(PILLAR_POSITION + Vector3(-PILLAR_SIZE.x * 0.5, 0.0, -PILLAR_SIZE.z * 0.5), PILLAR_SIZE)


## A spot just in front of the pillar where, facing -Z, the pillar sits right on
## the camera's spring-arm line. Used by checks and captures.
func get_spot_in_front_of_pillar() -> Vector3:
	return PILLAR_POSITION + Vector3(0.0, 0.05, -2.6)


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
	var spot := layout.enemy_behind_view_spot if behind else layout.enemy_view_spot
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


## Moves the player without interpolating from the old position, standing
## still: on wheels too, its car's speeds are 0.
func teleport_player(to: Vector3, facing_yaw: float) -> void:
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.car.forward_speed = 0.0
	player.car.lateral_speed = 0.0
	player.rotation.y = facing_yaw
	player.reset_physics_interpolation()
	camera_rig.look_ahead(facing_yaw)


## The player robot gone at once, and a new one of a design where the
## transform says. The debug hangar builds its copy again this way.
func replace_player(robot_design: RobotDesign, at: Transform3D) -> void:
	if player:
		player.free()
		player = null
	_spawn_player(robot_design, at)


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
	player.rammed.connect(effects.on_rammed)
	player.weapon_fired.connect(effects.on_fired.bind(player))
	_watch_for_salvage(player)
	add_child(player)
	camera_rig.follow(player, at.basis.get_euler().y)
	for enemy in get_enemies():
		enemy.target = player
	if dummy:
		dummy.target = player


## Brings one enemy for each entry of the wave, each at the first free spot near
## where its entry first appears, or near where another does.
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
	wave_panel.start_wave()
	var leader_type := _leader_type(wave)
	if leader_type:
		show_message("Final wave: destroy the %s" % leader_type.display_name)
	else:
		show_message("Wave %d" % wave)
	_tell_of_shells()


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
## loose body climbs it without end (see RobotBody). From its second look
## without room the player is told (_show_waiting).
func _spawn_enemy_when_free(index: int) -> void:
	_pending_enemies += 1
	var spot: Variant = _free_enemy_spot(index)
	var starting_wave := wave
	while spot == null:
		await get_tree().create_timer(SPOT_RETRY_SECONDS).timeout
		if not is_inside_tree() or wave != starting_wave:
			_pending_enemies -= 1
			_waiting.erase(index)
			return
		spot = _free_enemy_spot(index)
		if spot == null and not _waiting.has(index):
			_waiting.append(index)
	_pending_enemies -= 1
	_waiting.erase(index)
	_spawn_enemy(index, spot)


## Names the first enemy waiting for room in a line, and marks on the ground
## the spot it looks at first, as wide as the room it needs; neither with none
## waiting, or once the run is over.
func _show_waiting() -> void:
	var first := _waiting[0] if phase == Phase.FIGHT and not is_over() and not _waiting.is_empty() else -1
	_waiting_line.visible = first >= 0
	if first == _marked:
		return
	_marked = first
	if _waiting_marker:
		_waiting_marker.queue_free()
		_waiting_marker = null
	if first < 0:
		return
	var type: EnemyType = load(wave_types()[first])
	_waiting_line.text = "%s waiting: make room at the marker" % type.display_name
	var room := _room_for(type.design)
	_waiting_marker = WaitingMarker.new(layout.enemy_spawns[first % layout.enemy_spawns.size()] + ENEMY_SPOT_OFFSETS[0],
		Vector2(room.x, room.z))
	add_child(_waiting_marker)


## Opens the workshop where the player's robot stands: the robot as it is now,
## whole again, without the modules it lost.
func open_workshop() -> void:
	if phase != Phase.CLEARED or player == null:
		return
	phase = Phase.WORKSHOP
	var robot_design := DesignRules.design_of(player)
	# On the ground, where wheels stand: without any, its hull lies on it.
	var ground := player.global_position + Vector3.UP * player.get_bounds().position.y
	var at := Transform3D(Basis(Vector3.UP, player.rotation.y), ground)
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
	for debris in _remains:
		if is_instance_valid(debris):
			debris.queue_free()
	_remains.clear()
	workshop = Workshop.new(robot_design, inventory, at)
	workshop.started_with = started_with
	workshop.next_wave = wave + 1
	workshop.new_types = _new_types()
	var next_leader := _leader_type(wave + 1)
	if next_leader:
		workshop.next_leader = next_leader.display_name
	if left_behind > 0:
		workshop.last_message = "%d piece%s of salvage left on the floor %s lost" % [
			left_behind, "" if left_behind == 1 else "s", "was" if left_behind == 1 else "were"]
	workshop.finished.connect(_close_workshop)
	add_child(workshop)
	_ask_next_pick()


## Ends the workshop: the edited robot takes the field and the next wave comes.
func _close_workshop(robot_design: RobotDesign) -> void:
	var at := workshop.place
	workshop.queue_free()
	workshop = null
	_remove_pick()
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
	for control: Control in [_crosshair, threat_indicator, aimed_enemy, prey_mark, _hint, combat_hud]:
		control.visible = shown
	wave_panel.visible = false
	_next_message = ""
	_message_left = 0.0
	_message.visible = false


## Makes a robot's lost pieces salvage. The player's own can be collected again
## as they are; an enemy's give by their state (_settle).
func _watch_for_salvage(robot: RobotBody) -> void:
	var enemy := robot as EnemyRobot
	robot.modules_detached.connect(func(debris: Debris, modules: Array[RobotModule]) -> void:
		if enemy and not is_over():
			_settle(debris, modules, enemy)
		_add_salvage(debris))
	robot.scrap_detached.connect(_add_salvage)


## What blocks that leave an enemy give, by their state
## (docs/scrap-arena/salvage-rule-design.md). Off before its core went, one that
## works is recovered and all are unlocked; still on when its core went, one that
## works leaves scrap, and the player will unlock one type among them all.
func _settle(debris: Debris, modules: Array[RobotModule], enemy: EnemyRobot) -> void:
	var killed_at_core := not enemy.alive and not enemy.is_taken_apart()
	debris.module_types.clear()
	debris.module_levels.clear()
	var ids: Array[StringName] = []
	for module in modules:
		ids.append(module.type.id)
		if not module.works():
			continue
		if killed_at_core:
			debris.scrap += Inventory.field_scrap(module.type, module.cubes.size())
			if not _told_to_take_parts and not Unlocks.part_taken:
				_told_to_take_parts = true
				show_message("Take parts off first to keep them")
		else:
			debris.module_types.append(module.type)
			debris.module_levels.append(module.level)
			Unlocks.take_part()
	if not killed_at_core:
		for id in _unlock(ids, not debris.module_types.is_empty()):
			wave_panel.add_unlocked(id)
		return
	for id in ids:
		if not _left_on_wreck.has(id):
			_left_on_wreck.append(id)


## Unlocks types, and names in one line those that were not yet, with the ones
## it still shows, and where to go if some lie there to be taken. Returns the
## ones that were not.
func _unlock(ids: Array[StringName], to_take := false) -> Array[StringName]:
	var names := PackedStringArray()
	var fresh: Array[StringName] = []
	for id in ids:
		if Unlocks.add(id):
			_unlocked_in_run.append(id)
			fresh.append(id)
			names.append(ModuleCatalog.get_type(id).display_name)
	if names.is_empty():
		return fresh
	to_take = to_take or (_unlock_line.visible and _unlock_line.text.ends_with(TAKE_THEM))
	_unlock_line.text = ("%s, " % _unlock_line.text.trim_suffix(TAKE_THEM) if _unlock_line.visible else "UNLOCKED: ") + ", ".join(names)
	_unlock_line.text += TAKE_THEM if to_take else ""
	_unlock_left = TAKE_THEM_SECONDS if to_take else MESSAGE_SECONDS
	_unlock_line.visible = not is_over()
	return fresh


static func _names_of(ids: Array[StringName]) -> String:
	return ", ".join(ids.map(func(id: StringName) -> String: return ModuleCatalog.get_type(id).display_name))


## Asks for the next block to unlock, in the workshop or on the end screen, if
## an enemy killed at its core left some the player has not got. The last one
## left needs no question.
func _ask_next_pick() -> void:
	while unlock_pick == null and not _picks.is_empty():
		var locked: Array[StringName] = []
		locked.assign(_picks.pop_front().filter(func(id: StringName) -> bool: return not Unlocks.has(id)))
		if locked.size() == 1:
			_unlock(locked)
		elif not locked.is_empty():
			unlock_pick = UnlockPick.new(locked)
			unlock_pick.chosen.connect(_on_unlock_chosen)
	if is_over():
		end_screen.show_lines(_run_lines())
		if unlock_pick:
			end_screen.ask(unlock_pick)
		else:
			end_screen.stop_asking()
	elif unlock_pick:
		_pick_cover = _cover_with(unlock_pick)
		_pick_layer.add_child(_pick_cover)


## How many parts are left to choose: one for each enemy killed at its core that
## still had a type the player has not got.
func picks_left() -> int:
	var locked := {}
	var picks := 0
	for pick in _picks:
		var left := pick.filter(func(id: StringName) -> bool: return not Unlocks.has(id))
		picks += int(not left.is_empty())
		for id: StringName in left:
			locked[id] = true
	return mini(picks, locked.size())


## The types in the inventory that the workshop has not shown yet.
func _new_types() -> Array[StringName]:
	if started_with:
		for entry: Dictionary in started_with.modules:
			_seen_types.append(entry["type"])
	var fresh: Array[StringName] = []
	for entry in inventory.entries():
		if not _seen_types.has(entry["type"]):
			fresh.append(entry["type"])
			_seen_types.append(entry["type"])
	return fresh


## Says once what the shells of a gun taken from an enemy are good for.
func _tell_of_shells() -> void:
	if _told_of_shells or not player.get_weapons().any(func(weapon: RobotModule) -> bool:
			return weapon.type.blast_radius > 0.0 and not started_with.modules.any(func(entry: Dictionary) -> bool:
				return entry["type"] == weapon.type.id)):
		return
	_told_of_shells = true
	_next_message = "Heavy shells explode: they open brick walls"


func _on_unlock_chosen(id: StringName) -> void:
	_remove_pick()
	_unlock([id])
	_ask_next_pick()


func _remove_pick() -> void:
	if unlock_pick:
		unlock_pick.queue_free()
		unlock_pick.visible = false
		unlock_pick.set_process_input(false)
		unlock_pick = null
	if _pick_cover:
		_pick_cover.queue_free()
		_pick_cover.visible = false
		_pick_cover = null


## A dark sheet over the whole screen, which takes the mouse, with something in
## its middle.
static func _cover_with(content: Control) -> Control:
	var cover := ColorRect.new()
	cover.color = Color(0.0, 0.0, 0.0, 0.88)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(center)
	center.add_child(content)
	return cover


## The line that names what has just been unlocked, shown or not.
func unlock_line() -> Label:
	return _unlock_line


func _add_salvage(debris: Debris) -> void:
	if is_over():
		return
	if debris.module_types.is_empty() and debris.scrap <= 0:
		_remains.append(debris)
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
		wave_panel.add_part(debris.module_types[i].id)
		names.append(debris.module_types[i].display_name)
	inventory.scrap += debris.scrap
	wave_panel.add_scrap(debris.scrap)
	if debris.scrap > 0:
		names.append("%d scrap" % debris.scrap)
	show_message("Collected %s" % ", ".join(names))
	debris.queue_free()


## A short message in the middle of the screen.
func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
	_message.visible = true


## Whether a message is on the screen.
func is_saying() -> bool:
	return _message_left > 0.0


## Where the crosshair is on the screen.
func crosshair_at() -> Vector2:
	return _crosshair.get_mark()["position"]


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
	enemy.attacks_enabled = not (enemies_hold_fire or DevRunOptions.hold_fire())
	enemy.position = at
	var to_player := player.global_position - at
	enemy.rotation.y = atan2(-to_player.x, -to_player.z)
	enemy.destroyed.connect(_on_enemy_destroyed.bind(index, enemy))
	enemy.rammed.connect(effects.on_rammed)
	enemy.weapon_fired.connect(effects.on_fired.bind(enemy))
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
		system.reactor = reactor
		add_child(system)
		_connect_effects(system)
		enemy_projectiles_by_type[type.id] = system
	return enemy_projectiles_by_type[type.id]


## The effects show where a projectile system's shots hit and explode.
func _connect_effects(system: ProjectileSystem) -> void:
	system.hit.connect(effects.on_hit)
	system.blasted.connect(effects.on_blasted)


## A destroyed enemy is gone for the wave; once all are, the wave is cleared.
## The leader's end wins the run.
func _on_enemy_destroyed(_index: int, old: EnemyRobot) -> void:
	old.queue_free()
	if not _left_on_wreck.is_empty():
		_picks.append(_left_on_wreck.duplicate())
		_left_on_wreck.clear()
	if is_over():
		return
	enemies_destroyed += 1
	if old.enemy_type.leader:
		_win()
		return
	if phase == Phase.FIGHT and get_enemies().is_empty() and _pending_enemies == 0:
		phase = Phase.CLEARED
		waves_cleared += 1
		wave_panel.refresh()
		wave_panel.visible = true


## The first spot with room for an enemy type: near where it first appears,
## then near where the other types do. Null when every one is taken.
func _free_enemy_spot(index: int) -> Variant:
	var type: EnemyType = load(wave_types()[index])
	var room := _room_for(type.design)
	for i in layout.enemy_spawns.size():
		var spawn: Vector3 = layout.enemy_spawns[(index + i) % layout.enemy_spawns.size()]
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
func _spawn_dummy(at: Vector3) -> void:
	dummy = DummyRobot.new()
	dummy.name = "Dummy"
	dummy.design = load(layout.dummy_design)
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
			if _has_room_for_dummy(layout.dummy_spawn + offset):
				return layout.dummy_spawn + offset
		await get_tree().create_timer(1.0).timeout
	return layout.dummy_spawn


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
	# So do pieces lying on robots, which robots' moves pass (see Layers.ON_ROBOTS).
	query.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES | Layers.ON_ROBOTS
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Builds the sky, the sun and the level, which sets the layout.
func _build_level() -> void:
	if level == "district":
		DistrictLevel.build_environment(self)
		layout = DistrictLevel.build(self)
	elif level == "debug_hangar":
		DebugHangarLevel.build_environment(self)
		layout = DebugHangarLevel.build(self)
	else:
		M1Level.build_environment(self)
		layout = M1Level.build(self)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	aimed_enemy = AimedEnemy.new()
	aimed_enemy.name = "AimedEnemy"
	aimed_enemy.arena = self
	hud.add_child(aimed_enemy)
	_crosshair = Crosshair.new()
	_crosshair.camera_rig = camera_rig
	hud.add_child(_crosshair)
	threat_indicator = ThreatIndicator.new()
	threat_indicator.name = "ThreatIndicator"
	threat_indicator.arena = self
	hud.add_child(threat_indicator)
	_hint = Label.new()
	var keys := PackedStringArray()
	for i in layout.player_designs.size():
		keys.append("%d %s" % [i + 1, layout.design_labels[layout.player_designs[i]]])
	_hint.text = "%s | Mouse aim | Left click fire | Hold right click to look round | %s | R restart | Esc release mouse" % [
		DRIVE_HINTS[player.get_handling()], ", ".join(keys)]
	if debug_hangar:
		_hint.text = "WASD drive | Mouse aim | Left click fire | Hold right click to look round | T back to the editor | Esc release mouse"
	hud.add_child(_hint)
	combat_hud = CombatHud.new()
	combat_hud.name = "CombatHud"
	combat_hud.arena = self
	combat_hud.keys = _hint
	hud.add_child(combat_hud)
	_crosshair.keep_off.append(combat_hud.panel)
	_leader_label = _centred_label(26, Color(1.0, 1.0, 1.0))
	_leader_label.name = "LeaderLabel"
	_leader_label.offset_top = 100.0
	_leader_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_leader_label.visible = false
	hud.add_child(_leader_label)
	prey_mark = PreyMark.new()
	prey_mark.name = "PreyMark"
	prey_mark.arena = self
	hud.add_child(prey_mark)
	wave_panel = WavePanel.new()
	wave_panel.name = "WavePanel"
	wave_panel.arena = self
	hud.add_child(wave_panel)
	_crosshair.keep_off.append(wave_panel)
	_message = _centred_label(LINE_SIZE, Color(1.0, 0.95, 0.75))
	_message.name = "Message"
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_message.visible = false
	hud.add_child(_message)
	_pick_layer = CanvasLayer.new()
	_pick_layer.name = "PickLayer"
	_pick_layer.layer = 2
	add_child(_pick_layer)
	_unlock_line = _centred_label(LINE_SIZE, SalvageMarker.MODULE_COLOR)
	_unlock_line.name = "UnlockLine"
	_unlock_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_unlock_line.visible = false
	_pick_layer.add_child(_unlock_line)
	_waiting_line = _centred_label(24, WaitingMarker.COLOR)
	_waiting_line.name = "WaitingLine"
	_waiting_line.offset_top = 150.0
	_waiting_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_waiting_line.visible = false
	hud.add_child(_waiting_line)
	end_screen = EndScreen.new()
	end_screen.show_design_keys(keys)
	end_screen.restart_requested.connect(restart)
	hud.add_child(end_screen)
	get_viewport().size_changed.connect(_fit_lines)
	_fit_lines()


## The two lines at the bottom grow with the window, and stand above the panel of
## the fight's HUD, which does too.
func _fit_lines() -> void:
	var scale_by := get_viewport().get_visible_rect().size.y / CombatHud.BASE_HEIGHT
	_unlock_line.offset_bottom = -UNLOCK_LINE_BOTTOM * scale_by
	_message.offset_bottom = _unlock_line.offset_bottom - MESSAGE_ABOVE_IT * scale_by
	for line: Label in [_message, _unlock_line]:
		line.add_theme_font_size_override("font_size", maxi(1, roundi(LINE_SIZE * scale_by)))


## The line that says an enemy is waiting for room to appear, shown or not.
func waiting_line() -> Label:
	return _waiting_line


## Whether the leader's line is on the screen.
func is_leader_shown() -> bool:
	return leader != null and is_instance_valid(leader) and leader.alive and phase == Phase.FIGHT


## The leader's name, core and weapons at the top of the screen while it fights.
func _update_leader_label() -> void:
	_leader_label.visible = is_leader_shown()
	if _leader_label.visible:
		_leader_label.text = AimedEnemy.text_of(leader)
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
