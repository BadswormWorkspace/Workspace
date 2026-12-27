extends SceneTree

## M2 stage 4 checks: the building kit and visible breaking. The kit's pieces
## are modelled by art/kit/build_kit.py and cut in advance into fragments; the
## district's buildings and landmarks are assembled from them and still stand
## and fall by the M1 rule. A broken piece splits into its fragments, which
## settle as static debris, small ones where no robot touches them; a damaged
## piece shows cracks. Run headless from the game folder:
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
## floor breaks: the walls whose fall way the building chooses (see
## Building._fall_way).
const BOTH_WAYS: Array[String] = ["Bay1GroundWallBack0", "Bay1GroundWallBack1", "Bay1GroundWallRight0"]
## Fall ways of those walls that, the ground floor broken in the collapse
## bench's order, jammed a fragment of a pillar in debris (final review, I2):
## the solver flipped it between two poses every tick, and only
## MAX_FALL_SECONDS stopped it.
const JAMMING_FALLS: Array[Dictionary] = [
	{"Bay1GroundWallBack0": Vector3.FORWARD, "Bay1GroundWallBack1": Vector3.BACK, "Bay1GroundWallRight0": Vector3.RIGHT},
	{"Bay1GroundWallBack0": Vector3.BACK, "Bay1GroundWallBack1": Vector3.FORWARD, "Bay1GroundWallRight0": Vector3.RIGHT},
]

var _failures := 0
var _world: Node3D


## Breaks a building's whole ground floor from inside a physics frame, as the
## collapse bench does (DevRunOptions._track_collapse), each piece pushed as
## pushes gives by its name, or not at all. Records the way each piece of
## watched fell, from the spin its first fragment starts with (see
## Building._scatter_fragments), and the physics frame of the break.
class GroundBreaker extends Node:
	var building: Building
	var pushes := {}
	var watched: Array[String] = []
	var ways := {}
	var broke_at := -1

	func _physics_process(_delta: float) -> void:
		if broke_at >= 0:
			return
		broke_at = Engine.get_physics_frames()
		for piece in building.ground_pieces():
			building.break_piece(piece, pushes.get(String(piece.name), Vector3.ZERO))
		for body in building.get_falling():
			var piece_name := String(body.name).trim_suffix("Fragment0")
			if watched.has(piece_name) and String(body.name).ends_with("Fragment0"):
				ways[piece_name] = body.angular_velocity.cross(Vector3.UP).normalized().round()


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


## Every kit piece and landmark piece has its model, its fragments placed in
## piece space, a size on the 0.5 m grid and a surface drawn by its material.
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
		elif type.model == null or type.fragments == null:
			problem = "no model or no fragments"
		elif not _on_grid(type.size):
			problem = "size %s off the 0.5 m grid" % type.size
		elif type.surface.is_empty() or type.material == null:
			problem = "no surface or material"
		else:
			var parts := type.fragment_parts()
			# The model may reach past the box, as the light pole's lamp does.
			var box := AABB(-type.size * 0.5, type.size).merge(type.model_mesh().get_aabb()).grow(0.05)
			var outside := parts.filter(func(part: Array) -> bool: return not box.has_point((part[1] as Transform3D).origin))
			if parts.size() < 2 or parts.size() != _fragment_children(type.fragments):
				problem = "%d fragments for %d frag_* children" % [parts.size(), _fragment_children(type.fragments)]
			elif not outside.is_empty():
				problem = "%d fragments outside its box" % outside.size()
			else:
				counts.append("%s %d" % [id, parts.size()])
		if not problem.is_empty():
			wrong.append("%s: %s" % [id, problem])
	_expect(wrong.is_empty(),
		"each kit piece (walls plain, with window and concrete, slab, pillar, beam, column, stairs, roof, railing, fence, light pole, barrier, container, tank) and each landmark piece has a model, fragments inside it and a size on the 0.5 m grid (wrong: %s; fragments: %s)" % [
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
	fell.sort()
	await _wait_for_rest([building])
	var dropped := building.get_node_or_null("Slab") as FallingPiece
	var drop := slab_top - (dropped.global_position.y + slab.size.y * 0.5) if dropped else 0.0
	_expect(fell == ["Slab", "Wall"] and building.get_pieces().is_empty() and drop > pillar.size.y * 0.5,
		"breaking both pillars drops the slab and the wall, through the pillars' fragments (fell: %s; the slab came down %.1f m)" % [fell, drop])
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


## Breaking a kit piece spawns one body per frag_* child of its fragments
## scene, each pinned to where it was in the piece and drawn by the surface
## shader; all come to rest as static debris, small ones on DEBRIS and the
## rest on WORLD.
func _check_fragments() -> void:
	var buildings: Array[Building] = []
	var expected := {}
	var spawned := {}
	var wrong_counts := PackedStringArray()
	var unpinned := PackedStringArray()
	var unshaded := PackedStringArray()
	var all_fragments: Array[FallingPiece] = []
	var ids := KIT + LANDMARK_PIECES
	for i in ids.size():
		var type := _kit_type(ids[i])
		var building := Building.new()
		building.name = "Lone%s" % String(ids[i]).to_pascal_case()
		_world.add_child(building)
		var center := Vector3((i % 5 - 2) * SPACING, type.size.y * 0.5, (i / 5 - 2) * SPACING)
		building.add_piece(type, "Piece", center, type.size)
		buildings.append(building)
		expected[ids[i]] = _fragment_children(type.fragments)
	await _physics_frames(5)
	for i in ids.size():
		var building := buildings[i]
		var piece := building.find_piece("Piece")
		var rest := piece.rest_frame
		var locals := {}
		for part: Array in piece.type.fragment_parts():
			locals[(part[1] as Transform3D).origin.snapped(Vector3.ONE * 0.001)] = part[1]
		building.break_piece(piece)
		var fragments := building.get_falling()
		spawned[ids[i]] = fragments.size()
		if fragments.size() != expected[ids[i]]:
			wrong_counts.append("%s %d of %d" % [ids[i], fragments.size(), expected[ids[i]]])
		for body in fragments:
			all_fragments.append(body)
			var local: Variant = locals.get((rest.affine_inverse() * body.global_transform).origin.snapped(Vector3.ONE * 0.001))
			if local == null or not _same_frame(_pinned_frame(body.view), rest * (local as Transform3D)):
				unpinned.append(String(ids[i]))
			if not _drawn_by_surfaces(body.view):
				unshaded.append(String(ids[i]))
	_expect(wrong_counts.is_empty() and not all_fragments.is_empty(),
		"breaking each kit and landmark piece spawns one body per frag_* child of its fragments scene, %d in all (wrong: %s)" % [
			all_fragments.size(), ", ".join(wrong_counts) if not wrong_counts.is_empty() else "none"])
	_expect(unpinned.is_empty() and unshaded.is_empty(),
		"each fragment's wear is pinned to where it was in its piece's rest frame, and it draws with the surface materials (unpinned: %s, other materials: %s)" % [
			", ".join(unpinned) if not unpinned.is_empty() else "none", ", ".join(unshaded) if not unshaded.is_empty() else "none"])
	var seconds := await _wait_for_rest(buildings)
	var moving := all_fragments.filter(func(body: FallingPiece) -> bool:
		return not (body.is_settled and body.freeze and body.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC))
	_expect(moving.is_empty() and seconds < SETTLE_SECONDS,
		"all %d fragments come to rest as static debris %.1f s after the breaks, before the %.0f s limit freezes any (moving: %d)" % [
			all_fragments.size(), seconds, SETTLE_SECONDS, moving.size()])
	var misplaced := PackedStringArray()
	var small := 0
	for body in all_fragments:
		var extent := body.view.mesh.get_aabb().get_longest_axis_size()
		var layer := Layers.DEBRIS if extent < SMALL else Layers.WORLD
		if extent < SMALL:
			small += 1
		if body.collision_layer != layer or (body.collision_mask & Layers.DEBRIS) == 0:
			misplaced.append("%s %.2f m on %d" % [body.kind, extent, body.collision_layer])
	_expect(misplaced.is_empty() and small > 0,
		"settled fragments under %.1f m (%d) are on DEBRIS, the others (%d) on WORLD, and falling pieces collide with DEBRIS (wrong: %s)" % [
			SMALL, small, all_fragments.size() - small, ", ".join(misplaced.slice(0, 5)) if not misplaced.is_empty() else "none"])
	var robot_masks := [Layers.AIMABLE, Layers.PLAYER_SHOTS, Layers.ENEMY_SHOTS]
	_expect(robot_masks.all(func(mask: int) -> bool: return (mask & Layers.DEBRIS) == 0) and Layers.DEBRIS == 16,
		"DEBRIS is layer bit 16, and neither the aim nor any shot touches it")
	for building in buildings:
		building.queue_free()
	for body in all_fragments:
		body.queue_free()
	await _physics_frames(1)


## A piece shows no cracks until it is down to 60% of its health, then more
## and more as it loses the rest; the crack uniform follows.
func _check_cracks() -> void:
	var building := Building.new()
	building.name = "CrackBuilding"
	_world.add_child(building)
	var type := _kit_type(&"brick_wall")
	var piece := building.add_piece(type, "Wall", Vector3(0.0, type.size.y * 0.5, 80.0), type.size)
	var full := piece.crack_amount()
	piece.take_hit(piece.max_health * 0.3, piece.global_position, Vector3.FORWARD)
	var lightly := piece.crack_amount()
	var uniform_light := float(_view_of(piece).get_instance_shader_parameter(&"crack"))
	piece.take_hit(piece.max_health * 0.2, piece.global_position, Vector3.FORWARD)
	var half := piece.crack_amount()
	var uniform_half := float(_view_of(piece).get_instance_shader_parameter(&"crack"))
	piece.take_hit(piece.max_health * 0.4, piece.global_position, Vector3.FORWARD)
	var nearly := piece.crack_amount()
	_expect(is_zero_approx(full) and is_zero_approx(lightly) and is_zero_approx(uniform_light) and half > 0.0
		and is_equal_approx(uniform_half, half) and nearly > half and nearly <= 1.0,
		"cracks: %.2f at full health, %.2f at 70%%, %.2f at 50%% (uniform %.2f), %.2f at 10%%" % [full, lightly, half, uniform_half, nearly])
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
			if piece.type.model == null or piece.type.fragments == null:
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


## A robot driven forward through a pile of small fragments passes through it.
func _check_small_debris_never_blocks(design: String, label: String) -> void:
	Arena.player_design_path = design
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	var start := Vector3(0.0, 0.05, 12.0)
	arena.teleport_player(start, 0.0)
	var small: Array[Mesh] = []
	for id in KIT + LANDMARK_PIECES:
		for part: Array in _kit_type(id).fragment_parts():
			var mesh: Mesh = part[0]
			if mesh.get_aabb().get_longest_axis_size() < SMALL:
				small.append(mesh)
	var pile: Array[FallingPiece] = []
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 60:
		var mesh := small[i % small.size()]
		var place := Transform3D(Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU)),
			start + Vector3(random.randf_range(-2.0, 2.0), random.randf_range(0.5, 2.5), random.randf_range(-7.0, -2.5)))
		pile.append(FallingPiece.spawn_fragment(arena, mesh, place, 20.0, Vector3.ZERO, &"test"))
	var ticks := 0
	while ticks < int(SETTLE_SECONDS * Engine.physics_ticks_per_second) and not pile.all(func(body: FallingPiece) -> bool: return body.is_settled):
		await physics_frame
		ticks += 1
	var on_debris := pile.all(func(body: FallingPiece) -> bool: return body.is_settled and body.collision_layer == Layers.DEBRIS)
	var robot := arena.player
	var from := robot.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(int(DRIVE_SECONDS * Engine.physics_ticks_per_second))
	Input.action_release(InputActions.MOVE_FORWARD)
	var moved := -(robot.global_position.z - from.z)
	_expect(on_debris and moved > THROUGH,
		"%s driven forward through a pile of %d small fragments, all at rest on DEBRIS, gets %.1f m in %.0f s" % [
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


## A wall between a pillar and another wall, under a roof, broken by a shot
## from the yard, falls out of its frame: every fragment from its upper half
## comes down below its middle.
func _check_a_framed_wall_falls_out() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var annex := arena.get_node("Annex") as Building
	var wall := annex.find_piece("WallFront1")
	var middle := wall.box().get_center().y
	annex.break_piece(wall, Vector3(0.0, 0.0, 6.0))
	var upper := annex.get_falling().filter(func(body: FallingPiece) -> bool: return body.global_position.y > middle)
	await _wait_for_rest([annex])
	var stuck := upper.filter(func(body: FallingPiece) -> bool: return body.global_position.y > middle)
	_expect(not upper.is_empty() and stuck.is_empty(),
		"the annex's front window wall, framed by a pillar, a wall and the roof, broken by a shot from the yard, falls out: its %d fragments from above its middle all come down below it (still up: %d)" % [
			upper.size(), stuck.size()])
	arena.free()
	await _physics_frames(2)


## Review Focus 2: after the workshop's full collapse a new enemy never
## appears inside debris (the district has no dummy). The collapse's debris
## lies short of the enemy spawns, so a fragment of a workshop floor slab, 1 m
## or more across and so settled on WORLD, is dropped flat on the first spawn:
## that spot is refused, and every spot the arena gives wave 1 is clear of the
## box of every settled fragment on WORLD, measured from the fragments
## themselves rather than by the arena's own room check.
func _check_spawns_stay_clear_after_the_workshop_falls() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var workshop := arena.get_node("Workshop") as Building
	var total := workshop.get_pieces().size()
	var ground := workshop.ground_pieces()
	for piece in ground:
		workshop.break_piece(piece)
	var seconds := await _wait_for_rest([workshop])
	_expect(workshop.get_pieces().is_empty() and not ground.is_empty() and workshop.get_falling().is_empty(),
		"breaking the workshop's %d ground pieces brings all %d down, at rest %.1f s later" % [ground.size(), total, seconds])
	# The largest fragment of a floor slab, dropped flat and still onto the
	# first enemy spawn, its box centred on it.
	var spawn: Vector3 = arena.layout.enemy_spawns[0]
	var largest: Array = []
	for part: Array in _kit_type(&"floor_slab").fragment_parts():
		if largest.is_empty() or (part[0] as Mesh).get_aabb().get_volume() > (largest[0] as Mesh).get_aabb().get_volume():
			largest = part
	var mesh: Mesh = largest[0]
	var mesh_box := mesh.get_aabb()
	var place := Vector3(spawn.x - mesh_box.get_center().x, 0.05 - mesh_box.position.y, spawn.z - mesh_box.get_center().z)
	var debris := FallingPiece.spawn_fragment(arena, mesh, Transform3D(Basis.IDENTITY, place), 500.0, Vector3.ZERO, &"floor_slab")
	var ticks := 0
	while not debris.is_settled and ticks < int(SETTLE_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		ticks += 1
	var boxes: Array[AABB] = []
	for body: FallingPiece in arena.find_children("*", "FallingPiece", true, false):
		if body.is_fragment and body.is_settled and body.collision_layer == Layers.WORLD:
			boxes.append(body.global_transform * body.view.mesh.get_aabb())
	var first_type: EnemyType = load(arena.wave_types()[0])
	var debris_box := debris.global_transform * mesh_box
	var on_spawn := debris.is_settled and debris.collision_layer == Layers.WORLD and debris.extent >= SMALL \
		and debris_box.intersects(_room_box(spawn, Arena._room_for(first_type.design)))
	_expect(on_spawn,
		"a floor slab's fragment, %.1f m across, settles on WORLD on the first enemy spawn %s, inside the room a siege tank needs there" % [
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
		"every spot the arena gives wave 1 after the collapse is clear of the boxes of all %d settled fragments on WORLD (problems: %s)" % [
			boxes.size(), ", ".join(problems) if not problems.is_empty() else "none"])
	arena.free()
	await _physics_frames(2)


## The workshop's ground floor broken as the collapse bench breaks it, after
## its warm-up and in its order, with the fall ways that jammed a pillar's
## fragment in debris: every piece and fragment comes to rest before
## MAX_FALL_SECONDS would freeze it.
func _check_a_jammed_fragment_comes_to_rest() -> void:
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
			and slowest["age"] < FallingPiece.MAX_FALL_SECONDS - 0.001,
			"the workshop's ground floor broken in the bench's order, %s: all at rest %.2f s later, before the %.0f s cap (the slowest, %s, at %.2f s)" % [
				", ".join(ways), seconds, FallingPiece.MAX_FALL_SECONDS, slowest["name"], slowest["age"]])
		arena.free()
		await _physics_frames(2)


## Unpushed, the workshop's ground floor falls the same way every time: in
## two collapses, each in a new district and broken in the collapse bench's
## order, each wall with room on both sides falls away from the workshop's
## middle, and every piece and fragment comes to rest before MAX_FALL_SECONDS.
## (Two collapses in one process are not frame for frame the same: the
## physics engine's state carries over from the first district to the next.)
func _check_the_workshop_falls_the_same_way_every_time() -> void:
	var runs: Array[Dictionary] = []
	for run in 2:
		var arena := await _arena(DISTRICT_SCENE)
		var workshop := arena.get_node("Workshop") as Building
		var middle := _box_of(workshop.get_pieces()).get_center()
		var away := {}
		for piece_name: String in BOTH_WAYS:
			var piece := workshop.find_piece(piece_name)
			var across := Vector3.RIGHT if piece.size.x < piece.size.z else Vector3.BACK
			away[piece_name] = across if (piece.global_position - middle).dot(across) > 0.0 else -across
		var slowest := {"age": 0.0}
		workshop.piece_settled.connect(func(body: FallingPiece) -> void: slowest["age"] = maxf(slowest["age"], body._age))
		var breaker := await _break_ground_floor(arena, workshop, {})
		var seconds := await _wait_for_rest([workshop])
		runs.append({"ways": breaker.ways, "away": away, "seconds": seconds, "slowest": slowest["age"],
			"rested": workshop.get_pieces().is_empty() and workshop.get_falling().is_empty()})
		arena.free()
		await _physics_frames(2)
	var first: Dictionary = runs[0]
	var ways := PackedStringArray()
	for piece_name: String in BOTH_WAYS:
		ways.append("%s %s" % [piece_name, first["ways"].get(piece_name, "none")])
	_expect(runs.all(func(run: Dictionary) -> bool: return run["ways"] == first["away"]),
		"unpushed, each workshop wall with room both ways falls away from the workshop's middle, the same way in two collapses (%s; second %s)" % [
			", ".join(ways), runs[1]["ways"]])
	_expect(runs.all(func(run: Dictionary) -> bool: return run["rested"] and run["slowest"] < FallingPiece.MAX_FALL_SECONDS - 0.001),
		"both collapses come to rest before the %.0f s cap: %.2f s and %.2f s after the break (slowest body %.2f s and %.2f s)" % [
			FallingPiece.MAX_FALL_SECONDS, first["seconds"], runs[1]["seconds"], first["slowest"], runs[1]["slowest"]])


## Breaks a building's ground floor from a GroundBreaker, the arena's last
## child, as the collapse bench does, pushing the pieces falls names the way
## it gives; returns the breaker once it has broken them.
func _break_ground_floor(arena: Arena, building: Building, falls: Dictionary) -> GroundBreaker:
	var breaker := GroundBreaker.new()
	breaker.building = building
	breaker.pushes = falls
	breaker.watched = BOTH_WAYS
	arena.add_child(breaker)
	var ticks := 0
	while breaker.broke_at < 0 and ticks < 10:
		await physics_frame
		ticks += 1
	return breaker


## The box round pieces.
static func _box_of(pieces: Array[BuildingPiece]) -> AABB:
	var box := AABB()
	for i in pieces.size():
		box = pieces[i].box() if i == 0 else box.merge(pieces[i].box())
	return box


## The M1 house keeps its graybox pieces, which break into rubble as before.
func _check_the_m1_house_is_untouched() -> void:
	var arena := await _arena(M1_SCENE)
	var house := arena.house
	var kit := house.get_pieces().filter(func(piece: BuildingPiece) -> bool:
		return piece.type.model != null or piece.type.fragments != null or piece.type.size != Vector3.ZERO)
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


## How many frag_* meshes a fragments scene holds.
static func _fragment_children(scene: PackedScene) -> int:
	var instance := scene.instantiate()
	var count := instance.find_children("frag_*", "MeshInstance3D", true, false).size()
	instance.free()
	return count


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
