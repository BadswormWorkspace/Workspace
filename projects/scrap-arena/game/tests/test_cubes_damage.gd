extends SceneTree

## Cube structures 1b, task 1: damage per cube. A shot, a crush or a ram on a
## kit piece damages the cube it reaches, and the damage left over goes on to
## the nearest standing cubes by the robots' rule (HoleRule). A destroyed cube
## flies off as a CubeFragment; a piece that loses its last cube breaks. The
## M1 arena's boxes keep their whole health. Each check builds its pieces in a
## bare world of its own: a 100 x 1 x 100 m floor on Layers.WORLD, its top at
## y = 0. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_damage.gd
## Prints one line per check and exits with code 0 only when all pass.

const STRUCTURES_DIR := "res://data/structures"
const M1_SCENE := "res://scenes/arena.tscn"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const WINDOW_WALL := preload("res://data/structures/window_wall.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
const CONTAINER := preload("res://data/structures/container.tres")
## A shot's speed, in metres per second: only its direction counts.
const SHOT_SPEED := 40.0
const TOLERANCE := 1e-4

var _failures := 0
## The fragments _check_a_destroyed_cube_flies_off threw, for
## _check_fragments_do_not_stay.
var _flown := []
var _flown_world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_cube_health_comes_from_the_material()
	_check_a_pane_breaks_at_any_hit()
	_check_a_shot_digs_a_robot_shaped_hole()
	_check_leftover_goes_deeper_first()
	_check_a_turned_piece_digs_where_it_is_hit()
	_check_a_destroyed_cube_flies_off()
	await _check_fragments_do_not_stay()
	_check_the_last_cube_breaks_the_piece()
	await _check_break_piece_destroys_every_cube()
	await _check_pieces_broken_at_once_share_the_frames_budget()
	_check_a_batch_redraws_once()
	_check_the_mesh_box_is_the_standing_cubes()
	await _check_a_shot_through_a_hole_hits_behind()
	_check_a_ground_chunks_lookup_is_fresh()
	_check_cracks_follow_the_health_lost()
	_check_kit_pieces_have_no_whole_health()
	await _check_the_m1_house_keeps_whole_health()

	print("cubes damage: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# Every cube of every kit type has a material named in PieceType.CUBE_HEALTH,
# and its max health is that value; a type with cube_health set gives every
# cube that value instead.
func _check_cube_health_comes_from_the_material() -> void:
	var types := _kit_types()
	var wrong: Array[String] = []
	for type in types:
		var total := 0.0
		for cell in type.cube_cells():
			var material := type.cube_material(cell)
			if not PieceType.CUBE_HEALTH.has(material):
				wrong.append("%s %s: %s" % [type.id, cell, material])
				continue
			if not is_equal_approx(type.cube_max_health(cell), PieceType.CUBE_HEALTH[material]):
				wrong.append("%s %s: %.1f, not %.1f" % [type.id, cell, type.cube_max_health(cell), PieceType.CUBE_HEALTH[material]])
			total += type.cube_max_health(cell)
		if not is_equal_approx(type.built_health(), total):
			wrong.append("%s: built health %.1f, not the sum %.1f" % [type.id, type.built_health(), total])
	_expect(types.size() > 0 and wrong.is_empty(),
		"every cube of the %d kit types has a material of CUBE_HEALTH and that health, and built_health is their sum %s"
			% [types.size(), wrong.slice(0, 5)])

	var tuned := BRICK_WALL.duplicate() as PieceType
	tuned.cube_health = 7.0
	var cells := tuned.cube_cells()
	_expect(not cells.is_empty() and cells.all(func(cell: Vector3i) -> bool: return is_equal_approx(tuned.cube_max_health(cell), 7.0))
		and is_equal_approx(tuned.built_health(), 7.0 * cells.size()),
		"a brick_wall copy with cube_health 7 gives each of its %d cubes 7" % cells.size())

	# A cube must have some health: cube_max_health asserts it through
	# cube_health_problem, which reports a material CUBE_HEALTH does not list.
	var problems: Array[String] = []
	for type in types:
		for cell in type.cube_cells():
			if type.cube_health_problem(cell) != "":
				problems.append(type.cube_health_problem(cell))
	var unlisted := PieceType.health_problem(&"test_type", Vector3i(1, 2, 3), &"plastic", PieceType.material_health(&"plastic", &"plastic"))
	var zero := PieceType.health_problem(&"test_type", Vector3i.ZERO, &"brick", 0.0)
	var fallback := PieceType.material_health(&"plastic", &"brick")
	_expect(problems.is_empty() and unlisted.contains("plastic") and zero != "" and is_equal_approx(fallback, PieceType.CUBE_HEALTH[&"brick"])
		and PieceType.health_problem(&"test_type", Vector3i.ZERO, &"brick", fallback) == "",
		"no kit cube has a health problem %s; a cube of a material CUBE_HEALTH does not list, on a surface it does not list, is reported (\"%s\"), as is a health of 0, and one on a listed surface takes its health" % [
			problems.slice(0, 3), unlisted])


# window_wall: every cube whose largest non-cut face is glass has health 1,
# and one shot of 1 damage destroys it (D1).
func _check_a_pane_breaks_at_any_hit() -> void:
	var glass: Array[Vector3i] = []
	var wrong: Array[String] = []
	for cell in WINDOW_WALL.cube_cells():
		var largest := _largest_face(WINDOW_WALL, cell)
		if WINDOW_WALL.cube_material(cell) != largest:
			wrong.append("%s: %s, its largest face %s" % [cell, WINDOW_WALL.cube_material(cell), largest])
		if largest == &"glass":
			glass.append(cell)
			if not is_equal_approx(WINDOW_WALL.cube_max_health(cell), 1.0):
				wrong.append("%s: glass with health %.1f" % [cell, WINDOW_WALL.cube_max_health(cell)])
	var frame := WINDOW_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return not glass.has(cell))
	_expect(not glass.is_empty() and not frame.is_empty() and wrong.is_empty(),
		"window_wall: each cube's material is its largest face that is not cut; its %d pane cubes are glass of health 1 and its %d frame cubes are not %s"
			% [glass.size(), frame.size(), wrong.slice(0, 5)])

	var world := _world()
	var wall := _piece(world, WINDOW_WALL, "WindowWall", Vector3(0.0, WINDOW_WALL.size.y / 2.0, 0.0))
	var pane: Vector3i = glass[glass.size() / 2] if not glass.is_empty() else Vector3i.ZERO
	var hit := _front_of(wall, pane)
	wall.take_hit(1.0, hit, Vector3.BACK * SHOT_SPEED)
	_expect(not glass.is_empty() and not wall.cubes.is_standing(pane)
		and wall.cubes.standing_count() == WINDOW_WALL.cube_cells().size() - 1,
		"one shot of 1 damage on the pane cube %s destroys it, and only it" % [pane])
	world.free()


# A brick_wall copy with cube_health 10, shot square in the middle with 25
# damage: the entry cube goes, and what is left goes to its neighbours,
# nearest by HoleRule.distance first. The cubes destroyed and the health
# left match the robots' rule on the same numbers, computed in the test
# from HoleRule.distance.
func _check_a_shot_digs_a_robot_shaped_hole() -> void:
	var type := BRICK_WALL.duplicate() as PieceType
	type.cube_health = 10.0
	var world := _world()
	var wall := _piece(world, type, "Wall", Vector3(0.0, type.size.y / 2.0, 0.0))
	var target := Vector3i(4, 4, 0)
	var hit := _front_of(wall, target)
	var velocity := Vector3.BACK * SHOT_SPEED
	var expected := _robot_rule(wall, 25.0, hit, velocity)
	var destroyed := CubeHits.take_hit(wall, wall.cubes, 25.0, hit, velocity)
	var wanted_gone: Array = expected["destroyed"]
	var wanted_health: Dictionary = expected["health"]
	var health_matches := type.cube_cells().all(func(cell: Vector3i) -> bool:
		return is_equal_approx(wall.cubes.health(cell), wanted_health.get(cell, 10.0)))
	_expect(destroyed == wanted_gone and wanted_gone.size() == 2 and wanted_gone[0] == target and health_matches,
		"25 damage square on %s destroys %s, as the robots' rule does (%s), and leaves each cube the health the rule gives"
			% [target, destroyed, wanted_gone])
	var left := 0.0
	for cell in type.cube_cells():
		left += wall.cubes.health(cell)
	_expect(is_equal_approx(left, type.built_health() - 25.0) and is_equal_approx(wall.cubes.health_share(), left / type.built_health()),
		"the wall keeps its built health less the 25 the shot dealt (%.1f of %.1f)" % [left, type.built_health()])
	world.free()


# A concrete_pillar copy (2 x 9 x 2 cubes) with cube_health 10, shot along
# -z through a front cube's centre with 35 damage: the cube behind it goes
# before the cubes beside it.
func _check_leftover_goes_deeper_first() -> void:
	var type := CONCRETE_PILLAR.duplicate() as PieceType
	type.cube_health = 10.0
	var world := _world()
	var pillar := _piece(world, type, "Pillar", Vector3(0.0, type.size.y / 2.0, 0.0))
	var front := Vector3i(0, 4, 1)
	var behind := Vector3i(0, 4, 0)
	var beside := Vector3i(1, 4, 1)
	var centre := pillar.global_transform * PieceType.cell_center(front, type.size)
	var hit := centre + Vector3(0.0, 0.0, PieceType.CELL / 2.0)
	var velocity := Vector3.FORWARD * SHOT_SPEED
	var entry := pillar.to_local(hit) + Vector3.FORWARD * HoleRule.PROBE
	var to_behind := HoleRule.distance(PieceType.cell_center(behind, type.size) - entry, Vector3.FORWARD, PieceType.CELL)
	var to_beside := HoleRule.distance(PieceType.cell_center(beside, type.size) - entry, Vector3.FORWARD, PieceType.CELL)
	var destroyed := CubeHits.take_hit(pillar, pillar.cubes, 35.0, hit, velocity)
	_expect(type.cube_cells().size() == 36 and destroyed.size() == 3 and destroyed[0] == front and destroyed[1] == behind
		and pillar.cubes.is_standing(beside) and to_behind < to_beside,
		"35 damage along -z through %s destroys it, then the cube behind it, %s (%.3f away), before the one beside it, %s (%.3f), which stands: %s"
			% [front, behind, to_behind, beside, to_beside, destroyed])
	world.free()


# A brick_wall turned a quarter (yaw_quarters 1): a shot at a world point
# destroys the cube whose cell, under the piece's basis, holds that point.
func _check_a_turned_piece_digs_where_it_is_hit() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Turned", Vector3(3.0, BRICK_WALL.size.y / 2.0, 1.0), BRICK_WALL.size, 1)
	var cell := Vector3i(1, 6, 0)
	var place := wall.global_transform * PieceType.cell_center(cell, BRICK_WALL.size)
	var along := wall.global_basis * Vector3.BACK
	var hit := place - along * (PieceType.CELL / 2.0)
	var health := BRICK_WALL.cube_max_health(cell)
	var unturned := PieceType.cell_at(hit + along * HoleRule.PROBE - wall.global_position, BRICK_WALL.size)
	var destroyed := CubeHits.take_hit(wall, wall.cubes, health, hit, along * SHOT_SPEED)
	_expect(destroyed == [cell] and not wall.cubes.is_standing(cell) and unturned != cell
		and wall.cubes.standing_count() == BRICK_WALL.cube_cells().size() - 1,
		"a shot of %.0f at %s on the wall turned a quarter destroys the cube of its own grid there, %s, not %s: %s"
			% [health, hit, cell, unturned, destroyed])
	world.free()


# Each destroyed cube makes one CubeFragment showing cube_mesh(cell) where
# the cube was, moving along the shot; no FallingPiece is made.
func _check_a_destroyed_cube_flies_off() -> void:
	var world := _world()
	var wall := _piece(world, BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0))
	var spawned: Array[Node] = []
	world.child_entered_tree.connect(func(node: Node) -> void: spawned.append(node))
	var velocity := Vector3.BACK * SHOT_SPEED
	var destroyed := CubeHits.take_hit(wall, wall.cubes, 40.0, _front_of(wall, Vector3i(4, 4, 0)), velocity)
	var fragments: Array[CubeFragment] = []
	for node in spawned:
		if node is CubeFragment:
			fragments.append(node)
	var falling := spawned.filter(func(node: Node) -> bool: return node is FallingPiece)
	var matched := true
	for cell in destroyed:
		var place := wall.global_transform * wall.cubes.cube_transform(cell)
		var showing := 0
		for fragment in fragments:
			if fragment.view.mesh == wall.cubes.cube_mesh(cell) and fragment.global_position.distance_to(place.origin) < TOLERANCE \
					and fragment.linear_velocity.dot(velocity.normalized()) > 0.0:
				showing += 1
		matched = matched and showing == 1
	_expect(destroyed.size() >= 2 and fragments.size() == destroyed.size() and matched and falling.is_empty(),
		"40 damage destroys %d cubes, and each flies off as one CubeFragment showing its mesh where it was, along the shot (%d fragments, %d falling pieces)"
			% [destroyed.size(), fragments.size(), falling.size()])
	_flown = fragments
	# The world stays until the fragments are gone; it is freed below.
	_flown_world = world


# CubeFragment.LIFETIME plus SHRINK_SECONDS later, none of those fragments
# is left in the tree.
func _check_fragments_do_not_stay() -> void:
	await create_timer(CubeFragment.LIFETIME + CubeFragment.SHRINK_SECONDS).timeout
	await process_frame
	await process_frame
	var left := _flown.filter(func(fragment: Variant) -> bool: return is_instance_valid(fragment) and (fragment as Node).is_inside_tree())
	_expect(not _flown.is_empty() and left.is_empty(),
		"%.1f s later, none of the %d fragments is left (%d)" % [CubeFragment.LIFETIME + CubeFragment.SHRINK_SECONDS, _flown.size(), left.size()])
	if is_instance_valid(_flown_world):
		_flown_world.free()


# Destroying every cube of a brick_wall, one damage_cell at a time from its
# last cell in cube_cells order back to its first (so what is left stays
# joined and on the floor in later tasks too): piece_broken once, at the
# last cube, and the piece is out of get_pieces().
func _check_the_last_cube_breaks_the_piece() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var broken: Array[int] = []
	var count := [0]
	building.piece_broken.connect(func(_piece: BuildingPiece) -> void: broken.append(count[0]))
	var cells := BRICK_WALL.cube_cells()
	cells.reverse()
	var taken := 0.0
	for cell in cells:
		count[0] += 1
		taken += wall.damage_cell(cell, 1000.0)
	_expect(broken == [cells.size()] and not building.get_pieces().has(wall) and is_equal_approx(taken, BRICK_WALL.built_health()),
		"destroying the wall's %d cubes one at a time breaks it once, at the last (%s), takes its built health %.0f (%.0f), and it leaves get_pieces"
			% [cells.size(), broken, BRICK_WALL.built_health(), taken])
	world.free()


# break_piece on a floor_slab (400 cubes) inside the bare world makes at
# most CubeFragment.MAX_ALIVE fragments and breaks it once (D14). It breaks
# in a physics frame of its own, the frame's spawn budget whole
# (CubeHits.budget_left).
func _check_break_piece_destroys_every_cube() -> void:
	await _physics_frames(1)
	var world := _world()
	var building := _building(world)
	var slab := building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size)
	var spawned := [0]
	var falling := [0]
	world.child_entered_tree.connect(func(node: Node) -> void:
		if node is CubeFragment:
			spawned[0] += 1
		elif node is FallingPiece:
			falling[0] += 1)
	var broken := [0]
	building.piece_broken.connect(func(_piece: BuildingPiece) -> void: broken[0] += 1)
	building.break_piece(slab, Vector3(0.0, 0.0, 6.0))
	_expect(FLOOR_SLAB.cube_cells().size() == 400 and spawned[0] > 0 and spawned[0] <= CubeFragment.MAX_ALIVE
		and broken[0] == 1 and falling[0] == 0 and slab.cubes.standing_count() == 0 and not building.get_pieces().has(slab),
		"break_piece on a floor slab of %d cubes destroys them all, throws %d fragments (at most %d), no falling piece, and breaks it once (%d)"
			% [FLOOR_SLAB.cube_cells().size(), spawned[0], CubeFragment.MAX_ALIVE, broken[0]])
	world.free()


# Inside Building.batch, 20 damage_cell calls that destroy 20 cubes of a
# container redraw its mesh once and rebuild its colliders once
# (PieceView.redraws and PieceView.collider_rebuilds, counters the view
# keeps for tests).
func _check_a_batch_redraws_once() -> void:
	var world := _world()
	var building := _building(world)
	var container := building.add_piece(CONTAINER, "Container", Vector3(0.0, CONTAINER.size.y / 2.0, 0.0), CONTAINER.size)
	var cells := CONTAINER.cube_cells().slice(0, 20)
	var redraws := container.cubes.redraws
	var rebuilds := container.cubes.collider_rebuilds
	var during := []
	Building.batch(func() -> void:
		for cell: Vector3i in cells:
			container.damage_cell(cell, CONTAINER.cube_max_health(cell))
		Building.batch(func() -> void: during.append(container.cubes.redraws - redraws)))
	_expect(cells.all(func(cell: Vector3i) -> bool: return not container.cubes.is_standing(cell))
		and during == [0] and container.cubes.redraws - redraws == 1 and container.cubes.collider_rebuilds - rebuilds == 1,
		"20 cubes of a container destroyed in a batch: no redraw inside it, even after a nested batch (%s), then one redraw (%d) and one collider rebuild (%d)"
			% [during, container.cubes.redraws - redraws, container.cubes.collider_rebuilds - rebuilds])
	world.free()


# After cubes go, the view's custom_aabb is the standing cubes' bounds.
func _check_the_mesh_box_is_the_standing_cubes() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var full := _bounds_of(wall.cubes, BRICK_WALL.cube_cells())
	Building.batch(func() -> void:
		for cell in BRICK_WALL.cube_cells():
			if cell.y >= 5:
				wall.damage_cell(cell, 1000.0))
	var standing := wall.cubes.standing_cells()
	var expected := _bounds_of(wall.cubes, standing)
	_expect(wall.cubes.mesh.custom_aabb.is_equal_approx(expected) and wall.cubes.standing_bounds().is_equal_approx(expected)
		and expected.end.y < full.end.y - 1.0 and standing == BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return cell.y < 5),
		"with its top rows gone the wall's mesh box is its standing cubes' %s (%s), not its whole box %s"
			% [expected, wall.cubes.mesh.custom_aabb, full])
	world.free()


# A wall in front of a concrete_wall, both cube pieces: destroy a hole
# through the front wall; a ray-cast shot through the hole hits the back
# wall, and ImpactEffects._surface_index_at on the front wall's view at a
# point in the hole returns -1 (Review Focus 2).
func _check_a_shot_through_a_hole_hits_behind() -> void:
	var world := _world()
	var building := _building(world)
	var front := building.add_piece(BRICK_WALL, "Front", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var back := building.add_piece(CONCRETE_WALL, "Back", Vector3(0.0, CONCRETE_WALL.size.y / 2.0, 2.0), CONCRETE_WALL.size)
	var hole: Array[Vector3i] = [Vector3i(3, 3, 0), Vector3i(4, 3, 0), Vector3i(3, 4, 0), Vector3i(4, 4, 0)]
	var point := front.global_transform * ((PieceType.cell_center(hole[0], BRICK_WALL.size) + PieceType.cell_center(hole[3], BRICK_WALL.size)) / 2.0)
	await _physics_frames(2)
	var before := _ray(world, point + Vector3(0.0, 0.0, -3.0), point + Vector3(0.0, 0.0, 5.0))
	var index_before := ImpactEffects._surface_index_at(front.view, point, Vector3.BACK)
	Building.batch(func() -> void:
		for cell in hole:
			front.damage_cell(cell, 1000.0))
	await _physics_frames(2)
	var after := _ray(world, point + Vector3(0.0, 0.0, -3.0), point + Vector3(0.0, 0.0, 5.0))
	var index_after := ImpactEffects._surface_index_at(front.view, point, Vector3.BACK)
	var index_behind := ImpactEffects._surface_index_at(back.view, after.get("position", Vector3.ZERO), Vector3.BACK) if not after.is_empty() else -1
	_expect(before.get("collider") == front and after.get("collider") == back,
		"a shot through the middle of the front wall hits it, and once a hole is dug there it hits the wall behind (%s, then %s)"
			% [_name_of(before), _name_of(after)])
	_expect(index_before >= 0 and index_after == -1 and index_behind >= 0,
		"the front wall's surface lookup, made before the hole, finds a surface there (%d) and none after (%d); the back wall's finds one where the shot hits it (%d)"
			% [index_before, index_after, index_behind])
	world.free()


# A GroundGrid chunk's lookup, made before a remove_cell, is not the one
# returned after it.
func _check_a_ground_chunks_lookup_is_fresh() -> void:
	var world := _world()
	var ground := GroundGrid.new()
	world.add_child(ground)
	ground.setup(Vector2i(8, 8), func(x: int, _z: int) -> StringName: return &"concrete" if x < 4 else &"asphalt")
	var body := ground.get_node("Chunk_0_0") as StaticBody3D
	var mesh := (body.get_node("Mesh") as MeshInstance3D).mesh
	var before := ImpactEffects._lookup_of(mesh)
	var removed := ground.remove_cell(Vector3i(2, -1, 2))
	var after := ImpactEffects._lookup_of((body.get_node("Mesh") as MeshInstance3D).mesh)
	_expect(removed and not is_same(before[0], after[0])
		and (after[0] as TriangleMesh).get_faces().size() != (before[0] as TriangleMesh).get_faces().size(),
		"a ground chunk's surface lookup made before a cell is dug is not the one given after (%d faces, then %d)"
			% [(before[0] as TriangleMesh).get_faces().size() / 3, (after[0] as TriangleMesh).get_faces().size() / 3])
	world.free()


# A brick_wall loses health in its cubes: crack_amount() is 0 above
# CRACK_FROM of its built health and rises to 1 as it loses the rest, and
# the view's crack uniform follows it (D3).
func _check_cracks_follow_the_health_lost() -> void:
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	var cells := BRICK_WALL.cube_cells()
	var seen: Array[String] = []
	var right := true
	# Each step takes this share of every cube's built health.
	for step: Array in [[0.0, 0.0], [0.3, 0.0], [0.4, 0.0], [0.7, 0.5], [0.94, 0.9]]:
		var share: float = step[0]
		var crack: float = step[1]
		Building.batch(func() -> void:
			for cell in cells:
				var lost := BRICK_WALL.cube_max_health(cell) - wall.cubes.health(cell)
				wall.damage_cell(cell, BRICK_WALL.cube_max_health(cell) * share - lost))
		var uniform: Variant = wall.view.get_instance_shader_parameter(&"crack")
		var drawn := 0.0 if uniform == null else float(uniform)
		right = (right and absf(wall.cubes.health_share() - (1.0 - share)) < TOLERANCE
			and absf(wall.crack_amount() - crack) < TOLERANCE and absf(drawn - crack) < TOLERANCE)
		seen.append("%.2f lost: crack %.2f, drawn %.2f" % [share, wall.crack_amount(), drawn])
	_expect(right and wall.cubes.standing_count() == cells.size(),
		"as the wall loses health in its cubes, its cracks are 0 down to %.0f%% of its built health and rise to 1 below, and its view draws them: %s"
			% [BuildingPiece.CRACK_FROM * 100.0, seen])
	world.free()


# No kit type sets health_per_cubic_metre (read from the .tres text), and
# BuildingPiece.max_health plays no part for a piece with cubes.
func _check_kit_pieces_have_no_whole_health() -> void:
	var setting: Array[String] = []
	var kit := 0
	for file in DirAccess.get_files_at(STRUCTURES_DIR):
		if not file.ends_with(".tres"):
			continue
		var text := FileAccess.get_file_as_string("%s/%s" % [STRUCTURES_DIR, file])
		if text.contains("cube_model"):
			kit += 1
			if text.contains("health_per_cubic_metre"):
				setting.append(file)
	_expect(kit > 0 and setting.is_empty(), "none of the %d kit types sets health_per_cubic_metre %s" % [kit, setting])

	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 0.0), BRICK_WALL.size)
	wall.max_health = 1.0
	wall.health = 1.0
	var cell := Vector3i(4, 4, 0)
	wall.take_hit(5.0, _front_of(wall, cell), Vector3.BACK * SHOT_SPEED)
	_expect(building.get_pieces().has(wall) and is_equal_approx(wall.cubes.health(cell), BRICK_WALL.cube_max_health(cell) - 5.0)
		and wall.crack_amount() == 0.0,
		"a wall whose max_health is set to 1 takes a shot of 5 in its cube (%.0f left) and stands, uncracked" % wall.cubes.health(cell))
	world.free()


# Two floor slabs and a brick wall broken in one physics frame, inside one
# batch, together spawn at most CubeFragment.MAX_ALIVE fragments: the frame's
# budget, shared among them in the batch's order (CubeHits.share_budget), each
# throwing every k-th of its cubes within its share. The same pieces broken
# the same way again, in a new world and a later frame, spawn the same
# fragments, of the same cells, in the same order. (The budget is an
# implementation choice under D14, which caps each piece.)
func _check_pieces_broken_at_once_share_the_frames_budget() -> void:
	var first := await _break_at_once()
	var second := await _break_at_once()
	var cells: Array = first["cells"]
	var counts := {}
	for entry: Array in cells:
		counts[entry[0]] = counts.get(entry[0], 0) + 1
	_expect(first["one_frame"] and second["one_frame"] and not cells.is_empty() and cells.size() <= CubeFragment.MAX_ALIVE
		and counts.size() == 3 and cells == second["cells"],
		"two floor slabs and a brick wall (%d cubes) broken in one physics frame, in one batch, spawn %d fragments (at most %d: %s), and broken again the same %d of the same cells (%s)"
			% [first["cubes"], cells.size(), CubeFragment.MAX_ALIVE, counts, (second["cells"] as Array).size(),
				"same" if cells == second["cells"] else "not the same"])


# In the M1 arena (scenes/arena.tscn) the house's pieces have no cubes,
# take whole health and break into rubble as before (Review Focus 7, D12).
func _check_the_m1_house_keeps_whole_health() -> void:
	Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load(M1_SCENE).instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	for enemy in arena.enemies:
		enemy.attacks_enabled = false
	await _physics_frames(5)
	var house := arena.house
	var pieces := house.get_pieces()
	var whole := pieces.all(func(piece: BuildingPiece) -> bool:
		return (piece.cubes == null and piece.type.cube_model == null
			and is_equal_approx(piece.max_health, piece.type.health_per_cubic_metre * piece.volume())))
	_expect(not pieces.is_empty() and whole,
		"the M1 house's %d pieces have no cubes and their whole health, health_per_cubic_metre by their volume" % pieces.size())
	var wall := house.find_piece("Bay1UpperWallBack")
	var spawned := [0]
	var falling := [0]
	arena.child_entered_tree.connect(func(node: Node) -> void:
		if node is CubeFragment:
			spawned[0] += 1
		elif node is FallingPiece:
			falling[0] += 1)
	var broken := []
	house.piece_broken.connect(func(piece: BuildingPiece) -> void: broken.append(piece.name))
	var half := wall.max_health / 2.0
	wall.take_hit(half, wall.global_position, Vector3.BACK * SHOT_SPEED)
	var halved := is_equal_approx(wall.health, half) and broken.is_empty()
	wall.take_hit(half, wall.global_position, Vector3.BACK * SHOT_SPEED)
	_expect(halved and broken == [&"Bay1UpperWallBack"] and spawned[0] == Building.RUBBLE_CHUNKS and falling[0] == 0,
		"a shot of half its health halves an M1 wall's health, a second breaks it, into %d chunks of rubble (%d) and no fragment (%d)"
			% [Building.RUBBLE_CHUNKS, spawned[0], falling[0]])
	arena.free()
	await _physics_frames(1)


## Breaks two floor slabs and a brick wall of one building in a new world,
## in one batch, in a physics frame of their own; returns the fragments
## spawned as [piece name, cell], in the order they were spawned, whether all
## of it happened in one physics frame, and the cubes broken.
func _break_at_once() -> Dictionary:
	await _physics_frames(1)
	var world := _world()
	var building := _building(world)
	var pieces: Array[BuildingPiece] = [
		building.add_piece(FLOOR_SLAB, "SlabA", Vector3(-6.0, FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size),
		building.add_piece(FLOOR_SLAB, "SlabB", Vector3(6.0, FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size),
		building.add_piece(BRICK_WALL, "Wall", Vector3(0.0, BRICK_WALL.size.y / 2.0, 12.0), BRICK_WALL.size),
	]
	var where := {}
	var cubes := 0
	for piece in pieces:
		for cell in piece.type.cube_cells():
			where[(piece.global_transform * piece.cubes.cube_transform(cell)).origin.snappedf(0.01)] = [String(piece.name), cell]
		cubes += piece.type.cube_cells().size()
	var spawned: Array[CubeFragment] = []
	world.child_entered_tree.connect(func(node: Node) -> void:
		if node is CubeFragment:
			spawned.append(node))
	var frame := Engine.get_physics_frames()
	Building.batch(func() -> void:
		for piece in pieces:
			building.break_piece(piece))
	var one_frame := Engine.get_physics_frames() == frame
	var cells := []
	for fragment in spawned:
		cells.append(where.get(fragment.global_position.snappedf(0.01), ["?", fragment.global_position]))
	world.free()
	return {"cells": cells, "one_frame": one_frame, "cubes": cubes}


## The kit's piece types: those in data/structures with a cube model.
func _kit_types() -> Array[PieceType]:
	var types: Array[PieceType] = []
	for file in DirAccess.get_files_at(STRUCTURES_DIR):
		if file.ends_with(".tres"):
			var type := load("%s/%s" % [STRUCTURES_DIR, file]) as PieceType
			if type and type.cube_model:
				types.append(type)
	return types


## The surface name of a cube's largest face that is not cut, by the area of
## its triangles in the cube's mesh; the type's surface for a cube of cut faces only.
func _largest_face(type: PieceType, cell: Vector3i) -> StringName:
	var mesh: Mesh = type.cube_pieces()[cell]
	var areas := {}
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		var surface := type.surface if material == type.material else &""
		for name: StringName in Look.MATERIALS:
			if surface == &"" and Look.MATERIALS[name] == material:
				surface = name
		var arrays := mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var area := 0.0
		for t in range(0, indices.size(), 3):
			area += 0.5 * (vertices[indices[t + 1]] - vertices[indices[t]]).cross(vertices[indices[t + 2]] - vertices[indices[t]]).length()
		areas[surface] = areas.get(surface, 0.0) + area
	var largest := type.surface
	var most := 0.0
	for surface: StringName in areas:
		if surface != &"cut" and areas[surface] > most:
			most = areas[surface]
			largest = surface
	return largest


## What the robots' rule (RobotBody.take_hit) does with a shot on a piece's
## cubes, worked out from HoleRule alone: {"destroyed": the cells in the order
## they go, "health": the health left of each cube it touched}. Ties in
## distance, within CubeHits.TIE, go in cube_cells order.
func _robot_rule(piece: BuildingPiece, damage: float, hit: Vector3, velocity: Vector3) -> Dictionary:
	var type := piece.type
	var direction := (piece.global_basis.inverse() * velocity).normalized()
	var entry := piece.to_local(hit) + direction * HoleRule.PROBE
	var health := {}
	var destroyed: Array[Vector3i] = []
	# What is left of the damage, in an array, as the lambda below changes it.
	var left := [damage]
	var first := PieceType.cell_at(entry, type.size)
	var deal := func(cell: Vector3i) -> void:
		var has: float = health.get(cell, type.cube_max_health(cell))
		var used := minf(left[0], has)
		left[0] -= used
		health[cell] = has - used
		if has - used <= 0.0:
			destroyed.append(cell)
	if type.cube_pieces().has(first):
		deal.call(first)
	var near := []
	var cells := type.cube_cells()
	for i in cells.size():
		if destroyed.has(cells[i]):
			continue
		var distance := HoleRule.distance(PieceType.cell_center(cells[i], type.size) - entry, direction, PieceType.CELL)
		if distance <= HoleRule.REACH:
			near.append([snappedf(distance, CubeHits.TIE), i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	for entry_near: Array in near:
		if left[0] <= 0.0:
			break
		deal.call(cells[entry_near[1]])
	return {"destroyed": destroyed, "health": health}


## A bare world in the tree: a 100 x 1 x 100 m floor, its top at y = 0.
func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = Layers.WORLD
	floor_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	return world


func _building(world: Node3D) -> Building:
	var building := Building.new()
	building.name = "Building"
	world.add_child(building)
	return building


## A piece of a type alone in a building of its own in the world.
func _piece(world: Node3D, type: PieceType, piece_name: String, center: Vector3) -> BuildingPiece:
	return _building(world).add_piece(type, piece_name, center, type.size)


## The point where a shot along +z enters a cell of an unturned piece: the
## middle of the cell's -z face, in the world.
func _front_of(piece: BuildingPiece, cell: Vector3i) -> Vector3:
	return piece.global_transform * (PieceType.cell_center(cell, piece.type.size) - Vector3(0.0, 0.0, PieceType.CELL / 2.0))


## The box round the meshes of a view's cubes at cells, in the piece's space.
func _bounds_of(view: PieceView, cells: Array[Vector3i]) -> AABB:
	var box := AABB()
	for i in cells.size():
		var cube := view.cube_transform(cells[i]) * view.cube_mesh(cells[i]).get_aabb()
		box = cube if i == 0 else box.merge(cube)
	return box


func _ray(world: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return world.get_world_3d().direct_space_state.intersect_ray(query)


func _name_of(hit: Dictionary) -> String:
	return String((hit["collider"] as Node).name) if not hit.is_empty() and hit["collider"] is Node else "nothing"


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
