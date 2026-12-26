class_name Graybox
extends RefCounted

## Builders for graybox geometry: plain boxes with a mesh and a matching collider.

## Metres between the lines of a floor grid.
const GRID_SPACING := 5.0


static func make_material(color: Color, emission_energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy
	return material


static func box_mesh_instance(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance


static func box_collider(size: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	return collider


## A static box whose origin is its centre.
static func static_box(node_name: String, size: Vector3, center: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.add_child(box_mesh_instance(size, make_material(color)))
	body.add_child(box_collider(size))
	return body


## A loose physics box whose origin is its centre.
static func rigid_box(node_name: String, size: Vector3, center: Vector3, color: Color, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = node_name
	body.position = center
	body.mass = mass
	body.collision_layer = Layers.PROPS
	body.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	body.add_child(box_mesh_instance(size, make_material(color)))
	body.add_child(box_collider(size))
	return body


## Thin floor lines every GRID_SPACING metres across a floor of that width (x)
## and depth (z) centred on the origin, so movement is easy to read. They are
## drawn, not solid.
static func floor_grid(extent: Vector2, color: Color) -> Node3D:
	var line_material := make_material(color)
	var grid := Node3D.new()
	grid.name = "FloorGrid"
	for i in range(1, int(extent.y / GRID_SPACING)):
		var along_x := box_mesh_instance(Vector3(extent.x, 0.02, 0.06), line_material)
		along_x.position = Vector3(0.0, 0.011, -extent.y * 0.5 + i * GRID_SPACING)
		grid.add_child(along_x)
	for i in range(1, int(extent.x / GRID_SPACING)):
		var along_z := box_mesh_instance(Vector3(0.06, 0.02, extent.y), line_material)
		along_z.position = Vector3(-extent.x * 0.5 + i * GRID_SPACING, 0.011, 0.0)
		grid.add_child(along_z)
	return grid
