extends SceneTree

## Stage 6 checks: a complete run. Wave 1, the workshop, then a final wave led
## by the Warlord, a larger enemy. Destroying it wins the run, losing the core
## loses it, and an end screen offers a restart. Run headless from the game
## folder:
##   godot --headless --path . -s res://tests/test_stage6.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const WARLORD_DESIGN := "res://tests/fixtures/prototypes/robots/warlord.tres"
const WARLORD_TYPE := "res://tests/fixtures/prototypes/enemies/warlord.tres"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = true
	BonusRules.enabled = true
	_check_the_warlord_design()
	_check_the_run_waves()
	await _check_a_robot_is_not_carried_by_one_it_stands_on()
	await _check_the_warlord_fires_all_its_weapons_at_its_range()
	await _check_a_won_run()
	await _check_a_lost_run()

	print("stage 6: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_warlord_design() -> void:
	var design: RobotDesign = load(WARLORD_DESIGN)
	var warlord := _robot(design, Vector3(0.0, 40.0, 60.0))
	_expect(warlord.get_modules().size() == design.modules.size() and warlord.get_core() != null
		and warlord.get_core().type.id == &"heavy_core",
		"the Warlord builds all %d modules around a heavy core" % design.modules.size())
	var size := warlord.get_bounds().size
	var larger := true
	var others := PackedStringArray()
	for path: String in M1Level.WAVE_1:
		var type: EnemyType = load(path)
		var other := _robot(type.design, Vector3(30.0, 40.0, 60.0))
		var other_size := other.get_bounds().size
		larger = larger and size.x * size.y * size.z > other_size.x * other_size.y * other_size.z \
			and warlord.get_modules().size() > other.get_modules().size() \
			and warlord.core_max_health() > 2.0 * other.core_max_health()
		others.append("%s %.0f m3, %d modules, core %.0f" % [type.display_name, other_size.x * other_size.y * other_size.z,
			other.get_modules().size(), other.core_max_health()])
		other.free()
	_expect(larger, "it is larger than every enemy of wave 1, with more modules and a core more than twice as strong: %.0f m3, %d modules, core %.0f (%s)" % [
		size.x * size.y * size.z, warlord.get_modules().size(), warlord.core_max_health(), ", ".join(others)])
	_expect(warlord.get_weapons().size() == 3, "it carries three weapons: %s" % [_ids(warlord.get_weapons())])
	var names := {}
	for module in warlord.get_modules():
		for bonus_name in BonusRules.names(module):
			names[bonus_name] = names.get(bonus_name, 0) + 1
	_expect(warlord.get_core().has_bonus(RobotModule.SHIELDED) and names.get("paired", 0) == 2 and names.get("fire control", 0) == 3,
		"the armour plate under its hip shields the core, its cannons are paired, and all three weapons are under fire control: %s" % [names])
	_expect(warlord.get_mobility() < 1.0, "its weight slows it: mobility %.2f" % warlord.get_mobility())
	warlord.free()
	var type: EnemyType = load(WARLORD_TYPE)
	_expect(type.leader and type.design == design, "the Warlord enemy is a leader")


func _check_the_run_waves() -> void:
	var leaders := func(wave: Array) -> int:
		return wave.filter(func(path: String) -> bool: return (load(path) as EnemyType).leader).size()
	_expect(Arena.run_waves == [M1Level.WAVE_1, M1Level.FINAL_WAVE], "a run is wave 1, then the final wave")
	_expect(leaders.call(M1Level.WAVE_1) == 0 and leaders.call(M1Level.FINAL_WAVE) == 1
		and M1Level.FINAL_WAVE.has(WARLORD_TYPE),
		"only the final wave has a leader, the Warlord: %s" % [M1Level.FINAL_WAVE])


## Before, a robot that appeared where the player had just been teleported
## from stood on the player's body for a frame and was flung with it.
func _check_a_robot_is_not_carried_by_one_it_stands_on() -> void:
	var arena := await _arena()
	arena.keep_only_enemy(&"gunner").free()
	arena.teleport_player(Arena.ENEMY_VIEW_SPOT, 0.0)
	var robot := EnemyRobot.new()
	robot.enemy_type = load(WARLORD_TYPE)
	robot.design = robot.enemy_type.design
	robot.attacks_enabled = false
	robot.position = Vector3(2.8, 0.05, -0.7)
	robot.rotation.y = 2.97
	arena.add_child(robot)
	await _physics_frames(30)
	var moved := Vector2(robot.global_position.x - 2.8, robot.global_position.z + 0.7).length()
	_expect(moved < 1.0,
		"a robot that appears where the player was is not carried away with it (moved %.1f m)" % moved)
	arena.free()


func _check_the_warlord_fires_all_its_weapons_at_its_range() -> void:
	var arena := await _arena()
	await _jump_to_final_wave(arena)
	var warlord := arena.keep_only_enemy(&"warlord")
	warlord.attacks_enabled = true
	arena.stage_enemy(warlord)
	var waited := 0
	while not warlord.is_telegraphing() and waited < 600:
		await _physics_frames(1)
		waited += 1
	var distance := warlord.global_position.distance_to(arena.player.global_position)
	_expect(warlord.is_telegraphing() and warlord.attack_weapons().size() == 3,
		"at its range (%.0f m) the Warlord's telegraph names all three of its weapons (%d)" % [distance, warlord.attack_weapons().size()])
	arena.free()


func _check_a_won_run() -> void:
	var arena := await _arena()
	current_scene = arena
	_expect(arena.wave == 1 and arena.wave_types() == M1Level.WAVE_1 and arena.leader == null and not arena._leader_label.visible
		and arena._message.text == "Wave 1",
		"the run starts with wave 1, with no leader: %s" % arena._message.text)
	for enemy in arena.get_enemies():
		enemy.destroy_module(enemy.get_core())
	await _physics_frames(2)
	_expect(arena.phase == Arena.Phase.CLEARED and arena.waves_cleared == 1 and arena.enemies_destroyed == 3,
		"destroying wave 1 clears it")
	# The second time leaves the salvage on the floor.
	_press(InputActions.CONTINUE)
	_press(InputActions.CONTINUE)
	await _physics_frames(2)
	var heading := arena.workshop._panel.text.get_slice("\n", 0) if arena.workshop else ""
	_expect(heading.contains("final wave") and heading.contains("Warlord"),
		"the workshop says the final wave comes next, led by the Warlord: %s" % heading)
	# Each of the three killed at its core lets the player unlock a block first.
	while arena.unlock_pick:
		_press(InputActions.CHOOSE_DESIGN[0])
		await _physics_frames(1)
	_press(InputActions.CONTINUE)
	await _physics_frames(10)
	var types := arena.get_enemies().map(func(enemy: EnemyRobot) -> StringName: return enemy.enemy_type.id)
	# Sorted as String: StringName ordering is not alphabetical.
	types.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var leader := arena.leader
	_expect(arena.phase == Arena.Phase.FIGHT and arena.wave == 2 and arena.is_final_wave() and types == [&"gunner", &"warlord"]
		and leader != null and leader.enemy_type.id == &"warlord" and leader.target == arena.player,
		"Enter starts the final wave: the Warlord and a gunner, after the player (%s)" % [types])
	await _physics_frames(1)
	_expect(arena._message.text == "Final wave: destroy the Warlord" and arena._leader_label.visible
		and arena._leader_label.text.begins_with("WARLORD") and arena.combat_hud.wave.text.begins_with("Final wave"),
		"the screen names the leader to destroy and shows its core: %s" % arena._leader_label.text)

	var gunner: EnemyRobot = arena.get_enemies().filter(func(enemy: EnemyRobot) -> bool: return enemy != leader)[0]
	gunner.destroy_module(gunner.get_core())
	await _physics_frames(2)
	_expect(not arena.is_over() and arena.phase == Arena.Phase.FIGHT and not arena.wave_panel.visible and arena.salvage.size() > 0,
		"destroying the gunner neither wins nor clears the wave; its salvage lies on the floor")
	var markers_before := _markers(arena)
	var core_before := leader.core_health()
	leader.destroy_module(leader.find_module_at(Vector3i(-1, 10, -1)))
	await _physics_frames(1)
	_expect(not arena.is_over() and leader.alive and leader.core_health() == core_before,
		"losing its torso does not end the Warlord")
	leader.destroy_module(leader.get_core())
	await _physics_frames(2)
	var screen := arena.end_screen
	_expect(arena.won and not arena.lost and arena.phase == Arena.Phase.OVER and screen.visible and screen.won
		and screen.title.text == "Victory" and screen.reason.text == "The Warlord is destroyed",
		"destroying the Warlord's core wins the run: %s / %s" % [screen.title.text, screen.reason.text])
	_expect(screen.summary.text.contains("Waves cleared 2 of 2") and screen.summary.text.contains("Enemies destroyed 5"),
		"the end screen sums up the run: %s" % screen.summary.text.replace("\n", " | "))
	_expect(not arena._crosshair.visible and not arena.combat_hud.visible and not arena.threat_indicator.visible
		and not arena._leader_label.visible and not arena._message.visible,
		"the fight's HUD is hidden behind it")
	_expect(markers_before > 0 and _markers(arena) == 0, "the salvage markers are gone (%d before)" % markers_before)
	var salvage_count := arena.salvage.size()
	var destroyed := arena.enemies_destroyed
	_expect(arena.get_enemies().all(func(enemy: EnemyRobot) -> bool: return enemy.target == null), "the enemies left stop fighting")
	await _physics_frames(60)
	var running_after_one_second := not paused
	await _physics_frames(80)
	_expect(running_after_one_second and paused, "the pieces fall for %.0f s, then the game stops" % Arena.END_PAUSE_SECONDS)
	_expect(arena.salvage.size() == salvage_count and arena.enemies_destroyed == destroyed,
		"nothing more is counted or collected once the run is over")
	while arena.unlock_pick:
		_press(InputActions.CHOOSE_DESIGN[0])
		await process_frame
	_press(InputActions.CONTINUE)
	await _physics_frames(5)
	var fresh := current_scene as Arena
	_expect(not paused and fresh != null and fresh != arena and fresh.wave == 1 and fresh.phase == Arena.Phase.FIGHT
		and not fresh.is_over() and not fresh.end_screen.visible and fresh.workshop == null and fresh.player.alive,
		"Enter on the end screen starts a new run at wave 1, not a workshop")
	paused = false
	if is_instance_valid(fresh):
		current_scene = null
		fresh.free()
	await _physics_frames(1)


func _check_a_lost_run() -> void:
	var arena := await _arena()
	current_scene = arena
	await _jump_to_final_wave(arena)
	arena.player.destroy_module(arena.player.get_core())
	await _physics_frames(2)
	var screen := arena.end_screen
	_expect(arena.lost and not arena.won and screen.visible and not screen.won and screen.title.text == "Defeat"
		and screen.reason.text == "Your robot is destroyed in wave 2" and screen.summary.text.contains("Waves cleared 0 of 2"),
		"losing the core in the final wave loses the run: %s / %s / %s" % [screen.title.text, screen.reason.text,
			screen.summary.text.replace("\n", " | ")])
	var leader := arena.leader
	leader.destroy_module(leader.get_core())
	await _physics_frames(2)
	_expect(arena.lost and not arena.won and screen.title.text == "Defeat", "destroying the Warlord after that does not win")
	await _physics_frames(int(Arena.END_PAUSE_SECONDS * 60.0) + 10)
	_expect(paused and screen.restart_button.visible and screen.restart_button.text == "Play again"
		and screen.hint.text.contains("Enter or R"),
		"the stopped game offers Play again: %s" % screen.hint.text)
	screen.restart_button.pressed.emit()
	await _physics_frames(5)
	var fresh := current_scene as Arena
	_expect(not paused and fresh != null and fresh != arena and fresh.wave == 1 and not fresh.is_over() and fresh.player.alive,
		"the Play again button starts a new run at wave 1")
	paused = false
	if is_instance_valid(fresh):
		current_scene = null
		fresh.free()
	await _physics_frames(1)


func _arena() -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	for enemy in arena.enemies:
		enemy.attacks_enabled = false
	await _physics_frames(10)
	for enemy in arena.get_enemies():
		enemy.attacks_enabled = false
	return arena


## Brings the final wave in place of wave 1 and waits until all of it stands
## in the arena: an enemy waits for its spot while the freed ones still hold it.
func _jump_to_final_wave(arena: Arena) -> void:
	arena.jump_to_wave(Arena.run_waves.size())
	for i in 180:
		await _physics_frames(1)
		if arena.leader and arena.get_enemies().size() == M1Level.FINAL_WAVE.size():
			break
	for enemy in arena.get_enemies():
		enemy.attacks_enabled = false


func _robot(design: RobotDesign, at: Vector3) -> RobotBody:
	var robot := RobotBody.new()
	robot.design = design
	robot.position = at
	root.add_child(robot)
	return robot


static func _markers(arena: Arena) -> int:
	return arena.get_children().filter(func(child: Node) -> bool:
		return child is SalvageMarker and not child.is_queued_for_deletion()).size()


static func _ids(modules: Array[RobotModule]) -> Array[String]:
	var ids: Array[String] = []
	for module in modules:
		ids.append(String(module.type.id))
	return ids


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
