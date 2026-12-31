extends SceneTree

## M2 stage 1 checks: two arenas. scenes/arena.tscn still opens the M1 arena;
## scenes/district.tscn, the main scene, is a blockout of the industrial
## district with its spawn points. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage1.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
## The room a dummy needs, which the arena asks of every spot a robot starts at.
const SPAWN_ROOM := Arena.DUMMY_ROOM
## The open yard in the middle of the district, at least this wide and deep.
const YARD := Vector3(40.0, 4.5, 40.0)
## How long wave 1 may take to bring its enemies, in seconds.
const WAVE_SECONDS := 10
## The props the blockout stands in for, by the start of their node names.
const PROPS: Array[String] = ["Container", "Barrier", "Tank", "LightPole", "Fence"]
## How many idle frames a scene reload may take before a check gives up on it.
const RELOAD_FRAMES := 60

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	_check_the_main_scene()
	await _check_the_two_scenes()
	await _check_the_m1_layout_is_what_it_was()
	await _check_every_spawn_has_room_and_lies_in_bounds()
	await _check_the_yard_is_open()
	await _check_the_perimeter_is_closed()
	await _check_the_district_has_its_landmarks_and_props()
	await _check_the_workshop_breaks_the_m1_way()
	await _check_wave_one_brings_its_enemies()
	await _check_a_restart_stays_in_the_arena_that_runs()

	print("m2 stage 1: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_main_scene() -> void:
	_expect(ProjectSettings.get_setting("application/run/main_scene") == DISTRICT_SCENE,
		"the main scene is the district: %s" % ProjectSettings.get_setting("application/run/main_scene"))


func _check_the_two_scenes() -> void:
	var m1 := await _arena(M1_SCENE)
	_expect(m1.level == "m1" and m1.house != null and m1.pillar != null,
		"scenes/arena.tscn opens the M1 arena, with its house and its pillar (level %s)" % m1.level)
	m1.free()
	var district := await _arena(DISTRICT_SCENE)
	_expect(district.level == "district" and district.house == null and district.pillar == null,
		"scenes/district.tscn opens the district, without the house and the pillar (level %s)" % district.level)
	district.free()


func _check_the_m1_layout_is_what_it_was() -> void:
	var arena := await _arena(M1_SCENE)
	var layout := arena.layout
	_expect(layout != null and layout.player_spawn == Arena.PLAYER_SPAWN and layout.dummy_spawn == Arena.DUMMY_SPAWN
		and layout.enemy_spawns == Arena.ENEMY_SPAWNS and layout.enemy_view_spot == Arena.ENEMY_VIEW_SPOT
		and layout.enemy_behind_view_spot == Arena.ENEMY_BEHIND_VIEW_SPOT,
		"the M1 layout returns the constants the M1 checks name")
	var problems := _room_problems(arena)
	_expect(problems.is_empty(), "every M1 spawn lies in the M1 bounds and has room for a dummy (problems: %s)" % [problems if not problems.is_empty() else "none"])
	arena.free()


func _check_every_spawn_has_room_and_lies_in_bounds() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var layout := arena.layout
	_expect(layout != null and layout.waves.all(func(wave: Array) -> bool: return wave.size() <= layout.enemy_spawns.size()),
		"the district names a spawn for each enemy of a wave (%d)" % [layout.enemy_spawns.size() if layout else -1])
	_expect(arena.player.global_position.distance_to(layout.player_spawn) < 0.5,
		"the player starts at the district's spawn")
	var problems := _room_problems(arena)
	_expect(problems.is_empty(), "every spawn of the district lies in its bounds and has room for a dummy (problems: %s)" % [problems if not problems.is_empty() else "none"])
	var far := true
	for spawn in layout.enemy_spawns:
		far = far and spawn.distance_to(layout.player_spawn) >= 40.0
	_expect(far, "the player spawns on one side and the enemies on the other, at least 40 m apart")
	arena.free()


func _check_the_yard_is_open() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	_take_robots_off_their_layers(arena)
	await physics_frame
	_expect(arena._has_room(Vector3.ZERO, YARD),
		"the middle of the district is open for %.0f x %.0f m" % [YARD.x, YARD.z])
	arena.free()


## A line from inside, a little past the bounds, must hit something on each
## stretch of every side, low and high.
func _check_the_perimeter_is_closed() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var bounds := arena.layout.bounds
	var space := arena.get_world_3d().direct_space_state
	var gaps := PackedStringArray()
	for height: float in [0.5, 3.0]:
		for step in range(0, int(bounds.size.x) + 1):
			var x := bounds.position.x + step
			for z: float in [bounds.position.z, bounds.end.z]:
				var inward := 1.0 if z == bounds.position.z else -1.0
				if not _hits(space, Vector3(x, height, z + inward * 0.5), Vector3(x, height, z - inward * 3.0)):
					gaps.append("x %.0f at z %.0f, height %.1f" % [x, z, height])
		for step in range(0, int(bounds.size.z) + 1):
			var z := bounds.position.z + step
			for x: float in [bounds.position.x, bounds.end.x]:
				var inward := 1.0 if x == bounds.position.x else -1.0
				if not _hits(space, Vector3(x + inward * 0.5, height, z), Vector3(x - inward * 3.0, height, z)):
					gaps.append("z %.0f at x %.0f, height %.1f" % [z, x, height])
	_expect(gaps.is_empty(), "the perimeter is closed: no gap in the walls (gaps: %s)" % [", ".join(gaps.slice(0, 5)) if not gaps.is_empty() else "none"])
	arena.free()


func _check_the_district_has_its_landmarks_and_props() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var workshop := arena.get_node_or_null("Workshop") as Building
	var second := arena.get_node_or_null("Annex") as Building
	_expect(workshop != null and second != null and not workshop.get_pieces().is_empty() and not second.get_pieces().is_empty(),
		"the district has a workshop and a second building, the annex, made of pieces")
	# Since M2 stage 4 the catwalk is a building of kit pieces, its deck one of them.
	var catwalk := arena.get_node_or_null("Catwalk") as Building
	var deck_piece := catwalk.find_piece("CatwalkDeck") if catwalk else null
	var spans := false
	if workshop and second and deck_piece:
		var deck := deck_piece.box()
		var left := _box_of_building(workshop)
		var right := _box_of_building(second)
		spans = deck.position.x <= left.end.x and deck.end.x >= right.position.x and deck.position.y >= SPAWN_ROOM.y
	_expect(spans, "a catwalk spans the gap between the two buildings, above the head of a robot")
	_expect(arena.get_node_or_null("WaterTower") != null, "the district has a water tower")
	var missing := PackedStringArray()
	for prop in PROPS:
		if arena.get_children().filter(func(child: Node) -> bool: return child.name.begins_with(prop)).is_empty():
			missing.append(prop)
	_expect(missing.is_empty(), "the district has containers, barriers, tanks, light poles and fences (missing: %s)" % [missing if not missing.is_empty() else "none"])
	arena.free()


func _check_the_workshop_breaks_the_m1_way() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var workshop := arena.get_node("Workshop") as Building
	var before := workshop.get_pieces().size()
	for piece_name in ["Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"]:
		workshop.break_piece(workshop.find_piece(piece_name))
	await physics_frame
	_expect(workshop.get_falling().size() > 0 and workshop.get_pieces().size() < before - 2,
		"breaking the two front pillars of a bay brings the floor above down: %d falling" % workshop.get_falling().size())
	arena.free()


func _check_wave_one_brings_its_enemies() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena(DISTRICT_SCENE, 0)
	var frames := 0
	var wave_size: int = arena.layout.waves[0].size()
	while frames < WAVE_SECONDS * 60 and arena.get_enemies().size() < wave_size:
		await physics_frame
		frames += 1
	for enemy in arena.enemies:
		enemy.attacks_enabled = false
	var inside := arena.get_enemies().all(func(enemy: EnemyRobot) -> bool: return arena.layout.bounds.has_point(enemy.global_position))
	_expect(arena.enemies_on and arena.get_enemies().size() == wave_size and inside,
		"with enemies on, wave 1 brings its enemies within %d s, inside the district (after %.1f s)" % [WAVE_SECONDS, frames / 60.0])
	await _physics_frames(60)
	var standing := arena.get_enemies().all(func(enemy: EnemyRobot) -> bool: return enemy.global_position.y < 0.5)
	_expect(arena.get_enemies().size() == wave_size and standing, "they stand on the floor a second later")
	arena.free()
	Arena.enemies_enabled = false


## R and the design keys start a new run in the arena that is running.
func _check_a_restart_stays_in_the_arena_that_runs() -> void:
	for scene: String in [DISTRICT_SCENE, M1_SCENE]:
		var level := "district" if scene == DISTRICT_SCENE else "m1"
		var arena := await _arena(scene)
		current_scene = arena
		arena.restart()
		var fresh := await _scene_after_reload(arena)
		_expect(fresh != null and fresh != arena and fresh.level == level and fresh.layout != null,
			"restarting a run in the %s starts it again in the %s" % [level, level])
		if fresh and fresh != arena:
			var second: String = fresh.layout.player_designs[1]
			fresh.choose_design(1)
			var chosen := await _scene_after_reload(fresh)
			_expect(chosen != null and chosen != fresh and chosen.level == level and chosen.player.design.resource_path == second,
				"choosing a design in the %s keeps the %s" % [level, level])
			Arena.player_design_path = STARTER_DESIGN
			current_scene = null
			if is_instance_valid(chosen):
				chosen.free()
		else:
			current_scene = null
			if is_instance_valid(fresh):
				fresh.free()
		await _physics_frames(1)


## What is wrong with the spots a robot starts at: any outside the bounds or
## without room for a dummy. The robots standing there are put off their layers
## first, or they would fill the room being asked about.
func _room_problems(arena: Arena) -> String:
	_take_robots_off_their_layers(arena)
	var layout := arena.layout
	var spots := {"player": layout.player_spawn, "dummy": layout.dummy_spawn,
		"view": layout.enemy_view_spot, "behind view": layout.enemy_behind_view_spot}
	for i in layout.enemy_spawns.size():
		spots["enemy %d" % i] = layout.enemy_spawns[i]
	var problems := PackedStringArray()
	for spot_name: String in spots:
		var spot: Vector3 = spots[spot_name]
		if not layout.bounds.has_point(spot):
			problems.append("%s %s outside the bounds" % [spot_name, spot])
		if not arena._has_room(spot, SPAWN_ROOM):
			problems.append("%s %s has no room" % [spot_name, spot])
	return ", ".join(problems)


func _take_robots_off_their_layers(arena: Arena) -> void:
	arena.player.collision_layer = 0
	if arena.dummy:
		arena.dummy.collision_layer = 0
	for enemy in arena.get_enemies():
		enemy.collision_layer = 0


static func _hits(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return not space.intersect_ray(query).is_empty()


## The box around every standing piece of a building.
static func _box_of_building(building: Building) -> AABB:
	var box := AABB()
	var first := true
	for piece in building.get_pieces():
		box = piece.box() if first else box.merge(piece.box())
		first = false
	return box


## A new arena of a scene, after it has run a few physics frames.
func _arena(scene: String, settle_frames := 10) -> Arena:
	Arena.player_design_path = STARTER_DESIGN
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


## The arena the tree runs once a reload has put a new one in place of old.
## reload_current_scene swaps the scene at the end of an idle frame, after
## however many physics frames the load lets pass, so the wait is for idle
## frames, at most RELOAD_FRAMES of them.
func _scene_after_reload(old: Arena) -> Arena:
	var frames := 0
	while frames < RELOAD_FRAMES and not (current_scene is Arena and current_scene != old):
		await process_frame
		frames += 1
	return current_scene as Arena
