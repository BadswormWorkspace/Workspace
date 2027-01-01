extends SceneTree

## M2 stage 3c checks: only detailed machines in the district. There the player
## chooses the vehicle (key 1, the default) or the tank (key 2), every enemy is
## a siege tank and the final wave's leader is the tank at level 3 in the
## Warlord's colour, and there is no dummy. The M1 arena keeps its four keys, its
## waves and its dummy. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage3c.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const LEADER_DESIGN := "res://data/robots/tank_leader.tres"
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const LEADER_TYPE := "res://data/enemies/tank_leader.tres"
const WARLORD_TYPE := "res://tests/fixtures/prototypes/enemies/warlord.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
## The fields a leader changes from the siege tank; every other one is the same.
## shot_spacing is among them since the final review: its two shells a weapon
## leave apart, not in one tick on one line.
const LEADER_CHANGES: Array[StringName] = [&"id", &"display_name", &"design", &"leader", &"shots_per_weapon",
	&"shot_spacing", &"tint"]
const DISTRICT_HINT := "W S drive, A D steer | Mouse aim | Left click fire | Hold right click to look round | V view | 1 vehicle, 2 tank | R restart | Esc release mouse"
const M1_HINT := "WASD move | Mouse aim | Left click fire | Hold right click to look round | V view | 1 starter, 2 robot, 3 tank, 4 vehicle | R restart | Esc release mouse"
## How long a wave may take to bring its enemies, in seconds.
const WAVE_SECONDS := 10
## How many idle frames a scene reload may take before a check gives up on it.
const RELOAD_FRAMES := 60

## Which wave of the district's run is the final one.
const FINAL_WAVE := 3

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	_check_the_leader_is_the_tank_at_level_3()
	_check_the_workshop_puts_a_gun_back_on_its_joint()
	await _check_the_district_starts_the_vehicle()
	await _check_the_district_keys()
	await _check_the_district_has_no_dummy()
	await _check_the_district_waves()
	await _check_a_run_in_the_district()
	await _check_the_leader_fires_its_two_shells_apart()
	await _check_the_waves_a_check_sets_are_used_as_they_are()
	await _check_no_robot_of_the_district_is_plain_cubes()
	await _check_the_m1_arena_is_as_it_was()
	Arena.player_design_path = ""
	Arena.run_waves = []

	print("m2 stage 3c: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The leader's robot is the tank's modules, each at level 3, and its type the
## siege tank's with a leader's changes (LEADER_CHANGES).
func _check_the_leader_is_the_tank_at_level_3() -> void:
	var tank: RobotDesign = load(TANK_DESIGN)
	var design: RobotDesign = load(LEADER_DESIGN)
	var same := design != null and design.modules.size() == tank.modules.size()
	var at_level_3 := same
	if same:
		for i in tank.modules.size():
			var wanted: Dictionary = tank.modules[i].duplicate()
			wanted["level"] = 3
			same = same and design.modules[i] == wanted
			at_level_3 = at_level_3 and design.modules[i].get("level") == 3
	_expect(same and at_level_3, "the leader's design is the tank's %d modules, each at level 3" % tank.modules.size())

	var siege: EnemyType = load(SIEGE_TANK)
	var leader: EnemyType = load(LEADER_TYPE)
	var warlord: EnemyType = load(WARLORD_TYPE)
	_expect(leader != null and leader.leader and leader.shots_per_weapon == 2 and leader.shot_spacing > 0.0 and leader.tint == warlord.tint
		and leader.design == design and leader.id == &"tank_leader" and not siege.leader and siege.shots_per_weapon == 1,
		"the leader type is a leader with two shots a weapon %.2f s apart, the Warlord's tint and its own design (tint %s)" % [
			leader.shot_spacing if leader else 0.0, leader.tint if leader else "none"])
	var differing := PackedStringArray()
	if leader:
		for property: Dictionary in leader.get_property_list():
			var property_name: StringName = property["name"]
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not LEADER_CHANGES.has(property_name) \
					and leader.get(property_name) != siege.get(property_name):
				differing.append(String(property_name))
	_expect(leader != null and differing.is_empty(),
		"every other field of the leader type is the siege tank's (different: %s)" % [differing if not differing.is_empty() else "none"])


## The workshop puts the guns taken off a joint back on it, through the path a
## player's click takes: the face pointed at, the candidate the workshop makes
## there and its placing. The tank's heavy cannon and turret come off; the
## turret goes back where it was from the top of the turret ring, whose origin
## is a cell the ring's cubes do not fill, and the cannon from the turret's
## front, both on the ring. The vehicle's gun comes off its turret, whose
## origin its cubes fill, and goes back on the turret's top where it fits.
func _check_the_workshop_puts_a_gun_back_on_its_joint() -> void:
	var tank := _workshop_of(TANK_DESIGN)
	var cannon := _entry_of(tank.design, &"heavy_cannon")
	var turret := _entry_of(tank.design, &"turret")
	var answers := PackedStringArray()
	for gun in [cannon, turret]:
		tank.hover_face(_cells_of(gun)[0], Vector3i.UP)
		answers.append(tank.remove_hovered())
	answers.append(_put_back(tank, turret, _cells_of(_entry_of(tank.design, &"turret_ring")), Vector3i.UP))
	answers.append(_put_back(tank, cannon, _cells_of(turret), Vector3i(0, 0, -1)))
	var ring := tank.preview.find_module_at(_cells_of(_entry_of(tank.design, &"turret_ring"))[0])
	var turret_back := tank.preview.find_module_at(_cells_of(turret)[0])
	var cannon_back := tank.preview.find_module_at(_cells_of(cannon)[0])
	_expect(Array(answers).all(func(answer: String) -> bool: return answer == DesignRules.OK) and ring != null
		and turret_back != null and turret_back.type.id == &"turret" and turret_back.mount == ring
		and cannon_back != null and cannon_back.type.id == &"heavy_cannon" and cannon_back.mount == ring,
		"the workshop takes the tank's heavy cannon and turret off and puts them back where they were, on the turret ring (answers: %s)" % [
			", ".join(Array(answers).map(func(answer: String) -> String: return "OK" if answer == DesignRules.OK else answer))])
	tank.free()

	var vehicle := _workshop_of(VEHICLE_DESIGN)
	var gun := _entry_of(vehicle.design, &"vehicle_gun")
	vehicle.hover_face(_cells_of(gun)[0], Vector3i.UP)
	var removed := vehicle.remove_hovered()
	var turret_cells := _cells_of(_entry_of(vehicle.design, &"vehicle_turret"))
	var placed := "no top face of the turret fits it"
	vehicle.select(&"vehicle_gun")
	for cell in turret_cells:
		vehicle.hover_face(cell, Vector3i.UP)
		if not vehicle.candidate.is_empty() and vehicle.candidate_reason == DesignRules.OK:
			placed = vehicle.place_selected()
			break
	var placed_gun: RobotModule
	for module in vehicle.preview.get_modules():
		if module.type.id == &"vehicle_gun":
			placed_gun = module
	_expect(removed == DesignRules.OK and placed == DesignRules.OK and placed_gun != null and placed_gun.mount != null
		and placed_gun.mount.type.id == &"vehicle_turret",
		"the workshop takes the vehicle's gun off its turret and puts it back on the turret's top, on the turret (took off: %s, put back: %s)" % [
			"OK" if removed == DesignRules.OK else removed, "OK" if placed == DesignRules.OK else placed])
	vehicle.free()


## A workshop, in the tree, editing a copy of a design, with an empty inventory.
func _workshop_of(path: String) -> Workshop:
	var source: RobotDesign = load(path)
	var design := RobotDesign.new()
	design.display_name = source.display_name
	for entry: Dictionary in source.modules:
		design.modules.append(entry.duplicate())
	var workshop := Workshop.new(design, Inventory.new(), Transform3D.IDENTITY)
	root.add_child(workshop)
	return workshop


## Puts the inventory's module of an entry's type back where the entry placed
## it, turned the entry's way, pointing at the faces of cells that look along
## normal, as a player would look for the one where the ghost covers it.
## Returns the workshop's answer.
func _put_back(workshop: Workshop, entry: Dictionary, cells: Array[Vector3i], normal: Vector3i) -> String:
	if not workshop.select(entry["type"]):
		return "no %s in the inventory" % entry["type"]
	while Workshop.FACINGS[workshop.facing_index] != entry["facing"]:
		workshop.turn()
	for cell in cells:
		workshop.hover_face(cell, normal)
		if not workshop.candidate.is_empty() and workshop.candidate["cell"] == entry["cell"]:
			return workshop.place_selected()
	return "no face gives the %s its cell" % entry["type"]


## The cells a design entry's module fills.
static func _cells_of(entry: Dictionary) -> Array[Vector3i]:
	return RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"], entry["facing"]).footprint


## A design's first entry of a module type, or an empty one.
static func _entry_of(design: RobotDesign, type_id: StringName) -> Dictionary:
	for entry in design.modules:
		if entry["type"] == type_id:
			return entry
	return {}


## With no design set the district starts the vehicle; a path set by a check is
## used as it is.
func _check_the_district_starts_the_vehicle() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var layout := arena.layout
	_expect(layout.player_designs == [VEHICLE_DESIGN, TANK_DESIGN],
		"the district's keys choose the vehicle and the tank (%s)" % [layout.player_designs])
	_expect(arena.player.design.resource_path == VEHICLE_DESIGN and arena.player.get_handling() == ModuleType.Handling.CAR,
		"with no design set it starts the vehicle (%s)" % arena.player.design.resource_path)
	arena.free()
	var starter := await _arena(DISTRICT_SCENE, STARTER_DESIGN)
	_expect(starter.player.design.resource_path == STARTER_DESIGN, "a design a check sets is used as it is, the starter too (%s)" % starter.player.design.resource_path)
	starter.free()
	var tank := await _arena(DISTRICT_SCENE, TANK_DESIGN)
	_expect(tank.player.design.resource_path == TANK_DESIGN, "and the tank (%s)" % tank.player.design.resource_path)
	tank.free()


## Key 1 restarts the district with the vehicle and key 2 with the tank; keys 3
## and 4 do nothing there, and the choice survives a restart with R.
func _check_the_district_keys() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	current_scene = arena
	var tank := await _press_key(2)
	_expect(tank != arena and tank.level == "district" and tank.player.design.resource_path == TANK_DESIGN,
		"key 2 restarts the district with the tank (%s)" % tank.player.design.resource_path)
	var vehicle := await _press_key(1)
	_expect(vehicle != tank and vehicle.level == "district" and vehicle.player.design.resource_path == VEHICLE_DESIGN,
		"key 1 restarts it with the vehicle (%s)" % vehicle.player.design.resource_path)
	await _press_key(2)
	var restarted := await _press_action(InputActions.RESTART)
	_expect(restarted != vehicle and restarted.player.design.resource_path == TANK_DESIGN,
		"R restarts the run with the design chosen, the tank (%s)" % restarted.player.design.resource_path)
	_expect(restarted._hint.text == DISTRICT_HINT.replace("steer", "turn"),
		"the hint says how the tank drives (%s)" % restarted._hint.text)
	var before := Arena.player_design_path
	for number in [3, 4]:
		var after := await _press_key(number)
		_expect(after == restarted and Arena.player_design_path == before and after.player.design.resource_path == TANK_DESIGN,
			"key %d does nothing in the district: the same run goes on with the tank" % number)
	current_scene = null
	restarted.free()
	Arena.player_design_path = ""


func _check_the_district_has_no_dummy() -> void:
	for enemies in [false, true]:
		Arena.enemies_enabled = enemies
		var arena := await _arena(DISTRICT_SCENE, "", 30)
		var status: String = "\n".join([arena.combat_hud.wave.text, arena.combat_hud.state.text])
		_expect(arena.dummy == null and not arena.layout.has_dummy and arena.get_node_or_null("Dummy") == null
			and arena.find_children("*", "DummyRobot", true, false).is_empty() and not status.to_lower().contains("dummy") and not status.is_empty(),
			"the district has no dummy, with enemies %s: none stands and the HUD has no dummy (%s)" % [
				"on" if enemies else "off", status.replace("\n", " / ")])
		_expect(arena._hint.text == DISTRICT_HINT, "its hint says how the vehicle drives and names only it and the tank (%s)" % arena._hint.text)
		_expect(arena.end_screen.hint.text.ends_with(": 1 vehicle, 2 tank"),
			"so does the end screen's, with the robots only (%s)" % arena.end_screen.hint.text)
		arena.free()
	Arena.enemies_enabled = false


## Wave 1 is a siege tank, wave 2 two of them; the final wave is the leader, a tank with every
## module at level 3, and a siege tank.
func _check_the_district_waves() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena(DISTRICT_SCENE, "", 0)
	var layout := arena.layout
	_expect(layout.waves == [[SIEGE_TANK], [SIEGE_TANK, SIEGE_TANK], [LEADER_TYPE, SIEGE_TANK]] and Arena.run_waves == layout.waves,
		"the district's run is a siege tank, then two, then a final wave of the leader and a siege tank, and it is the run's (%s)" % [layout.waves])
	await _wait_for_enemies(arena, 1)
	var ids := arena.get_enemies().map(func(enemy: EnemyRobot) -> StringName: return enemy.enemy_type.id)
	_expect(arena.enemies_on and ids == [&"siege_tank"] and arena.leader == null and not arena.is_final_wave(),
		"with enemies on, wave 1 brings one siege tank (%s)" % [ids])

	arena.jump_to_wave(FINAL_WAVE)
	await _wait_for_enemies(arena, 2)
	var leader := arena.leader
	var other: EnemyRobot
	for enemy in arena.get_enemies():
		if enemy != leader:
			other = enemy
	_expect(arena.is_final_wave() and arena.get_enemies().size() == 2 and leader != null and leader.enemy_type.id == &"tank_leader"
		and leader.enemy_type.leader and other != null and other.enemy_type.id == &"siege_tank",
		"the final wave brings the leader and a siege tank (%s)" % [arena.get_enemies().map(func(enemy: EnemyRobot) -> StringName: return enemy.enemy_type.id)])
	var levels := leader.get_modules().map(func(module: RobotModule) -> int: return module.level) if leader else []
	var plain_levels := other.get_modules().map(func(module: RobotModule) -> int: return module.level) if other else []
	_expect(leader != null and not levels.is_empty() and levels.all(func(level: int) -> bool: return level == 3)
		and other != null and plain_levels.all(func(level: int) -> bool: return level == 1),
		"every module of the leader is at level 3 and the siege tank's are at level 1 (leader %s)" % [_count_by(levels)])
	_expect(leader != null and leader.enemy_type.tint == (load(WARLORD_TYPE) as EnemyType).tint and leader.enemy_type.shots_per_weapon == 2
		and leader.core_max_health() > other.core_max_health(),
		"it wears the Warlord's tint, fires two shots a weapon and has a stronger core than the siege tank's (%.0f against %.0f)" % [
			leader.core_max_health() if leader else 0.0, other.core_max_health() if other else 0.0])
	arena.free()
	Arena.enemies_enabled = false


## A run in the district, each wave's enemies destroyed as they stand: a tank,
## the workshop, two tanks, the workshop, then the leader, whose end wins it.
func _check_a_run_in_the_district() -> void:
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var arena := await _arena(DISTRICT_SCENE, "", 0)
	var sizes: Array[int] = []
	var workshops := 0
	while not arena.is_over() and sizes.size() < 5:
		var final := arena.is_final_wave()
		await _wait_for_enemies(arena, arena.wave_types().size())
		sizes.append(arena.get_enemies().size())
		for enemy in arena.get_enemies():
			if not final or enemy == arena.leader:
				enemy.destroy_module(enemy.get_core())
		await _physics_frames(2)
		if arena.phase == Arena.Phase.CLEARED:
			arena.open_workshop()
			if arena.workshop:
				workshops += 1
				arena.workshop.finish()
			await _physics_frames(2)
	_expect(sizes == [1, 2, 2] and workshops == 2 and arena.won,
		"a run is one tank, two tanks, then the leader and a tank (%s), with the workshop after each of the first two (%d), and the leader's end wins it" % [
			sizes, workshops])
	_expect(arena.end_screen.summary.text.contains("Waves cleared 3 of 3") and arena.end_screen.summary.text.contains("Enemies destroyed 4"),
		"the end screen counts its three waves (%s)" % arena.end_screen.summary.text.replace("\n", " | "))
	arena.free()
	paused = false
	Arena.enemies_hold_fire = false
	Arena.enemies_enabled = false


## The leader, alone in front of the player, fires its two shells its type's
## shot_spacing apart, from its one heavy cannon: two shells the player can
## see, not two in one tick on one line that look like one and hit twice.
func _check_the_leader_fires_its_two_shells_apart() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena(DISTRICT_SCENE, "", 0)
	await _wait_for_enemies(arena, 1)
	arena.jump_to_wave(FINAL_WAVE)
	await _wait_for_enemies(arena, 2)
	var leader := arena.keep_only_enemy(&"tank_leader")
	if leader == null:
		_expect(false, "the leader fires its two shells apart (no leader in the final wave)")
		arena.free()
		Arena.enemies_enabled = false
		return
	leader.attacks_enabled = true
	arena.stage_enemy(leader)
	var shots: Array[Dictionary] = []
	leader.shot_fired.connect(func(_enemy: EnemyRobot, weapon: RobotModule, velocity: Vector3) -> void:
		shots.append({"tick": Engine.get_physics_frames(), "weapon": weapon.type.id, "velocity": velocity}))
	var ticks := 0
	while leader.attacks_made == 0 and ticks < WAVE_SECONDS * Engine.physics_ticks_per_second:
		await physics_frame
		ticks += 1
	var spacing := -1.0
	if shots.size() == 2:
		spacing = float(shots[1]["tick"] - shots[0]["tick"]) / Engine.physics_ticks_per_second
	var wanted := leader.enemy_type.shot_spacing
	_expect(shots.size() == 2 and shots.all(func(shot: Dictionary) -> bool: return shot["weapon"] == &"heavy_cannon")
		and wanted > 0.0 and absf(spacing - wanted) <= 1.0 / Engine.physics_ticks_per_second,
		"the leader fires its two heavy shells %.2f s apart, its type's shot spacing of %.2f s (%d shots)" % [spacing, wanted, shots.size()])
	arena.free()
	Arena.enemies_enabled = false


## What the M1 checks rely on: a check that sets run_waves has its waves, in any
## arena; an empty one goes back to the level's.
func _check_the_waves_a_check_sets_are_used_as_they_are() -> void:
	Arena.run_waves = [M1Level.WAVE_1]
	var district := await _arena(DISTRICT_SCENE)
	_expect(Arena.run_waves == [M1Level.WAVE_1] and district.wave_types() == M1Level.WAVE_1,
		"waves a check sets are the run's, in the district too (%s)" % [district.wave_types()])
	district.free()
	Arena.run_waves = []
	var again := await _arena(DISTRICT_SCENE)
	_expect(Arena.run_waves.size() == FINAL_WAVE and again.wave_types() == again.layout.waves[0],
		"an empty setting goes back to the level's waves (%s)" % [again.wave_types()])
	again.free()


## Through a run, in the district with each machine the player may choose: the
## player's robot, wave 1, the final wave and the player's robot again after the
## workshop. None is drawn as plain cubes but the core, the one module type with
## no model, which both machines have always had (it sits inside the hull). The
## weapons keep their joints through the workshop: the tank's turret ring is
## empty at the cell the design places it by.
func _check_no_robot_of_the_district_is_plain_cubes() -> void:
	Arena.enemies_enabled = true
	var plain := {}
	var robots := 0
	var modules := 0
	var unmounted := PackedStringArray()
	for design in [VEHICLE_DESIGN, TANK_DESIGN]:
		var arena := await _arena(DISTRICT_SCENE, design, 0)
		await _wait_for_enemies(arena, 1)
		var seen := _count_plain(arena, plain)
		robots += seen[0]
		modules += seen[1]
		arena.jump_to_wave(FINAL_WAVE)
		await _wait_for_enemies(arena, 2)
		seen = _count_plain(arena, plain)
		robots += seen[0]
		modules += seen[1]
		for enemy in arena.enemies:
			if enemy:
				enemy.attacks_enabled = false
		arena.phase = Arena.Phase.CLEARED
		arena.open_workshop()
		arena.workshop.finish()
		await _physics_frames(5)
		seen = _count_plain(arena, plain)
		robots += seen[0]
		modules += seen[1]
		for weapon in arena.player.get_weapons():
			if weapon.mount == null:
				unmounted.append("%s of the %s" % [weapon.type.id, arena.player.design.display_name])
		arena.free()
	var others := plain.keys().filter(func(id: StringName) -> bool: return not ModuleCatalog.get_type(id).is_core())
	_expect(robots > 0 and others.is_empty(),
		"no robot of the district is drawn as plain cubes but its core: %d robots, %d modules, with no model: %s" % [robots, modules, plain])
	_expect(unmounted.is_empty(),
		"the vehicle's and the tank's guns are still on their turrets after the workshop (loose: %s)" % [unmounted if not unmounted.is_empty() else "none"])
	Arena.enemies_enabled = false


## M1 keeps its four keys with the starter as the default, its three-enemy wave
## 1 and the Warlord's final wave, and its dummy; the district before it leaves
## nothing behind.
func _check_the_m1_arena_is_as_it_was() -> void:
	var arena := await _arena(M1_SCENE)
	var layout := arena.layout
	_expect(arena.level == "m1" and arena.player.design.resource_path == STARTER_DESIGN,
		"scenes/arena.tscn starts the starter by default (%s)" % arena.player.design.resource_path)
	_expect(layout.player_designs == M1Level.PLAYER_DESIGNS and M1Level.PLAYER_DESIGNS == [STARTER_DESIGN, STRIDER_DESIGN, TANK_DESIGN, VEHICLE_DESIGN],
		"it keeps its four designs, the starter, the strider, the tank and the vehicle")
	_expect(layout.waves == [M1Level.WAVE_1, M1Level.FINAL_WAVE] and Arena.run_waves == [M1Level.WAVE_1, M1Level.FINAL_WAVE] and arena.wave_types() == M1Level.WAVE_1,
		"its run is wave 1 and the final wave as ever, after the district's (%s)" % [Arena.run_waves])
	_expect(layout.has_dummy and arena.dummy != null and arena.dummy.alive and arena.get_node_or_null("Dummy") != null,
		"it spawns its dummy")
	_expect(arena._hint.text == M1_HINT, "its hint is as it was (%s)" % arena._hint.text)
	_expect(arena.end_screen.hint.text.ends_with(": 1 starter, 2 robot, 3 tank, 4 vehicle"),
		"the end screen names its four robots (%s)" % arena.end_screen.hint.text)
	current_scene = arena
	var keys := PackedStringArray()
	var designs: Array[String] = M1Level.PLAYER_DESIGNS
	var current := arena
	for number in range(1, designs.size() + 1):
		current = await _press_key(number)
		if current.player.design.resource_path != designs[number - 1]:
			keys.append("%d gave %s" % [number, current.player.design.resource_path])
	_expect(keys.is_empty() and current.dummy != null, "keys 1 to 4 each start their design, the dummy too (wrong: %s)" % [keys if not keys.is_empty() else "none"])
	current_scene = null
	current.free()
	Arena.player_design_path = ""


## Counts into plain, by module type id, the modules with no model of the
## player's robot, the enemies and the dummy, if there is one. Returns how many
## robots and modules were looked at.
func _count_plain(arena: Arena, plain: Dictionary) -> Array[int]:
	var robots: Array[RobotBody] = [arena.player]
	for enemy in arena.get_enemies():
		robots.append(enemy)
	if arena.dummy:
		robots.append(arena.dummy)
	var modules := 0
	for robot in robots:
		for module in robot.get_modules():
			modules += 1
			if module.type.model == null:
				plain[module.type.id] = plain.get(module.type.id, 0) + 1
	return [robots.size(), modules]


## Waits until a number of enemies of the wave stand in the arena, then stops
## their attacks so the checks look at them undisturbed.
func _wait_for_enemies(arena: Arena, count: int) -> void:
	var frames := 0
	while frames < WAVE_SECONDS * 60 and arena.get_enemies().size() < count:
		await physics_frame
		frames += 1
	for enemy in arena.enemies:
		if enemy:
			enemy.attacks_enabled = false


## Presses the key of a design (1 for the first) and returns the arena that runs
## once the scene has been reloaded.
func _press_key(number: int) -> Arena:
	return await _press_action(InputActions.CHOOSE_DESIGN[number - 1])


## Presses an input action the way a player's key does, and returns the arena
## that runs once the scene has been reloaded. reload_current_scene swaps the
## scene at the end of an idle frame, after however many physics frames the
## load lets pass, so the wait is for idle frames: until a new arena runs, or
## RELOAD_FRAMES of them for a key that reloads nothing.
func _press_action(action: StringName) -> Arena:
	var before := current_scene
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var frames := 0
	while frames < RELOAD_FRAMES and not (current_scene is Arena and current_scene != before):
		await process_frame
		frames += 1
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	return current_scene as Arena


static func _count_by(values: Array) -> Dictionary:
	var counts := {}
	for value: Variant in values:
		counts[value] = counts.get(value, 0) + 1
	return counts


## A new arena of a scene with the player's design as given (none: the level's
## own), after it has run a few physics frames.
func _arena(scene: String, design := "", settle_frames := 10) -> Arena:
	Arena.player_design_path = design
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(settle_frames)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
