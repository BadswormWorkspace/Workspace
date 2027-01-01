extends SceneTree

## Stage 5 checks: salvage, waves and the workshop, with upgrades and the bonus
## rules. A module collected from an enemy during a fight, mounted in the
## workshop, works in the next wave. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stage5.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
## The top of the starter's armour, and the cell a cannon mounted there starts at.
const ARMOR_TOP := Vector3i(-1, 5, -1)
const CANNON_ON_ARMOR := Vector3i(-1, 6, 0)

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = true
	BonusRules.enabled = true
	# The final wave of stage 6 is not part of these checks: wave 1 comes again.
	Arena.run_waves = [M1Level.WAVE_1]
	_check_neighbour_bonuses()
	_check_the_fire_control_circuit()
	_check_upgrade_levels()
	_check_the_inventory()
	_check_the_mounting_rules()
	await _check_bonuses_change_damage_and_fire_rate()
	await _check_lost_modules_carry_their_level()
	await _check_salvage_is_collected_by_driving_over_it()
	await _check_a_large_wreck_is_collected_from_its_edge()
	await _check_enemies_wait_for_a_free_spot()
	await _check_a_module_from_an_enemy_works_in_the_next_wave()

	print("stage 5: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_neighbour_bonuses() -> void:
	var modules := _modules_of(STARTER_DESIGN)
	BonusRules.apply(modules)
	var shielded := _ids_with(modules, RobotModule.SHIELDED)
	_expect(shielded == ["frame", "core", "cannon", "cannon"],
		"the starter's armour shields the modules it touches, not itself: %s" % [shielded])
	_expect(_ids_with(modules, RobotModule.PAIRED).is_empty(), "the starter's cannons do not touch, so they are not paired")
	var armor := _first(modules, &"armor")
	_wear_to(armor, RobotModule.State.DAMAGED)
	BonusRules.apply(modules)
	_expect(_ids_with(modules, RobotModule.SHIELDED).is_empty(), "a damaged armour shields nothing")

	var pair: Array[RobotModule] = [
		RobotModule.new(ModuleCatalog.get_type(&"core"), Vector3i(0, 0, 1)),
		RobotModule.new(ModuleCatalog.get_type(&"cannon"), Vector3i(0, 2, 0)),
		RobotModule.new(ModuleCatalog.get_type(&"cannon"), Vector3i(2, 2, 0)),
	]
	BonusRules.apply(pair)
	_expect(_ids_with(pair, RobotModule.PAIRED) == ["cannon", "cannon"] and is_equal_approx(pair[1].damage(), 10.0 * BonusRules.PAIRED_DAMAGE),
		"two cannons side by side are paired and deal %.0f each" % pair[1].damage())
	_wear_to(pair[2], RobotModule.State.WORKING)
	BonusRules.apply(pair)
	_expect(pair[1].has_bonus(RobotModule.PAIRED), "a working neighbour still gives its bonus")
	_wear_to(pair[2], RobotModule.State.DAMAGED)
	BonusRules.apply(pair)
	_expect(not pair[1].has_bonus(RobotModule.PAIRED) and not pair[2].has_bonus(RobotModule.PAIRED),
		"a damaged weapon neither gives nor receives the pairing")


func _check_the_fire_control_circuit() -> void:
	var modules := _modules_of(STRIDER_DESIGN)
	BonusRules.apply(modules)
	var controlled := _ids_with(modules, RobotModule.FIRE_CONTROL)
	var cannon := _first(modules, &"cannon")
	_expect(controlled == ["cannon", "cannon"] and is_equal_approx(cannon.fire_interval(), 0.2 * BonusRules.FIRE_CONTROL_INTERVAL),
		"the strider's head reaches both cannons through the torso: they fire every %.2f s" % cannon.fire_interval())
	var torso := _first(modules, &"torso")
	torso.cubes.pop_back()
	BonusRules.apply(modules)
	_expect(torso.state() == RobotModule.State.WORKING and _ids_with(modules, RobotModule.FIRE_CONTROL).is_empty()
		and is_equal_approx(cannon.fire_interval(), 0.2),
		"one cube off the torso breaks the circuit, though the torso still works")


func _check_upgrade_levels() -> void:
	var cannon := RobotModule.new(ModuleCatalog.get_type(&"cannon"), Vector3i.ZERO, Vector3i(0, 0, -1), 2)
	var leg := RobotModule.new(ModuleCatalog.get_type(&"leg"), Vector3i.ZERO, Vector3i(0, 0, -1), 3)
	_expect(is_equal_approx(cannon.damage(), 12.0) and is_equal_approx(cannon.cubes[0].health, 3.125 * 1.25),
		"a level 2 cannon deals %.1f and its cubes hold %.2f" % [cannon.damage(), cannon.cubes[0].health])
	_expect(is_equal_approx(leg.level_factor(), 1.4) and is_equal_approx(leg.max_cube_health(), leg.type.cube_health * 1.5),
		"a level 3 leg pushes 1.4 times as hard, its cubes 1.5 times as strong")
	_expect(RobotModule.new(ModuleCatalog.get_type(&"cannon"), Vector3i.ZERO, Vector3i(0, 0, -1), 9).level == RobotModule.MAX_LEVEL
		and DesignRules.upgrade_cost(1) == 24 and DesignRules.upgrade_cost(2) == 48 and DesignRules.upgrade_cost(3) == -1,
		"levels stop at %d; level 2 costs 24 scrap, level 3 costs 48" % RobotModule.MAX_LEVEL)


func _check_the_inventory() -> void:
	var inventory := Inventory.new()
	inventory.add(&"cannon")
	inventory.add(&"cannon")
	inventory.add(&"leg", 2)
	inventory.scrap = 3
	_expect(inventory.summary() == "2 cannon, 1 leg L2 | scrap 3", "the inventory lists what it holds: %s" % inventory.summary())
	var taken := inventory.take(&"cannon")
	var gained := inventory.scrap_module(&"cannon")
	_expect(taken and gained == 8 and inventory.count(&"cannon") == 0 and not inventory.take(&"cannon") and inventory.scrap == 11,
		"a module taken or scrapped is gone; a cannon gives 8 scrap")


func _check_the_mounting_rules() -> void:
	var design := RobotDesign.new()
	design.modules = [
		{"type": &"core", "cell": Vector3i(0, 0, 1)},
		{"type": &"armor", "cell": Vector3i(0, 0, -1)},
		{"type": &"cannon", "cell": Vector3i(0, 0, -5)},
	]
	_expect(DesignRules.check_remove(design, 1) == "it holds 1 other module" and DesignRules.check_remove(design, 2) == DesignRules.OK
		and DesignRules.check_remove(design, 0) == "the core cannot come off",
		"a module holding others, and the core, cannot come off; the cannon at the end can")
	var on_top := {"type": &"cannon", "cell": Vector3i(0, 4, -2), "facing": Vector3i(0, 0, -1)}
	var overlapping := {"type": &"cannon", "cell": Vector3i(0, 2, -2), "facing": Vector3i(0, 0, -1)}
	var floating := {"type": &"cannon", "cell": Vector3i(6, 0, 0), "facing": Vector3i(0, 0, -1)}
	# A cannon's front is closed, so one with its front against the core does not link.
	var muzzle_to_core := {"type": &"cannon", "cell": Vector3i(0, 0, 5), "facing": Vector3i(0, 0, -1)}
	var reasons := [on_top, overlapping, floating, muzzle_to_core].map(func(entry: Dictionary) -> String:
		return DesignRules.check_place(design, entry))
	_expect(reasons == [DesignRules.OK, "it overlaps another module", "it does not link to the core", "it does not link to the core"],
		"a module can go only where it overlaps nothing and links to the core: %s" % [reasons])
	_expect(DesignRules.check_place(design, {"type": &"core", "cell": Vector3i(0, 4, 1)}) == "a robot has one core",
		"a second core is refused")
	var flush := DesignRules.origin_against(ModuleCatalog.get_type(&"cannon"), Vector3i(0, 0, -1), Vector3i(0, 4, -1), Vector3i(0, 1, 0))
	_expect(flush == Vector3i(0, 4, 0), "a module mounted on a face sits flush on it, centred: %s" % flush)


func _check_bonuses_change_damage_and_fire_rate() -> void:
	var robot := _robot(STARTER_DESIGN)
	await _physics_frames(2)
	var cannon := robot.get_weapons()[0]
	var armor := robot.find_module_at(Vector3i(-1, 2, -1))
	var before := [cannon.cubes[0].health, armor.cubes[0].health]
	for target: Array in [[cannon, cannon.cubes[0]], [armor, armor.cubes[0]]]:
		var module: RobotModule = target[0]
		var cube: RobotModule.Cube = target[1]
		var at := robot.to_global(module.pose() * RobotModule.cell_center(cube.cell))
		robot.take_hit(1.0, at, Vector3(0.0, 0.0, 1.0))
	var lost := [before[0] - cannon.cubes[0].health, before[1] - armor.cubes[0].health]
	_expect(is_equal_approx(lost[0], BonusRules.SHIELDED_DAMAGE) and is_equal_approx(lost[1], 1.0),
		"a hit of 1 takes %.2f from a shielded cannon and %.2f from the armour" % lost)
	robot.queue_free()

	Arena.player_design_path = STARTER_DESIGN
	var arena := await _arena()
	var walker: EnemyRobot = arena.enemies[1]
	var gunner: EnemyRobot = arena.enemies[0]
	_expect(is_equal_approx(walker._cooldown(), 2.8 * BonusRules.FIRE_CONTROL_INTERVAL) and is_equal_approx(gunner._cooldown(), 2.2),
		"the walker's head shortens its pause to %.2f s; the gunner has none and keeps 2.20 s" % walker._cooldown())
	arena.free()


func _check_lost_modules_carry_their_level() -> void:
	var design := RobotDesign.new()
	for entry: Dictionary in (load(STARTER_DESIGN) as RobotDesign).modules:
		var copy := entry.duplicate()
		if copy["type"] == &"cannon":
			copy["level"] = 2
		design.modules.append(copy)
	var robot := _robot(design)
	await _physics_frames(2)
	var levels := []
	robot.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void:
		for i in debris.module_types.size():
			if debris.module_types[i].id == &"cannon":
				levels.append(debris.module_levels[i]))
	robot.destroy_module(robot.get_core())
	_expect(levels == [2, 2], "a destroyed robot's upgraded cannons come off still at level 2: %s" % [levels])
	robot.queue_free()


func _check_salvage_is_collected_by_driving_over_it() -> void:
	var arena := await _arena()
	var gunner: EnemyRobot = arena.enemies[0]
	var cannon: RobotModule = gunner.get_weapons()[0]
	while cannon.state() != RobotModule.State.DESTROYED:
		gunner.damage_cube(cannon, cannon.cubes[0], cannon.cubes[0].health)
	var scrap: Array[Debris] = arena.salvage.duplicate()
	_expect(scrap.size() == 1 and scrap[0].module_types.is_empty() and scrap[0].cube_points.size() == 3 and scrap[0].scrap == 1,
		"a destroyed cannon leaves its last cubes as scrap: %s" % [scrap.map(func(debris: Debris) -> int: return debris.scrap)])
	# What is on it when its core goes is scrap.
	_take_off(gunner, gunner.get_weapons()[0])
	gunner.destroy_module(gunner.get_core())
	await _physics_frames(2)
	var from_gunner := _salvaged_types(arena)
	var markers := arena.get_children().filter(func(node: Node) -> bool: return node is SalvageMarker).size()
	_expect(from_gunner == [&"cannon"] and markers == arena.salvage.size(),
		"a gunner leaves the cannon that came off before its core went, and the rest as scrap, all marked: %s" % [from_gunner])
	await _physics_frames(90)
	_expect(arena.inventory.is_empty() and arena.inventory.scrap == 0, "salvage far from the player stays where it lies")
	# Drive over each piece in turn.
	for piece: Variant in arena.salvage.duplicate():
		if is_instance_valid(piece):
			var at: Vector3 = (piece as Debris).center_global()
			arena.teleport_player(Vector3(at.x, 0.05, at.z + 0.5), 0.0)
			await _physics_frames(3)
	await _physics_frames(2)
	_expect(arena.salvage.is_empty() and arena.inventory.count(&"cannon") == 1 and arena.inventory.scrap >= 3,
		"driving over the salvage collects it: %s" % arena.inventory.summary())
	var shown := "Parts %d · Scrap %d" % [arena.inventory.module_count(), arena.inventory.scrap]
	_expect(arena._message.visible and arena._message.text.begins_with("Collected") and arena.combat_hud.salvage.text == shown,
		"collecting says what was collected, and the HUD shows the salvage")
	arena.free()


func _check_a_large_wreck_is_collected_from_its_edge() -> void:
	var arena := await _arena()
	var tank: EnemyRobot = arena.enemies[2]
	tank.destroy_module(tank.get_core())
	await _physics_frames(120)
	var wreck: Debris = null
	for debris in arena.salvage:
		if wreck == null or debris.cube_points.size() > wreck.cube_points.size():
			wreck = debris
	# Stand just off the wreck's farthest cube, on the side away from its middle.
	var middle := wreck.center_global()
	var farthest := middle
	for local in wreck.cube_points:
		var at := wreck.global_transform * local
		if Vector2(at.x - middle.x, at.z - middle.z).length() > Vector2(farthest.x - middle.x, farthest.z - middle.z).length():
			farthest = at
	var outward := Vector3(farthest.x - middle.x, 0.0, farthest.z - middle.z).normalized()
	var center_offset := arena.player.get_center_global() - arena.player.global_position
	var spot := Vector3(farthest.x, 0.05, farthest.z) + outward * 2.0 - Vector3(center_offset.x, 0.0, center_offset.z)
	arena.teleport_player(spot, 0.0)
	var from_middle := Vector2(middle.x, middle.z).distance_to(Vector2(arena.player.get_center_global().x, arena.player.get_center_global().z))
	await _physics_frames(3)
	_expect(not is_instance_valid(wreck) and from_middle > Arena.PICKUP_RADIUS + 1.0,
		"the tank's wreck is collected from its edge, %.1f m from its middle" % from_middle)
	# What is left on the floor when the workshop opens is lost.
	for enemy in arena.get_enemies():
		enemy.destroy_module(enemy.get_core())
	await _physics_frames(2)
	var left := arena.salvage.size()
	arena.open_workshop()
	await _physics_frames(2)
	_expect(left > 0 and arena.salvage.is_empty() and arena.workshop.last_message.begins_with("%d piece" % left),
		"salvage left on the floor is lost when the workshop opens: %s" % arena.workshop.last_message)
	arena.free()


func _check_enemies_wait_for_a_free_spot() -> void:
	var arena := await _arena()
	for enemy in arena.get_enemies():
		enemy.destroy_module(enemy.get_core())
	await _physics_frames(2)
	arena.open_workshop()
	await _physics_frames(2)
	# Fill every spot an enemy can appear at.
	var blocks: Array[StaticBody3D] = []
	for spawn in Arena.ENEMY_SPAWNS:
		var block := StaticBody3D.new()
		block.collision_layer = Layers.PROPS
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = Vector3(22.0, 2.0, 22.0)
		block.add_child(shape)
		block.position = spawn + Vector3(0.0, 1.5, 0.0)
		arena.add_child(block)
		blocks.append(block)
	await _physics_frames(2)
	arena.workshop.finish()
	await _physics_frames(90)
	_expect(arena.phase == Arena.Phase.FIGHT and arena.get_enemies().is_empty() and arena._pending_enemies == 3,
		"with every spot taken, no enemy appears and the wave is not cleared")
	for block in blocks:
		block.free()
	await _physics_frames(int((Arena.SPOT_RETRY_SECONDS + 0.2) * 60))
	var heights := arena.get_enemies().map(func(enemy: EnemyRobot) -> float: return snappedf(enemy.global_position.y, 0.1))
	await _physics_frames(60)
	var still := arena.get_enemies().all(func(enemy: EnemyRobot) -> bool: return enemy.global_position.y < 0.5)
	_expect(arena.get_enemies().size() == 3 and arena._pending_enemies == 0 and still,
		"once the spots are free, all three appear and stand on the floor: %s" % [heights])
	arena.free()


func _check_a_module_from_an_enemy_works_in_the_next_wave() -> void:
	var arena := await _arena()
	var player := arena.player
	# Wear the player's robot: the armour damaged but whole, one cannon lost.
	var armor := player.find_module_at(Vector3i(-1, 2, -1))
	for cube in armor.cubes:
		cube.health = 0.5
	var lost_cannon := player.find_module_at(Vector3i(1, 2, -1))
	player.destroy_module(lost_cannon)
	var gunner: EnemyRobot = arena.enemies[0]
	_take_off(gunner, gunner.get_weapons()[0])
	gunner.destroy_module(gunner.get_core())
	await _physics_frames(2)
	for debris: Debris in arena.salvage.duplicate():
		if debris.module_types.has(ModuleCatalog.get_type(&"cannon")):
			arena._collect(debris)
	for enemy in arena.get_enemies():
		enemy.destroy_module(enemy.get_core())
	await _physics_frames(2)
	_expect(arena.phase == Arena.Phase.CLEARED and arena.wave_panel.visible, "destroying every enemy clears the wave")
	await _physics_frames(int(7.0 * 60))
	_expect(arena.get_enemies().is_empty() and arena.phase == Arena.Phase.CLEARED,
		"no enemy comes back while the wave is cleared")
	var place := Transform3D(Basis(Vector3.UP, player.rotation.y), player.global_position)

	# Once more than it takes with nothing left on the floor.
	_press(InputActions.CONTINUE)
	_press(InputActions.CONTINUE)
	await _physics_frames(2)
	# First a block to unlock for each enemy killed at its core.
	while arena.unlock_pick:
		_press(InputActions.CHOOSE_DESIGN[0])
		await _physics_frames(1)
	var workshop := arena.workshop
	_expect(arena.phase == Arena.Phase.WORKSHOP and workshop != null and workshop.camera.current and arena.player == null,
		"Enter opens the workshop, with its own camera")
	if workshop == null:
		arena.free()
		return
	var preview := workshop.preview
	var repaired := preview.find_module_at(Vector3i(-1, 2, -1))
	_expect(preview.find_module_at(Vector3i(1, 2, -1)) == null and preview.get_weapons().size() == 1
		and repaired.cubes.all(func(cube: RobotModule.Cube) -> bool: return cube.health == repaired.max_cube_health()),
		"the robot stands repaired, without the cannon it lost")
	_expect(preview.global_transform.origin.is_equal_approx(place.origin), "it stands where it was")

	var held := arena.inventory.count(&"cannon")
	var core := preview.get_core()
	var core_back := core.footprint[0]
	for cell in core.footprint:
		if cell.z > core_back.z:
			core_back = cell
	workshop.select(&"cannon")
	# The mouse over the middle of the armour's top face, as the camera shows it.
	await _physics_frames(2)
	var top := workshop.place * (RobotModule.cell_center(ARMOR_TOP) + Vector3(0.0, RobotModule.CELL_SIZE * 0.5, 0.0))
	workshop.hover_screen(workshop.camera.unproject_position(top))
	_expect(workshop.hovered == DesignRules.index_at(workshop.design, ARMOR_TOP) and not workshop.candidate.is_empty()
		and workshop.candidate["cell"] == CANNON_ON_ARMOR,
		"the mouse over the armour's top finds that face through the workshop camera")
	workshop.hover_face(core_back, Vector3i(0, 0, 1))
	_expect(workshop.candidate_reason == "it does not link to the core" and workshop._ghost_material.albedo_color == Workshop.GHOST_REFUSED,
		"behind the core, a cannon's closed front would face it: the ghost is red")
	_expect(workshop.place_selected() != DesignRules.OK and arena.inventory.count(&"cannon") == held,
		"a refused module stays in the inventory")
	workshop.hover_face(ARMOR_TOP, Vector3i(0, 1, 0))
	_expect(workshop.candidate_reason == DesignRules.OK and workshop.candidate["cell"] == CANNON_ON_ARMOR
		and workshop._ghost_material.albedo_color == Workshop.GHOST_OK,
		"on top of the armour it fits: the ghost is green")
	_expect(workshop.place_selected() == DesignRules.OK and arena.inventory.count(&"cannon") == held - 1
		and workshop.preview.find_module_at(CANNON_ON_ARMOR) != null,
		"left click mounts the collected cannon")
	workshop.hover_face(CANNON_ON_ARMOR, Vector3i(0, 1, 0))
	_expect(workshop.upgrade_hovered() != DesignRules.OK, "an upgrade without scrap is refused")
	arena.inventory.scrap = 32
	_expect(workshop.upgrade_hovered() == DesignRules.OK and arena.inventory.scrap == 8
		and workshop.preview.find_module_at(CANNON_ON_ARMOR).level == 2,
		"U upgrades the mounted cannon to level 2 for 24 scrap")
	var left_cannon := DesignRules.index_at(workshop.design, Vector3i(-3, 2, -1))
	workshop.hover_face(Vector3i(-3, 2, -1), Vector3i(-1, 0, 0))
	_expect(workshop.hovered == left_cannon and workshop.remove_hovered() == DesignRules.OK
		and arena.inventory.count(&"cannon") == held and workshop.preview.find_module_at(Vector3i(-3, 2, -1)) == null,
		"right click takes the old cannon off, into the inventory")
	workshop.hover_face(core_back, Vector3i(0, 0, 1))
	_expect(workshop.remove_hovered() == "the core cannot come off", "the core cannot come off")
	workshop.hover_face(Vector3i(-1, 2, -1), Vector3i(-1, 0, 0))
	workshop.select(&"cannon")
	_expect(workshop.place_selected() == DesignRules.OK, "the cannon taken off can go back on the armour's side")
	var mounted := workshop.design.modules.size()

	_press(InputActions.CONTINUE)
	await _physics_frames(10)
	player = arena.player
	_expect(arena.phase == Arena.Phase.FIGHT and arena.wave == 2 and arena.workshop == null and player != null
		and player.get_modules().size() == mounted and arena.camera_rig.camera.current,
		"Enter starts wave 2 with the robot as built")
	_expect(arena.get_enemies().size() == 3 and arena.get_enemies().all(func(enemy: EnemyRobot) -> bool: return enemy.target == player),
		"wave 2 brings three enemies, all after the new robot")
	var collected := player.find_module_at(CANNON_ON_ARMOR)
	var shots_before := arena.projectiles.count()
	var fired := player.fire_weapons_at(player.to_global(Vector3(-0.5, 3.5, -30.0)), Layers.PLAYER_SHOTS, true)
	_expect(collected != null and collected.level == 2 and collected.cooldown > 0.0 and fired == player.get_weapons().size()
		and arena.projectiles.count() - shots_before == fired and arena.projectiles._damages[-1] > 0.0,
		"the collected cannon fires in wave 2, at level 2 (%d of %d weapons fired)" % [fired, player.get_weapons().size()])
	arena.free()


func _salvaged_types(arena: Arena) -> Array[StringName]:
	var found: Array[StringName] = []
	for debris in arena.salvage:
		for type in debris.module_types:
			found.append(type.id)
	return found


func _arena() -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	for enemy in arena.enemies:
		enemy.attacks_enabled = false
	await _physics_frames(10)
	return arena


func _robot(source: Variant) -> RobotBody:
	var robot := RobotBody.new()
	robot.design = load(source) if source is String else source
	robot.position = Vector3(0.0, 40.0, 60.0)
	root.add_child(robot)
	return robot


static func _modules_of(path: String) -> Array[RobotModule]:
	var design: RobotDesign = load(path)
	return DesignRules.modules_of(design.modules)


static func _ids_with(modules: Array[RobotModule], bonus: int) -> Array[String]:
	var ids: Array[String] = []
	for module in modules:
		if module.has_bonus(bonus):
			ids.append(String(module.type.id))
	return ids


static func _first(modules: Array[RobotModule], id: StringName) -> RobotModule:
	for module in modules:
		if module.type.id == id:
			return module
	return null


## Takes cubes off a module until it reaches a state.
static func _wear_to(module: RobotModule, wanted: RobotModule.State) -> void:
	while module.state() < wanted and module.cubes.size() > 1:
		module.cubes.pop_back()


## Takes a working module off a robot whole. The gunner's cannons touch its core,
## so no part of it can be broken to make one fall.
func _take_off(robot: RobotBody, module: RobotModule) -> void:
	var group: Array[RobotModule] = [module]
	robot._detach_modules(group)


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
