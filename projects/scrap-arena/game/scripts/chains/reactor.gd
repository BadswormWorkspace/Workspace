class_name Reactor
extends Node3D

## What explosions do to a level (docs/scrap-arena/explosive-shell-plan.md; the
## chains plan adds fuses, fire and chains here). A blast reads everything in
## its radius first and damages it after, so its result does not depend on the
## order things are visited in: every standing cube takes its own share, by the
## distance to its centre, the cubes that stand between (Explosion) and its
## material's weakness to impacts (PieceType.IMPACT_MULTIPLIER), every
## robot takes one hit, and loose bodies are pushed away.

## The most shapes a blast's sphere query returns: more than any blast reaches
## (a robot has one for each box of its cubes). The engine's own default is 32.
const MAX_RESULTS := 2048

var _buildings: Array[Building] = []


## Has the blasts reach a building's pieces, those that fell included.
func watch_building(building: Building) -> void:
	_buildings = _buildings.filter(func(other: Variant) -> bool: return is_instance_valid(other))
	_buildings.append(building)


## A blast at a point in the world. struck is what the shell that made it hit,
## if one did, and along that shot's direction, of length 1: a robot struck, or
## a piece without cubes, takes the whole blast there (D5); a piece with cubes
## takes its cubes' shares like any other.
func blast_at(center: Vector3, blast: Reaction, struck: Node3D = null, along := Vector3.ZERO) -> void:
	var holders := _holders_near(center, blast.blast_radius)
	var blows := _read_cubes(holders, center, blast, along)
	var hits := []
	var pushes := []
	_read_bodies(holders, center, blast, struck, hits, pushes)
	if _takes_it_whole(struck):
		hits.append([struck, blast.blast_damage, center, along * blast.blast_push])
	Building.batch(func() -> void:
		# Before the damage: a part that splits off takes the speed its body has.
		for push: Array in pushes:
			_push(push[0], push[1])
		for blow: Array in blows:
			blow[0].damage_cell(blow[1], blow[2], blow[3])
		for hit: Array in hits:
			hit[0].take_hit(hit[1], hit[2], hit[3]))


## Whether what a shell struck takes the blast as one hit: a robot or a piece
## without cubes, unless it is gone or going.
static func _takes_it_whole(struck: Node3D) -> bool:
	if not is_instance_valid(struck) or struck.is_queued_for_deletion():
		return false
	var piece := struck as BuildingPiece
	return struck is RobotBody or piece != null and piece.cubes == null


## The pieces, standing or fallen, whose standing cubes' box comes within reach
## of the centre, each as [the piece, its cubes, the centre in its own space].
func _holders_near(center: Vector3, reach: float) -> Array:
	var near := []
	_buildings = _buildings.filter(func(building: Variant) -> bool: return is_instance_valid(building))
	for building in _buildings:
		for piece in building.get_pieces():
			_add_if_near(piece, piece.cubes, center, reach, near)
		for body in building.get_fallen():
			_add_if_near(body, body.cubes, center, reach, near)
	return near


static func _add_if_near(holder: Node3D, cubes: PieceView, center: Vector3, reach: float, near: Array) -> void:
	if cubes == null or cubes.standing_count() == 0:
		return
	var local := holder.global_transform.affine_inverse() * center
	var box := cubes.cell_bounds()
	if local.distance_squared_to(local.clamp(box.position, box.end)) < reach * reach:
		near.append([holder, cubes, local])


## What each standing cube in the radius takes, as [its piece, its cell, the
## damage, the way it flies off]: along the shot, as what a hit destroys, or away
## from the centre without one. Pushed from a shell's point of impact, the cubes
## beside it would go into the wall and stay in the hole.
static func _read_cubes(holders: Array, center: Vector3, blast: Reaction, along: Vector3) -> Array:
	var blows := []
	var reach := Vector3.ONE * blast.blast_radius
	for near: Array in holders:
		var holder: Node3D = near[0]
		var cubes: PieceView = near[1]
		var local: Vector3 = near[2]
		var size := cubes.type.size
		var low := PieceType.cell_at(local - reach, size)
		var high := PieceType.cell_at(local + reach, size)
		for cell in cubes.standing_cells():
			if cell.clamp(low, high) != cell:
				continue
			var middle := PieceType.cell_center(cell, size)
			var distance := local.distance_to(middle)
			if distance >= blast.blast_radius:
				continue
			var at := holder.global_transform * middle
			var crossed := _crossed(holders, center, at, holder, cell)
			var damage := Explosion.damage_at(blast, distance, crossed.x, crossed.y) \
				* float(PieceType.IMPACT_MULTIPLIER.get(cubes.type.cube_material(cell), 1.0))
			blows.append([holder, cell, damage, center.direction_to(at) if along.is_zero_approx() else along])
	return blows


## How many standing cubes the line from the centre to a point in the world
## crosses, over all the pieces near, but the cube of own at own_cell: those of
## brick in y, the others in x.
static func _crossed(holders: Array, center: Vector3, at: Vector3, own: Node3D = null, own_cell := Vector3i.ZERO) -> Vector2i:
	var count := Vector2i.ZERO
	for near: Array in holders:
		var holder: Node3D = near[0]
		var cubes: PieceView = near[1]
		var from: Vector3 = near[2]
		var to := holder.global_transform.affine_inverse() * at
		if cubes.cell_bounds().intersects_segment(from, to) == null:
			continue
		var boxes: Array[AABB] = []
		var bricks: Array[AABB] = []
		for cell in _cells_along(from, to, cubes.type.size):
			if not cubes.is_standing(cell) or holder == own and cell == own_cell:
				continue
			var half := Vector3.ONE * PieceType.CELL / 2.0
			var box := AABB(PieceType.cell_center(cell, cubes.type.size) - half, half * 2.0)
			(bricks if cubes.type.cube_material(cell) == &"brick" else boxes).append(box)
		count += Vector2i(Explosion.crossed(from, to, boxes), Explosion.crossed(from, to, bricks))
	return count


## The cells a line goes through, in a piece's own space: those between one
## crossing of a plane of its grid and the next.
static func _cells_along(from: Vector3, to: Vector3, size: Vector3) -> Array[Vector3i]:
	var cuts: Array[float] = [0.0, 1.0]
	for axis in 3:
		var a := (from[axis] + size[axis] / 2.0) / PieceType.CELL
		var b := (to[axis] + size[axis] / 2.0) / PieceType.CELL
		for plane in range(ceili(minf(a, b)), floori(maxf(a, b)) + 1):
			if not is_equal_approx(a, b):
				cuts.append(clampf((plane - a) / (b - a), 0.0, 1.0))
	cuts.sort()
	var cells: Array[Vector3i] = []
	for i in cuts.size() - 1:
		var cell := PieceType.cell_at(from.lerp(to, (cuts[i] + cuts[i + 1]) / 2.0), size)
		if not cells.has(cell):
			cells.append(cell)
	return cells


## What the robots in the radius take, added to hits as [robot, damage, point,
## velocity], and the loose bodies, added to pushes as [body, speed given].
func _read_bodies(holders: Array, center: Vector3, blast: Reaction, struck: Node3D, hits: Array, pushes: Array) -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = blast.blast_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = center
	query.collision_mask = Layers.PLAYER | Layers.ENEMIES | Layers.PROPS | Layers.ON_ROBOTS
	var robots: Array[RobotBody] = []
	var seen := {}
	for found: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_RESULTS):
		var body := found["collider"] as Node3D
		if body == null or seen.has(body) or body.is_queued_for_deletion():
			continue
		seen[body] = true
		if body is RobotBody:
			robots.append(body as RobotBody)
		elif body is RigidBody3D and not (body as RigidBody3D).freeze:
			var middle := _centre_of_mass(body as RigidBody3D)
			var speed := Explosion.push_at(blast, center.distance_to(middle))
			if speed > 0.0:
				pushes.append([body, center.direction_to(middle) * speed])
	for robot in robots:
		if robot == struck:
			continue
		var at := _nearest_point(robot, robots, center)
		var distance := center.distance_to(at)
		# Brick shields a robot as any other cube does.
		var crossed := _crossed(holders, center, at)
		var damage := Explosion.damage_at(blast, distance, crossed.x + crossed.y)
		if damage > 0.0:
			hits.append([robot, damage, at, center.direction_to(at) * Explosion.push_at(blast, distance)])


## Where a line from a point to a robot's middle meets it, whatever other robot
## stands between; its middle when the line starts inside it or meets nothing.
func _nearest_point(robot: RobotBody, robots: Array[RobotBody], from: Vector3) -> Vector3:
	var middle := robot.get_center_global()
	var query := PhysicsRayQueryParameters3D.create(from, middle, robot.collision_layer)
	query.hit_from_inside = true
	var others: Array[RID] = []
	for other in robots:
		if other != robot:
			others.append(other.get_rid())
	query.exclude = others
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.get("collider") != robot or (hit["normal"] as Vector3).is_zero_approx():
		return middle
	return hit["position"]


static func _centre_of_mass(body: RigidBody3D) -> Vector3:
	return body.global_position + PhysicsServer3D.body_get_direct_state(body.get_rid()).center_of_mass


## Gives a loose body that much more speed. Its node tells the speed it had
## after the last physics step, so the shot's own push is read from the engine.
## A falling piece is told, or its rebound limit takes the speed back (D9c of
## docs/scrap-arena/landing-damage-design.md).
static func _push(body: RigidBody3D, speed: Vector3) -> void:
	body.linear_velocity = PhysicsServer3D.body_get_direct_state(body.get_rid()).linear_velocity + speed
	if body is FallingPiece:
		(body as FallingPiece).sent_up(speed.y)
