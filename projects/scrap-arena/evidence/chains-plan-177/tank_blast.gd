extends SceneTree
# What a storage tank's blast reaches in the district, by the rules of
# docs/scrap-arena/chains-plan.md (D1, D2, D8, D10). Nothing is changed: it
# reads the cubes standing and adds up what each would take.

const SHIELD := 0.5
const IMPACTS := {&"brick": 2.0}
const TRIES := [[8.0, 60.0], [11.0, 80.0]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	var arena := (load("res://scenes/district.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for i in 5:
		await physics_frame
	var pieces: Array[BuildingPiece] = []
	for building: Building in arena.find_children("*", "Building", true, false):
		pieces.append_array(building.get_pieces())
	var tanks := pieces.filter(func(p: BuildingPiece) -> bool: return p.type.id == &"storage_tank")
	print("pieces %d, tanks %d" % [pieces.size(), tanks.size()])
	for tank: BuildingPiece in tanks:
		var centre := _centre(tank)
		print("TANK %s/%s centre %s" % [tank.building.name, tank.name, centre])
		var near := []
		for piece in pieces:
			if piece == tank or piece.cubes == null:
				continue
			var least := INF
			for cell in piece.cubes.standing_cells():
				least = minf(least, _at(piece, cell).distance_to(centre))
			if least <= 14.0:
				near.append([least, piece])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for entry: Array in near:
			print("  near %.2f m %s (%s)" % [entry[0], entry[1].name, entry[1].type.id])
		for t: Array in TRIES:
			var gone := {}
			var touched := {}
			for entry: Array in near:
				var piece: BuildingPiece = entry[1]
				for cell in piece.cubes.standing_cells():
					var at := _at(piece, cell)
					var d := at.distance_to(centre)
					if d >= t[0]:
						continue
					var crossed := 0
					for other: Array in near:
						crossed += _crossed(other[1], centre, at, cell if other[1] == piece else Vector3i(-1, -1, -1))
					var amount: float = t[1] * (1.0 - d / t[0]) * pow(SHIELD, crossed) * IMPACTS.get(piece.type.cube_material(cell), 1.0)
					touched[piece.name] = touched.get(piece.name, 0) + 1
					if amount >= piece.cubes.health(cell):
						gone[piece.name] = gone.get(piece.name, 0) + 1
			print("  radius %.0f damage %.0f: reached %s; destroyed %s" % [t[0], t[1], touched, gone])
	quit()


func _at(piece: BuildingPiece, cell: Vector3i) -> Vector3:
	return piece.global_transform * PieceType.cell_center(cell, piece.type.size)


func _centre(piece: BuildingPiece) -> Vector3:
	var sum := Vector3.ZERO
	var cells := piece.cubes.standing_cells()
	for cell in cells:
		sum += _at(piece, cell)
	return sum / cells.size()


func _crossed(piece: BuildingPiece, from: Vector3, to: Vector3, skip: Vector3i) -> int:
	var a := piece.to_local(from)
	var b := piece.to_local(to)
	var bounds := piece.cubes.cell_bounds()
	if not bounds.grow(0.01).intersects_segment(a, b):
		return 0
	var seen := {}
	var steps := ceili(a.distance_to(b) / 0.02)
	for i in range(1, steps):
		var cell := PieceType.cell_at(a.lerp(b, float(i) / steps), piece.type.size)
		if cell != skip and piece.cubes.is_standing(cell):
			seen[cell] = true
	return seen.size()
