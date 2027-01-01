extends SceneTree
## The hole one explosive shell opens in the kit's real pieces, and what the
## ram, the turret gun and a fall do to sheet metal (issue #336). It changes no
## game code: the shells are the game's own ProjectileSystem and Reactor, with
## the candidate rule for brick in trial_reactor.gd beside this file, and the
## sheet pieces are copies with the candidate health (trial_type.gd). Options
## after --:
##   brick=<times the blast>  pass=<share of it a brick cube lets through>
##   sheet=<health of a sheet metal cube>  part=holes|use|cubes|chain

const TrialReactor := preload("trial_reactor.gd")
const TrialType := preload("trial_type.gd")
const CANNON := preload("res://data/modules/heavy_cannon.tres")
const GUN := preload("res://data/modules/vehicle_gun.tres")
const SHEET: Array[String] = ["container", "storage_tank", "water_tower_tank", "water_tower_roof", "fence_panel", "corrugated_roof"]
## Where in a cube's face a shell lands, from its centre, both ways.
const OFFSETS: Array[float] = [-0.2, -0.1, 0.0, 0.1, 0.2]
const ANYTHING := Layers.WORLD | Layers.PROPS | Layers.PLAYER | Layers.ENEMIES

var _brick := 1.0
var _pass := 0.5
var _sheet := 40.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := "holes"
	for option in OS.get_cmdline_user_args():
		var pair := option.split("=")
		match pair[0]:
			"brick": _brick = pair[1].to_float()
			"pass": _pass = pair[1].to_float()
			"sheet": _sheet = pair[1].to_float()
			"part": part = pair[1]
	print("brick x%.2f, a brick cube lets %.2f through, sheet metal %.0f" % [_brick, _pass, _sheet])
	match part:
		"holes": await _holes()
		"use": await _use()
		"cubes": _cubes()
		"chain": await _chain()
	quit()


## What the cubes of the sheet pieces are made of in the kit today.
func _cubes() -> void:
	for id in SHEET:
		var counts := {}
		var type := _type(id)
		for cell in type.cube_cells():
			counts[type.cube_material(cell)] = counts.get(type.cube_material(cell), 0) + 1
		print("CUBES %s: %s" % [id, counts])


## The explosion of the chains plan (45 over 6 m) on the ground before a wall.
func _chain() -> void:
	for id: String in ["brick_wall", "concrete_wall"]:
		for away: float in [1.0, 2.0, 3.0]:
			var world := await _world()
			var building := _building(world)
			var piece := _add(building, id, Vector3.ZERO, 0)
			var all := piece.type.cube_cells().size()
			var shots := _shots(world, [building])
			await _frames(2)
			shots.reactor.blast_at(Vector3(0, 0.5, 0.25 + away), Reaction.new())
			var standing := piece.cubes.standing_count() if is_instance_valid(piece) and piece.cubes else 0
			print("CHAIN %s, %.0f m from it: %d of %d cubes left standing" % [id, away, standing, all])
			world.free()


func _holes() -> void:
	for level: float in [1.0, 1.25, 1.5]:
		await _sweep("brick_wall", Vector3(0.25, 1.75, 0), 0, Vector3.FORWARD, level)
	await _sweep("brick_wall", Vector3(0.25, 0.75, 0), 0, Vector3.FORWARD, 1.0)
	await _sweep("window_wall", Vector3(0.25, 0.75, 0), 0, Vector3.FORWARD, 1.0)
	await _sweep("concrete_wall", Vector3(0.25, 1.75, 0), 0, Vector3.FORWARD, 1.0)
	for level: float in [1.0, 1.25, 1.5]:
		await _sweep("container", Vector3(0.25, 1.25, 0), 1, Vector3.FORWARD, level)
	await _sweep("storage_tank", Vector3(0.25, 3.75, 0), 0, Vector3.FORWARD, 1.0)
	await _sweep("water_tower_tank", Vector3(0, 2.25, 0), 0, Vector3.FORWARD, 1.0)
	await _sweep("water_tower_roof", Vector3(0, 0.75, 0), 0, Vector3.FORWARD, 1.0)
	await _sweep("fence_panel", Vector3(0.25, 0.75, 0), 1, Vector3.FORWARD, 1.0)
	await _sweep("corrugated_roof", Vector3(0.25, 0.25, 0.25), 0, Vector3.DOWN, 1.0)
	await _sweep("steel_column", Vector3(0, 2.25, 0), 0, Vector3.FORWARD, 1.0)


## One shell on a new piece for each of the 25 places in a cube's face.
func _sweep(id: String, at: Vector3, yaw: int, along: Vector3, level: float) -> void:
	var gone := []
	var wide := []
	var high := []
	var fell := 0
	var right := Vector3.RIGHT
	var up := Vector3.UP if absf(along.y) < 0.5 else Vector3.BACK
	var materials := {}
	for a in OFFSETS:
		for b in OFFSETS:
			var world := await _world()
			var building := _building(world)
			var piece := _add(building, id, Vector3.ZERO, yaw)
			var falls := [0]
			building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: falls[0] += bodies.size())
			var shots := _shots(world, [building])
			await _frames(2)
			_fire(shots, at + right * a + up * b, along, level)
			await _frames(12)
			if falls[0] > 0:
				fell += 1
				world.free()
				continue
			var low := Vector2.INF
			var top := -Vector2.INF
			var count := 0
			for cell in piece.type.cube_cells():
				if not piece.cubes.is_standing(cell):
					count += 1
					var material := piece.type.cube_material(cell)
					materials[material] = materials.get(material, 0) + 1
					var middle := piece.to_global(PieceType.cell_center(cell, piece.type.size))
					var flat := Vector2(middle.dot(right), middle.dot(up))
					low = low.min(flat)
					top = top.max(flat)
			gone.append(count)
			wide.append(snappedf(top.x - low.x + 0.5, 0.1) if count else 0.0)
			high.append(snappedf(top.y - low.y + 0.5, 0.1) if count else 0.0)
			world.free()
	print("HOLE %s, damage x%.2f: cubes %s; wide %s; high %s; part of it fell in %d of 25; materials %s" % [
		id, level, _spread(gone), _spread(wide), _spread(high), fell, materials])


func _spread(values: Array) -> String:
	if values.is_empty():
		return "-"
	var counts := {}
	for value: float in values:
		counts[value] = counts.get(value, 0) + 1
	var keys := counts.keys()
	keys.sort()
	return "mean %.2f {%s}" % [values.reduce(func(sum: float, value: float) -> float: return sum + value, 0.0) / values.size(),
		", ".join(keys.map(func(key: float) -> String: return "%s: %d" % [key, counts[key]]))]


func _use() -> void:
	# The turret gun at one place, until light shows through the wall.
	for id: String in ["brick_wall", "container", "storage_tank", "fence_panel"]:
		for gun: bool in [true, false]:
			var world := await _world()
			var building := _building(world)
			var piece := _add(building, id, Vector3.ZERO, 1 if id in ["container", "fence_panel"] else 0)
			var shots := _shots(world, [building])
			await _frames(2)
			var at := Vector3(0.25, 1.25, 0)
			var fired := 0
			while fired < 200 and _meets(world, at):
				if gun:
					shots.spawn(at + Vector3.BACK * 8.0, Vector3.FORWARD * 90.0, ANYTHING, GUN.damage)
				else:
					_fire(shots, at, Vector3.FORWARD, 1.0)
				fired += 1
				await _frames(12)
			print("THROUGH %s: %d %s of %.1f until nothing stops a shot (%.1f s)" % [id, fired, "rounds" if gun else "shells",
				GUN.damage if gun else CANNON.damage, (fired - 1) * (GUN.fire_interval if gun else CANNON.fire_interval)])
			world.free()
	# The vehicle's ram at its top speed, 56, at bumper height.
	for id: String in ["brick_wall", "container", "storage_tank", "steel_column"]:
		var world := await _world()
		var building := _building(world)
		var piece := _add(building, id, Vector3.ZERO, 1 if id == "container" else 0)
		await _frames(2)
		var hit := _ray(world, Vector3(0.25 if id != "steel_column" else 0.0, 0.75, 0))
		piece.take_hit(RamRule.damage(320.0, 14.0), hit["position"], Vector3.FORWARD * 14.0)
		await _frames(3)
		print("RAM %s: %.0f destroys %d cubes" % [id, RamRule.damage(320.0, 14.0), _gone(piece)])
		world.free()
	# A blow of a falling floor slab: 300 is the most a crush deals.
	for id: String in ["brick_wall", "container", "storage_tank"]:
		for blow: float in [100.0, 300.0]:
			var world := await _world()
			var building := _building(world)
			var piece := _add(building, id, Vector3.ZERO, 1 if id == "container" else 0)
			await _frames(2)
			piece.take_hit(blow, Vector3(0.25, piece.type.size.y, 0), Vector3.DOWN * 10.0)
			await _frames(3)
			print("CRUSH %s: %.0f from above destroys %d cubes" % [id, blow, _gone(piece)])
			world.free()
	# Dropped whole from its building, as when what holds it goes.
	for id: String in ["container", "storage_tank", "water_tower_tank", "corrugated_roof"]:
		for height: float in [2.5, 4.5, 9.0]:
			var world := await _world()
			var building := _building(world)
			var under := _add(building, "steel_column", Vector3.ZERO, 0)
			var piece := building.add_piece(_type(id), "Top", Vector3(0, height + _type(id).size.y / 2.0, 0), _type(id).size)
			var parts: Array[FallingPiece] = []
			building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: parts.append_array(bodies))
			await _frames(2)
			var cubes := piece.type.cube_cells().size()
			building.break_piece(under)
			await _frames(360)
			var standing := 0
			var alive := parts.filter(func(part: Variant) -> bool: return is_instance_valid(part))
			for part: FallingPiece in alive:
				standing += part.cubes.standing_count()
			print("FALL %s from %.1f m: %d parts, %d of %d cubes left" % [id, height, alive.size(), standing, cubes])
			world.free()
	# Shells side by side across a brick wall, 1.75 m up, until its top falls.
	for aims: Array in [[-1.25, 1.25], [0.25, -1.25, 1.25]]:
		for id: String in ["brick_wall", "concrete_wall"]:
			var world := await _world()
			var building := _building(world)
			_add(building, id, Vector3.ZERO, 0)
			var falls := [0]
			building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: falls[0] += bodies.size())
			var shots := _shots(world, [building])
			await _frames(2)
			var fired := 0
			while fired < 40 and falls[0] == 0:
				var open := aims.filter(func(x: float) -> bool: return not _ray(world, Vector3(x, 1.75, 0)).is_empty())
				if open.is_empty():
					# What still joins the top to the foot.
					for i in 8:
						var x := -1.75 + 0.5 * i
						if not _ray(world, Vector3(x, 1.75, 0)).is_empty():
							open = [x]
							break
				if open.is_empty():
					break
				_fire(shots, Vector3(open[fired % open.size()], 1.75, 0), Vector3.FORWARD, 1.0)
				fired += 1
				await _frames(12)
			print("TOP %s, aims %s: falls after %d shells" % [id, aims, fired])
			world.free()
	# A robot 0.5 m behind a wall struck by a shell: what it loses.
	for id: String in ["brick_wall", "concrete_wall"]:
		var world := await _world()
		var building := _building(world)
		_add(building, id, Vector3.ZERO, 0)
		var robot := RobotBody.new()
		robot.design = load("res://data/robots/vehicle.tres")
		robot.collision_layer = Layers.ENEMIES
		world.add_child(robot)
		await _frames(2)
		robot.position.z = -0.75 - robot.get_bounds().size.z / 2.0
		await _frames(2)
		var before := _health(robot)
		var shots := _shots(world, [building])
		_fire(shots, Vector3(0.25, 1.25, 0), Vector3.FORWARD, 1.0)
		await _frames(12)
		print("BEHIND %s: a vehicle 0.5 m behind it loses %.1f" % [id, before - _health(robot)])
		world.free()


func _health(robot: RobotBody) -> float:
	var sum := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			sum += cube.health
	return sum


func _gone(piece: BuildingPiece) -> int:
	return piece.type.cube_cells().filter(func(cell: Vector3i) -> bool: return not piece.cubes.is_standing(cell)).size()


func _ray(world: Node3D, at: Vector3) -> Dictionary:
	return world.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.BACK * 8.0, at + Vector3.FORWARD * 8.0, Layers.WORLD))


func _meets(world: Node3D, at: Vector3) -> bool:
	return not _ray(world, at).is_empty()


func _type(id: String) -> PieceType:
	var type := load("res://data/structures/%s.tres" % id) as PieceType
	if id in SHEET:
		type = TrialType.made_from(type, _sheet)
	return type


## A piece standing on the ground, its middle at x = 0 and z = 0.
func _add(building: Building, id: String, at: Vector3, yaw: int) -> BuildingPiece:
	var type := _type(id)
	return building.add_piece(type, "Piece", at + Vector3(0, type.size.y / 2.0, 0), type.size, yaw)


func _world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	ground.position.y = -0.5
	ground.add_child(Graybox.box_collider(Vector3(100, 1, 100)))
	world.add_child(ground)
	await physics_frame
	return world


func _building(world: Node3D) -> Building:
	var building := Building.new()
	world.add_child(building)
	return building


func _shots(world: Node3D, buildings: Array) -> ProjectileSystem:
	var reactor := TrialReactor.new()
	reactor.brick = _brick
	reactor.brick_pass = _pass
	world.add_child(reactor)
	for building: Building in buildings:
		reactor.watch_building(building)
	var shots := ProjectileSystem.new()
	shots.reactor = reactor
	world.add_child(shots)
	return shots


func _fire(shots: ProjectileSystem, at: Vector3, along: Vector3, level: float) -> void:
	var blast := Reaction.new()
	blast.blast_radius = CANNON.blast_radius
	blast.blast_damage = CANNON.damage * CANNON.blast_share * level
	blast.blast_push = CANNON.blast_push
	shots.spawn(at - along * 8.0, along * CANNON.projectile_speed, ANYTHING, CANNON.damage * (1.0 - CANNON.blast_share) * level, blast)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
