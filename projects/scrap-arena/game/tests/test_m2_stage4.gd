extends SceneTree

## M2 stage 4 checks: the building kit and visible breaking. The kit's pieces
## are modelled by art/kit/build_kit.py and cut into cubes (into pre-cut
## fragments before cube structures 1b); the district's buildings and
## landmarks are assembled from them and still stand and fall by the M1 rule.
## A broken piece's cubes fly off (it split into its fragments before cube
## structures 1b, task 1); a damaged piece shows cracks. Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_m2_stage4.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const SURFACE_SHADER := "res://shaders/surface.gdshader"
## The kit, by the id of each piece type in data/structures/.
const KIT: Array[StringName] = [&"brick_wall", &"window_wall", &"concrete_wall", &"floor_slab", &"concrete_pillar",
	&"steel_beam", &"steel_column", &"stairs", &"corrugated_roof", &"railing", &"fence_panel", &"light_pole",
	&"barrier", &"container", &"storage_tank"]
## The pieces the two landmarks, modelled whole, are divided into.
const LANDMARK_PIECES: Array[StringName] = [&"catwalk_deck", &"catwalk_leg", &"water_tower_leg", &"water_tower_tank",
	&"water_tower_roof"]
## The district's buildings, by node name, and the landmarks among them.
const BUILDINGS: Array[String] = ["Workshop", "Annex", "Catwalk", "WaterTower"]
## The surface shader's instance uniforms that pin a mesh's wear to its rest frame.
const REST_UNIFORMS: Array[StringName] = [&"rest_x", &"rest_y", &"rest_z", &"rest_origin"]
## Fragments must be at rest, not frozen by the time limit, within this long.
const SETTLE_SECONDS := 10.0
## A fragment whose largest extent is under this settles where robots pass.
const SMALL := 1.0
## How far a robot must get through a pile of small debris in DRIVE_SECONDS.
const THROUGH := 3.0
const DRIVE_SECONDS := 2.0
## Kit pieces stand this far apart in the test world, so they never meet.
const SPACING := 24.0
## The workshop's ground walls with room on both sides when its whole ground
## floor breaks: the walls whose fall way the building chose for their
## fragments (see Building._fall_way), before a broken kit piece went as its
## cubes (cube structures 1b, task 1).
const BOTH_WAYS: Array[String] = ["Bay1GroundWallBack0", "Bay1GroundWallBack1", "Bay1GroundWallRight0"]
## Fall ways of those walls that, the ground floor broken in the collapse
## bench's order, jammed a fragment of a pillar in debris (final review, I2):
## the solver flipped it between two poses every tick, and only
## MAX_FALL_SECONDS stopped it. Since task 1 they push the walls' cubes.
const JAMMING_FALLS: Array[Dictionary] = [
	{"Bay1GroundWallBack0": Vector3.FORWARD, "Bay1GroundWallBack1": Vector3.BACK, "Bay1GroundWallRight0": Vector3.RIGHT},
	{"Bay1GroundWallBack0": Vector3.BACK, "Bay1GroundWallBack1": Vector3.FORWARD, "Bay1GroundWallRight0": Vector3.RIGHT},
]

## Two collapses of the workshop come to rest the same way when each body
## rests within this many metres of where it did the other time, and leans
## within this many radians of how it leant.
const SAME_WAY := 0.3
const SAME_LEAN := PI / 18.0

var _failures := 0
var _world: Node3D


## Breaks a building's whole ground floor from inside a physics frame, in one
## batch, as the collapse bench does (DevRunOptions._track_collapse), each piece pushed as
## pushes gives by its name, or not at all; or, with cut set, cuts each ground
## piece through along its bottom row of cubes instead, in the same batch.
## Records the physics frame of the break, the names of the pieces that fell,
## sorted, the bodies that fell, and how many of them fell without cubes (a
## pre-cut fragment did, before cube structures 1b, task 5; every kit piece
## and part falls with its cubes).
class GroundBreaker extends Node:
	var building: Building
	var pushes := {}
	var cut := false
	var fell: Array[String] = []
	var bodies: Array[FallingPiece] = []
	var without_cubes := 0
	var broke_at := -1

	func _ready() -> void:
		building.pieces_fell.connect(func(fallen: Array[FallingPiece]) -> void:
			for body in fallen:
				fell.append(String(body.name))
				bodies.append(body)
				if body.cubes == null or body.cubes.standing_count() == 0:
					without_cubes += 1
			fell.sort())

	func _physics_process(_delta: float) -> void:
		if broke_at >= 0:
			return
		broke_at = Engine.get_physics_frames()
		Building.batch(func() -> void:
			for piece in building.ground_pieces():
				if not cut:
					building.break_piece(piece, pushes.get(String(piece.name), Vector3.ZERO))
					continue
				for cell in piece.cubes.standing_cells():
					if cell.y == 0:
						piece.damage_cell(cell, INF))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	_check_the_kit()
	_build_world()
	await _physics_frames(2)
	await _check_the_m1_rule()
	_check_turned_pieces()
	await _check_fragments()
	_check_cracks()
	_world.free()
	await _check_the_district_is_built_from_the_kit()
	await _check_small_debris_never_blocks(VEHICLE_DESIGN, "the vehicle")
	await _check_small_debris_never_blocks(STARTER_DESIGN, "the starter on legs")
	await _check_a_framed_wall_falls_out()
	await _check_the_catwalk_falls_on_an_enemy()
	await _check_spawns_stay_clear_after_the_workshop_falls()
	await _check_a_jammed_fragment_comes_to_rest()
	await _check_the_workshop_falls_the_same_way_every_time()
	await _check_the_m1_house_is_untouched()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 4: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Every kit piece and landmark piece has its model, its cube model with
## cubes, every one in the piece's grid, a size on the 0.5 m grid and a
## surface drawn by its material. Before cube structures 1b, task 5, the check
## asked for its pre-cut fragments, at least two and all inside its box, in
## place of its cubes.
func _check_the_kit() -> void:
	var wrong := PackedStringArray()
	var counts := PackedStringArray()
	for id in KIT + LANDMARK_PIECES:
		var type := _kit_type(id)
		if type == null:
			wrong.append("%s missing" % id)
			continue
		var problem := ""
		if type.id != id:
			problem = "id %s" % type.id
		elif type.model == null or type.cube_model == null:
			problem = "no model or no cube model"
		elif not _on_grid(type.size):
			problem = "size %s off the 0.5 m grid" % type.size
		elif type.surface.is_empty() or type.material == null:
			problem = "no surface or material"
		else:
			var cells := type.cube_cells()
			var grid := Vector3i((type.size / PieceType.CELL).round())
			var outside := cells.filter(func(cell: Vector3i) -> bool:
				return cell.x < 0 or cell.y < 0 or cell.z < 0 or cell.x >= grid.x or cell.y >= grid.y or cell.z >= grid.z)
			if cells.size() < 2:
				problem = "%d cubes" % cells.size()
			elif not outside.is_empty():
				problem = "%d cubes outside its %s grid" % [outside.size(), grid]
			else:
				counts.append("%s %d" % [id, cells.size()])
		if not problem.is_empty():
			wrong.append("%s: %s" % [id, problem])
	_expect(wrong.is_empty(),
		"each kit piece (walls plain, with window and concrete, slab, pillar, beam, column, stairs, roof, railing, fence, light pole, barrier, container, tank) and each landmark piece has a model, cubes in its grid and a size on the 0.5 m grid (wrong: %s; cubes: %s)" % [
			", ".join(wrong) if not wrong.is_empty() else "none", ", ".join(counts)])


## The M1 rule with kit pieces: a wall on a floor slab on two pillars at
## opposite corners stands; breaking both pillars drops the slab and the wall.
func _check_the_m1_rule() -> void:
	var pillar := _kit_type(&"concrete_pillar")
	var slab := _kit_type(&"floor_slab")
	var wall := _kit_type(&"brick_wall")
	var building := Building.new()
	building.name = "RuleBuilding"
	_world.add_child(building)
	var half := (slab.size - pillar.size) * 0.5
	var slab_y := pillar.size.y + slab.size.y * 0.5
	var origin := Vector3(-60.0, 0.0, -60.0)
	building.build_from([
		{"type": pillar, "name": "PillarA", "center": origin + Vector3(-half.x, pillar.size.y * 0.5, -half.z), "yaw_quarters": 0},
		{"type": pillar, "name": "PillarB", "center": origin + Vector3(half.x, pillar.size.y * 0.5, half.z), "yaw_quarters": 0},
		{"type": slab, "name": "Slab", "center": origin + Vector3(0.0, slab_y, 0.0), "yaw_quarters": 0},
		{"type": wall, "name": "Wall", "center": origin + Vector3(0.0, slab_y + (slab.size.y + wall.size.y) * 0.5, 0.0), "yaw_quarters": 0},
	])
	await _physics_frames(30)
	var stands := building.get_pieces().size() == 4 and building.get_falling().is_empty() \
		and building.rests_on(building.find_piece("Slab")) == ["PillarA", "PillarB"] \
		and building.rests_on(building.find_piece("Wall")) == ["Slab"]
	_expect(stands, "a kit wall on a kit floor slab on two kit pillars at opposite corners stands (%d pieces, %d falling)" % [
		building.get_pieces().size(), building.get_falling().size()])
	var fell: Array[String] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
		for body in bodies:
			fell.append(String(body.name)))
	var slab_top := building.find_piece("Slab").box().end.y
	building.break_piece(building.find_piece("PillarA"))
	building.break_piece(building.find_piece("PillarB"))
	# Those that fall now: landing breaks them into parts (D9b), which fall anew.
	var fell_first := fell.duplicate()
	fell_first.sort()
	await _wait_for_rest([building])
	var dropped := building.get_node_or_null("Slab") as FallingPiece
	var drop := slab_top - (dropped.global_position.y + slab.size.y * 0.5) if dropped else 0.0
	_expect(fell_first == ["Slab", "Wall"] and building.get_pieces().is_empty() and drop > pillar.size.y * 0.5,
		"breaking both pillars drops the slab and the wall, the pillars gone as their cubes (fell: %s; the slab came down %.1f m)" % [fell_first, drop])
	building.queue_free()
	await _physics_frames(1)


## A quarter turn turns the model, and its box stays axis-aligned with x and
## z swapped; build_from places pieces by name.
func _check_turned_pieces() -> void:
	var wall := _kit_type(&"brick_wall")
	var building := Building.new()
	building.name = "TurnedBuilding"
	_world.add_child(building)
	var straight := building.add_piece(wall, "Straight", Vector3(60.0, wall.size.y * 0.5, 60.0), wall.size)
	var turned := building.add_piece(wall, "Turned", Vector3(70.0, wall.size.y * 0.5, 60.0), wall.size, 1)
	var swapped := Vector3(wall.size.z, wall.size.y, wall.size.x)
	var model_turned := turned.global_basis.x.is_equal_approx(Vector3.FORWARD) or turned.global_basis.x.is_equal_approx(Vector3.BACK)
	_expect(straight.box().size.is_equal_approx(wall.size) and turned.box().size.is_equal_approx(swapped) and model_turned
		and _same_frame(_pinned_frame(_view_of(turned)), turned.global_transform),
		"a wall turned a quarter has its box %s, x and z swapped from %s, its model turned and its wear pinned where it stands" % [
			turned.box().size, straight.box().size])
	building.free()


## Breaking a kit piece throws its cubes off (cube structures 1b, task 1; it
## broke into its fragments before): one CubeFragment for each of its cubes,
## or every k-th past CubeFragment.MAX_ALIVE (D14), each showing its cube's
## mesh with its wear pinned where the cube was in the piece's rest frame,
## each piece broken in a physics frame of its own (the frame's budget,
## CubeHits.budget_left, is shared by all the pieces broken in it),
## drawn by the surface shader. No falling body is made, the fragments touch
## only the world, and none is left once their lifetime is over.
func _check_fragments() -> void:
	var spawned: Array[CubeFragment] = []
	var falling := [0]
	var on_spawn := func(node: Node) -> void:
		if node is CubeFragment:
			spawned.append(node)
		elif node is FallingPiece:
			falling[0] += 1
	_world.child_entered_tree.connect(on_spawn)
	var wrong_counts := PackedStringArray()
	var unpinned := PackedStringArray()
	var unshaded := PackedStringArray()
	var buildings: Array[Building] = []
	var ids := KIT + LANDMARK_PIECES
	for i in ids.size():
		var type := _kit_type(ids[i])
		var building := Building.new()
		building.name = "Lone%s" % String(ids[i]).to_pascal_case()
		_world.add_child(building)
		var center := Vector3((i % 5 - 2) * SPACING, type.size.y * 0.5, (i / 5 - 2) * SPACING)
		building.add_piece(type, "Piece", center, type.size)
		buildings.append(building)
	await _physics_frames(5)
	var all_fragments: Array[CubeFragment] = []
	var touching := 0
	for i in ids.size():
		var building := buildings[i]
		var piece := building.find_piece("Piece")
		var rest := piece.rest_frame
		var cell_of := {}
		for cell: Vector3i in piece.type.cube_pieces():
			cell_of[piece.type.cube_pieces()[cell]] = cell
		var cubes := piece.type.cube_cells().size()
		var step := ceili(float(cubes) / CubeFragment.MAX_ALIVE)
		var expected := ceili(float(cubes) / step)
		# A physics frame of its own, so the frame's spawn budget is whole.
		await physics_frame
		spawned.clear()
		building.break_piece(piece)
		if spawned.size() != expected:
			wrong_counts.append("%s %d of %d" % [ids[i], spawned.size(), expected])
		for fragment in spawned:
			var cell: Variant = cell_of.get(fragment.view.mesh)
			if cell == null or not _same_frame(_pinned_frame(fragment.view), rest * piece.cubes.cube_transform(cell)):
				unpinned.append(String(ids[i]))
			if not _drawn_by_surfaces(fragment.view):
				unshaded.append(String(ids[i]))
			if fragment.collision_layer != 0 or fragment.collision_mask != Layers.WORLD:
				touching += 1
		all_fragments.append_array(spawned)
	_world.child_entered_tree.disconnect(on_spawn)
	_expect(wrong_counts.is_empty() and not all_fragments.is_empty() and falling[0] == 0,
		"breaking each kit and landmark piece throws a cube fragment for each of its cubes, every k-th past %d, %d in all, and no falling body (%d) (wrong: %s)" % [
			CubeFragment.MAX_ALIVE, all_fragments.size(), falling[0], ", ".join(wrong_counts) if not wrong_counts.is_empty() else "none"])
	_expect(unpinned.is_empty() and unshaded.is_empty(),
		"each cube fragment shows a cube of its piece, its wear pinned to where the cube was in its piece's rest frame, and draws with the surface materials (unpinned: %s, other materials: %s)" % [
			", ".join(unpinned) if not unpinned.is_empty() else "none", ", ".join(unshaded) if not unshaded.is_empty() else "none"])
	_expect(touching == 0, "every cube fragment, as it is thrown, is on no layer and meets only the world, so no robot, shot or aim meets it (wrong: %d)" % touching)
	var robot_masks := [Layers.AIMABLE, Layers.PLAYER_SHOTS, Layers.ENEMY_SHOTS]
	_expect(robot_masks.all(func(mask: int) -> bool: return (mask & Layers.DEBRIS) == 0) and Layers.DEBRIS == 16,
		"DEBRIS is layer bit 16, and neither the aim nor any shot touches it")
	await create_timer(CubeFragment.LIFETIME + CubeFragment.SHRINK_SECONDS).timeout
	await _physics_frames(2)
	var left := all_fragments.filter(func(fragment: Variant) -> bool: return is_instance_valid(fragment))
	_expect(left.is_empty(), "%.1f s later none of the cube fragments is left (%d)" % [CubeFragment.LIFETIME + CubeFragment.SHRINK_SECONDS, left.size()])
	for building in buildings:
		building.queue_free()
	await _physics_frames(1)


## A piece shows no cracks until it is down to 60% of its health, then more
## and more as it loses the rest; the crack uniform follows. The health is
## its cubes' (cube structures 1b, task 1, D3; it was the piece's whole health
## before): each cube loses the share given.
func _check_cracks() -> void:
	var building := Building.new()
	building.name = "CrackBuilding"
	_world.add_child(building)
	var type := _kit_type(&"brick_wall")
	var piece := building.add_piece(type, "Wall", Vector3(0.0, type.size.y * 0.5, 80.0), type.size)
	var wear := func(share: float) -> void:
		Building.batch(func() -> void:
			for cell in type.cube_cells():
				piece.damage_cell(cell, type.cube_max_health(cell) * share))
	var full := piece.crack_amount()
	wear.call(0.3)
	var lightly := piece.crack_amount()
	var uniform_light := float(_view_of(piece).get_instance_shader_parameter(&"crack"))
	wear.call(0.2)
	var half := piece.crack_amount()
	var uniform_half := float(_view_of(piece).get_instance_shader_parameter(&"crack"))
	wear.call(0.4)
	var nearly := piece.crack_amount()
	_expect(is_zero_approx(full) and is_zero_approx(lightly) and is_zero_approx(uniform_light) and half > 0.0
		and is_equal_approx(uniform_half, half) and nearly > half and nearly <= 1.0 and piece.cubes.standing_count() == type.cube_cells().size(),
		"cracks: %.2f at full health, %.2f at 70%%, %.2f at 50%% (uniform %.2f), %.2f at 10%%, of the health of its cubes, none lost" % [
			full, lightly, half, uniform_half, nearly])
	building.free()


## The district's buildings and landmarks are made of kit pieces, stand when
## built, overlap nothing, and the catwalk's deck is level with the floors it
## joins. Every piece is pinned where it stands and draws with the surfaces.
func _check_the_district_is_built_from_the_kit() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var buildings: Array[Building] = []
	buildings.assign(arena.find_children("*", "Building", false, false))
	var missing := BUILDINGS.filter(func(building_name: String) -> bool: return arena.get_node_or_null(building_name) == null)
	var not_kit := PackedStringArray()
	var unpinned := PackedStringArray()
	var falling := 0
	var pieces: Array[BuildingPiece] = []
	for building in buildings:
		falling += building.get_falling().size()
		for piece in building.get_pieces():
			pieces.append(piece)
			if piece.type.model == null or piece.type.cube_model == null:
				not_kit.append(String(piece.name))
			elif not _same_frame(_pinned_frame(_view_of(piece)), piece.global_transform) or not _drawn_by_surfaces(_view_of(piece)):
				unpinned.append(String(piece.name))
	_expect(missing.is_empty() and not_kit.is_empty() and not pieces.is_empty(),
		"the district's %d buildings, the workshop, the annex, the catwalk and the water tower among them, are made only of kit pieces (%d pieces; missing: %s, not kit: %s)" % [
			buildings.size(), pieces.size(), missing, ", ".join(not_kit.slice(0, 5)) if not not_kit.is_empty() else "none"])
	var placements := {"Workshop": DistrictBuildings.workshop(), "Annex": DistrictBuildings.annex(),
		"Catwalk": DistrictBuildings.catwalk(), "WaterTower": DistrictBuildings.water_tower()}
	var short := PackedStringArray()
	for building_name: String in placements:
		var building := arena.get_node_or_null(building_name) as Building
		if building == null or building.get_pieces().size() != (placements[building_name] as Array).size():
			short.append(building_name)
	_expect(falling == 0 and short.is_empty(),
		"every building stands as built: nothing falls, and each landmark keeps all its placements (falling %d; short: %s)" % [
			falling, short if not short.is_empty() else "none"])
	var overlaps := PackedStringArray()
	for i in pieces.size():
		for j in range(i + 1, pieces.size()):
			var overlap := pieces[i].box().intersection(pieces[j].box())
			if overlap.size.x > 0.01 and overlap.size.y > 0.01 and overlap.size.z > 0.01:
				overlaps.append("%s/%s" % [pieces[i].name, pieces[j].name])
	_expect(overlaps.is_empty(), "no two pieces of the district overlap (overlaps: %s)" % [", ".join(overlaps.slice(0, 5)) if not overlaps.is_empty() else "none"])
	_expect(unpinned.is_empty(), "every district piece's wear is pinned where it stands, and it draws with the surface materials (wrong: %s)" % [
		", ".join(unpinned.slice(0, 5)) if not unpinned.is_empty() else "none"])
	var deck := _piece_of(arena, "Catwalk", "CatwalkDeck")
	var floor := _piece_of(arena, "Workshop", "Bay1Floor")
	var roof := _piece_of(arena, "Annex", "Roof")
	var level := deck != null and floor != null and roof != null and is_equal_approx(deck.box().end.y, floor.box().end.y) \
		and is_equal_approx(deck.box().end.y, roof.box().end.y)
	_expect(level and deck.box().position.y >= Arena.DUMMY_ROOM.y,
		"the catwalk's deck is level with the workshop's upper floor and the annex's roof, above a robot's head (deck top %.2f, floor %.2f, roof %.2f)" % [
			deck.box().end.y if deck else -1.0, floor.box().end.y if floor else -1.0, roof.box().end.y if roof else -1.0])
	arena.free()


## A robot driven forward through a pile of small debris passes through it.
## The small debris is the kit's cubes flying off (cube structures 1b, task
## 1; it was the kit's small fragments, settled on DEBRIS, before): cube
## fragments thrown in front of it, which touch only the world.
func _check_small_debris_never_blocks(design: String, label: String) -> void:
	Arena.player_design_path = design
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	var start := Vector3(0.0, 0.05, 12.0)
	arena.teleport_player(start, 0.0)
	var cubes: Array[Mesh] = []
	for id in KIT + LANDMARK_PIECES:
		var type := _kit_type(id)
		for cell in type.cube_cells().slice(0, 3):
			cubes.append(type.cube_pieces()[cell])
	var pile: Array[CubeFragment] = []
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 60:
		var mesh := cubes[i % cubes.size()]
		var place := Transform3D(Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU)),
			start + Vector3(random.randf_range(-2.0, 2.0), random.randf_range(0.5, 2.5), random.randf_range(-7.0, -2.5)))
		pile.append(CubeFragment.spawn(arena, place, mesh, Vector3.ZERO, 20.0, PieceType.CELL))
	# Fallen to the floor, half a second short of their shrinking.
	await _physics_frames(int(0.5 * Engine.physics_ticks_per_second))
	var world_only := pile.all(func(fragment: CubeFragment) -> bool:
		return fragment.collision_layer == 0 and fragment.collision_mask == Layers.WORLD)
	var robot := arena.player
	var from := robot.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(int(DRIVE_SECONDS * Engine.physics_ticks_per_second))
	Input.action_release(InputActions.MOVE_FORWARD)
	var moved := -(robot.global_position.z - from.z)
	_expect(world_only and moved > THROUGH,
		"%s driven forward through a pile of %d cube fragments, all on no layer and meeting only the world, gets %.1f m in %.0f s" % [
			label, pile.size(), moved, DRIVE_SECONDS])
	arena.free()
	await _physics_frames(2)


## The catwalk, its legs broken, falls on a siege tank staged beneath it and
## damages it.
func _check_the_catwalk_falls_on_an_enemy() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena(DISTRICT_SCENE)
	var frames := 0
	while arena.get_enemies().size() < arena.wave_types().size() and frames < 600:
		await physics_frame
		frames += 1
	var enemy := arena.keep_only_enemy(&"siege_tank")
	var catwalk := arena.get_node_or_null("Catwalk") as Building
	var deck := catwalk.find_piece("CatwalkDeck") if catwalk else null
	if enemy == null or deck == null:
		_expect(false, "the catwalk falls on a siege tank staged beneath it (no %s)" % ("siege tank" if enemy == null else "catwalk deck"))
		arena.free()
		Arena.enemies_enabled = false
		return
	enemy.attacks_enabled = false
	enemy.target = null
	arena.teleport_player(arena.layout.player_spawn, 0.0)
	var under := deck.box().get_center()
	enemy.global_position = Vector3(under.x, 0.05, under.z)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()
	await _physics_frames(30)
	var bounds := enemy.get_bounds()
	var beneath := enemy.global_position.y + bounds.end.y < deck.box().position.y
	var before := _total_health(enemy)
	for piece in catwalk.get_pieces():
		if piece.name.begins_with("CatwalkLeg"):
			catwalk.break_piece(piece)
	await _wait_for_rest([catwalk])
	var after := _total_health(enemy) if is_instance_valid(enemy) else 0.0
	var deck_body := catwalk.get_node_or_null("CatwalkDeck") as FallingPiece
	_expect(beneath and after < before and deck_body != null and deck_body.damage_dealt > 0.0,
		"the catwalk, its legs broken, falls on a siege tank staged beneath it: health %.0f to %.0f, the deck dealt %.0f" % [
			before, after, deck_body.damage_dealt if deck_body else 0.0])
	arena.free()
	Arena.enemies_enabled = false
	await _physics_frames(2)


## A wall between a pillar and another wall, under a roof, cut through along
## its bottom row: each of its bottom cubes destroyed in one batch
## (BuildingPiece.damage_cell, unbounded damage, the cube pushed away from the
## yard). What is left of it no longer stands on the ground: it alone falls,
## out of its frame and whole, as one body with every cube the cut left it,
## and settles below where it stood, before MAX_FALL_SECONDS; the rest of the
## annex stands and nothing is left falling (cube structures 1b, task 2;
## before task 1 it was broken into its fragments, and those from above its
## middle came down below it; in task 1 it went as its cubes; until task 5 the
## body was checked not to be a pre-cut fragment, and now it is checked to
## hold the cubes left).
func _check_a_framed_wall_falls_out() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var annex := arena.get_node("Annex") as Building
	var wall := annex.find_piece("WallFront1")
	var stood := wall.global_position
	var built := wall.cubes.standing_count()
	var bottom := wall.cubes.standing_cells().filter(func(cell: Vector3i) -> bool: return cell.y == 0)
	var fell: Array[FallingPiece] = []
	annex.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies))
	var standing := annex.get_pieces().size()
	Building.batch(func() -> void:
		for cell: Vector3i in bottom:
			wall.damage_cell(cell, INF, Vector3(0.0, 0.0, -6.0)))
	var bodies := fell.filter(func(body: FallingPiece) -> bool: return String(body.name) == "WallFront1")
	var body: FallingPiece = bodies.front() if not bodies.is_empty() else null
	var seconds := await _wait_for_rest([annex])
	var drop := stood.y - body.global_position.y if body else 0.0
	var kept := body.cubes.standing_count() if body and body.cubes else 0
	_expect(body != null and fell.size() == 1 and kept == built - bottom.size() and body.is_settled
		and body._age < FallingPiece.MAX_FALL_SECONDS - 0.001 and drop >= PieceType.CELL - 0.05
		and annex.get_pieces().size() == standing - 1 and annex.get_falling().is_empty(),
		"the annex's front window wall, framed by a pillar, a wall and the roof, its %d bottom cubes destroyed in one batch, alone falls out of its frame whole (bodies falling: %d, it the only one, with %d of its %d cubes, all the cut left) and settles %.2f m below where it stood, %.2f s later; the rest of the annex stands (%d of its %d pieces) and nothing is left falling (%d)" % [
			bottom.size(), fell.size(), kept, built, drop, seconds, annex.get_pieces().size(), standing, annex.get_falling().size()])
	arena.free()
	await _physics_frames(2)


## Review Focus 2: after the workshop's full collapse a new enemy never
## appears inside debris (the district has no dummy). The collapse's debris
## lies short of the enemy spawns, so a kit piece, a barrier 3 m long, falls
## whole onto the first spawn and settles there on WORLD: that spot is
## refused, and every spot the arena gives wave 1 is clear of the box of every
## body settled on WORLD, measured from the bodies themselves rather than by
## the arena's own room check. Since cube structures 1b, task 1, the debris is
## the pieces that fell whole, as a broken kit piece's cubes fly off and do
## not stay; before, it was the fragments, and a floor slab's fragment was
## dropped on the spawn. A cube fragment is on no layer and meets only the
## world, so a robot spawned on one is not blocked by it; and it leaves after
## CubeFragment.LIFETIME and SHRINK_SECONDS. The check waits that long from the
## rest, as a landing breaks parts too (D9b), and asserts no cube fragment is left anywhere in the arena before it
## asks for the wave's spots, so none lies on a spawn spot.
func _check_spawns_stay_clear_after_the_workshop_falls() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var workshop := arena.get_node("Workshop") as Building
	var total := workshop.get_pieces().size()
	var ground := workshop.ground_pieces()
	for piece in ground:
		workshop.break_piece(piece)
	var seconds := await _wait_for_rest([workshop])
	var at_rest_at := Engine.get_physics_frames()
	_expect(workshop.get_pieces().is_empty() and not ground.is_empty() and workshop.get_falling().is_empty(),
		"breaking the workshop's %d ground pieces brings all %d down, at rest %.1f s later" % [ground.size(), total, seconds])
	# A barrier, whole, standing on the first enemy spawn, its box centred on
	# it, knocked over where it stands so it falls and settles there.
	var spawn: Vector3 = arena.layout.enemy_spawns[0]
	var barrier := _kit_type(&"barrier")
	var obstacle := Building.new()
	obstacle.name = "Obstacle"
	arena.add_child(obstacle)
	var standing := obstacle.add_piece(barrier, "Barrier", Vector3(spawn.x, 0.05 + barrier.size.y * 0.5, spawn.z), barrier.size)
	obstacle.knock_over(standing, Vector3.ZERO)
	var debris := obstacle.get_node("Barrier") as FallingPiece
	var ticks := 0
	while not debris.is_settled and ticks < int(SETTLE_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		ticks += 1
	var boxes: Array[AABB] = []
	for body: FallingPiece in arena.find_children("*", "FallingPiece", true, false):
		if body.is_settled and body.collision_layer == Layers.WORLD:
			boxes.append(body.global_transform * body.view.get_aabb())
	var fragment_frames := ceili((CubeFragment.LIFETIME + CubeFragment.SHRINK_SECONDS) * Engine.physics_ticks_per_second)
	while Engine.get_physics_frames() - at_rest_at <= fragment_frames:
		await physics_frame
	await _physics_frames(2)
	var fragments_left := arena.find_children("*", "CubeFragment", true, false).size()
	_expect(fragments_left == 0,
		"%.1f s after the workshop is at rest no cube fragment is left in the arena (%d), so none lies on a spawn spot" % [
			float(Engine.get_physics_frames() - at_rest_at) / Engine.physics_ticks_per_second, fragments_left])
	var first_type: EnemyType = load(arena.wave_types()[0])
	var debris_box := debris.global_transform * debris.view.get_aabb()
	var on_spawn := debris.is_settled and debris.collision_layer == Layers.WORLD and debris.extent >= SMALL \
		and debris_box.intersects(_room_box(spawn, Arena._room_for(first_type.design)))
	_expect(on_spawn,
		"a barrier, %.1f m across, falls whole and settles on WORLD on the first enemy spawn %s, inside the room a siege tank needs there" % [
			debris.extent, spawn])
	var first: Variant = arena._free_enemy_spot(0)
	_expect(first != null and not (first as Vector3).is_equal_approx(spawn),
		"the arena refuses that spawn for the first enemy of wave 1 and gives %s instead" % [first])
	var problems := PackedStringArray()
	for i in arena.wave_types().size():
		var type: EnemyType = load(arena.wave_types()[i])
		var spot: Variant = arena._free_enemy_spot(i)
		if spot == null:
			problems.append("%d: no spot" % i)
			continue
		var room := _room_box(spot, Arena._room_for(type.design))
		var hits := boxes.filter(func(box: AABB) -> bool: return box.intersects(room)).size()
		if hits > 0:
			problems.append("%d: %s overlaps %d" % [i, spot, hits])
	_expect(boxes.size() > 1 and problems.is_empty(),
		"every spot the arena gives wave 1 after the collapse is clear of the boxes of all %d bodies settled on WORLD (problems: %s)" % [
			boxes.size(), ", ".join(problems) if not problems.is_empty() else "none"])
	arena.free()
	await _physics_frames(2)


## The workshop's ground floor broken as the collapse bench breaks it, after
## its warm-up and in its order, pushed as the fall ways that jammed a
## pillar's fragment in debris were: every piece comes to rest before
## MAX_FALL_SECONDS would freeze it. Since cube structures 1b, task 1, the
## broken pieces go as their cubes, so no fragment falls to jam (before, the
## pillar's fragment jammed in the fragments of the walls), and the pushes
## reach only the cubes thrown: the same pieces fall in both collapses (from
## task 2; task 1's _check_the_workshop_falls_the_same_way_every_time checked
## that unpushed). Since task 5 every body that falls is checked to hold
## cubes, where it was checked not to be a pre-cut fragment.
func _check_a_jammed_fragment_comes_to_rest() -> void:
	var fallen: Array = []
	for falls: Dictionary in JAMMING_FALLS:
		var arena := await _arena(DISTRICT_SCENE)
		await _physics_frames(DevRunOptions.WARMUP_FRAMES - 10)
		var workshop := arena.get_node("Workshop") as Building
		var slowest := {"age": 0.0, "name": "none"}
		workshop.piece_settled.connect(func(body: FallingPiece) -> void:
			if body._age > slowest["age"]:
				slowest["age"] = body._age
				slowest["name"] = String(body.name))
		var breaker := await _break_ground_floor(arena, workshop, falls)
		var seconds := await _wait_for_rest([workshop])
		var ways := PackedStringArray()
		for piece_name: String in BOTH_WAYS:
			ways.append("%s %s" % [piece_name, falls[piece_name]])
		_expect(breaker.broke_at >= 0 and workshop.get_pieces().is_empty() and workshop.get_falling().is_empty()
			and not breaker.fell.is_empty() and breaker.without_cubes == 0 and slowest["age"] < FallingPiece.MAX_FALL_SECONDS - 0.001,
			"the workshop's ground floor broken in the bench's order, pushed %s: its %d pieces that fall, each with its cubes (without: %d), all at rest %.2f s later, before the %.0f s cap (the slowest, %s, at %.2f s)" % [
				", ".join(ways), breaker.fell.size(), breaker.without_cubes, seconds, FallingPiece.MAX_FALL_SECONDS, slowest["name"], slowest["age"]])
		fallen.append(breaker.fell)
		arena.free()
		await _physics_frames(2)
	_expect(fallen.size() == 2 and not (fallen[0] as Array).is_empty() and fallen[0] == fallen[1],
		"broken in the bench's order, whichever way the walls' cubes are pushed, the same %d pieces fall in both collapses (%s; second %d)" % [
			(fallen[0] as Array).size(), ", ".join(PackedStringArray((fallen[0] as Array).slice(0, 4))), (fallen[1] as Array).size()])


## Unpushed, the workshop falls the same way every time: in two collapses,
## each in a new district, its ground floor cut through along its bottom row
## of cubes in one batch from a physics frame, as the collapse bench breaks
## it, every piece of the workshop falls whole, the same pieces in both, none
## a fragment, each ground piece dropped by the cut; each body comes to rest
## the same way in both, within SAME_WAY metres of where the other did and
## SAME_LEAN of its lean, and both before MAX_FALL_SECONDS. (Two collapses in
## one process are not frame for frame the same: the physics engine's state
## carries over from the first district to the next.) Before cube structures
## 1b, task 1, the ground floor broke into fragments and each wall with room
## on both sides fell over away from the workshop's middle (Building._fall_way,
## a rule of fragments); in task 1 the broken ground floor went as its cubes,
## and the check compared the pieces that fell above it. A part split off a
## piece by the cut has its transform recorded when it is made (piece_split),
## and every body that falls must have one, so none is compared with itself.
## Since task 5 every body that falls is checked to hold cubes, where it was
## checked not to be a pre-cut fragment.
func _check_the_workshop_falls_the_same_way_every_time() -> void:
	var runs: Array[Dictionary] = []
	for run in 2:
		var arena := await _arena(DISTRICT_SCENE)
		var workshop := arena.get_node("Workshop") as Building
		var stood := {}
		var ground: Array[String] = []
		for piece in workshop.get_pieces():
			stood[String(piece.name)] = piece.global_transform
		for piece in workshop.ground_pieces():
			ground.append(String(piece.name))
		var made := [0]
		workshop.piece_split.connect(func(_piece: BuildingPiece, parts: Array) -> void:
			made[0] += parts.size()
			for part: BuildingPiece in parts:
				stood[String(part.name)] = part.global_transform)
		var total := workshop.get_pieces().size()
		var slowest := {"age": 0.0}
		workshop.piece_settled.connect(func(body: FallingPiece) -> void: slowest["age"] = maxf(slowest["age"], body._age))
		var breaker := GroundBreaker.new()
		breaker.building = workshop
		breaker.cut = true
		arena.add_child(breaker)
		await _physics_frames(2)
		var seconds := await _wait_for_rest([workshop])
		var ways := {}
		var dropped := 0
		var unrecorded: Array[String] = []
		for body in breaker.bodies:
			if not stood.has(String(body.name)):
				unrecorded.append(String(body.name))
				continue
			var was: Transform3D = stood[String(body.name)]
			ways[String(body.name)] = [body.global_position - was.origin, body.global_basis.y]
			if ground.has(String(body.name)) and was.origin.y - body.global_position.y >= PieceType.CELL - 0.05:
				dropped += 1
		runs.append({"fell": breaker.fell, "total": total, "without_cubes": breaker.without_cubes, "ways": ways, "ground": ground.size(),
			"dropped": dropped, "seconds": seconds, "slowest": slowest["age"], "unrecorded": unrecorded, "parts": made[0],
			"rested": workshop.get_pieces().is_empty() and workshop.get_falling().is_empty()})
		arena.free()
		await _physics_frames(2)
	var first: Dictionary = runs[0]
	var farthest := 0.0
	var leaning := 0.0
	for piece_name: String in first["ways"]:
		var other: Array = (runs[1]["ways"] as Dictionary).get(piece_name, [Vector3.INF, Vector3.UP])
		farthest = maxf(farthest, ((first["ways"][piece_name][0] as Vector3) - (other[0] as Vector3)).length())
		leaning = maxf(leaning, (first["ways"][piece_name][1] as Vector3).angle_to(other[1]))
	_expect(runs.all(func(run: Dictionary) -> bool:
			return (run["fell"] == first["fell"] and (run["fell"] as Array).size() == run["total"] and run["without_cubes"] == 0
				and run["dropped"] == run["ground"]))
		and not (first["fell"] as Array).is_empty(),
		"unpushed, the workshop's ground floor cut through along its bottom row brings the whole workshop down, the same %d of %d pieces in two collapses, each with its cubes (without: %d and %d), each of its %d ground pieces dropped by the cut (%d and %d; %s; second %d)" % [
			(first["fell"] as Array).size(), first["total"], first["without_cubes"], runs[1]["without_cubes"], first["ground"], first["dropped"], runs[1]["dropped"],
			", ".join(PackedStringArray((first["fell"] as Array).slice(0, 4))), (runs[1]["fell"] as Array).size()])
	_expect(runs.all(func(run: Dictionary) -> bool: return (run["unrecorded"] as Array).is_empty()),
		"every body that falls in both collapses has the transform it stood at, a part's recorded when it was split off (parts made %d and %d; bodies without one: %s; second %s)" % [
			first["parts"], runs[1]["parts"],
			", ".join(PackedStringArray(first["unrecorded"])) if not (first["unrecorded"] as Array).is_empty() else "none",
			", ".join(PackedStringArray(runs[1]["unrecorded"])) if not (runs[1]["unrecorded"] as Array).is_empty() else "none"])
	_expect(farthest <= SAME_WAY and leaning <= SAME_LEAN,
		"each piece comes to rest the same way in both: at most %.2f m from where it came to rest the first time (%.2f allowed), and its lean at most %.1f degrees from it (%.0f allowed)" % [
			farthest, SAME_WAY, rad_to_deg(leaning), rad_to_deg(SAME_LEAN)])
	_expect(runs.all(func(run: Dictionary) -> bool: return run["rested"] and run["slowest"] < FallingPiece.MAX_FALL_SECONDS - 0.001),
		"both collapses come to rest before the %.0f s cap: %.2f s and %.2f s after the cut (slowest body %.2f s and %.2f s)" % [
			FallingPiece.MAX_FALL_SECONDS, first["seconds"], runs[1]["seconds"], first["slowest"], runs[1]["slowest"]])


## Breaks a building's ground floor from a GroundBreaker, the arena's last
## child, as the collapse bench does, pushing the pieces falls names the way
## it gives; returns the breaker once it has broken them.
func _break_ground_floor(arena: Arena, building: Building, falls: Dictionary) -> GroundBreaker:
	var breaker := GroundBreaker.new()
	breaker.building = building
	breaker.pushes = falls
	arena.add_child(breaker)
	var ticks := 0
	while breaker.broke_at < 0 and ticks < 10:
		await physics_frame
		ticks += 1
	return breaker


## The M1 house keeps its graybox pieces, which break into rubble as before.
func _check_the_m1_house_is_untouched() -> void:
	var arena := await _arena(M1_SCENE)
	var house := arena.house
	var kit := house.get_pieces().filter(func(piece: BuildingPiece) -> bool:
		return piece.type.model != null or piece.type.cube_model != null or piece.type.size != Vector3.ZERO)
	var rubble_before := arena.get_children().filter(func(node: Node) -> bool: return node is CubeFragment).size()
	house.break_piece(house.find_piece("Bay0GroundPillarFrontLeft"))
	var rubble := arena.get_children().filter(func(node: Node) -> bool: return node is CubeFragment).size() - rubble_before
	var fragments := arena.get_children().filter(func(node: Node) -> bool: return node is FallingPiece).size()
	_expect(kit.is_empty() and rubble == Building.RUBBLE_CHUNKS and fragments == 0 and house.get_falling().is_empty(),
		"the M1 house has no kit pieces, and a broken pillar still leaves %d chunks of rubble and no fragments (%d, %d)" % [
			Building.RUBBLE_CHUNKS, rubble, fragments])
	arena.free()
	await _physics_frames(2)


static func _kit_type(id: StringName) -> PieceType:
	var path := "res://data/structures/%s.tres" % id
	return load(path) as PieceType if ResourceLoader.exists(path) else null


static func _on_grid(size: Vector3) -> bool:
	for axis in 3:
		if size[axis] <= 0.0 or not is_zero_approx(fmod(size[axis], 0.5)):
			return false
	return true


static func _piece_of(arena: Arena, building_name: String, piece_name: String) -> BuildingPiece:
	var building := arena.get_node_or_null(building_name) as Building
	return building.find_piece(piece_name) if building else null


## Whether every surface of a mesh draws with a material of the surface shader.
static func _drawn_by_surfaces(view: MeshInstance3D) -> bool:
	if view == null or view.mesh == null or view.mesh.get_surface_count() == 0:
		return false
	for surface in view.mesh.get_surface_count():
		var material := view.mesh.surface_get_material(surface) as ShaderMaterial
		if material == null or material.shader == null or material.shader.resource_path != SURFACE_SHADER:
			return false
	return true


## A building piece's or a falling piece's mesh.
static func _view_of(body: Node3D) -> MeshInstance3D:
	for child in body.get_children():
		if child is MeshInstance3D:
			return child
	return null


## The rest frame a mesh's wear is pinned to, or null when it is not pinned.
static func _pinned_frame(view: GeometryInstance3D) -> Variant:
	if view == null:
		return null
	var columns := []
	for uniform in REST_UNIFORMS:
		columns.append(view.get_instance_shader_parameter(uniform))
	if not columns.all(func(column: Variant) -> bool: return column is Vector3):
		return null
	return Transform3D(Basis(columns[0], columns[1], columns[2]), columns[3])


static func _same_frame(frame: Variant, expected: Transform3D) -> bool:
	return frame is Transform3D and (frame as Transform3D).is_equal_approx(expected)


static func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "TestWorld"
	root.add_child(_world)
	_world.add_child(Graybox.static_box("Floor", Vector3(300, 1, 300), Vector3(0, -0.5, 0), Color.GRAY))


## Waits until nothing of the buildings is falling, fragments included, and
## returns how long that took, in seconds.
func _wait_for_rest(buildings: Array) -> float:
	var ticks := 0
	while ticks < int(SETTLE_SECONDS * 2.0 * Engine.physics_ticks_per_second):
		if buildings.all(func(building: Building) -> bool: return building.get_falling().is_empty()):
			break
		await physics_frame
		ticks += 1
	return float(ticks) / Engine.physics_ticks_per_second


## A new arena of a scene, with the starter as its fixture unless a design is
## set, after it has run a few physics frames.
## The box the arena asks to be empty when a robot needing room appears at a
## spot (see Arena._has_room): standing on the floor, from 0.1 m up.
static func _room_box(spot: Vector3, room: Vector3) -> AABB:
	return AABB(spot + Vector3(-room.x * 0.5, 0.1, -room.z * 0.5), room)


func _arena(scene: String) -> Arena:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
