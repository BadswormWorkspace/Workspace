class_name PieceType
extends Resource

## A kind of building piece, such as a pillar, a floor or a wall. A piece's
## health and mass grow with its volume, so a tall pillar takes more shots and
## a wide floor crushes harder. The M1 arena's pieces are boxes; the
## district's are the kit's pieces, modelled in art/kit/build_kit.py, each with
## its model and the fragments it breaks into.

@export var id: StringName
@export var display_name := ""
@export var health_per_cubic_metre := 10.0
## Mass per cubic metre.
@export var density := 8.0
@export var color := Color(0.6, 0.6, 0.6)
## What the piece is made of in the district's cel-shaded look: &"asphalt",
## &"concrete", &"brick", &"steel" or &"glass". Empty in the M1 arena.
@export var surface: StringName
## The material its box is drawn with, one of data/materials/; null draws it
## in color, as the M1 arena does. A model's surfaces named after surface are
## drawn with it, so a painted copy of the type paints the model.
@export var material: Material
## The piece's model: a scene with one mesh centred on the piece's box, its
## materials named after the surfaces they are drawn with. Null draws the box.
@export var model: PackedScene
## The fragments the piece breaks into, cut in advance: a scene of meshes
## frag_0, frag_1..., each centred on itself and placed where it lies in the
## piece. Null breaks the piece into rubble.
@export var fragments: PackedScene
## The piece's size in metres, on the kit's 0.5 m grid; zero means whoever
## builds with it gives the size, as the M1 arena's boxes do.
@export var size := Vector3.ZERO
## A light prop, such as a fence panel, a light pole or a barrier: a vehicle
## ramming it knocks it over whole rather than damaging it (see RamRule).
@export var light := false

## The model's mesh and the fragments, with their materials, made once.
var _model_mesh: Mesh
var _fragment_parts: Array = []


## The model's mesh, its surfaces drawn with this type's materials: those
## named after surface with material, the others with the look's material of
## their name. Null without a model.
func model_mesh() -> Mesh:
	if _model_mesh == null and model:
		var scene := model.instantiate()
		var views := scene.find_children("*", "MeshInstance3D", true, false)
		if not views.is_empty():
			_model_mesh = _with_materials((views[0] as MeshInstance3D).mesh)
		scene.free()
	return _model_mesh


## The fragments, each as [mesh, transform in the piece], in the order of
## their names, their surfaces drawn as the model's are; empty without
## fragments. Each mesh carries its collision hull (FallingPiece.hull_of),
## made here once.
func fragment_parts() -> Array:
	if _fragment_parts.is_empty() and fragments:
		var scene := fragments.instantiate()
		var views := scene.find_children("frag_*", "MeshInstance3D", true, false)
		views.sort_custom(func(a: Node, b: Node) -> bool:
			return String(a.name).trim_prefix("frag_").to_int() < String(b.name).trim_prefix("frag_").to_int())
		for view: MeshInstance3D in views:
			var mesh := _with_materials(view.mesh)
			mesh.set_meta(&"hull", FallingPiece.hull_of(view.mesh))
			_fragment_parts.append([mesh, _transform_in(scene, view)])
		scene.free()
	return _fragment_parts


## A copy of an imported mesh whose surfaces draw with this type's materials.
func _with_materials(source: Mesh) -> Mesh:
	var mesh := source.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var imported := source.surface_get_material(i)
		var surface_name := StringName(imported.resource_name) if imported else surface
		if surface_name == surface and material:
			mesh.surface_set_material(i, material)
		elif Look.MATERIALS.has(surface_name):
			mesh.surface_set_material(i, Look.material(surface_name))
		else:
			push_error("%s: no material for the surface %s of its model" % [id, surface_name])
	return mesh


## A node's transform relative to the root of the scene it is in, outside the tree.
static func _transform_in(root: Node, node: Node3D) -> Transform3D:
	var transform := node.transform
	var parent := node.get_parent()
	while parent != root and parent is Node3D:
		transform = (parent as Node3D).transform * transform
		parent = parent.get_parent()
	return transform
