extends SceneTree

## M2 stage 4b checks: the prototype machines, the robots made only of plain
## cubes, are test fixtures and no longer part of the game. The game's data
## holds only the detailed machines and the module types they use; the
## fixtures folder holds the rest. No file of the game names a file under
## tests/, but the M1 bench, the mount bench and DevRunOptions. A whole run of
## the main scene, its keys, the workshop and the salvage included, meets no
## design, enemy type or module type from outside the game's data. The M1
## bench still starts the starter, with its four keys and its dummy. Run
## headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage4b.gd
## Prints one line per check and exits with code 0 only when all pass.

const ROBOTS_DIR := "res://data/robots"
const ENEMIES_DIR := "res://data/enemies"
const MODULES_DIR := "res://data/modules"
const GAME_ROBOTS: Array[String] = ["tank.tres", "tank_leader.tres", "vehicle.tres"]
const GAME_ENEMIES: Array[String] = ["siege_tank.tres", "tank_leader.tres"]
## The designs whose module types are the game's.
const GAME_DESIGNS: Array[String] = ["res://data/robots/vehicle.tres", "res://data/robots/tank.tres",
	"res://data/robots/tank_leader.tres"]
const FIXTURES_DIR := "res://tests/fixtures/prototypes"
const FIXTURE_ROBOTS: Array[String] = ["player_starter.tres", "strider.tres", "target_dummy.tres", "warlord.tres"]
const FIXTURE_ENEMIES: Array[String] = ["gunner.tres", "walker.tres", "warlord.tres"]
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const M1_HINT := "WASD move | Mouse aim | Left click fire | Hold right click to look round | V view | 1 starter, 2 robot, 3 tank, 4 vehicle | R restart | Esc release mouse"
## The folders of the game, and the files in them that may name a file under
## tests/ (a folder ending in "/" stands for every file in it): the M1 bench,
## the mount bench and DevRunOptions.
const GAME_FOLDERS: Array[String] = ["res://scenes", "res://data", "res://scripts"]
const MAY_NAME_TESTS: Array[String] = [
	"res://scenes/arena.tscn", "res://scripts/levels/m1_level.gd",
	"res://scenes/mount_bench.tscn", "res://scripts/mount_bench/", "res://data/mount_bench/",
	"res://scripts/dev_run_options.gd",
]
## The files that are read as text; the others are models and images.
const TEXT_EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "gdshader", "import", "uid", "cfg", "md"]
## How long a wave may take to bring its enemies, in seconds.
const WAVE_SECONDS := 10

var _failures := 0
## What the run of the main scene met from outside the game's data, and how
## many robots and pieces of salvage it looked at.
var _outside := PackedStringArray()
var _robots_seen := 0
var _salvage_seen := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BonusRules.enabled = false
	# The main scene first, before anything here loads a fixture.
	await _check_a_run_of_the_main_scene_stays_in_the_game()
	_check_the_game_data_holds_only_the_detailed_machines()
	_check_the_fixtures_hold_the_prototype_machines()
	_check_no_game_file_names_a_test_file()
	await _check_the_m1_bench_starts_the_starter()
	Arena.enemies_enabled = true
	Arena.player_design_path = ""
	Arena.run_waves = []

	print("m2 stage 4b: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The main scene with no design set: its four keys, then a whole run with the
## enemies on: wave 1, its turret's salvage collected, the workshop, the final wave and
## the leader destroyed. Every robot that enters the tree, and every piece of
## salvage, is looked at as it comes.
func _check_a_run_of_the_main_scene_stays_in_the_game() -> void:
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	_expect(main.begins_with("res://scenes/") and not main.contains("tests/"), "the main scene is the game's: %s" % main)
	node_added.connect(_look_at)
	Arena.enemies_enabled = true
	Arena.player_design_path = ""
	Arena.run_waves = []
	var arena: Arena = load(main).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _physics_frames(10)
	var keys := PackedStringArray()
	for number in range(1, InputActions.CHOOSE_DESIGN.size() + 1):
		arena = await _press_action(InputActions.CHOOSE_DESIGN[number - 1])
		keys.append("%d %s" % [number, arena.player.design.resource_path.get_file()])
	await _press_action(InputActions.CHOOSE_DESIGN[0])
	arena = current_scene as Arena
	var designs := arena.layout.player_designs.filter(func(path: String) -> bool: return not path.begins_with(ROBOTS_DIR + "/"))
	var waves := PackedStringArray()
	for wave: Array in arena.layout.waves + Arena.run_waves:
		for path: String in wave:
			if not path.begins_with(ENEMIES_DIR + "/"):
				waves.append(path)
	_expect(designs.is_empty() and waves.is_empty() and not arena.layout.has_dummy and arena.dummy == null,
		"its keys choose only designs in data/robots, its waves only enemy types in data/enemies, and it has no dummy (keys: %s; outside: %s)" % [
			", ".join(keys), designs + Array(waves)])

	var cleared := true
	var offered := PackedStringArray()
	for i in arena.layout.waves.size() - 1:
		await _wait_for_enemies(arena, arena.wave_types().size())
		for enemy in arena.get_enemies():
			# Its turret first: what is on it when its core goes is scrap.
			for module in enemy.get_joints():
				enemy.destroy_module(module)
			enemy.destroy_module(enemy.get_core())
		await _physics_frames(30)
		for debris in arena.salvage.duplicate():
			if is_instance_valid(debris):
				arena._collect(debris)
		cleared = cleared and arena.phase == Arena.Phase.CLEARED
		arena.open_workshop()
		if arena.workshop:
			for entry in arena.workshop.inventory.entries():
				if not offered.has(String(entry["type"])):
					offered.append(String(entry["type"]))
				if not _game_type(entry["type"]):
					_outside.append("module %s in the workshop" % entry["type"])
			arena.workshop.finish()
		await _physics_frames(5)
	await _wait_for_enemies(arena, arena.wave_types().size())
	var leader := arena.leader
	for enemy in arena.get_enemies():
		if enemy != leader:
			enemy.destroy_module(enemy.get_core())
	if leader:
		leader.destroy_module(leader.get_core())
	await _physics_frames(2)
	var won := arena.won and arena.waves_cleared == arena.layout.waves.size()

	var cached := PackedStringArray()
	for path in _files_under(FIXTURES_DIR):
		if ResourceLoader.has_cached(path):
			cached.append(path)
	var registered := ModuleCatalog.all_types().filter(func(type: ModuleType) -> bool:
		return not type.resource_path.begins_with(MODULES_DIR + "/")).map(func(type: ModuleType) -> String: return String(type.id))
	node_added.disconnect(_look_at)
	current_scene = null
	arena.free()
	paused = false
	await _physics_frames(1)
	Arena.enemies_enabled = false

	_expect(cleared and won and not offered.is_empty(),
		"a whole run of the main scene: each wave cleared, its salvage taken to the workshop (%s), the final wave's leader destroyed" % ", ".join(offered))
	_expect(_robots_seen > 0 and _salvage_seen > 0 and _outside.is_empty(),
		"through it no robot, enemy type, piece of salvage or workshop entry comes from outside the game's data: %d robots, %d pieces of salvage (outside: %s)" % [
			_robots_seen, _salvage_seen, ", ".join(_outside) if not _outside.is_empty() else "none"])
	_expect(cached.is_empty() and registered.is_empty(),
		"and the game loaded no fixture and added no module type to the catalog (loaded: %s; added: %s)" % [cached, registered])


## Every robot and piece of salvage that enters the tree during the run.
func _look_at(node: Node) -> void:
	if node is RobotBody:
		_robots_seen += 1
		var robot := node as RobotBody
		var design := robot.design
		if robot is DummyRobot:
			_outside.append("a dummy")
		if robot is EnemyRobot:
			var type := (robot as EnemyRobot).enemy_type
			if not type.resource_path.begins_with(ENEMIES_DIR + "/"):
				_outside.append("enemy type %s" % type.resource_path)
			if design == null:
				design = type.design
		if design == null:
			_outside.append("%s with no design" % robot.name)
			return
		if not design.resource_path.is_empty() and not design.resource_path.begins_with(ROBOTS_DIR + "/"):
			_outside.append("design %s" % design.resource_path)
		for entry: Dictionary in design.modules:
			if not _game_type(entry["type"]):
				_outside.append("module %s of %s" % [entry["type"], robot.name])
	elif node is Debris:
		_salvage_seen += 1
		for type in (node as Debris).module_types:
			if not type.resource_path.begins_with(MODULES_DIR + "/"):
				_outside.append("salvage %s" % type.resource_path)


## Whether a module type id names a type of the game's data folder.
func _game_type(id: StringName) -> bool:
	for type in ModuleCatalog.all_types():
		if type.id == id:
			return type.resource_path.begins_with(MODULES_DIR + "/")
	return false


## data/robots and data/enemies hold the detailed machines and nothing else;
## every module type of data/modules is used by one of their designs, and every
## one but the core has a model.
func _check_the_game_data_holds_only_the_detailed_machines() -> void:
	_expect(_listing(ROBOTS_DIR) == GAME_ROBOTS, "data/robots holds only the vehicle, the tank and the leader tank (%s)" % [_listing(ROBOTS_DIR)])
	_expect(_listing(ENEMIES_DIR) == GAME_ENEMIES, "data/enemies holds only the siege tank and the leader tank (%s)" % [_listing(ENEMIES_DIR)])
	var used := {}
	for path in GAME_DESIGNS:
		for entry: Dictionary in (load(path) as RobotDesign).modules:
			used[entry["type"]] = true
	var unused := PackedStringArray()
	var plain := PackedStringArray()
	var found := PackedStringArray()
	for file in _listing(MODULES_DIR):
		var type := load(MODULES_DIR.path_join(file)) as ModuleType
		found.append(String(type.id))
		if not used.has(type.id):
			unused.append(String(type.id))
		if type.model == null and type.id != &"core":
			plain.append(String(type.id))
	_expect(not found.is_empty() and unused.is_empty() and found.has("core"),
		"every module type of data/modules is used by the vehicle, the tank or the leader, the core among them (%d types; unused: %s)" % [
			found.size(), unused if not unused.is_empty() else "none"])
	_expect(plain.is_empty(), "every one but the core has a model (without: %s)" % [plain if not plain.is_empty() else "none"])


## The fixtures folder holds the prototype machines, every module type they
## use that the game's designs do not, and a README that says what they are.
func _check_the_fixtures_hold_the_prototype_machines() -> void:
	var robots := _listing(FIXTURES_DIR.path_join("robots"))
	var enemies := _listing(FIXTURES_DIR.path_join("enemies"))
	_expect(robots == FIXTURE_ROBOTS and enemies == FIXTURE_ENEMIES,
		"tests/fixtures/prototypes holds the starter, the strider, the dummy and the Warlord, and the gunner, walker and Warlord enemy types (%s; %s)" % [robots, enemies])
	var game_types := {}
	for file in _listing(MODULES_DIR):
		game_types[(load(MODULES_DIR.path_join(file)) as ModuleType).id] = true
	var needed := {}
	for file in robots:
		for entry: Dictionary in (load(FIXTURES_DIR.path_join("robots").path_join(file)) as RobotDesign).modules:
			if not game_types.has(entry["type"]):
				needed[String(entry["type"])] = true
	var kept := PackedStringArray()
	for file in _listing(FIXTURES_DIR.path_join("modules")):
		kept.append(String((load(FIXTURES_DIR.path_join("modules").path_join(file)) as ModuleType).id))
	var wanted: Array = needed.keys()
	wanted.sort()
	kept.sort()
	_expect(not wanted.is_empty() and Array(kept) == wanted,
		"and the module types only they use (%s)" % ", ".join(kept))
	var enemy_designs := PackedStringArray()
	for file in enemies:
		var design_path := (load(FIXTURES_DIR.path_join("enemies").path_join(file)) as EnemyType).design.resource_path
		if not design_path.begins_with(FIXTURES_DIR + "/robots/"):
			enemy_designs.append(design_path)
	_expect(enemy_designs.is_empty(), "each of those enemy types is built on a fixture design (other: %s)" % [
		enemy_designs if not enemy_designs.is_empty() else "none"])
	var readme := FileAccess.get_file_as_string(FIXTURES_DIR.path_join("README.md"))
	_expect(readme.contains("test fixtures") and readme.contains("not game content"),
		"its README says they are test fixtures, not game content")


## No file under scenes/, data/ or scripts/ names a file under tests/, by path
## or by uid, but those MAY_NAME_TESTS lists.
func _check_no_game_file_names_a_test_file() -> void:
	# A test file's uid: a script's is in its .uid file, a resource's or a
	# scene's in its first line.
	var test_uids := PackedStringArray()
	for path in _files_under("res://tests"):
		if path.get_extension() not in ["uid", "tres", "tscn"]:
			continue
		var head := _text_of(path).get_slice("\n", 0)
		var at := head.find("uid://")
		if at >= 0:
			test_uids.append(head.substr(at).get_slice("\"", 0).strip_edges())
	var naming := PackedStringArray()
	var allowed := PackedStringArray()
	var read := 0
	for folder in GAME_FOLDERS:
		for path in _files_under(folder):
			if path.get_extension() not in TEXT_EXTENSIONS:
				continue
			read += 1
			var text := _text_of(path)
			var names_tests := text.contains("res://tests/")
			for uid in test_uids:
				names_tests = names_tests or text.contains(uid)
			if not names_tests:
				continue
			if MAY_NAME_TESTS.any(func(may: String) -> bool: return path == may or (may.ends_with("/") and path.begins_with(may))):
				allowed.append(path.trim_prefix("res://"))
			else:
				naming.append(path.trim_prefix("res://"))
	_expect(read > 0 and naming.is_empty(),
		"no file under scenes/, data/ or scripts/ names a file under tests/ but the M1 bench, the mount bench and DevRunOptions: %d files read, %d test uids looked for (naming: %s; allowed and naming: %s)" % [
			read, test_uids.size(), naming if not naming.is_empty() else "none", ", ".join(allowed)])


## The M1 bench, scenes/arena.tscn, starts the starter by default, its four
## keys choose the starter, the strider, the tank and the vehicle, and its
## dummy stands; its designs, waves and dummy come from the fixtures.
func _check_the_m1_bench_starts_the_starter() -> void:
	Arena.enemies_enabled = false
	Arena.player_design_path = ""
	Arena.run_waves = []
	var arena: Arena = load(M1_SCENE).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	var layout := arena.layout
	_expect(arena.level == "m1" and arena.player.design.resource_path == STARTER_DESIGN and arena.player.get_modules().size() == 7,
		"the M1 bench starts the starter by default, all its modules built (%s)" % arena.player.design.resource_path)
	_expect(layout.player_designs == [STARTER_DESIGN, STRIDER_DESIGN, TANK_DESIGN, VEHICLE_DESIGN] and arena._hint.text == M1_HINT,
		"its four keys choose the starter and the strider from the fixtures, the tank and the vehicle, as its hint says (%s)" % arena._hint.text)
	var fixture_waves := true
	for wave: Array in layout.waves:
		fixture_waves = fixture_waves and wave.any(func(path: String) -> bool: return path.begins_with(FIXTURES_DIR + "/enemies/"))
	_expect(layout.waves.size() == 2 and fixture_waves and Arena.run_waves == layout.waves,
		"its waves bring fixture enemies, as a run's (%s)" % [layout.waves])
	_expect(layout.has_dummy and arena.dummy != null and arena.dummy.alive and arena.dummy.design.resource_path == DUMMY_DESIGN,
		"its dummy stands, the fixture dummy (%s)" % (arena.dummy.design.resource_path if arena.dummy else "none"))
	current_scene = arena
	var wrong := PackedStringArray()
	var current := arena
	for number in range(1, layout.player_designs.size() + 1):
		current = await _press_action(InputActions.CHOOSE_DESIGN[number - 1])
		if current.player.design.resource_path != layout.player_designs[number - 1] or current.dummy == null:
			wrong.append("%d gave %s" % [number, current.player.design.resource_path])
	_expect(wrong.is_empty(), "keys 1 to 4 each start their design on the bench, the dummy too (wrong: %s)" % [
		wrong if not wrong.is_empty() else "none"])
	current_scene = null
	current.free()
	await _physics_frames(1)


## The file names in a folder, sorted, with what an export adds trimmed.
func _listing(folder: String) -> Array[String]:
	var names: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		names.append(file.trim_suffix(".remap"))
	names.sort()
	return names


## Every file under a folder, at any depth, as res:// paths.
func _files_under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_files_under(folder.path_join(sub)))
	return found


func _text_of(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## Waits until a number of enemies of the wave stand in the arena, then stops
## their attacks, so the player's robot lives through the run.
func _wait_for_enemies(arena: Arena, count: int) -> void:
	var frames := 0
	while frames < WAVE_SECONDS * 60 and arena.get_enemies().size() < count:
		await physics_frame
		frames += 1
	for enemy in arena.enemies:
		if enemy:
			enemy.attacks_enabled = false


## Presses an input action the way a player's key does, and returns the arena
## that runs once the scene has been reloaded, or a second later if it is not:
## the district takes longer to load than a few frames.
func _press_action(action: StringName) -> Arena:
	var before := current_scene
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	for i in 60:
		await physics_frame
		if current_scene != before and current_scene is Arena:
			break
	await _physics_frames(5)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	return current_scene as Arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
