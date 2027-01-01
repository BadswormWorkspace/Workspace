extends SceneTree

## The explosive shell, task 2 (docs/scrap-arena/explosive-shell-plan.md): every
## shot of the heavy cannon hits and then explodes where it lands, whoever
## fires it. The blast itself is checked in test_blast.gd. Checks run in a bare
## world of their own, a floor on Layers.WORLD with its top at y = 0, but those
## of the arena's own wiring, which run in the district. Run headless from the
## game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_explosive_shell.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran.

const DISTRICT := "res://scenes/district.tscn"
const TANK := preload("res://data/robots/tank.tres")
const LEADER := preload("res://data/robots/tank_leader.tres")
const VEHICLE := preload("res://data/robots/vehicle.tres")
const SIEGE_TANK := preload("res://data/enemies/siege_tank.tres")
const TANK_LEADER := preload("res://data/enemies/tank_leader.tres")
const CANNON := preload("res://data/modules/heavy_cannon.tres")
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const STEEL_COLUMN := preload("res://data/structures/steel_column.tres")
const WATER_TOWER_LEG := preload("res://data/structures/water_tower_leg.tres")
## Everything a shot of these checks may hit.
const ANYTHING := Layers.WORLD | Layers.PROPS | Layers.PLAYER | Layers.ENEMIES
const HARD := 1000.0
const TOLERANCE := 0.01
## How far away a shot is fired from, and the ticks it is given to land.
const RANGE := 8.0
const FLIGHT := 12
## The most shells a column may take (the plan's step 5).
const MOST_SHELLS := 4
const EXPECTED_CHECKS := 34

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	await _check_the_cannon_alone_has_a_blast()
	await _check_a_projectile_carries_its_blast()
	await _check_a_shell_hits_and_then_blasts()
	await _check_a_direct_hit_is_as_hard_as_before()
	await _check_whoever_carries_the_cannon_fires_it()
	await _check_a_shell_hurts_its_own_side()
	await _check_the_blast_outlives_what_it_struck()
	await _check_a_shell_meets_its_targets()
	await _check_the_hole_is_clear()
	await _check_a_blast_has_a_size()
	await _check_the_district_is_wired()
	await _check_a_restart_leaves_nothing()
	await _check_the_hangar_s_new_buildings_take_it()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("explosive shell: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_cannon_alone_has_a_blast() -> void:
	var world := await _world()
	var cannon := _weapon(_robot(world, TANK, Vector3.ZERO))
	var gun := _weapon(_robot(world, VEHICLE, Vector3(20, 0, 0)))
	var whole := cannon.damage()
	var blast := cannon.blast()
	_expect(cannon.type.id == &"heavy_cannon" and whole == 45.0 and cannon.hit_damage() == 22.5 and blast.blast_damage == 22.5
		and blast.blast_radius == 2.0 and blast.blast_push == 4.0,
		"the cannon's shot of %.1f is a hit of %.1f and a blast of %.1f over %.1f m that pushes at %.1f m/s"
			% [whole, cannon.hit_damage(), blast.blast_damage, blast.blast_radius, blast.blast_push])
	_expect(gun.type.id == &"vehicle_gun" and gun.hit_damage() == gun.damage() and gun.blast() == null,
		"the vehicle's gun hits with its whole %.1f and has no blast" % gun.damage())
	cannon.level = 2
	_expect(cannon.damage() > whole and is_equal_approx(cannon.hit_damage(), cannon.damage() / 2.0)
		and is_equal_approx(cannon.blast().blast_damage, cannon.damage() / 2.0) and cannon.blast().blast_radius == 2.0,
		"at level 2 both halves grow alike, to %.2f and %.2f" % [cannon.hit_damage(), cannon.blast().blast_damage])
	world.free()


# The first to land is removed with two others in the air, so the lists the
# projectiles are kept in must stay in step.
func _check_a_projectile_carries_its_blast() -> void:
	var world := await _world()
	var shots := _shots(world, [])
	var target := StaticBody3D.new()
	target.collision_layer = Layers.WORLD
	target.add_child(Graybox.box_collider(Vector3(40, 10, 1)))
	target.position.z = -0.5
	world.add_child(target)
	await _physics_frames(2)
	var hits := []
	var blasts := []
	shots.hit.connect(func(_collider: Object, at: Vector3, _normal: Vector3, _velocity: Vector3) -> void: hits.append(snappedf(at.x, 0.1)))
	shots.blasted.connect(func(at: Vector3, blast: Reaction) -> void: blasts.append([snappedf(at.x, 0.1), blast]))
	var mine := _blast_of_the_cannon()
	shots.spawn(Vector3(-5, 1, 2), Vector3.FORWARD * 60.0, Layers.WORLD, 1.0)
	shots.spawn(Vector3(0, 1, 12), Vector3.FORWARD * 60.0, Layers.WORLD, 1.0, mine)
	await _physics_frames(1)
	shots.spawn(Vector3(5, 1, 8), Vector3.FORWARD * 60.0, Layers.WORLD, 1.0)
	await _physics_frames(20)
	_expect(hits == [-5.0, 5.0, 0.0] and blasts == [[0.0, mine]] and shots.count() == 0,
		"of three projectiles that land one after the other (%s), only the one with a blast explodes, with its own (%s)" % [hits, blasts])
	shots.lifetime = 0.1
	shots.spawn(Vector3(0, 1, 50), Vector3.BACK * 60.0, Layers.WORLD, 1.0, mine)
	await _physics_frames(20)
	_expect(blasts.size() == 1 and shots.count() == 0, "one that hits nothing in its time does not explode")
	shots.spawn(Vector3(0, 1, 50), Vector3.FORWARD * 60.0, Layers.WORLD, 1.0, mine)
	shots.clear()
	shots.spawn(Vector3(0, 1, 2), Vector3.FORWARD * 60.0, Layers.WORLD, 1.0)
	await _physics_frames(20)
	_expect(blasts.size() == 1 and hits.size() == 4, "nor does a shot fired after the shells in the air were cleared")
	world.free()


# The same wall blasted alone, at the point the shell landed on, shows what the
# blast's share is.
func _check_a_shell_hits_and_then_blasts() -> void:
	var world := await _world()
	var building := _building(world)
	var type := _hard(BRICK_WALL)
	var struck := building.add_piece(type, "Struck", Vector3(0, 2.25, 0), type.size)
	var beside := building.add_piece(type, "Beside", Vector3(20, 2.25, 0), type.size)
	var shots := _shots(world, [building])
	await _physics_frames(2)
	var landed := []
	shots.hit.connect(func(_collider: Object, at: Vector3, _normal: Vector3, _velocity: Vector3) -> void: landed.append(at))
	_fire(shots, Vector3(0.35, 1.85, 0), Vector3.FORWARD)
	await _physics_frames(FLIGHT)
	shots.reactor.blast_at(landed[0] + Vector3(20, 0, 0), _blast_of_the_cannon())
	var entry := PieceType.cell_at(struck.to_local(landed[0] + Vector3(0, 0, -0.05)), type.size)
	var wrong := 0
	var hurt := 0
	for cell in type.cube_cells():
		var lost := HARD - struck.cubes.health(cell)
		var share := HARD - beside.cubes.health(cell)
		wrong += int(absf(lost - share - (22.5 if cell == entry else 0.0)) > TOLERANCE)
		hurt += int(lost > 0.0)
	var distance: float = (landed[0] as Vector3).distance_to(struck.to_global(PieceType.cell_center(entry, type.size)))
	# Brick takes the blast twice, and the hit once.
	var due := 22.5 + 2.0 * 22.5 * (1.0 - distance / 2.0)
	_expect(landed.size() == 1 and wrong == 0 and hurt > 1 and absf(HARD - struck.cubes.health(entry) - due) <= TOLERANCE,
		"the cube a shell hits loses its hit and its share of the blast, %.2f (%.2f), and the %d others in reach their shares (%d wrong)"
			% [HARD - struck.cubes.health(entry), due, hurt - 1, wrong])
	world.free()


# D5, on both machines from four sides: one hit of the whole damage, as it was
# before the shell, and the shell.
func _check_a_direct_hit_is_as_hard_as_before() -> void:
	for design: RobotDesign in [TANK, VEHICLE]:
		var words := PackedStringArray()
		var same := true
		for from: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			var ends := []
			for shell: bool in [false, true]:
				var world := await _world()
				var robot := _robot(world, design, Vector3.ZERO)
				var shots := _shots(world, [])
				await _physics_frames(2)
				var before := _healths(robot)
				if shell:
					_fire(shots, Vector3(0, 1.0, 0), -from)
				else:
					shots.spawn(Vector3(0, 1.0, 0) + from * RANGE, -from * CANNON.projectile_speed, ANYTHING, CANNON.damage)
				await _physics_frames(FLIGHT)
				var after := _healths(robot)
				ends.append([snappedf(_sum(before) - _sum(after), 0.01), before.size() - after.size()])
				world.free()
			same = same and ends[0] == ends[1] and ends[0][0] > 0.0
			words.append("%s and %s" % ends)
		_expect(same, "%s: a shell that strikes it takes as much health and as many cubes as one hit of 45 did, from four sides (%s)"
			% [design.display_name, "; ".join(words)])


# D1. Each fires at the ground 22 m ahead, as near as the cannon's lowest pitch
# lets it with room to spare, 1 m from the side of a machine.
func _check_whoever_carries_the_cannon_fires_it() -> void:
	for shooter: Array in [["the player's tank", TANK, null], ["a siege tank", null, SIEGE_TANK], ["the leader", null, TANK_LEADER],
			["the player's vehicle", VEHICLE, null]]:
		var world := await _world()
		var shots := _shots(world, [])
		var type: EnemyType = shooter[2]
		var robot: RobotBody
		if type:
			var enemy := EnemyRobot.new()
			enemy.enemy_type = type
			enemy.attacks_enabled = false
			robot = enemy
		else:
			robot = PlayerRobot.new()
			robot.design = shooter[1]
		robot.projectiles = shots
		world.add_child(robot)
		var at := Vector3(0, 0, -22)
		var victim := _robot(world, VEHICLE, at + Vector3(2.5, 0, 0), Layers.PLAYER if type else Layers.ENEMIES)
		await _physics_frames(2)
		var whole := _sum(_healths(victim))
		var landed := []
		shots.hit.connect(func(collider: Object, point: Vector3, _normal: Vector3, _velocity: Vector3) -> void: landed.append([collider, point]))
		if type:
			var enemy := robot as EnemyRobot
			enemy.aim_point = at
			enemy._attack_weapons = enemy.get_weapons()
			enemy._fire_round()
		else:
			robot.fire_weapons_at(at, Layers.PLAYER_SHOTS, true)
		await _physics_frames(30)
		var lost := whole - _sum(_healths(victim))
		var on_ground: bool = landed.size() >= 1 and not landed.any(func(hit: Array) -> bool: return hit[0] is RobotBody)
		var explodes: bool = shooter[1] != VEHICLE
		_expect(on_ground and (lost > 0.0) == explodes,
			"%s fires at the ground 1 m from a machine, which loses %.1f" % [shooter[0], lost])
		world.free()


# D6. The wall stands that far from the muzzle.
func _check_a_shell_hurts_its_own_side() -> void:
	for gap: float in [1.0, 3.0]:
		var world := await _world()
		var robot := _robot(world, TANK, Vector3.ZERO, Layers.PLAYER)
		var cannon := _weapon(robot)
		var muzzle := robot.to_global(cannon.pose() * cannon.muzzle_local())
		var building := _building(world)
		var type := _hard(CONCRETE_WALL)
		building.add_piece(type, "Wall", Vector3(0, 2.25, muzzle.z - gap - 0.25), type.size)
		robot.projectiles = _shots(world, [building])
		await _physics_frames(2)
		var whole := _sum(_healths(robot))
		var fired := robot.fire_weapons_at(muzzle + Vector3.FORWARD * 10.0, Layers.PLAYER_SHOTS, true)
		await _physics_frames(FLIGHT)
		var lost := whole - _sum(_healths(robot))
		_expect(fired == 1 and (lost > 0.0) == (gap < 2.0), "a tank that fires into a wall %.0f m ahead of its muzzle loses %.1f" % [gap, lost])
		world.free()


# Review Focus 1.
func _check_the_blast_outlives_what_it_struck() -> void:
	var world := await _world()
	var building := _building(world)
	var last := building.add_piece(STEEL_COLUMN, "Last", Vector3(0.25, 2.25, 0), STEEL_COLUMN.size)
	var wall_type := _hard(BRICK_WALL)
	var wall := building.add_piece(wall_type, "Wall", Vector3(0, 2.25, -1.0), wall_type.size)
	var shots := _shots(world, [building])
	Building.batch(func() -> void:
		for cell in STEEL_COLUMN.cube_cells():
			if cell.y > 0:
				last.damage_cell(cell, INF)
		last.damage_cell(Vector3i.ZERO, 39.0))
	await _physics_frames(2)
	_fire(shots, Vector3(0.25, 0.25, 0), Vector3.FORWARD)
	await _physics_frames(FLIGHT)
	_expect(building.find_piece("Last") == null and wall.cubes.health_share() < 1.0,
		"a shell that destroys the last cube of a piece still blasts the wall behind it")
	world.free()

	world = await _world()
	building = _building(world)
	var robot := _robot(world, VEHICLE, Vector3.ZERO)
	# The core is within the hit's reach from the side.
	wall = building.add_piece(wall_type, "Wall", Vector3(3.0, 2.25, -0.25), wall_type.size, 1)
	shots = _shots(world, [building])
	for module in robot.get_modules():
		for cube in module.cubes:
			cube.health = 0.01
	robot.destroyed.connect(robot.queue_free)
	await _physics_frames(2)
	_fire(shots, Vector3(0, 1.0, -0.25), Vector3.LEFT, 2.6)
	await _physics_frames(FLIGHT)
	_expect(not is_instance_valid(robot) and wall.cubes.health_share() < 1.0, "one that destroys a robot still blasts what stands around")
	world.free()


# The numbers are for the evidence, beside explosive-shell-235.md's. The bounds
# are the plan's.
func _check_a_shell_meets_its_targets() -> void:
	for corner: Vector3 in [Vector3.ZERO, Vector3(0.2, 0.2, 0)]:
		var where := "at a cube's centre" if corner == Vector3.ZERO else "towards its corner"
		var wall := await _shell_a_piece(BRICK_WALL, Vector3(0.25, 1.75, 0) + corner, 1)
		_expect(wall["gone"] > 0 and wall["open"], "one shell %s opens a brick wall through: %d cubes gone, %.1f m wide and %.1f m high"
			% [where, wall["gone"], wall["wide"], wall["high"]])
		var column := await _shell_a_piece(STEEL_COLUMN, Vector3(0, 1.75, 0) + corner, 1)
		_expect(column["fell"], "one shell %s cuts a steel column" % where)
		for type: PieceType in [CONCRETE_PILLAR, WATER_TOWER_LEG]:
			var cut := await _shell_a_piece(type, Vector3(0.25, 1.75, 0) + corner, MOST_SHELLS)
			_expect(cut["fell"], "%s: cut by %d shells %s" % [type.id, cut["shells"], where])


# The cubes beside the one struck must leave their places too: pushed away from
# the centre they went into the wall, and filled the hole until they vanished.
# A fragment's scatter is random, so one may still be caught: eight shells.
func _check_the_hole_is_clear() -> void:
	# Their fragments together stay under CubeFragment.MAX_ALIVE.
	const WALLS := 5
	seed(1)
	var world := await _world()
	var building := _building(world)
	var shots := _shots(world, [building])
	var walls: Array[BuildingPiece] = []
	for i in WALLS:
		walls.append(building.add_piece(BRICK_WALL, "Wall%d" % i, Vector3(6 * i - 21, 2.25, 0), BRICK_WALL.size))
	await _physics_frames(2)
	for wall in walls:
		_fire(shots, wall.position + Vector3(0.25, 0, 0), Vector3.FORWARD)
	await _physics_frames(FLIGHT + 60)
	var gone := 0
	var inside := 0
	var fragments := world.find_children("*", "CubeFragment", true, false)
	for wall in walls:
		gone += BRICK_WALL.cube_cells().filter(func(cell: Vector3i) -> bool: return not wall.cubes.is_standing(cell)).size()
		for fragment: Node3D in fragments:
			inside += int(AABB(-BRICK_WALL.size / 2.0, BRICK_WALL.size).has_point(wall.to_local(fragment.global_position)))
	_expect(gone == 21 * WALLS and fragments.size() == gone and inside * 5 <= gone,
		"1 s after %d shells %d of the %d fragments are still in the walls" % [WALLS, inside, gone])
	world.free()


func _check_a_blast_has_a_size() -> void:
	var world := await _world()
	var effects := ImpactEffects.new()
	world.add_child(effects)
	effects.blast(Vector3(0, 1, 0))
	effects.on_blasted(Vector3(0, 1, 0), _blast_of_the_cannon())
	var big := (effects._blasts[0].get_node(^"Fire") as GPUParticles3D).process_material as ParticleProcessMaterial
	var small := (effects._blasts[1].get_node(^"Fire") as GPUParticles3D).process_material as ParticleProcessMaterial
	var share := small.scale_max / big.scale_max
	# The ring, whose speed along the ground no damping slows.
	var big_ring := (effects._blasts[0].get_node(^"Ring") as GPUParticles3D).process_material as ParticleProcessMaterial
	var small_ring := (effects._blasts[1].get_node(^"Ring") as GPUParticles3D).process_material as ParticleProcessMaterial
	var ring := [small_ring.emission_ring_radius / big_ring.emission_ring_radius, small_ring.radial_velocity_max / big_ring.radial_velocity_max]
	_expect(is_equal_approx(ring[0], 0.4) and is_equal_approx(ring[1], 0.4), "its ring of dust starts and spreads as far in proportion (%s)" % [ring])
	# The plan's task 3: it hides an enemy's warning line no longer than the dust
	# of a hit does.
	var hit_dust: GPUParticles3D = load("res://scenes/effects/dust.tscn").instantiate()
	var dust := hit_dust.lifetime
	hit_dust.free()
	var lasts := _longest(effects._blasts[1])
	_expect(lasts <= dust and _longest(effects._blasts[0]) > 3.0,
		"a shell's smoke is gone in %.1f s, as the dust of a hit is (%.1f s); a barrel's lasts %.1f s" % [lasts, dust, _longest(effects._blasts[0])])
	effects._blasts[1].start(Vector3.ZERO)
	_expect(is_equal_approx(share, 0.4) and is_equal_approx(small.scale_max, big.scale_max) and _longest(effects._blasts[1]) > 3.0,
		"a shell's blast is drawn %.2f as big as a barrel's, and the next one in its place is full size again" % share)
	for i in 20:
		effects.on_blasted(Vector3(0, 1, 0), _blast_of_the_cannon())
	_expect(effects.active_blasts() == 8, "a burst of shells shows the latest %d blasts" % effects.active_blasts())
	world.free()


func _check_the_district_is_wired() -> void:
	var arena := await _district()
	var systems: Array[ProjectileSystem] = [arena.projectiles, arena.enemy_projectiles, arena._projectiles_for(SIEGE_TANK), arena._projectiles_for(TANK_LEADER)]
	_expect(arena.reactor != null and systems.all(func(system: ProjectileSystem) -> bool: return system.reactor == arena.reactor),
		"in the district the player's shots and each enemy's go off in the one reactor")
	var hits := 0
	for system in systems:
		var wall: BuildingPiece = null
		for child in arena.get_children():
			for piece in ((child as Building).get_pieces() if child is Building else [] as Array[BuildingPiece]):
				if piece.type.id == &"brick_wall" and piece.cubes.health_share() == 1.0:
					wall = piece
		var before := wall.cubes.health_share()
		var showing := arena.effects.active_blasts()
		system.reactor.blast_at(wall.global_position, _blast_of_the_cannon())
		system.blasted.emit(wall.global_position, _blast_of_the_cannon())
		hits += int(wall.cubes.health_share() < before and arena.effects.active_blasts() == showing + 1)
	_expect(hits == systems.size(), "and its buildings take the blast, which is seen (%d of %d systems)" % [hits, systems.size()])
	arena.free()


func _check_a_restart_leaves_nothing() -> void:
	var arena := await _district()
	current_scene = arena
	var old := arena.reactor
	for i in 5:
		arena.projectiles.spawn(Vector3(i, 30, 0), Vector3.UP * 5.0, Layers.WORLD, 1.0, _blast_of_the_cannon())
	arena.restart()
	await _physics_frames(5)
	var again := current_scene as Arena
	var here: Array = again.get_children().filter(func(child: Node) -> bool: return child is Building)
	_expect(again != arena and not is_instance_valid(old) and again.projectiles.count() == 0 and not here.is_empty()
		and again.reactor._buildings == here,
		"a restart with shells in the air leaves none, and the new reactor watches the new level's %d buildings only" % here.size())
	again.free()


# The debug hangar builds its targets and its walls again, in each loop, for a
# test and after it.
func _check_the_hangar_s_new_buildings_take_it() -> void:
	DebugHangar.save_path = "user://no_such_hangar.json"
	Arena.enemies_enabled = false
	var arena: Arena = load("res://scenes/debug_hangar.tscn").instantiate()
	root.add_child(arena)
	await _physics_frames(3)
	var watched := []
	for step: Callable in [func() -> void: pass, arena.debug_hangar.start_test, arena.debug_hangar.end_test]:
		step.call()
		await _physics_frames(3)
		var here: Array = arena.get_children().filter(func(child: Node) -> bool: return child is Building)
		watched.append("%d of %d" % [here.filter(func(building: Building) -> bool: return arena.reactor._buildings.has(building)).size(), here.size()])
		if here.any(func(building: Building) -> bool: return not arena.reactor._buildings.has(building)):
			watched.append("some not")
	_expect(watched.size() == 3, "the debug hangar's buildings take a blast in the editor, in a test and after it (%s)" % [watched])
	arena.free()
	DebugHangar.save_path = DebugHangar.SAVE_PATH


# --- Staging.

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


func _district() -> Arena:
	Arena.enemies_enabled = false
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	await _physics_frames(3)
	return arena


func _building(world: Node3D) -> Building:
	var building := Building.new()
	world.add_child(building)
	return building


## A projectile system whose shells go off among some buildings.
func _shots(world: Node3D, buildings: Array) -> ProjectileSystem:
	var reactor := Reactor.new()
	world.add_child(reactor)
	for building: Building in buildings:
		reactor.watch_building(building)
	var shots := ProjectileSystem.new()
	shots.reactor = reactor
	world.add_child(shots)
	return shots


func _robot(world: Node3D, design: RobotDesign, at: Vector3, layer := Layers.ENEMIES) -> RobotBody:
	var robot := RobotBody.new()
	robot.design = design
	robot.collision_layer = layer
	robot.position = at
	world.add_child(robot)
	return robot


func _weapon(robot: RobotBody) -> RobotModule:
	return robot.get_weapons()[0]


func _hard(type: PieceType) -> PieceType:
	var copy := type.duplicate() as PieceType
	copy.cube_health = HARD
	return copy


func _blast_of_the_cannon() -> Reaction:
	var blast := Reaction.new()
	blast.blast_radius = CANNON.blast_radius
	blast.blast_damage = CANNON.damage * CANNON.blast_share
	blast.blast_push = CANNON.blast_push
	return blast


## A shell of the cannon, from from_away metres before a point it flies at.
func _fire(shots: ProjectileSystem, at: Vector3, direction: Vector3, from_away := RANGE) -> void:
	shots.spawn(at - direction * from_away, direction * CANNON.projectile_speed, ANYTHING,
		CANNON.damage * (1.0 - CANNON.blast_share), _blast_of_the_cannon())


## The longest any particle of a blast lives, in seconds.
func _longest(blast: Blast) -> float:
	return blast.get_children().reduce(func(longest: float, child: Node) -> float:
		return maxf(longest, (child as GPUParticles3D).lifetime if child is GPUParticles3D else 0.0), 0.0)


## The health of each cube on a robot, by the cube.
func _healths(robot: RobotBody) -> Dictionary:
	var healths := {}
	for module in robot.get_modules():
		for cube in module.cubes:
			healths[cube] = cube.health
	return healths


func _sum(healths: Dictionary) -> float:
	return healths.values().reduce(func(sum: float, health: float) -> float: return sum + health, 0.0)


## Shells fired at one place of a piece until part of it falls, at most so many.
func _shell_a_piece(type: PieceType, at: Vector3, most: int) -> Dictionary:
	var world := await _world()
	var building := _building(world)
	var piece := building.add_piece(type, "Piece", Vector3(0, type.size.y / 2.0, 0), type.size)
	var fell := [false]
	building.pieces_fell.connect(func(_bodies: Array[FallingPiece]) -> void: fell[0] = true)
	var shots := _shots(world, [building])
	await _physics_frames(2)
	var shells := 0
	# A shell that finds nothing on its line goes to the next cube across.
	var sides := [0.0, -0.5, 0.5]
	while shells < most and not fell[0] and not sides.is_empty():
		var aim := at + Vector3(sides[0], 0, 0)
		var query := PhysicsRayQueryParameters3D.create(aim + Vector3.BACK * RANGE, aim + Vector3.FORWARD * RANGE, Layers.WORLD)
		if world.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			sides.pop_front()
			continue
		_fire(shots, aim, Vector3.FORWARD)
		shells += 1
		await _physics_frames(FLIGHT)
	var low := Vector3i.ONE * 999
	var high := -low
	var gone := 0
	for cell in type.cube_cells():
		if not piece.cubes.is_standing(cell):
			gone += 1
			low = low.min(cell)
			high = high.max(cell)
	var result := {"fell": fell[0], "shells": shells, "gone": gone, "wide": (high.x - low.x + 1) * PieceType.CELL,
		"high": (high.y - low.y + 1) * PieceType.CELL, "open": not piece.cubes.is_standing(PieceType.cell_at(piece.to_local(at), type.size))}
	world.free()
	return result


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])
