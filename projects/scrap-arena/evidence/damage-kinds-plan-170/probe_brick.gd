# The probe of damage-kinds-plan-check-170.md. It is the body of a copy of
# tests/test_cubes_falling.gd: put it in the copy in place of _run, and keep
# the copy's constants and helpers.

func _run() -> void:
	InputActions.ensure()
	for off in [true, false]:
		DamageKind.off = off
		for hard in [true, false]:
			await _ram(off, hard)
			await _crush(off, hard)
	quit(0)


func _wall(world: Node3D, hard: bool, z: float) -> BuildingPiece:
	var type: PieceType = BRICK_WALL.duplicate()
	if hard:
		type.cube_health = HARD
	return _building(world).add_piece(type, "W", Vector3(0.0, type.size.y / 2.0, z), type.size)


func _lost(wall: BuildingPiece) -> Array:
	var gone := {}
	var health := 0.0
	for cell in wall.type.cube_cells():
		var h := wall.cubes.health(cell)
		health += wall.type.cube_max_health(cell) - h
		if h <= 0.0:
			var m := wall.type.cube_material(cell)
			gone[m] = gone.get(m, 0) + 1
	return [health, gone]


func _ram(off: bool, hard: bool) -> void:
	await _physics_frames(1)
	var world := _world()
	var wall := _wall(world, hard, RAM_Z)
	var ram: Array = await _ram_from_south(world, RAM_Z + 0.25)
	print("NEW ram kinds=%s hard=%s blow %.1f at %s lost %s" % [not off, hard, ram[3], ram[1], _lost(wall)])
	world.free()


func _crush(off: bool, hard: bool) -> void:
	await _physics_frames(1)
	var world := _world()
	var wall := _wall(world, hard, 0.0)
	if hard:
		Building.batch(func() -> void:
			for cell in wall.type.cube_cells():
				if cell.y == 8:
					wall.damage_cell(cell, INF))
	await _physics_frames(2)
	var before: float = _lost(wall)[0]
	var building := wall.building
	var top := 4.0 if hard else 4.5
	var slab := building.add_piece(FLOOR_SLAB, "Slab", Vector3(0.0, top + CRUSH_DROP + FLOOR_SLAB.size.y / 2.0, 0.0), FLOOR_SLAB.size)
	var fell := _record_falls(building)
	building.knock_over(slab, Vector3.ZERO)
	var body := _body_named(fell, "Slab")
	await _wait_settled([body])
	print("NEW crush kinds=%s hard=%s dealt %.1f lost %.1f %s" % [not off, hard, body.damage_dealt, float(_lost(wall)[0]) - before, _lost(wall)[1]])
	world.free()
