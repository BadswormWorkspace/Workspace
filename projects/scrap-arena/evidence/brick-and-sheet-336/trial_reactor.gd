extends Reactor
## The game's Reactor with the rule for brick that issue #336 proposes: a brick
## cube takes the blast `brick` times, and lets `brick_pass` of it through to the
## cubes behind it, where the others let through Explosion.SHIELD_SHARE. What
## robots take does not change.

var brick := 1.0
var brick_pass := Explosion.SHIELD_SHARE


func blast_at(center: Vector3, blast: Reaction, struck: Node3D = null, along := Vector3.ZERO) -> void:
	var holders := _holders_near(center, blast.blast_radius)
	var blows := _blows(holders, center, blast, along)
	var hits := []
	var pushes := []
	_read_bodies(holders, center, blast, struck, hits, pushes)
	if _takes_it_whole(struck):
		hits.append([struck, blast.blast_damage, center, along * blast.blast_push])
	Building.batch(func() -> void:
		for push: Array in pushes:
			_push(push[0], push[1])
		for blow: Array in blows:
			blow[0].damage_cell(blow[1], blow[2], blow[3])
		for hit: Array in hits:
			hit[0].take_hit(hit[1], hit[2], hit[3]))


## Reactor._read_cubes, with the two numbers.
func _blows(holders: Array, center: Vector3, blast: Reaction, along: Vector3) -> Array:
	var blows := []
	for near: Array in holders:
		var cubes: PieceView = near[1]
		var local: Vector3 = near[2]
		for cell in cubes.standing_cells():
			var middle := PieceType.cell_center(cell, cubes.type.size)
			var distance := local.distance_to(middle)
			if distance >= blast.blast_radius:
				continue
			var at: Vector3 = near[0].global_transform * middle
			var damage := Explosion.damage_at(blast, distance, 0) * _let_through(holders, center, at, near[0], cell)
			if cubes.type.cube_material(cell) == &"brick":
				damage *= brick
			blows.append([near[0], cell, damage, center.direction_to(at) if along.is_zero_approx() else along])
	return blows


## The share of a blast that the standing cubes on the line let through.
func _let_through(holders: Array, center: Vector3, at: Vector3, own: Node3D, own_cell: Vector3i) -> float:
	var share := 1.0
	var half := Vector3.ONE * PieceType.CELL / 2.0
	for near: Array in holders:
		var cubes: PieceView = near[1]
		var to: Vector3 = near[0].global_transform.affine_inverse() * at
		if cubes.cell_bounds().intersects_segment(near[2], to) == null:
			continue
		for cell in _cells_along(near[2], to, cubes.type.size):
			if not cubes.is_standing(cell) or near[0] == own and cell == own_cell:
				continue
			var box: Array[AABB] = [AABB(PieceType.cell_center(cell, cubes.type.size) - half, half * 2.0)]
			if Explosion.crossed(near[2], to, box, []) > 0:
				share *= brick_pass if cubes.type.cube_material(cell) == &"brick" else Explosion.SHIELD_SHARE
	return share
