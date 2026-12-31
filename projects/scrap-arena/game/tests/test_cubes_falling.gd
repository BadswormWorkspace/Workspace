extends SceneTree

## Cube structures 1b, task 4: parts that fall keep their cubes. A piece or
## part that falls is a FallingPiece holding the cubes it had, with their
## health and its origin_id (FallingPiece.replace). Shots dig it through
## take_hit, standing or settled; a falling or settled part whose cubes come
## apart splits again (D4, D5), a settled one waking to fall anew (D10); one
## that loses its last cube is freed (Building.part_broken). Its crush digs
## the standing pieces and robots it strikes at the contact; a hard landing
## breaks it (D9b, test_landing_break.gd); a ram digs a standing piece or a settled part at the
## contact, and a light prop is still knocked over whole, as is a light part
## settled upright (#284). Each check builds its pieces in a bare
## world of its own: a 100 x 1 x 100 m floor on Layers.WORLD, its top at
## y = 0. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cubes_falling.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran: a check stopped by a script error before its line
## fails the file.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const FLOOR_SLAB := preload("res://data/structures/floor_slab.tres")
const LIGHT_POLE := preload("res://data/structures/light_pole.tres")
## A cube health no crush in these checks comes near, for the copies whose
## cubes must only go when a check destroys them.
const HARD := 100000.0
## The health of a cube of the copies a shot digs, and the damage of that
## shot: one shot destroys one cube, with nothing left to go on.
const DIG := 20.0
## A shot's speed, in metres per second, and how far from its target it is
## fired.
const SHOT_SPEED := 200.0
const MUZZLE_DISTANCE := 3.0
## The longest any check waits for a body to settle, in seconds: a falling
## body freezes after FallingPiece.MAX_FALL_SECONDS at the latest.
const SETTLE_SECONDS := FallingPiece.MAX_FALL_SECONDS + 2.0
## The crush check: the brick wall's cube health, and how high above its top
## the slab's bottom starts.
const CRUSH_WALL_HEALTH := 15.0
const CRUSH_DROP := 4.0
## The split-again check: the two static blocks, their height and the gap
## between their inner faces, in metres, and the slab part lying across them.
const BLOCK_HEIGHT := 1.0
const BLOCK_GAP := 3.0
const BLOCK_SIZE := Vector3(2.0, BLOCK_HEIGHT, 2.0)
## How far above the blocks the slab is built, so it is not on the ground
## and falls onto them once cut.
const SLAB_LIFT := 0.1
## The ram check: the vehicle's speed, how far short of what it rams it
## starts, where the rammed piece stands and how long the check waits for
## the ram.
const RAM_SPEED := 12.0
const RAM_GAP := 0.05
const RAM_Z := -10.0
const RAM_SECONDS := 2.0
## What the vehicle weighs (its modules' mass in all).
const VEHICLE_MASS := 320.0
## The jammed check: how far each pillar reaches behind the wall's end, how far
## behind the wall it stands, in metres, and how long the vehicle drives.
const JAMMED := 0.25
const JAMB_GAP := 0.25
const JAMMED_SECONDS := 4.0
## The settled-on-settled and settled-on-standing checks: how many of the lower slab's columns of
## cells, from x = 0, its dig destroys, which leaves its cubes under x > 1 m,
## right of the upper slab's centre; and how near the floor, in metres, the
## upper slab's lowest point must come once it has fallen off.
const DUG_COLUMNS := 12
const ON_FLOOR := 0.05
## How many check lines the file prints when every check runs to its end:
## one for each check, but the ram's three (a wall, a light pole and a
## settled part), the split part's two (its look and the kept body's
## velocity), the settled-on-settled check's two (the lower slab freed
## and the lower slab dug) and the settled-on-standing check's three (the
## standing slab broken, dug, and fallen).
const EXPECTED_CHECKS := 23
const TOLERANCE := 1e-4

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_a_falling_part_keeps_its_cubes()
	await _check_shots_dig_a_fallen_part()
	await _check_a_fallen_part_splits_again()
	await _check_a_crush_digs_at_the_contact()
	await _check_a_ram_digs_at_the_contact()
	await _check_a_ram_knocks_over_a_loose_upright_part()
	await _check_a_ram_breaks_through_a_jammed_part()
	await _check_the_last_cube_of_a_falling_part()
	await _check_a_falling_part_carries_its_look()
	await _check_a_part_settled_on_a_dug_part()
	await _check_a_part_settled_on_a_standing_piece()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("cubes falling: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# A pillar's upper part falling (Task 2's staging) is a FallingPiece with
# cubes, the same standing cells, health and origin_id as the part had.
func _check_a_falling_part_keeps_its_cubes() -> void:
	await _physics_frames(1)
	var worn := Vector3i(0, 6, 1)
	var staged := _cut_column(HARD, true, {worn: 7.0})
	var body: FallingPiece = staged["part_body"]
	var part: Dictionary = staged["part"]
	var cubes: PieceView = body.cubes if body else null
	var same_health := cubes != null
	if cubes:
		for cell: Vector3i in part["health"]:
			same_health = same_health and is_equal_approx(cubes.health(cell), part["health"][cell])
	_expect(body != null and cubes != null and cubes == part["cubes"] and cubes.standing_cells() == part["cells"] and same_health
		and is_equal_approx(cubes.health(worn), HARD - 7.0) and body.origin_id == part["origin_id"]
		and body.origin_id == (staged["pillar"] as BuildingPiece).piece_id,
		"the upper part of a cut pillar, %s, falls as a FallingPiece holding its cubes (%s): the same %d standing cells, each with the health it had (the worn one %.0f of %.0f), and the origin %d (%d)"
			% [part.get("name", "none"), "yes" if cubes else "no", cubes.standing_count() if cubes else 0, cubes.health(worn) if cubes else 0.0,
				HARD, body.origin_id if body else -1, part.get("origin_id", -1)])
	(staged["world"] as Node).free()


# Once settled, a shot at it destroys the cube it reaches, through take_hit.
func _check_shots_dig_a_fallen_part() -> void:
	await _physics_frames(1)
	var staged := _cut_column(DIG, false)
	var world: Node3D = staged["world"]
	var body: FallingPiece = staged["part_body"]
	var settled := await _wait_settled([body])
	var before: Array = body.cubes.standing_cells() if body and body.cubes else []
	var projectiles := ProjectileSystem.new()
	world.add_child(projectiles)
	var hits := []
	projectiles.hit.connect(func(collider: Object, at: Vector3, _normal: Vector3, velocity: Vector3) -> void:
		hits.append([collider, at, velocity]))
	var target := body.global_transform * _centre_of(body.cubes, before) if body and body.cubes else Vector3.ZERO
	var direction := Vector3(1.0, 0.0, 0.3).normalized()
	projectiles.spawn(target - direction * MUZZLE_DISTANCE, direction * SHOT_SPEED, Layers.WORLD, DIG)
	await _physics_frames(5)
	var expected := Vector3i(-1, -1, -1)
	if hits.size() == 1 and hits[0][0] == body:
		var local := body.to_local(hits[0][1]) + (body.global_basis.inverse() * (hits[0][2] as Vector3)).normalized() * HoleRule.PROBE
		expected = PieceType.cell_at(local, body.cubes.type.size)
	var after: Array = body.cubes.standing_cells() if body and body.cubes else []
	var gone: Array = before.filter(func(cell: Vector3i) -> bool: return not after.has(cell))
	var share := body.mass if body else 0.0
	var built := CONCRETE_PILLAR.density * CONCRETE_PILLAR.size.x * CONCRETE_PILLAR.size.y * CONCRETE_PILLAR.size.z
	var count := float(CONCRETE_PILLAR.cube_cells().size())
	_expect(settled and hits.size() == 1 and hits[0][0] == body and gone == [expected] and after.size() == before.size() - 1
		and body.is_settled and is_equal_approx(share, built * after.size() / count),
		"a shot of %.0f at the settled upper part of a cut pillar (settled: %s) hits it (%s) and destroys the cube it reaches, %s, and only that one (%s gone, %d of %d left); the part weighs its share, %.2f (%.2f)"
			% [DIG, "yes" if settled else "no", "yes" if hits.size() == 1 and hits[0][0] == body else "no", expected, gone, after.size(),
				before.size(), share, built * after.size() / count])
	world.free()


# A settled floor_slab part lying across two static blocks 3 m apart, shot
# through across its width in its middle: it splits, both parts wake and
# fall between the blocks, and settle again (D10).
func _check_a_fallen_part_splits_again() -> void:
	await _physics_frames(1)
	var slab_type: PieceType = FLOOR_SLAB.duplicate()
	slab_type.cube_health = DIG
	var world := _world()
	var half := BLOCK_GAP / 2.0 + BLOCK_SIZE.x / 2.0
	for side: float in [-1.0, 1.0]:
		_block(world, BLOCK_SIZE, Vector3(side * half, BLOCK_HEIGHT / 2.0, 0.0))
	var building := _building(world)
	var slab := building.add_piece(slab_type, "Slab", Vector3(0.0, BLOCK_HEIGHT + SLAB_LIFT + slab_type.size.y / 2.0, 0.0), slab_type.size)
	var origin := slab.piece_id
	# A strip of 8 x 2 cells across the blocks (x 6 to 13, z 9 and 10: world x
	# -2 to 2, z -0.5 to 0.5), resting 0.5 m on each, and a stub of three
	# cells at the slab's first corner, which keeps the slab (D4): everything
	# else is destroyed, so the strip is a part, and both fall.
	var strip := slab_type.cube_cells().filter(func(cell: Vector3i) -> bool:
		return cell.x >= 6 and cell.x <= 13 and (cell.z == 9 or cell.z == 10))
	var stub: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0)]
	var fell := _record_falls(building)
	Building.batch(func() -> void:
		for cell in slab_type.cube_cells():
			if not strip.has(cell) and not stub.has(cell):
				slab.damage_cell(cell, INF))
	var part := _body_named(fell, "SlabPart1")
	var settled := await _wait_settled([part])
	var lying: bool = part != null and part.cubes.standing_cells() == strip
	var rest_y := (part.global_transform * _centre_of(part.cubes, part.cubes.standing_cells())).y if part else 0.0
	# Two shots down through the middle column of cells, x 9, one at each of
	# its two cells across the strip's width.
	var projectiles := ProjectileSystem.new()
	world.add_child(projectiles)
	var woke := []
	building.pieces_fell.connect(func(_bodies: Array[FallingPiece]) -> void:
		woke.append(part != null and not part.is_settled))
	if part:
		for z: int in [9, 10]:
			var at := part.global_transform * PieceType.cell_center(Vector3i(9, 0, z), slab_type.size)
			projectiles.spawn(at + Vector3.UP * MUZZLE_DISTANCE, Vector3.DOWN * SHOT_SPEED, Layers.WORLD, DIG)
	await _physics_frames(3)
	var other := _body_named(fell, "SlabPart2")
	var left := strip.filter(func(cell: Vector3i) -> bool: return cell.x < 9)
	var right := strip.filter(func(cell: Vector3i) -> bool: return cell.x > 9)
	var split: bool = part != null and other != null and part.cubes.standing_cells() == left and other.cubes.standing_cells() == right
	var again := await _wait_settled([part, other])
	# Where each part's cubes are: the middle of its standing cubes, in the
	# world (its origin is the slab's, far from them).
	var centre := func(body: FallingPiece) -> Vector3:
		return body.global_transform * _centre_of(body.cubes, body.cubes.standing_cells()) if body else Vector3.INF
	var between := func(body: FallingPiece) -> bool:
		var at: Vector3 = centre.call(body)
		return body != null and absf(at.x) < BLOCK_GAP / 2.0 and at.y < BLOCK_HEIGHT
	_expect(settled and lying and split and woke == [true] and again and between.call(part) and between.call(other)
		and part.origin_id == origin and other.origin_id == origin,
		"a floor slab part (%s) settled across two blocks %.0f m apart (%s, its cubes' middle %.2f m up), shot through across its width in its middle, splits into its left %d cubes and a new part %s of its right %d (%s); it wakes (%s) and both fall between the blocks (their cubes' middles at %s and %s, between x = -%.1f and %.1f and under the blocks' top at %.1f) and settle again (%s)"
			% [part.name if part else "none", BLOCK_GAP, "yes" if settled else "no", rest_y, left.size(), other.name if other else "none",
				right.size(), "yes" if split else "no", woke, centre.call(part), centre.call(other), BLOCK_GAP / 2.0, BLOCK_GAP / 2.0,
				BLOCK_HEIGHT, "yes" if again else "no"])
	world.free()


# A slab falling from 4 m onto a brick_wall copy (cube_health 15) destroys
# cubes at the wall's top where it struck and none at its foot; the slab
# cracks (D9b), and no cube left in it is worn.
func _check_a_crush_digs_at_the_contact() -> void:
	await _physics_frames(1)
	var wall_type: PieceType = BRICK_WALL.duplicate()
	wall_type.cube_health = CRUSH_WALL_HEALTH
	var world := _world()
	var building := _building(world)
	var wall := building.add_piece(wall_type, "Wall", Vector3(0.0, wall_type.size.y / 2.0, 0.0), wall_type.size)
	var top := wall_type.size.y
	var slab := building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, top + CRUSH_DROP + FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size)
	var fell := _record_falls(building)
	var strikes := []
	building.knock_over(slab, Vector3.ZERO)
	var body := _body_named(fell, "Slab")
	if body:
		body.struck.connect(func(at: Vector3, damage: float) -> void: strikes.append([at, damage]))
	var settled := await _wait_settled(fell)
	# Destroyed: the wall's cells that no piece or part of its origin holds
	# any more (a crush that cut the wall through would split it).
	var held := {}
	for piece in building.get_pieces():
		if piece.origin_id == wall.piece_id:
			for cell in piece.cubes.standing_cells():
				held[cell] = true
	for node in building.get_children():
		var falling := node as FallingPiece
		if falling and falling.origin_id == wall.piece_id and falling.cubes:
			for cell in falling.cubes.standing_cells():
				held[cell] = true
	var destroyed := wall_type.cube_cells().filter(func(cell: Vector3i) -> bool: return not held.has(cell))
	var rows := roundi(wall_type.size.y / PieceType.CELL)
	var at_top := destroyed.filter(func(cell: Vector3i) -> bool: return cell.y == rows - 1).size()
	var at_foot := destroyed.filter(func(cell: Vector3i) -> bool: return cell.y == 0).size()
	var deepest := rows
	for cell: Vector3i in destroyed:
		deepest = mini(deepest, cell.y)
	var reach := HoleRule.REACH / HoleRule.DEPTH_WEIGHT
	var within := destroyed.all(func(cell: Vector3i) -> bool:
		return top - (cell.y + 0.5) * PieceType.CELL <= reach + PieceType.CELL)
	var struck_wall := strikes.any(func(strike: Array) -> bool: return absf((strike[0] as Vector3).y - top) < 0.1)
	var slab_parts := fell.filter(func(part: FallingPiece) -> bool: return part.kind == FLOOR_SLAB.id)
	var slab_left := 0
	var slab_unworn := true
	for part: FallingPiece in slab_parts:
		slab_left += part.cubes.standing_count()
		for cell in part.cubes.standing_cells():
			slab_unworn = slab_unworn and is_equal_approx(part.cubes.health(cell), FLOOR_SLAB.cube_max_health(cell))
	var slab_cracked := slab_parts.size() > 1 and slab_left < FLOOR_SLAB.cube_cells().size() and slab_unworn
	_expect(settled and struck_wall and not destroyed.is_empty() and at_top > 0 and at_foot == 0 and within and slab_cracked,
		"a floor slab falling from %.0f m onto a brick wall of cube health %.0f strikes its top (%s; strikes %s) and destroys %d of its cubes there: %d in its top row, the deepest in row %d of %d, none deeper than the hole rule reaches from the top (%.1f m), none at its foot (%d); the slab cracks into %d parts (%d of %d cubes standing, none worn: %s) and all settle (%s)"
			% [CRUSH_DROP, CRUSH_WALL_HEALTH, "yes" if struck_wall else "no", strikes.map(func(strike: Array) -> String:
				return "%.0f at y %.2f" % [strike[1], (strike[0] as Vector3).y]), destroyed.size(), at_top, deepest, rows, reach, at_foot,
				slab_parts.size(), slab_left, FLOOR_SLAB.cube_cells().size(), "yes" if slab_unworn else "no", "yes" if settled else "no"])
	world.free()


# The vehicle (data/robots/vehicle.tres) rams a concrete_wall at 12 m/s:
# the wall loses cubes at the contact and nowhere else; a light pole rammed
# the same way is knocked over whole with every cube (staged as
# test_m2_stage6.gd stages its ram checks). A settled part, a concrete wall
# knocked over where it stands, rammed the same way loses health on its
# cubes at the contact and nowhere else.
func _check_a_ram_digs_at_the_contact() -> void:
	InputActions.ensure()
	for type: PieceType in [CONCRETE_WALL, LIGHT_POLE]:
		await _physics_frames(1)
		var world := _world()
		var building := _building(world)
		var piece := building.add_piece(type, "Rammed", Vector3(0.0, type.size.y / 2.0, RAM_Z), type.size)
		var origin := piece.piece_id
		var fell := _record_falls(building)
		var ram: Array = await _ram_from_south(world, RAM_Z + type.size.z / 2.0)
		if type == CONCRETE_WALL:
			var damaged := type.cube_cells().filter(func(cell: Vector3i) -> bool:
				return piece.cubes.health(cell) < type.cube_max_health(cell))
			var lost := type.cube_cells().filter(func(cell: Vector3i) -> bool: return not piece.cubes.is_standing(cell))
			var far := damaged.filter(func(cell: Vector3i) -> bool:
				return piece.to_global(PieceType.cell_center(cell, type.size)).distance_to(ram[1]) > HoleRule.REACH)
			_expect(ram[0] == piece and not lost.is_empty() and far.is_empty() and building.get_pieces() == [piece],
				"the vehicle rams a concrete wall at %.1f m/s (closing %.1f, a blow of %.1f): the wall loses %d cubes (%s) and %d are damaged, all within %.1f m of the contact at %s (farther: %s), and stands"
					% [RAM_SPEED, ram[2], ram[3], lost.size(), lost, damaged.size(), HoleRule.REACH, ram[1], far])
		else:
			var body := _body_named(fell, "Rammed")
			var whole: bool = body != null and body.cubes != null and body.cubes.standing_count() == type.cube_cells().size() \
				and is_equal_approx(body.cubes.health_share(), 1.0)
			_expect(ram[0] == body and body != null and whole and building.find_piece("Rammed") == null and body.origin_id == origin,
				"rammed the same way, a light pole is knocked over whole (%s), a FallingPiece with every cube (%d of %d standing, health share %.3f) and its origin %d"
					% ["yes" if body else "no", body.cubes.standing_count() if whole or (body and body.cubes) else 0, type.cube_cells().size(),
						body.cubes.health_share() if body and body.cubes else 0.0, body.origin_id if body else -1])
		world.free()
	await _physics_frames(1)
	var world := _world()
	var building := _building(world)
	var piece := building.add_piece(CONCRETE_WALL, "Rammed", Vector3(0.0, CONCRETE_WALL.size.y / 2.0, RAM_Z), CONCRETE_WALL.size)
	var fell := _record_falls(building)
	building.knock_over(piece, Vector3.ZERO)
	var body := _body_named(fell, "Rammed")
	var settled := await _wait_settled([body])
	var cells: Array[Vector3i] = body.cubes.standing_cells() if settled else ([] as Array[Vector3i])
	var whole := settled and cells.size() == CONCRETE_WALL.cube_cells().size() and is_equal_approx(body.cubes.health_share(), 1.0)
	# Its south face where it settled: the farthest south of its cubes' faces.
	var face := -INF
	for cell in cells:
		face = maxf(face, body.to_global(PieceType.cell_center(cell, CONCRETE_WALL.size)).z + PieceType.CELL / 2.0)
	# Too heavy to be knocked over (RamRule.gives_way).
	body.mass = VEHICLE_MASS * RamRule.LOOSE_SHARE * 1.5
	var ram: Array = await _ram_from_south(world, face)
	var still := is_instance_valid(body) and body.is_settled and body.freeze
	var damaged := cells.filter(func(cell: Vector3i) -> bool:
		return is_instance_valid(body) and body.cubes.health(cell) < CONCRETE_WALL.cube_max_health(cell))
	var far := damaged.filter(func(cell: Vector3i) -> bool:
		return body.to_global(PieceType.cell_center(cell, CONCRETE_WALL.size)).distance_to(ram[1]) > HoleRule.REACH)
	_expect(whole and ram[0] == body and not damaged.is_empty() and far.is_empty() and still,
		"a concrete wall knocked over where it stands settles whole (%s, %d cubes, health share 1) and, too heavy to go over and rammed the same way as a settled part (%s), loses health on %d cubes, all within %.1f m of the contact at %s (farther: %s), and stays settled (%s)"
			% ["yes" if whole else "no", cells.size(), "yes" if ram[0] == body else "no", damaged.size(), HoleRule.REACH, ram[1], far,
				"yes" if still else "no"])
	world.free()


# A brick wall cut along its foot drops upright onto the floor and settles
# there, loose. The vehicle knocks it over whole, as a light prop, when it
# weighs at most RamRule.LOOSE_SHARE of the vehicle: not below MIN_RAM_SPEED,
# and not a hair heavier. One lying flat is dug, as before (#284).
func _check_a_ram_knocks_over_a_loose_upright_part() -> void:
	# What it weighs against the most that gives way, the vehicle's speed,
	# whether it lies flat, and whether it goes over.
	for case: Array in [[0.95, RamRule.MIN_RAM_SPEED + 0.5, false, true], [0.95, RamRule.MIN_RAM_SPEED - 0.5, false, false],
			[1.05, RAM_SPEED, false, false], [0.95, RAM_SPEED, true, false]]:
		await _physics_frames(1)
		var world := _world()
		var building := _building(world)
		var type := BRICK_WALL.duplicate() as PieceType
		var piece := building.add_piece(type, "Loose", Vector3(0.0, type.size.y / 2.0, RAM_Z), type.size)
		var fell := _record_falls(building)
		Building.batch(func() -> void:
			for cell in piece.cubes.standing_cells():
				if cell.y == 0:
					piece.damage_cell(cell, INF))
		var body := _body_named(fell, "Loose")
		if body == null or not await _wait_settled([body]):
			_expect(false, "a brick wall cut along its foot falls and settles (it did not)")
			world.free()
			continue
		if case[2]:
			body.global_transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, type.size.z / 2.0, RAM_Z))
		body.mass = VEHICLE_MASS * RamRule.LOOSE_SHARE * float(case[0])
		await _physics_frames(2)
		var cubes := body.cubes.standing_count()
		var face := -INF
		for cell in body.cubes.standing_cells():
			var at := body.global_transform * PieceType.cell_center(cell, type.size)
			face = maxf(face, at.z + PieceType.CELL / 2.0)
		var ram: Array = await _ram_from_south(world, face, case[1])
		var vehicle := world.get_node("Vehicle") as PlayerRobot
		var weighs := vehicle.get_mass()
		# Whole as it goes over; landing may break it (D9b).
		var whole := is_instance_valid(body) and body.cubes.standing_count() == cubes
		await _physics_frames(int(2.0 * Engine.physics_ticks_per_second))
		var gone := not is_instance_valid(body)
		var tilt := 90.0 if gone else rad_to_deg(body.global_basis.y.angle_to(Vector3.UP))
		var over := not gone and tilt > 45.0
		var met: bool = ram[0] != null
		var passed: bool = (over and whole and met) if case[3] else (over == bool(case[2]) and met == (float(case[1]) >= RamRule.MIN_RAM_SPEED))
		_expect(passed and is_equal_approx(weighs, VEHICLE_MASS),
			"a loose brick wall %s, weighing %.0f, met at %.1f m/s by the vehicle of %.0f: %s, with all its %d cubes just after: %s, and tilted %.0f degrees 2 s later (expected %s)" % [
				"lying flat" if case[2] else "standing on the floor", VEHICLE_MASS * RamRule.LOOSE_SHARE * float(case[0]), case[1], weighs,
				"rammed" if met else "not rammed", cubes, whole, tilt, "over, whole" if case[3] else "not knocked over"])
		world.free()


# The same loose wall with a concrete pillar behind each end, as a panel wider
# than the gap it closes: it cannot go over, so the vehicle breaks the cubes it
# meets and drives on, never through one, at the price of a light prop once.
# The pillars lose nothing, and what the vehicle does not meet stays: half the
# wall or more. Below MIN_RAM_SPEED nothing happens (#284).
func _check_a_ram_breaks_through_a_jammed_part() -> void:
	for speed: float in [4.4, 5.6, 12.3, 3.5]:
		await _physics_frames(1)
		var world := _world()
		var building := _building(world)
		var size := BRICK_WALL.size
		var piece := building.add_piece(BRICK_WALL, "Loose", Vector3(0.0, size.y / 2.0, RAM_Z), size)
		var pillar := CONCRETE_PILLAR.size
		var pillars: Array[BuildingPiece] = []
		for side: float in [-1.0, 1.0]:
			pillars.append(building.add_piece(CONCRETE_PILLAR, "Jamb%d" % int(side),
				Vector3(side * (size.x / 2.0 + pillar.x / 2.0 - JAMMED), pillar.y / 2.0, RAM_Z - size.z / 2.0 - JAMB_GAP - pillar.z / 2.0), pillar))
		var fell := _record_falls(building)
		Building.batch(func() -> void:
			for cell in piece.cubes.standing_cells():
				if cell.y == 0:
					piece.damage_cell(cell, INF))
		var body := _body_named(fell, "Loose")
		if body == null or not await _wait_settled([body]):
			_expect(false, "a brick wall cut along its foot falls and settles in front of the pillars (it did not)")
			world.free()
			continue
		body.mass = VEHICLE_MASS * RamRule.LOOSE_SHARE * 0.95
		var kept := RamRule.speed_kept(VEHICLE_MASS, body.mass)
		var cubes := body.cubes.standing_count()
		var vehicle := PlayerRobot.new()
		vehicle.name = "Vehicle"
		vehicle.design = load(VEHICLE_DESIGN)
		vehicle.controls = RobotControls.new()
		world.add_child(vehicle)
		var rams := []
		vehicle.rammed.connect(func(collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3, _blow: float) -> void:
			rams.append(collider))
		await _physics_frames(5)
		vehicle.global_position = Vector3(0.0, 0.05, RAM_Z + size.z / 2.0 + RAM_GAP - vehicle.get_bounds().position.z)
		vehicle.rotation.y = 0.0
		vehicle.velocity = Vector3.ZERO
		vehicle.car.forward_speed = speed
		vehicle.reset_physics_interpolation()
		var through := 0
		var after := INF
		var end := RAM_Z - size.z / 2.0 - JAMB_GAP - pillar.z - vehicle.get_bounds().end.z
		for i in int(JAMMED_SECONDS * Engine.physics_ticks_per_second):
			# It keeps its speed, as with the key held, but gains none.
			vehicle.controls.move = Vector2(0.0, -1.0) if vehicle.car.forward_speed < speed * kept * 0.98 and i > 10 else Vector2.ZERO
			await physics_frame
			through = maxi(through, _cubes_inside(vehicle, building))
			if not rams.is_empty() and after == INF:
				after = vehicle.car.forward_speed
		var passed := vehicle.global_position.z < end
		var sound := pillars.all(func(jamb: BuildingPiece) -> bool: return is_instance_valid(jamb) and is_equal_approx(jamb.cubes.health_share(), 1.0))
		var left := 0
		for part in building.find_children("Loose*", "FallingPiece", true, false):
			left += (part as FallingPiece).cubes.standing_count()
		if speed >= RamRule.MIN_RAM_SPEED:
			_expect(passed and through == 0 and sound and left < cubes and left * 2 >= cubes and rams.size() == 1 and absf(after / speed - kept) < 0.03,
				"a loose brick wall held by two pillars, met at %.1f m/s: the vehicle is past it (%s), inside at most %d of its cubes at any step, rams once (%d), at %.2f of its speed just after (a light prop leaves %.2f); %d of %d cubes are left and the pillars are whole (%s)" % [
					speed, passed, through, rams.size(), after / speed, kept, left, cubes, sound])
		else:
			_expect(not passed and through == 0 and sound and left == cubes and rams.is_empty(),
				"met at %.1f m/s it stops the vehicle (past it: %s, inside at most %d cubes, %d rams) and keeps its %d cubes (%d), as the pillars theirs (%s)" % [
					speed, passed, through, rams.size(), cubes, left, sound])
		world.free()


## How many standing cubes of the parts named Loose the vehicle is inside, by
## more than 0.05 m: the engine counts one that only touches as inside by 0.02.
func _cubes_inside(vehicle: PlayerRobot, building: Building) -> int:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * (PieceType.CELL - 0.1)
	query.shape = box
	query.collision_mask = Layers.PLAYER
	var inside := 0
	for part: FallingPiece in building.find_children("Loose*", "FallingPiece", true, false):
		if part.is_queued_for_deletion():
			continue
		for cell in part.cubes.standing_cells():
			query.transform = part.global_transform * Transform3D(Basis.IDENTITY, PieceType.cell_center(cell, part.cubes.type.size))
			if not vehicle.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				inside += 1
	return inside


## Puts the vehicle, driven by RobotControls with no key held, facing north
## (-z) with its front RAM_GAP short of the face at z, its car at speed,
## and waits for its first ram, RAM_SECONDS at most, and 10 physics frames
## more: that ram's [collider, point, closing speed, blow], or [null, origin,
## 0, 0] with none.
func _ram_from_south(world: Node3D, face: float, speed := RAM_SPEED) -> Array:
	var vehicle := PlayerRobot.new()
	vehicle.name = "Vehicle"
	vehicle.design = load(VEHICLE_DESIGN)
	vehicle.controls = RobotControls.new()
	world.add_child(vehicle)
	var rams := []
	vehicle.rammed.connect(func(collider: Object, at: Vector3, normal: Vector3, velocity: Vector3, blow: float) -> void:
		rams.append([collider, at, velocity.dot(-normal), blow]))
	await _physics_frames(5)
	vehicle.global_position = Vector3(0.0, 0.05, face + RAM_GAP - vehicle.get_bounds().position.z)
	vehicle.rotation.y = 0.0
	vehicle.velocity = Vector3.ZERO
	vehicle.car.forward_speed = speed
	vehicle.car.lateral_speed = 0.0
	vehicle.reset_physics_interpolation()
	var waited := 0
	while rams.is_empty() and waited < int(RAM_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		waited += 1
	await _physics_frames(10)
	return rams[0] if not rams.is_empty() else [null, Vector3.ZERO, 0.0, 0.0]


# A falling part that loses its last cube emits part_broken once and is
# freed without an error.
func _check_the_last_cube_of_a_falling_part() -> void:
	await _physics_frames(1)
	var staged := _cut_column(DIG, false)
	var world: Node3D = staged["world"]
	var building: Building = staged["building"]
	var body: FallingPiece = staged["part_body"]
	var broken := []
	building.part_broken.connect(func(gone: FallingPiece) -> void: broken.append(gone))
	var cells: Array = body.cubes.standing_cells() if body and body.cubes else []
	var falling := body != null and not body.is_settled
	if body:
		Building.batch(func() -> void:
			for cell: Vector3i in cells:
				body.damage_cell(cell, INF))
		# Hit again before it is freed: nothing more happens.
		body.take_hit(DIG, body.global_position, Vector3.DOWN)
		body.damage_cell(cells[0], INF)
	var left := Building._changed.size() + Building._held.size()
	var listed := building.get_falling().has(body) if body else true
	await _physics_frames(2)
	_expect(falling and broken.size() == 1 and broken[0] == body and not is_instance_valid(body) and left == 0 and not listed,
		"a falling part (%s) whose %d cubes are all destroyed in one batch emits part_broken once (%d), is no longer among the falling (%s) and is freed (%s), with nothing left noted (%d)"
			% ["yes" if falling else "no", cells.size(), broken.size(), "no" if not listed else "yes", "yes" if not is_instance_valid(body) else "no", left])
	world.free()


# A falling part keeps its wear pinned and its colliders on its body after
# replace and after a split (Review Focus 4).
func _check_a_falling_part_carries_its_look() -> void:
	await _physics_frames(1)
	var staged := _cut_column(HARD, false)
	var world: Node3D = staged["world"]
	var building: Building = staged["building"]
	var pillar: BuildingPiece = staged["pillar"]
	var body: FallingPiece = staged["part_body"]
	var part: Dictionary = staged["part"]
	var frame := pillar.rest_frame
	var looks := body != null and _pinned(body.view, frame) and _colliders_on(body)
	var falls: Array = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: falls.append_array(bodies))
	# Mid-air, moving and spinning: its layer y = 6 destroyed splits off its
	# two layers above as a new part.
	var spin := Vector3(0.0, 0.0, 2.0)
	var move := Vector3(1.0, -2.0, 0.5)
	var expected := Vector3.ZERO
	var kept := Vector3.ZERO
	var middle := Vector3.ZERO
	var place := Transform3D()
	if body:
		await physics_frame
		body.linear_velocity = move
		body.angular_velocity = spin
		place = body.global_transform
		var com := body.global_position + PhysicsServer3D.body_get_direct_state(body.get_rid()).center_of_mass
		var upper: Array[Vector3i] = []
		upper.assign((part["cells"] as Array).filter(func(cell: Vector3i) -> bool: return cell.y > 6))
		middle = body.global_transform * _centre_of(body.cubes, upper)
		expected = move + spin.cross(middle - com)
		var below: Array[Vector3i] = []
		below.assign((part["cells"] as Array).filter(func(cell: Vector3i) -> bool: return cell.y < 6))
		kept = move + spin.cross(body.global_transform * _centre_of(body.cubes, below) - com)
		Building.batch(func() -> void:
			for cell: Vector3i in part["cells"]:
				if cell.y == 6:
					body.damage_cell(cell, INF))
	var other: FallingPiece = falls[0] if falls.size() == 1 else null
	var lower: Array = (part["cells"] as Array).filter(func(cell: Vector3i) -> bool: return cell.y < 6)
	var upper_cells: Array = (part["cells"] as Array).filter(func(cell: Vector3i) -> bool: return cell.y > 6)
	var split_look := other != null and _pinned(other.view, frame) and _pinned(body.view, frame) and _colliders_on(body) and _colliders_on(other)
	var own: bool = other != null and body.cubes.standing_cells() == lower and other.cubes.standing_cells() == upper_cells \
		and other.cubes.mesh.custom_aabb.is_equal_approx(_bounds_of(other.cubes, other.cubes.standing_cells())) \
		and body.cubes.mesh.custom_aabb.is_equal_approx(_bounds_of(body.cubes, body.cubes.standing_cells())) \
		and other.global_transform.is_equal_approx(place)
	var built := pillar.type.density * pillar.volume()
	var count := float(pillar.type.cube_cells().size())
	var shares := other != null and is_equal_approx(other.mass, built * upper_cells.size() / count) \
		and is_equal_approx(body.mass, built * lower.size() / count)
	var moving := other != null and other.linear_velocity.is_equal_approx(expected) and other.angular_velocity.is_equal_approx(spin)
	var kept_moving := other != null and body.linear_velocity.is_equal_approx(kept) and body.angular_velocity.is_equal_approx(spin)
	_expect(looks and split_look and own and shares and moving and other.name == "PillarPart2" and other.origin_id == pillar.piece_id,
		"a falling part keeps its wear pinned where its pillar stood and its colliders on its body (%s); split mid-air, it keeps its lower %d cubes and a new part %s holds the upper %d, at its transform (%s), each with its wear pinned there, its colliders on its own body, only its own cubes drawn and its mesh box theirs (%s), its share of mass (%.2f and %.2f, %s), the new one moving as its cubes' centre did (%s, %s expected) with the same spin"
			% ["yes" if looks else "no", lower.size(), other.name if other else "none", upper_cells.size(),
				"yes" if other and other.global_transform.is_equal_approx(place) else "no", "yes" if split_look and own else "no",
				body.mass if body else 0.0, other.mass if other else 0.0, "yes" if shares else "no",
				other.linear_velocity if other else Vector3.ZERO, expected])
	_expect(kept_moving,
		"split mid-air, the body that keeps the lower cubes moves on as their centre did: its velocity %s (%s expected, its spin times the offset of those cubes' centre from the centre of mass, plus its velocity), with the same spin (%s)"
			% [body.linear_velocity if body else Vector3.ZERO, kept, body.angular_velocity if body else Vector3.ZERO])
	world.free()


# Two floor_slab copies of HARD cube health, one on the other on the floor,
# built once the floor is in place, knocked over together: both settle, the upper one on the lower one. Then,
# in one batch, every cube of the lower one is destroyed: it is freed, and
# the upper one wakes at once and falls to the floor, where it settles again.
# Staged anew, the lower one's DUG_COLUMNS columns of cells from x = 0 are
# destroyed instead: it stays, still one group and settled, and the upper
# one, its centre now over nothing, wakes, tips off it to the floor and
# settles again.
func _check_a_part_settled_on_a_dug_part() -> void:
	for freed: bool in [true, false]:
		await _physics_frames(1)
		var slab_type: PieceType = FLOOR_SLAB.duplicate()
		slab_type.cube_health = HARD
		var world := _world()
		# The floor, moved into place in the tree, is there for the ground
		# query from the next physics frame (see Building.add_piece): built
		# before then, the upper slab, whose bottom lies where the unmoved
		# floor's top is, would stand on the ground.
		await _physics_frames(1)
		var building := _building(world)
		var half := slab_type.size.y / 2.0
		var low_piece := building.add_piece(slab_type, "Low", Vector3(0.0, half, 0.0), slab_type.size)
		building.add_piece(slab_type, "High", Vector3(0.0, slab_type.size.y + half, 0.0), slab_type.size)
		var fell := _record_falls(building)
		building.knock_over(low_piece, Vector3.ZERO)
		var low := _body_named(fell, "Low")
		var high := _body_named(fell, "High")
		var settled := await _wait_settled([low, high])
		var lying_y := high.global_position.y if high else 0.0
		var lying := settled and absf(lying_y - (slab_type.size.y + half)) < ON_FLOOR
		var dug := slab_type.cube_cells().filter(func(cell: Vector3i) -> bool: return freed or cell.x < DUG_COLUMNS)
		var broken: Array[FallingPiece] = []
		building.part_broken.connect(func(body: FallingPiece) -> void: broken.append(body))
		if low:
			Building.batch(func() -> void:
				for cell: Vector3i in dug:
					low.damage_cell(cell, INF))
		var woke := high != null and not high.is_settled
		var went := low != null and broken.size() == 1 and broken[0] == low
		var low_kept := not freed and broken.is_empty() and low.is_settled and low.cubes.groups().size() == 1
		var again := await _wait_settled([high])
		var bottom := INF
		if high and high.cubes:
			for cell in high.cubes.standing_cells():
				bottom = minf(bottom, (high.global_transform * PieceType.cell_center(cell, slab_type.size)).y - PieceType.CELL / 2.0)
		var down := again and bottom < ON_FLOOR
		if freed:
			_expect(lying and went and woke and down,
				"a floor slab settled on another (%s, at y %.2f), whose lower slab is destroyed whole in one batch and freed (%s), wakes at once (%s) and falls to the floor, where it settles again (%s, its lowest cube's bottom at %.3f m)"
					% ["yes" if lying else "no", lying_y, "yes" if went else "no",
						"yes" if woke else "no", "yes" if again else "no", bottom])
		else:
			_expect(lying and low_kept and woke and down,
				"a floor slab settled on another (%s), whose lower slab loses its %d columns of cells from x = 0 in one batch and stays settled, one group (%s), wakes at once (%s) and tips off it to the floor, where it settles again (%s, its lowest cube's bottom at %.3f m)"
					% ["yes" if lying else "no", DUG_COLUMNS, "yes" if low_kept else "no", "yes" if woke else "no",
						"yes" if again else "no", bottom])
		world.free()


# A floor_slab copy of HARD cube health standing on the floor, and another
# one knocked over just on top of it, which settles there (#64). Then, in one
# batch, every cube of the standing one is destroyed: it breaks, and the
# settled one wakes at once and falls to the floor. Staged anew, the standing
# one's DUG_COLUMNS columns of cells from x = 0 are destroyed instead: it
# still stands, and the settled one, its centre now over nothing, wakes and
# tips off it to the floor. Staged a third time with the standing slab on a
# concrete pillar, the pillar is destroyed: the slab falls, and the one
# settled on it wakes at once and comes down with it.
func _check_a_part_settled_on_a_standing_piece() -> void:
	for how: String in ["broken", "dug", "fallen"]:
		await _physics_frames(1)
		var slab_type: PieceType = FLOOR_SLAB.duplicate()
		slab_type.cube_health = HARD
		var world := _world()
		# The floor is there for the ground query from the next physics frame.
		await _physics_frames(1)
		var building := _building(world)
		var half := slab_type.size.y / 2.0
		var base := CONCRETE_PILLAR.size.y if how == "fallen" else 0.0
		var dug_piece: BuildingPiece = null
		if how == "fallen":
			dug_piece = building.add_piece(CONCRETE_PILLAR, "Pillar", Vector3(0.0, base / 2.0, 0.0), CONCRETE_PILLAR.size)
		var low := building.add_piece(slab_type, "Low", Vector3(0.0, base + half, 0.0), slab_type.size)
		var high_piece := building.add_piece(slab_type, "High", Vector3(0.0, base + slab_type.size.y + half, 0.0), slab_type.size)
		if dug_piece == null:
			dug_piece = low
		var fell := _record_falls(building)
		building.knock_over(high_piece, Vector3.ZERO)
		var high := _body_named(fell, "High")
		var settled := await _wait_settled([high])
		var lying := settled and building.find_piece("Low") == low \
			and absf(high.global_position.y - (base + slab_type.size.y + half)) < ON_FLOOR
		Building.batch(func() -> void:
			for cell: Vector3i in dug_piece.type.cube_cells():
				if how != "dug" or cell.x < DUG_COLUMNS:
					dug_piece.damage_cell(cell, INF))
		var woke := high != null and not high.is_settled
		var low_after := "stands" if building.find_piece("Low") else "falls" if _body_named(fell, "Low") else "is gone"
		var again := await _wait_settled([high])
		var bottom := INF
		if high and high.cubes:
			for cell in high.cubes.standing_cells():
				bottom = minf(bottom, (high.global_transform * PieceType.cell_center(cell, slab_type.size)).y - PieceType.CELL / 2.0)
		# On the slab that fell, or against it, it ends no higher than its top.
		var down := again and bottom < (slab_type.size.y if how == "fallen" else 0.0) + ON_FLOOR
		var expected: String = {"broken": "is gone", "dug": "stands", "fallen": "falls"}[how]
		var what: String = {"broken": "is destroyed whole in one batch", "dug": "loses its %d columns of cells from x = 0 in one batch" % DUG_COLUMNS,
			"fallen": "loses the pillar it stands on"}[how]
		_expect(lying and low_after == expected and woke and down,
			"a floor slab settled on a standing one (%s), which %s and %s (%s expected), wakes at once (%s) and comes down, where it settles again (%s, its lowest cube's bottom at %.3f m)"
				% ["yes" if lying else "no", what, low_after, expected, "yes" if woke else "no", "yes" if again else "no", bottom])
		world.free()


## A concrete_pillar copy of a cube health on the floor, a floor_slab copy of
## HARD cube health centred on it when with_slab is set, its cubes at the
## cells of worn worn by the amounts given, and its fifth layer of cells
## destroyed in one batch: {"world", "building", "pillar", "part": its upper
## part's name, cells, health by cell, origin_id and cubes when made,
## "part_body": the FallingPiece it fell as, or null}.
func _cut_column(cube_health: float, with_slab: bool, worn := {}) -> Dictionary:
	var pillar_type: PieceType = CONCRETE_PILLAR.duplicate()
	pillar_type.cube_health = cube_health
	var world := _world()
	var building := _building(world)
	var pillar := building.add_piece(pillar_type, "Pillar", Vector3(0.0, pillar_type.size.y / 2.0, 0.0), pillar_type.size)
	if with_slab:
		var slab_type: PieceType = FLOOR_SLAB.duplicate()
		slab_type.cube_health = HARD
		building.add_piece(slab_type, "Slab", Vector3(0.0, pillar_type.size.y + slab_type.size.y / 2.0, 0.0), slab_type.size)
	for cell: Vector3i in worn:
		pillar.damage_cell(cell, worn[cell])
	var part := {}
	building.piece_split.connect(func(_piece: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		if part.is_empty():
			var health := {}
			for cell in parts[0].cubes.standing_cells():
				health[cell] = parts[0].cubes.health(cell)
			part.merge({"name": String(parts[0].name), "cells": parts[0].cubes.standing_cells(), "health": health,
				"origin_id": parts[0].origin_id, "cubes": parts[0].cubes}))
	var fell := _record_falls(building)
	Building.batch(func() -> void:
		for cell in pillar_type.cube_cells():
			if cell.y == 4:
				pillar.damage_cell(cell, INF))
	return {"world": world, "building": building, "pillar": pillar, "part": part,
		"part_body": _body_named(fell, part.get("name", ""))}


## The bodies that fall in a building, in the order they fall.
func _record_falls(building: Building) -> Array[FallingPiece]:
	var fell: Array[FallingPiece] = []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies))
	return fell


## The body of a name among bodies, or null.
func _body_named(bodies: Array[FallingPiece], body_name: String) -> FallingPiece:
	for body in bodies:
		if is_instance_valid(body) and String(body.name) == body_name:
			return body
	return null


## Waits until every body has settled, SETTLE_SECONDS at most; whether they
## all did.
func _wait_settled(bodies: Array) -> bool:
	if bodies.any(func(body: Variant) -> bool: return body == null):
		return false
	for i in int(SETTLE_SECONDS * Engine.physics_ticks_per_second):
		if bodies.all(func(body: FallingPiece) -> bool: return is_instance_valid(body) and body.is_settled):
			return true
		await physics_frame
	return false


## Whether a mesh's wear is pinned at a frame (BuildingPiece.pin_wear).
func _pinned(view: MeshInstance3D, frame: Transform3D) -> bool:
	return view != null and view.get_instance_shader_parameter(&"rest_origin") == frame.origin \
		and view.get_instance_shader_parameter(&"rest_x") == frame.basis.x \
		and view.get_instance_shader_parameter(&"rest_y") == frame.basis.y \
		and view.get_instance_shader_parameter(&"rest_z") == frame.basis.z


## Whether a body's cubes are collided by its own colliders, all children of
## it, covering its standing cubes as PieceView covers them, with no other
## collider on it.
func _colliders_on(body: FallingPiece) -> bool:
	if body == null or body.cubes == null:
		return false
	var colliders: Array[CollisionShape3D] = body.cubes.colliders
	var boxes := PieceView._collider_boxes(body.cubes.standing_cells(), body.cubes.type.size)
	var shapes := body.get_children().filter(func(node: Node) -> bool: return node is CollisionShape3D)
	if colliders.size() != boxes.size() or shapes.size() != colliders.size():
		return false
	for i in colliders.size():
		var box := AABB(colliders[i].position - (colliders[i].shape as BoxShape3D).size / 2.0, (colliders[i].shape as BoxShape3D).size)
		if colliders[i].get_parent() != body or not box.is_equal_approx(boxes[i]):
			return false
	return true


## The mean of the centres of cells of a view's cubes, in its holder's space.
func _centre_of(view: PieceView, cells: Array) -> Vector3:
	var sum := Vector3.ZERO
	for cell: Vector3i in cells:
		sum += PieceType.cell_center(cell, view.type.size)
	return sum / maxf(cells.size(), 1.0)


## The box round the meshes of a view's cubes at cells, in the holder's space.
func _bounds_of(view: PieceView, cells: Array[Vector3i]) -> AABB:
	var box := AABB()
	for i in cells.size():
		var cube := view.cube_transform(cells[i]) * view.cube_mesh(cells[i]).get_aabb()
		box = cube if i == 0 else box.merge(cube)
	return box


## A bare world in the tree: a 100 x 1 x 100 m floor, its top at y = 0.
func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	_block(world, Vector3(100.0, 1.0, 100.0), Vector3(0.0, -0.5, 0.0)).name = "Floor"
	return world


## A static box on Layers.WORLD of a size, centred at a point.
func _block(world: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.collision_layer = Layers.WORLD
	block.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	block.add_child(shape)
	world.add_child(block)
	block.global_position = center
	return block


func _building(world: Node3D) -> Building:
	var building := Building.new()
	building.name = "Building"
	world.add_child(building)
	return building


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
