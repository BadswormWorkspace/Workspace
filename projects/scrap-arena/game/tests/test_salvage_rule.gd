extends SceneTree

## What an enemy's blocks give by their state, what a core kill leaves, and the
## block it lets the player unlock (issue #320,
## docs/scrap-arena/salvage-rule-design.md). Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_salvage_rule.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const TANK := "res://data/enemies/siege_tank.tres"
const LEADER := "res://data/enemies/tank_leader.tres"
const KEPT := "user://test_salvage_rule.cfg"
## Far from the player, so nothing is collected by itself.
const FAR := Vector3(0.0, 0.05, -12.0)
const SEVEN: Array[StringName] = [&"engine_deck", &"glacis", &"heavy_cannon", &"hull", &"track", &"turret", &"turret_ring"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	BonusRules.enabled = false
	_check_what_a_block_leaves_in_the_field()
	_check_every_block_says_what_it_is_for()
	await _check_a_tank_killed_at_its_core()
	await _check_the_ring_first()
	await _check_a_stopped_block_only_unlocks()
	await _check_what_falls_with_a_broken_cannon()
	await _check_a_cut_track()
	await _check_a_blast_follows_the_same_rule()
	await _check_a_tank_taken_apart()
	await _check_the_players_own_blocks()
	await _check_the_leaders_turret()
	await _check_a_type_unlocks_once()
	await _check_two_cores_two_picks()
	await _check_the_last_one_picks_itself()
	await _check_the_pick_after_a_defeat()
	await _check_the_pick_after_a_victory()
	_check_unlocks_are_kept_in_a_file()
	Unlocks.keep_in("")
	Unlocks.forget()
	Arena.run_waves = []
	Arena.player_design_path = ""
	Arena.enemies_hold_fire = false
	print("salvage rule: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The design's table: half a scrap for each cube standing, at most half of what
## the block is worth.
func _check_what_a_block_leaves_in_the_field() -> void:
	var most := {&"hull": 28, &"turret": 16, &"track": 12, &"engine_deck": 6, &"glacis": 4, &"turret_ring": 3, &"heavy_cannon": 3}
	var found := {}
	for id: StringName in most:
		found[id] = Inventory.field_scrap(ModuleCatalog.get_type(id), ModuleCatalog.get_type(id).cubes.size())
	_expect(found == most, "a whole block left in the field gives half of what it is worth: %s" % found)
	var ring := ModuleCatalog.get_type(&"turret_ring")
	var track := ModuleCatalog.get_type(&"track")
	_expect(Inventory.field_scrap(ring, 2) == 1 and Inventory.field_scrap(ring, 1) == 0 and Inventory.field_scrap(track, 44) == 12,
		"fewer cubes give half a scrap each, rounded down, never over the half: ring of 2 cubes %d, of 1 %d, track of 44 %d" % [
			Inventory.field_scrap(ring, 2), Inventory.field_scrap(ring, 1), Inventory.field_scrap(track, 44)])
	_expect(Inventory.field_scrap(ModuleCatalog.get_type(&"core"), 8) == 0, "a core leaves nothing")


func _check_every_block_says_what_it_is_for() -> void:
	var silent := PackedStringArray()
	for type: ModuleType in ModuleCatalog.all_types():
		if not type.is_core() and type.purpose.is_empty():
			silent.append(type.id)
	_expect(silent.is_empty(), "every block but the core says what it is for (silent: %s)" % ", ".join(silent))


func _check_a_tank_killed_at_its_core() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	tank.destroy_module(tank.get_core())
	await _physics_frames(2)
	_expect(_types(arena).is_empty() and _scrap(arena) == 84,
		"a whole tank killed at its core leaves no block to collect and 84 scrap (%s, %d)" % [_types(arena), _scrap(arena)])
	_expect(Unlocks.all().is_empty(), "nothing is unlocked before the pick: %s" % [Unlocks.all()])
	_expect(arena._message.visible and arena._message.text == "Take parts off first to keep them",
		"the kill says how to keep the parts: %s" % arena._message.text)
	arena.open_workshop()
	await _physics_frames(2)
	var pick := arena.unlock_pick
	_expect(pick != null and pick.is_visible_in_tree() and _sorted(pick.choices) == SEVEN,
		"the workshop asks first which of its seven types to unlock: %s" % [_sorted(pick.choices) if pick else []])
	if pick == null:
		arena.free()
		return
	_expect(pick.title.text == "Choose one to unlock" and _says_all(pick), "each choice has its picture, its name and what it is for")
	_expect(root.get_visible_rect().encloses(pick.get_global_rect()), "the choices fit a 1280 by 720 screen: %s" % pick.get_global_rect())
	# Enter and R wait for the choice; a number key makes it.
	var wave := arena.wave
	_press(InputActions.CONTINUE)
	_press(InputActions.RESTART)
	await _physics_frames(2)
	_expect(arena.is_inside_tree() and arena.workshop != null and arena.wave == wave and arena.unlock_pick == pick,
		"Enter and R do nothing before the choice")
	var second := pick.choices[1]
	_press(InputActions.CHOOSE_DESIGN[1])
	await _physics_frames(2)
	_expect(Unlocks.all() == [second] and arena.unlock_pick == null and arena.workshop != null,
		"key 2 unlocks the second and the workshop goes on: %s" % [Unlocks.all()])
	_expect(arena.unlock_line().visible and arena.unlock_line().text == "UNLOCKED: %s" % ModuleCatalog.get_type(second).display_name,
		"and a line says so: %s" % arena.unlock_line().text)
	_press(InputActions.CONTINUE)
	await _physics_frames(2)
	_expect(arena.workshop == null and arena.wave == wave + 1, "then Enter brings the next wave")
	arena.free()


func _check_the_ring_first() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	tank.destroy_module(_module(tank, &"turret_ring"))
	_expect(_types(arena) == [&"heavy_cannon", &"turret"] and _sorted(Unlocks.all()) == [&"heavy_cannon", &"turret"],
		"with the ring gone first, turret and cannon can be collected and are unlocked at once (%s, %s)" % [_types(arena), _sorted(Unlocks.all())])
	var line := arena.unlock_line()
	_expect(line.visible and line.text.begins_with("UNLOCKED: ") and line.text.contains("Turret") and line.text.contains("Heavy cannon"),
		"one line names both: %s" % line.text)
	tank.destroy_module(tank.get_core())
	await _physics_frames(2)
	_expect(_scrap(arena) <= 63 and _scrap(arena) >= 62 and _types(arena) == [&"heavy_cannon", &"turret"],
		"then the core: at most 63 scrap in all (%d)" % _scrap(arena))
	var green := 0
	var yellow := 0
	for marker in arena.get_children():
		if marker is SalvageMarker:
			if (marker as SalvageMarker).debris.module_types.is_empty():
				yellow += 1
			else:
				green += 1
	_expect(green == 1 and yellow >= 1, "a green diamond on the turret and its cannon, yellow on the scrap (%d, %d)" % [green, yellow])
	for piece: Debris in arena.salvage.duplicate():
		arena._collect(piece)
	_expect(arena.inventory.count(&"turret") == 1 and arena.inventory.count(&"heavy_cannon") == 1 and arena.inventory.scrap >= 62,
		"collected, they are in the inventory: %s" % arena.inventory.summary())
	arena.open_workshop()
	var left: Array[StringName] = [&"engine_deck", &"glacis", &"hull", &"track"]
	_expect(arena.unlock_pick != null and _sorted(arena.unlock_pick.choices) == left,
		"one pick among the types left on the wreck: %s" % [_sorted(arena.unlock_pick.choices) if arena.unlock_pick else []])
	arena.free()


## A turret below 60% of its cubes that comes off.
func _check_a_stopped_block_only_unlocks() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	tank.destroy_module(_module(tank, &"heavy_cannon"))
	var turret := _module(tank, &"turret")
	_stop(tank, turret)
	var pieces := arena.salvage.size()
	tank.destroy_module(_module(tank, &"turret_ring"))
	var new_modules := _types(arena)
	_expect(turret.state() == RobotModule.State.DAMAGED and not tank.get_modules().has(turret) and new_modules.is_empty()
		and Unlocks.all() == [&"turret"] and arena.salvage.size() <= pieces + 1,
		"a stopped turret that comes off gives nothing to collect and unlocks (%s, %s)" % [new_modules, Unlocks.all()])
	# A stopped block still on the wreck leaves no scrap and can be picked.
	var deck := _module(tank, &"engine_deck")
	_stop(tank, deck)
	var before := _scrap(arena)
	tank.destroy_module(tank.get_core())
	_expect(_scrap(arena) - before == 28 + 12 + 12 + 4, "a stopped block on the wreck leaves no scrap (%d)" % (_scrap(arena) - before))
	await _physics_frames(2)
	arena.open_workshop()
	_expect(arena.unlock_pick != null and arena.unlock_pick.choices.has(&"engine_deck"), "but it can be picked")
	await _physics_frames(2)
	var lying := arena.get_children().filter(func(node: Node) -> bool: return node is Debris).size()
	_expect(lying == 0, "the workshop clears the floor of what gives nothing too, or it would be in the next wave's way (%d left)" % lying)
	arena.free()


func _check_what_falls_with_a_broken_cannon() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	_stop(tank, _module(tank, &"heavy_cannon"))
	tank.destroy_module(_module(tank, &"turret_ring"))
	_expect(_types(arena) == [&"turret"] and _sorted(Unlocks.all()) == [&"heavy_cannon", &"turret"],
		"a turret that falls with a stopped cannon gives the turret and only unlocks the cannon (%s, %s)" % [_types(arena), _sorted(Unlocks.all())])
	arena.free()


func _check_a_cut_track() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	_cut(tank, _module(tank, &"track"))
	_expect(_scrap(arena) == 12 and _types(arena).is_empty() and Unlocks.all().is_empty(),
		"a track cut by one slice leaves 12 scrap and unlocks nothing (%d, %s)" % [_scrap(arena), Unlocks.all()])
	arena.free()


## Shells that explode on the ring until something comes off: each block that came off gives
## what its own state says, as with any other damage.
func _check_a_blast_follows_the_same_rule() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	var ring := _module(tank, &"turret_ring")
	var kept: Array[StringName] = []
	var opened: Array[StringName] = []
	var came_off := [0]
	tank.modules_detached.connect(func(_debris: Debris, modules: Array[RobotModule]) -> void:
		if not tank.alive:
			return
		for module in modules:
			came_off[0] += 1
			if module.works():
				kept.append(module.type.id)
			if not opened.has(module.type.id):
				opened.append(module.type.id))
	var blast := Reaction.new()
	blast.blast_radius = 1.6
	blast.blast_damage = 60.0
	for i in 60:
		if came_off[0] > 0 or not tank.alive or ring.cubes.is_empty():
			break
		arena.reactor.blast_at(tank.to_global(RobotModule.cell_center(ring.cubes[0].cell)), blast, tank, tank.global_basis.z)
		await physics_frame
	_expect(came_off[0] > 0 and tank.alive and _types(arena) == _sorted(kept) and _sorted(Unlocks.all()) == _sorted(opened),
		"a blast that takes blocks off follows their state too: %d came off, %s to collect, %s unlocked" % [came_off[0], _types(arena), _sorted(Unlocks.all())])
	arena.free()


## Without weapons and mobility it is defeated: its core was never destroyed, so
## what still works can be collected.
func _check_a_tank_taken_apart() -> void:
	var arena := await _arena([TANK])
	var tank := _tank(arena)
	tank.destroy_module(_module(tank, &"heavy_cannon"))
	for i in 2:
		_cut(tank, _module(tank, &"track"))
	await _physics_frames(2)
	var whole: Array[StringName] = [&"engine_deck", &"glacis", &"hull", &"turret", &"turret_ring"]
	_expect(arena.phase == Arena.Phase.CLEARED and _types(arena) == whole and _sorted(Unlocks.all()) == whole,
		"a tank that can neither shoot nor move gives every block that works, unlocked (%s)" % [_types(arena)])
	arena.open_workshop()
	_expect(arena.unlock_pick == null, "and no pick: its core was not destroyed")
	arena.free()


func _check_the_players_own_blocks() -> void:
	var arena := await _arena([TANK], "tank")
	arena.set_physics_process(false)
	var player := arena.player
	_stop(player, _module(player, &"turret"))
	player.destroy_module(_module(player, &"turret_ring"))
	_expect(_types(arena) == [&"heavy_cannon", &"turret"] and Unlocks.all().is_empty(),
		"the player's own blocks, stopped ones too, can be collected again and unlock nothing (%s, %s)" % [_types(arena), Unlocks.all()])
	arena.free()


func _check_the_leaders_turret() -> void:
	var arena := await _arena([LEADER, TANK])
	var leader := arena.leader
	_put_far(leader)
	leader.destroy_module(_module(leader, &"turret_ring"))
	for piece: Debris in arena.salvage.duplicate():
		arena._collect(piece)
	_expect(arena.inventory.count(&"turret", 3) == 1 and Unlocks.has(&"turret"),
		"the leader's turret is recovered at level 3, and unlocked as a type: %s" % arena.inventory.summary())
	arena.free()


func _check_a_type_unlocks_once() -> void:
	var arena := await _arena([TANK, TANK])
	for enemy in arena.get_enemies():
		_put_far(enemy)
	var first := arena.get_enemies()[0]
	var second := arena.get_enemies()[1]
	first.destroy_module(_module(first, &"turret_ring"))
	arena.unlock_line().visible = false
	await _physics_frames(int(Arena.TAKE_THEM_SECONDS * 60.0) + 5)
	second.destroy_module(_module(second, &"turret_ring"))
	await process_frame
	_expect(not arena.unlock_line().visible and Unlocks.all().size() == 2, "the same types again say nothing and change nothing")
	arena.free()


func _check_two_cores_two_picks() -> void:
	var arena := await _arena([TANK, TANK])
	var told := 0
	for enemy in arena.get_enemies():
		_put_far(enemy)
		arena._message.text = ""
		enemy.destroy_module(enemy.get_core())
		told += int(arena._message.text == "Take parts off first to keep them")
	await _physics_frames(2)
	_expect(told == 1, "the line on keeping the parts comes once a run (%d)" % told)
	arena.open_workshop()
	await _physics_frames(1)
	var first := arena.unlock_pick
	if first == null:
		_expect(false, "two cores killed ask for a pick")
		arena.free()
		return
	first.choose(0)
	await _physics_frames(1)
	var second := arena.unlock_pick
	_expect(second != null and second != first and second.choices.size() == 6 and not second.choices.has(Unlocks.all()[0]),
		"two cores killed in a wave give two picks, the second without the first's type")
	if second:
		second.choose(0)
		await _physics_frames(1)
	_expect(arena.unlock_pick == null and Unlocks.all().size() == 2, "and then no more")
	arena.free()


func _check_the_last_one_picks_itself() -> void:
	for left in 2:
		var arena := await _arena([TANK])
		for id in SEVEN.slice(left):
			Unlocks.add(id)
		var tank := _tank(arena)
		tank.destroy_module(tank.get_core())
		await _physics_frames(2)
		arena.open_workshop()
		await _physics_frames(1)
		var line := arena.unlock_line()
		if left == 1:
			_expect(arena.unlock_pick == null and Unlocks.has(SEVEN[0]) and line.visible and line.text == "UNLOCKED: Engine deck",
				"with one type left the game picks it and says so: %s" % line.text)
		else:
			_expect(arena.unlock_pick == null and not line.visible, "with none left it says nothing")
		arena.free()


func _check_the_pick_after_a_defeat() -> void:
	var arena := await _arena([TANK, TANK])
	current_scene = arena
	var tank := arena.get_enemies()[0]
	_put_far(tank)
	tank.destroy_module(tank.get_core())
	arena.player.destroy_module(arena.player.get_core())
	await _physics_frames(int(Arena.END_PAUSE_SECONDS * 60.0) + 10)
	var pick := arena.unlock_pick
	_expect(arena.lost and paused and pick != null and pick.is_visible_in_tree() and not arena.end_screen.restart_button.visible,
		"a run lost after a core kill asks on the end screen, before playing again")
	if pick == null:
		paused = false
		arena.free()
		return
	_press(InputActions.CONTINUE)
	await process_frame
	_expect(current_scene == arena and arena.unlock_pick == pick, "Enter waits for the choice there too")
	var chosen := pick.choices[0]
	_press(InputActions.CHOOSE_DESIGN[0])
	await process_frame
	await process_frame
	_expect(current_scene == arena and arena.unlock_pick == null and arena.end_screen.restart_button.visible
		and arena.end_screen.summary.text.contains("Unlocked: %s" % ModuleCatalog.get_type(chosen).display_name),
		"key 1 chooses, and the screen lists what the run unlocked: %s" % arena.end_screen.summary.text.replace("\n", " / "))
	_press(InputActions.CONTINUE)
	for i in 5:
		await process_frame
	_expect(current_scene != arena and Unlocks.has(chosen), "then Enter starts a new run, which has the type")
	paused = false
	if current_scene:
		current_scene.free()
	await process_frame


func _check_the_pick_after_a_victory() -> void:
	var arena := await _arena([LEADER])
	_put_far(arena.leader)
	arena.leader.destroy_module(arena.leader.get_core())
	await _physics_frames(2)
	_expect(arena.won and arena.unlock_pick != null and arena.end_screen.is_ancestor_of(arena.unlock_pick)
		and root.get_visible_rect().encloses(arena.unlock_pick.get_global_rect()),
		"the leader killed at its core: the end screen asks, and it fits the screen")
	arena.free()


func _check_unlocks_are_kept_in_a_file() -> void:
	DirAccess.remove_absolute(KEPT)
	Unlocks.forget()
	Unlocks.keep_in(KEPT)
	var news := [Unlocks.add(&"turret"), Unlocks.add(&"turret"), Unlocks.add(&"hull")]
	Unlocks.keep_in("")
	Unlocks.forget()
	var emptied := Unlocks.all().is_empty()
	Unlocks.keep_in(KEPT)
	_expect(news == [true, false, true] and emptied and _sorted(Unlocks.all()) == [&"hull", &"turret"],
		"what is unlocked is there when the game starts again: %s" % [Unlocks.all()])
	# A type the game does not have, and a file that is not one of ours.
	var file := ConfigFile.new()
	file.set_value(Unlocks.SECTION, Unlocks.KEY, ["turret", "core", "no_such_block", 7])
	file.save(KEPT)
	Unlocks.forget()
	Unlocks.keep_in(KEPT)
	_expect(Unlocks.all() == [&"turret"], "the file's unknown types, and the core, are left out: %s" % [Unlocks.all()])
	Unlocks.keep_in("")
	DirAccess.remove_absolute(KEPT)
	var play := PackedStringArray(["--path", "."])
	_expect(Unlocks.is_for_play(play, false) and not Unlocks.is_for_play(play, true)
		and not Unlocks.is_for_play(PackedStringArray(["-s", "a.gd"]), false),
		"only a game being played keeps them: no check and no bench")


## A new arena whose first wave is the one given and a leader follows, with
## nothing unlocked.
func _arena(wave: Array[String], design := "vehicle") -> Arena:
	Unlocks.forget()
	var last: Array[String] = [LEADER]
	Arena.run_waves = [wave, last]
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	while arena.get_enemies().size() < wave.size():
		await physics_frame
	return arena


func _tank(arena: Arena) -> EnemyRobot:
	var tank := arena.get_enemies()[0]
	_put_far(tank)
	return tank


func _put_far(enemy: EnemyRobot) -> void:
	enemy.global_position = FAR + Vector3(12.0 * (enemy.get_index() % 2), 0.0, 0.0)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


func _module(robot: RobotBody, id: StringName) -> RobotModule:
	for module in robot.get_modules():
		if module.type.id == id:
			return module
	return null


## Takes cubes off a block, the last first, until it has stopped.
func _stop(robot: RobotBody, module: RobotModule) -> void:
	while module.works():
		robot.damage_cube(module, module.cubes[-1], 10000.0)


## Takes the cubes of a track's first slice off.
func _cut(robot: RobotBody, track: RobotModule) -> void:
	var slice := track.cubes[0].offset.z
	for cube in track.cubes.duplicate():
		if cube.offset.z == slice:
			robot.damage_cube(track, cube, 10000.0)


## The blocks that can be collected, sorted.
func _types(arena: Arena) -> Array[StringName]:
	var types: Array[StringName] = []
	for debris in arena.salvage:
		for type in debris.module_types:
			types.append(type.id)
	return _sorted(types)


func _scrap(arena: Arena) -> int:
	var total := 0
	for debris in arena.salvage:
		total += debris.scrap
	return total


func _sorted(types: Array[StringName]) -> Array[StringName]:
	var names: Array[String] = []
	for type in types:
		names.append(String(type))
	names.sort()
	var result: Array[StringName] = []
	for id in names:
		result.append(StringName(id))
	return result


## Whether every choice has a picture and shows its type's name and purpose.
func _says_all(pick: UnlockPick) -> bool:
	for i in pick.choices.size():
		var type := ModuleCatalog.get_type(pick.choices[i])
		var words := PackedStringArray()
		for label: Label in pick.buttons[i].find_children("*", "Label", true, false):
			words.append(label.text)
		var text := " ".join(words)
		if pick.buttons[i].find_children("*", "SubViewport", true, false).size() != 1 or not text.contains(type.display_name) or not text.contains(type.purpose):
			return false
	return true


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		root.push_input(event)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
