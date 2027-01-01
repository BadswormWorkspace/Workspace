extends SceneTree

## The first prey: the marks on an enemy's neck, the words that go with them,
## what a cleared wave shows and how the workshop names a new weapon (issue #304,
## docs/scrap-arena/first-prey-design.md). Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_first_prey.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const TANK := "res://data/enemies/siege_tank.tres"
const LEADER := "res://data/enemies/tank_leader.tres"
const KEPT := "user://test_first_prey.cfg"
const PLAYER_AT := Vector3(0.0, 0.05, 20.0)
const SHELLS := "Heavy shells explode: they open brick walls"
const EXPECTED_CHECKS := 43

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	BonusRules.enabled = false
	await _check_the_brackets()
	await _check_who_has_none()
	await _check_near_and_far()
	await _check_the_text_sizes()
	await _check_a_run_neck_first()
	await _check_a_run_core_first()
	await _check_the_shells_are_told_of()
	_check_it_is_kept()
	Unlocks.keep_in("")
	Unlocks.forget()
	Arena.run_waves = []
	Arena.player_design_path = ""
	Arena.enemies_hold_fire = false
	_expect(_checks == EXPECTED_CHECKS - 1, "every check ran (%d)" % (_checks + 1))
	print("first prey: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_brackets() -> void:
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	var prey := arena.prey_mark
	_place(tank, 25.0)
	_look_at(arena, tank.global_position + Vector3(12.0, 1.0, 0.0))
	await _ticks(3)
	_expect(prey.get_mark().is_empty() and not prey.title.visible and not prey.line.visible and not arena.aimed_enemy.core_name.visible,
		"a tank the player does not aim at has no brackets, no words and no line")
	_look_at(arena, tank.get_center_global())
	await _ticks(3)
	var ring := _module(tank, &"turret_ring")
	var mark := prey.get_mark()
	var at := arena.camera_rig.camera.unproject_position(tank.to_global(ring.pose() * ring.footprint_center()))
	_expect(prey.get_neck() == ring and not mark.is_empty() and (mark["rect"] as Rect2).has_point(at),
		"aimed at, the brackets are round its turret ring")
	_expect(prey.title.visible and prey.title.text == "NECK" and arena.aimed_enemy.core_name.visible and arena.aimed_enemy.core_name.text == "CORE",
		"and both marks have their word")
	_expect(not prey.line.visible and arena.is_saying(), "the line waits for the message of the wave")
	await _until_quiet(arena)
	_expect(prey.line.visible and prey.line.text == "Break the neck: the cannon comes off whole", "then it says what breaking it gives")
	_expect(root.get_visible_rect().encloses(prey.line.get_global_rect()) and absf(prey.line.get_global_rect().get_center().x - 800.0) < 2.0,
		"in the middle of the screen's width (%s)" % prey.line.get_global_rect())

	tank.phase = EnemyRobot.Phase.TELEGRAPH
	prey._process(0.0)
	_expect(not prey.line.visible and prey.title.visible, "the line gives way while the tank warns of a shot, the brackets stay")
	tank.phase = EnemyRobot.Phase.WAITING

	# The glacis stands for anything else that is hit.
	var glacis := _module(tank, &"glacis")
	tank.damage_cube(glacis, glacis.cubes[0], 1.0)
	_expect(not prey.get_mark()["hurt"], "a hit elsewhere leaves them open")
	var open: Rect2 = prey.get_mark()["rect"]
	tank.damage_cube(ring, ring.cubes[0], 1.0)
	var closed: Rect2 = prey.get_mark()["rect"]
	_expect(absf(closed.size.x / open.size.x - 0.75) < 0.01 and absf(closed.size.y / open.size.y - 0.75) < 0.01,
		"a hit on the neck closes them by a quarter (%s to %s)" % [open.size, closed.size])

	tank.destroy_module(_module(tank, &"heavy_cannon"))
	await _ticks(2)
	_expect(not prey.get_mark().is_empty() and not prey.line.visible and not Unlocks.part_taken,
		"with the cannon shot to pieces the turret can still be taken: brackets, and no line on a cannon")
	arena.free()


func _check_who_has_none() -> void:
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	_place(tank, 25.0)
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(20.0, 12.0, 1.0)
	wall.add_child(shape)
	arena.add_child(wall)
	wall.global_position = PLAYER_AT + Vector3(0.0, 6.0, -12.0)
	await _ticks(2)
	_look_at(arena, tank.get_center_global())
	await _ticks(3)
	_expect(arena.prey_mark.get_mark().is_empty() and not arena.prey_mark.title.visible, "a tank behind a building has no brackets")
	arena.free()

	arena = await _arena([LEADER])
	_place(arena.leader, 25.0)
	_look_at(arena, arena.leader.get_center_global())
	await _ticks(3)
	_expect(arena.aimed_enemy.shown_enemy() == arena.leader and arena.prey_mark.get_mark().is_empty(), "nor has the leader")
	arena.free()

	arena = await _arena([TANK, TANK])
	var first := arena.get_enemies()[0]
	var second := arena.get_enemies()[1]
	_place(first, 40.0, 15.0)
	_place(second, 25.0)
	first.destroy_module(_module(first, &"turret_ring"))
	_look_at(arena, second.get_center_global())
	await _ticks(3)
	_expect(Unlocks.part_taken and arena.aimed_enemy.shown_enemy() == second and arena.prey_mark.get_mark().is_empty(),
		"once a part came off an enemy, no other has brackets")
	arena.free()


## The marks at the design's three distances: big enough, and apart.
func _check_near_and_far() -> void:
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	var cross := Rect2(Vector2(800.0, 450.0), Vector2.ZERO).grow(14.0)
	for distance: float in [10.0, 25.0, 45.0]:
		_place(tank, distance)
		for target: String in ["neck", "core"]:
			var ring := _module(tank, &"turret_ring")
			# More than once: the camera takes a moment to come round.
			for i in 5:
				_look_at(arena, tank.to_global(ring.pose() * ring.footprint_center()) if target == "neck" else tank.get_core_global())
				await _ticks(3)
			var mark := arena.prey_mark.get_mark()
			var rect: Rect2 = mark.get("rect", Rect2())
			var core := arena.aimed_enemy.get_rect_of_mark()
			var neck_name := arena.prey_mark.title.get_global_rect()
			var core_name := arena.aimed_enemy.core_name.get_global_rect()
			var apart := rect.has_area() and core.has_area() and not rect.intersects(core) and not neck_name.intersects(core_name) \
				and not neck_name.intersects(core) and not core_name.intersects(rect)
			_expect(apart and minf(rect.size.x, rect.size.y) >= 24.0 and not cross.intersects(neck_name) and not cross.intersects(core_name),
				"at %.0f m, aiming at the %s, ring and brackets are apart, with their words, off the crosshair (%s, %s)" % [
					distance, target, rect, core])
	arena.free()


## U7 of first-ten-minutes-design.md: no text under 16 px at 900 lines, and all
## of it twice as large at 1800.
func _check_the_text_sizes() -> void:
	var arena := await _arena()
	var panel := arena.wave_panel
	var labels := {"neck": arena.prey_mark.title, "core": arena.aimed_enemy.core_name, "line": arena.prey_mark.line,
		"unlocked": arena.unlock_line(), "message": arena._message, "panel's title": panel.title, "panel's note": panel.note,
		"panel's keys": panel.keys}
	for row: String in panel.rows:
		labels["%s, name" % row] = panel.rows[row][0]
		labels["%s, value" % row] = panel.rows[row][1]
	var at_900 := _font_sizes(labels)
	root.size = Vector2i(3200, 1800)
	await _ticks(3)
	var at_1800 := _font_sizes(labels)
	root.size = Vector2i(1600, 900)
	await _ticks(3)
	_expect(at_900.values().all(func(pixels: int) -> bool: return pixels >= 16), "every text is at least 16 px at 900 lines (%s)" % at_900)
	var still := labels.keys().filter(func(label: String) -> bool: return at_1800[label] != at_900[label] * 2)
	_expect(still.is_empty(), "and twice as large at 1800 (not: %s)" % [still])
	arena.free()


func _font_sizes(labels: Dictionary) -> Dictionary:
	var sizes := {}
	for label: String in labels:
		sizes[label] = (labels[label] as Label).get_theme_font_size("font_size")
	return sizes


## The bot of the design that goes for the neck, then for the core.
func _check_a_run_neck_first() -> void:
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	_place(tank, 32.0)
	await _until_quiet(arena)
	tank.destroy_module(_module(tank, &"turret_ring"))
	_expect(arena.unlock_line().text.begins_with("UNLOCKED: ") and arena.unlock_line().text.ends_with(". Drive to the ◆ to take them"),
		"the line on what is unlocked says where to go (%s)" % arena.unlock_line().text)
	var named: Array = arena.get_children().filter(func(node: Node) -> bool: return node is SalvageMarker and node._name).map(
		func(marker: SalvageMarker) -> String: return marker._name.text)
	_expect(arena.unlock_line().get_global_rect().end.y <= arena.combat_hud.panel.get_global_rect().position.y,
		"that line is above the panel at the bottom left")
	_expect(named == ["Heavy cannon"], "the green diamond has the cannon's name beside it (%s)" % [named])
	_expect(not arena.wave_panel.visible, "no panel during the fight")
	tank.destroy_module(tank.get_core())
	await _ticks(3)
	var panel := arena.wave_panel
	_expect(not arena.is_saying() or arena._message.text != "Take parts off first to keep them",
		"who took a part is not told again to take parts off")
	_expect(panel.visible and panel.title.text == "WAVE 1 CLEARED" and _row(panel, "PARTS TO USE") == "none"
		and _row(panel, "UNLOCKED").contains("Heavy cannon") and _row(panel, "UNLOCKED").contains("Turret"),
		"the wave cleared, the parts on the floor are unlocked and not yet to use (%s)" % _row(panel, "UNLOCKED"))
	_expect(panel.note.text.contains("Drive to the ◆"), "and it says to go and take them")

	_press(InputActions.CONTINUE)
	await _ticks(2)
	_expect(arena.workshop == null and panel.note.text.contains("Parts are still on the floor. Press Enter again to leave them."),
		"Enter with parts on the floor asks once")
	# All of it taken, and then a piece more.
	var on_the_floor := arena.salvage.duplicate()
	arena.salvage.clear()
	await _ticks(2)
	arena.salvage.assign(on_the_floor)
	_press(InputActions.CONTINUE)
	await _ticks(2)
	_expect(arena.workshop == null, "and asks again for a piece that comes after the floor was clear")
	for piece: Debris in arena.salvage.duplicate():
		arena._collect(piece)
	await _ticks(int(Arena.MESSAGE_SECONDS * 60.0) + 10)
	_expect(not panel.note.text.contains("floor") and panel.visible, "with the last one taken the warning goes, and the panel stays")
	_expect(panel.rows["PARTS TO USE"][0].text == "PARTS TO USE (also unlocked)" and _row(panel, "UNLOCKED").is_empty()
		and _row(panel, "PARTS TO USE").contains("Heavy cannon") and _row(panel, "PARTS TO USE").contains("Turret")
		and _row(panel, "SCRAP") == str(arena.inventory.scrap) and arena.inventory.scrap <= 63,
		"all its pickups are in one panel: %s, scrap %s" % [_row(panel, "PARTS TO USE"), _row(panel, "SCRAP")])
	_expect(panel.note.text == "1 more part to unlock: choose it in the workshop", "and the part left to choose (%s)" % panel.note.text)
	_expect(root.get_visible_rect().encloses(panel.get_global_rect()), "it fits the screen (%s)" % panel.get_global_rect())

	_press(InputActions.CONTINUE)
	await _ticks(2)
	_expect(arena.workshop != null and not panel.visible, "then one Enter opens the workshop")
	var workshop := arena.workshop
	_expect(workshop.selected_entry().get("type") == &"heavy_cannon" and workshop._panel.text.count("NEW") == 2
		and workshop._panel.text.contains("damage a second 30 (now 50) · arc 16° (now 120°) · explodes: opens walls"),
		"the cannon is in hand, new, with what changes")
	arena._close_workshop(workshop.design)
	_expect(not arena._next_message.contains("Heavy shells"), "with the cannon left in the inventory nothing is said of its shells")
	arena.free()


func _check_a_run_core_first() -> void:
	var arena := await _arena()
	var tank := arena.get_enemies()[0]
	_place(tank, 32.0)
	tank.destroy_module(tank.get_core())
	for piece: Debris in arena.salvage.duplicate():
		arena._collect(piece)
	await _ticks(3)
	var panel := arena.wave_panel
	_expect(_row(panel, "PARTS TO USE") == "none" and _row(panel, "SCRAP") == "84"
		and panel.note.text == "1 more part to unlock: choose it in the workshop\nBreak what holds a part to use it now",
		"the core first: 84 scrap, a part to choose, and how to do better (%s)" % panel.note.text.replace("\n", " / "))
	# As if something had been taken, for the next wave to forget.
	panel.add_part(&"turret")
	panel.add_unlocked(&"turret")
	arena.open_workshop()
	arena.unlock_pick.choose(0)
	arena._close_workshop(arena.workshop.design)
	await _ticks(10)
	_expect(not panel.visible and panel._parts.is_empty() and panel._unlocked.is_empty() and panel._scrap == 0 and not Unlocks.part_taken,
		"the next wave counts from nothing, and a part that was only chosen does not end the help")
	arena.free()


func _check_the_shells_are_told_of() -> void:
	var arena := await _arena([TANK], "tank")
	_expect(arena._next_message.is_empty(), "a tank that starts with its cannon is told nothing")
	arena.started_with = load("res://data/robots/vehicle.tres")
	arena.jump_to_wave(1)
	var before := arena._message.text
	await _ticks(int(Arena.MESSAGE_SECONDS * 60.0) + 10)
	var after := arena._message.text
	arena.jump_to_wave(1)
	_expect(before == "Wave 1" and after == SHELLS and arena._message.text == "Wave 1" and arena._next_message.is_empty(),
		"one that took it is told what its shells open, after the wave's own line, once (%s, %s)" % [before, after])
	arena.free()


func _check_it_is_kept() -> void:
	Unlocks.forget()
	DirAccess.remove_absolute(KEPT)
	Unlocks.keep_in(KEPT)
	Unlocks.take_part()
	Unlocks.keep_in("")
	Unlocks.forget()
	var forgotten := not Unlocks.part_taken
	Unlocks.keep_in(KEPT)
	_expect(forgotten and Unlocks.part_taken and Unlocks.all().is_empty(), "that a part was taken is kept in the file of the unlocks")
	DirAccess.remove_absolute(KEPT)


func _row(panel: WavePanel, row: String) -> String:
	return panel.rows[row][1].text


func _arena(wave: Array[String] = [TANK], design := "vehicle") -> Arena:
	Unlocks.forget()
	var last: Array[String] = [LEADER]
	Arena.run_waves = [wave, last]
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	arena.camera_rig.force_aim = true
	await _ticks(10)
	while arena.get_enemies().size() < wave.size():
		await _ticks(1)
	for enemy in arena.get_enemies():
		enemy.target = null
	arena.teleport_player(PLAYER_AT, 0.0)
	return arena


## Ahead of the player, facing it.
func _place(enemy: EnemyRobot, distance: float, aside := 0.0) -> void:
	enemy.global_position = PLAYER_AT + Vector3(aside, 0.0, -distance)
	enemy.rotation.y = PI
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


func _look_at(arena: Arena, point: Vector3) -> void:
	var rig := arena.camera_rig
	for i in 4:
		var to_point := point - rig.camera.global_position
		rig.yaw = atan2(-to_point.x, -to_point.z)
		rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())
		rig._process(0.0)


func _until_quiet(arena: Arena) -> void:
	while arena.is_saying():
		await _ticks(1)
	await _ticks(2)


func _module(robot: RobotBody, id: StringName) -> RobotModule:
	for module in robot.get_modules():
		if module.type.id == id:
			return module
	return null


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		root.push_input(event)


## Physics ticks, each with a frame drawn after it.
func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _expect(condition: bool, description: String) -> void:
	_checks += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
