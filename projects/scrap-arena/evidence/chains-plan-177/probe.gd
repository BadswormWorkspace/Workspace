extends SceneTree
# Two probes for docs/scrap-arena/chains-plan.md: whether a test can build
# piece types of any size from cubes made in code, and what a storage tank's
# blast does to a wall beside it, by the plan's rules.

const SHIELD := 0.5


func _initialize() -> void:
	_run.call_deferred()


## A piece type whose cubes are made here: a box of size, every cube of
## surface, drawn with material.
static func cube_box(id: StringName, size: Vector3, surface: StringName, material: Material) -> PieceType:
	var holder := Node3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * PieceType.CELL
	var named := StandardMaterial3D.new()
	named.resource_name = surface
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	mesh.surface_set_material(0, named)
	var cells := Vector3i((size / PieceType.CELL).round())
	for x in cells.x:
		for y in cells.y:
			for z in cells.z:
				var cube := MeshInstance3D.new()
				cube.name = "cell_%d_%d_%d" % [x, y, z]
				cube.mesh = mesh
				holder.add_child(cube)
				cube.owner = holder
	var scene := PackedScene.new()
	scene.pack(holder)
	holder.free()
	var type := PieceType.new()
	type.id = id
	type.size = size
	type.surface = surface
	type.material = material
	type.cube_model = scene
	return type


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(100, 1, 100)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	floor_body.position.y = -0.5
	var building := Building.new()
	world.add_child(building)
	await physics_frame
	var rubber := cube_box(&"box", Vector3(1, 3, 1), &"rubber", Look.material(&"concrete"))
	rubber.cube_health = 12.0
	var column := building.add_piece(rubber, "Column", Vector3(0, 1.5, 0), rubber.size)
	var fell := []
	var split := []
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fell.append_array(bodies))
	building.piece_split.connect(func(_p: BuildingPiece, parts: Array[BuildingPiece]) -> void: split.append_array(parts))
	print("BOX cubes %d, material %s, health %.0f, colliders %d" % [column.cubes.standing_count(),
		rubber.cube_material(Vector3i.ZERO), column.cubes.health(Vector3i.ZERO), column.cubes.colliders.size()])
	Building.batch(func() -> void:
		for cell in column.cubes.standing_cells():
			if cell.y == 3:
				column.damage_cell(cell, INF))
	for i in 180:
		await physics_frame
	print("BOX cut: %d part, %d fell, %d cubes in it, origin %d and %d, settled %s, get_falling %d" % [split.size(), fell.size(),
		fell[0].cubes.standing_count(), column.origin_id, fell[0].origin_id, fell[0].is_settled, building.get_falling().size()])
	var tank := load("res://data/structures/storage_tank.tres") as PieceType
	for id in ["brick_wall", "concrete_wall", "container"]:
		var type := load("res://data/structures/%s.tres" % id) as PieceType
		for gap in [1.0, 2.0, 3.0]:
			for t in [[8.0, 60.0], [11.0, 80.0]]:
				var home := Building.new()
				world.add_child(home)
				var piece := home.add_piece(type, "P", Vector3(0, type.size.y / 2.0, 3.0 + gap + type.size.z / 2.0 + 40.0), type.size)
				var centre := Vector3(0, 3.776, 40.0)
				var gone := 0
				for cell in piece.cubes.standing_cells():
					var at := piece.global_transform * PieceType.cell_center(cell, type.size)
					var d := at.distance_to(centre)
					if d >= t[0]:
						continue
					var amount: float = t[1] * (1.0 - d / t[0]) * pow(SHIELD, _crossed(piece, centre, at, cell))
					if type.cube_material(cell) == &"brick":
						amount *= 2.0
					if amount >= piece.cubes.health(cell):
						gone += 1
				print("WALL %s, %.0f m from the tank's side, radius %.0f damage %.0f: %d of %d cubes gone" % [id, gap, t[0], t[1], gone, type.cube_cells().size()])
				home.free()
	print("TANK cubes %d" % tank.cube_cells().size())
	quit()


func _crossed(piece: BuildingPiece, from: Vector3, to: Vector3, skip: Vector3i) -> int:
	var a := piece.to_local(from)
	var b := piece.to_local(to)
	var seen := {}
	var steps := ceili(a.distance_to(b) / 0.02)
	for i in range(1, steps):
		var cell := PieceType.cell_at(a.lerp(b, float(i) / steps), piece.type.size)
		if cell != skip and piece.cubes.is_standing(cell):
			seen[cell] = true
	return seen.size()
