class_name Graybox
extends RefCounted

## Builders for graybox geometry: plain boxes with a mesh and a matching collider.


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
