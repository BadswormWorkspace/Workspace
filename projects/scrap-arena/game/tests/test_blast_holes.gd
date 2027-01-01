extends SceneTree

## The hole one shell of the heavy cannon opens in the kit's own pieces
## (docs/scrap-arena/brick-and-sheet-metal-design.md): about 2.5 m in brick,
## about 1 m in sheet metal, one cube in concrete; and what the ram and the
## turret gun do to them. Each shell strikes a new piece in a bare world of its
## own: a 100 x 1 x 100 m floor on Layers.WORLD, its top at y = 0. Run headless
## from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_blast_holes.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran.

const CANNON := preload("res://data/modules/heavy_cannon.tres")
const GUN := preload("res://data/modules/vehicle_gun.tres")
const ANYTHING := Layers.WORLD | Layers.PROPS | Layers.PLAYER | Layers.ENEMIES
## The pieces whose steel is sheet metal, and the other pieces made of steel.
const SHEET: Array[String] = ["container", "corrugated_roof", "fence_panel", "storage_tank", "water_tower_roof", "water_tower_tank"]
const MEMBERS: Array[String] = ["catwalk_deck", "catwalk_leg", "light_pole", "railing", "stairs", "steel_beam", "steel_column", "water_tower_leg"]
## Where in a cube's face a shell lands, from its centre, both ways: 25 places,
## whose mean width is what the aim is compared with, as cubes give steps of
## half a metre only.
const OFFSETS: Array[float] = [-0.2, -0.1, 0.0, 0.1, 0.2]
## How far a mean width may be from its aim, in metres.
const NEAR_ENOUGH := 0.25
const EXPECTED_CHECKS := 14

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_what_is_sheet_metal()
	await _check_the_width("brick_wall", Vector3(0.25, 1.75, 0), 2.5)
	await _check_the_width("brick_wall", Vector3(0.25, 0.75, 0), 2.5, "near the ground")
	await _check_the_width("window_wall", Vector3(0.25, 0.75, 0), 2.5)
	await _check_the_width("container", Vector3(0.25, 1.25, 0), 1.0, "", 1)
	await _check_the_width("storage_tank", Vector3(0.25, 3.75, 0), 1.0)
	await _check_the_width("water_tower_tank", Vector3(0, 2.25, 0), 1.0)
	await _check_the_width("water_tower_roof", Vector3(0, 0.75, 0), 1.0)
	await _check_the_width("fence_panel", Vector3(0.25, 0.75, 0), 1.0, "", 1)
	await _check_the_width("corrugated_roof", Vector3(0.25, 0.25, 0.25), 1.0, "from above", 0, Vector3.DOWN)
	await _check_concrete_loses_one_cube()
	await _check_the_ram_and_the_gun()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("blast holes: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# The models call all their metal steel: the piece's data says which is sheet.
func _check_what_is_sheet_metal() -> void:
	var wrong: Array[String] = []
	var concrete := 0
	for id in SHEET + MEMBERS:
		var type := _type(id)
		var metal := 0
		for cell in type.cube_cells():
			var material := type.cube_material(cell)
			if material == &"concrete":
				concrete += 1
				continue
			metal += 1
			if material != (&"sheet_metal" if id in SHEET else &"steel") or type.cube_max_health(cell) != (16.0 if id in SHEET else 40.0):
				wrong.append("%s %s: %s, %.0f" % [id, cell, material, type.cube_max_health(cell)])
		if metal == 0:
			wrong.append("%s has no metal" % id)
	_expect(wrong.is_empty() and concrete > 0,
		"the metal of %s is sheet metal of health 16, that of %s is steel of health 40, and their concrete feet stay concrete (%d wrong %s)"
			% [", ".join(SHEET), ", ".join(MEMBERS), wrong.size(), wrong.slice(0, 3)])
	var every := Array(DirAccess.get_files_at("res://data/structures")).filter(func(file: String) -> bool:
		var type := load("res://data/structures/" + file) as PieceType
		return type.surface == &"steel")
	_expect(every.size() == SHEET.size() + MEMBERS.size(),
		"those are all the kit's pieces of steel (%s)" % [every])


func _check_the_width(id: String, at: Vector3, aim: float, where := "", yaw := 0, along := Vector3.FORWARD) -> void:
	var holes := await _holes(id, at, yaw, along)
	var wide: float = _mean(holes.map(func(hole: Array) -> float: return hole[0]))
	_expect(holes.size() == OFFSETS.size() ** 2 and absf(wide - aim) <= NEAR_ENOUGH,
		"one shell on %s%s opens %.2f m on average, %.1f m wanted, over %d places; %.1f cubes"
			% [id, " " + where if where else "", wide, aim, holes.size(), _mean(holes.map(func(hole: Array) -> float: return hole[1]))])


func _check_concrete_loses_one_cube() -> void:
	var holes := await _holes("concrete_wall", Vector3(0.25, 1.75, 0), 0, Vector3.FORWARD)
	_expect(holes.size() == OFFSETS.size() ** 2 and holes.all(func(hole: Array) -> bool: return hole[1] == 1),
		"one shell on concrete_wall still takes one cube, at each of %d places" % holes.size())


# Only blasts change on brick: the ram at the vehicle's top speed and the turret
# gun take from it what they took.
func _check_the_ram_and_the_gun() -> void:
	var ram := RamRule.damage(320.0, 14.0)
	var gone: Array[int] = []
	for id: String in ["brick_wall", "container"]:
		var world := await _world()
		var building := _building(world)
		var piece := _add(building, id, 1 if id == "container" else 0)
		await _physics_frames(2)
		piece.take_hit(ram, _ray(world, Vector3(0.25, 0.75, 0))["position"], Vector3.FORWARD * 14.0)
		await _physics_frames(3)
		gone.append(_gone(piece).size())
		world.free()
	_expect(gone == [3, 3], "a ram of %.0f destroys 3 cubes of a brick wall, as before, and 3 of a container (%s)" % [ram, gone])
	var rounds: Array[int] = []
	for id: String in ["brick_wall", "fence_panel"]:
		var world := await _world()
		var building := _building(world)
		_add(building, id, 1 if id == "fence_panel" else 0)
		var shots := _shots(world, building)
		await _physics_frames(2)
		var at := Vector3(0.25, 1.25, 0)
		var fired := 0
		while fired < 20 and not _ray(world, at).is_empty():
			shots.spawn(at + Vector3.BACK * 8.0, Vector3.FORWARD * 90.0, ANYTHING, GUN.damage)
			fired += 1
			await _physics_frames(12)
		rounds.append(fired)
		world.free()
	_expect(rounds == [2, 2], "2 rounds of the turret gun go through a brick wall, as before, and 2 through a fence (%s)" % [rounds])


# --- Staging.

## One shell on a new piece at each of the 25 places of the cube's face round a
## point: the hole's width across the shot, in metres, and its cubes. A piece of
## which a part fell is left out.
func _holes(id: String, at: Vector3, yaw: int, along: Vector3) -> Array:
	var up := Vector3.UP if absf(along.y) < 0.5 else Vector3.BACK
	var holes := []
	for a in OFFSETS:
		for b in OFFSETS:
			var world := await _world()
			var building := _building(world)
			var piece := _add(building, id, yaw)
			var falls := [0]
			building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: falls[0] += bodies.size())
			var shots := _shots(world, building)
			await _physics_frames(2)
			shots.spawn(at + Vector3.RIGHT * a + up * b - along * 8.0, along * CANNON.projectile_speed, ANYTHING,
				CANNON.damage * (1.0 - CANNON.blast_share), _blast_of_the_cannon())
			await _physics_frames(12)
			if falls[0] == 0:
				var places := _gone(piece).map(func(cell: Vector3i) -> float:
					return piece.to_global(PieceType.cell_center(cell, piece.type.size)).x)
				holes.append([places.max() - places.min() + PieceType.CELL if places else 0.0, places.size()])
			world.free()
	return holes


func _mean(values: Array) -> float:
	return values.reduce(func(sum: float, value: float) -> float: return sum + value, 0.0) / maxi(values.size(), 1)


func _gone(piece: BuildingPiece) -> Array:
	return piece.type.cube_cells().filter(func(cell: Vector3i) -> bool: return not piece.cubes.is_standing(cell))


func _ray(world: Node3D, at: Vector3) -> Dictionary:
	return world.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.BACK * 8.0, at + Vector3.FORWARD * 8.0, Layers.WORLD))


func _type(id: String) -> PieceType:
	return load("res://data/structures/%s.tres" % id)


## A piece standing on the ground, its middle at x = 0 and z = 0.
func _add(building: Building, id: String, yaw: int) -> BuildingPiece:
	var type := _type(id)
	return building.add_piece(type, "Piece", Vector3(0, type.size.y / 2.0, 0), type.size, yaw)


func _blast_of_the_cannon() -> Reaction:
	var blast := Reaction.new()
	blast.blast_radius = CANNON.blast_radius
	blast.blast_damage = CANNON.damage * CANNON.blast_share
	blast.blast_push = CANNON.blast_push
	return blast


func _world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	ground.position.y = -0.5
	ground.add_child(Graybox.box_collider(Vector3(100, 1, 100)))
	world.add_child(ground)
	await _physics_frames(1)
	return world


func _building(world: Node3D) -> Building:
	var building := Building.new()
	world.add_child(building)
	return building


func _shots(world: Node3D, building: Building) -> ProjectileSystem:
	var reactor := Reactor.new()
	world.add_child(reactor)
	reactor.watch_building(building)
	var shots := ProjectileSystem.new()
	shots.reactor = reactor
	world.add_child(shots)
	return shots


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])
