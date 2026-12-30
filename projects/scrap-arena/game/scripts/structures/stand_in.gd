class_name StandIn
extends Node3D

## A building drawn as its real building is, undamaged, with nothing to hit:
## for a building far from the player, which nothing that damages can reach
## (StandInField.real_radius, cube structures plan 1c, D2 and D3). The field
## turns it into the real building, built from the same placements, before
## the player comes within the real radius of it.
##
## Each piece is a MeshInstance3D (D4): the mesh that every undamaged piece of
## its type shares (PieceView.shared_mesh), where the real piece stands, and
## the surface shader's instance uniforms an undamaged real piece has: rest_x,
## rest_y, rest_z and rest_origin from where it stands (BuildingPiece.pin_wear),
## and crack 0. So its wear and textures do not jump when the real building
## replaces it. No collider, no physics body, no group and no script on a
## piece. Not a MultiMesh: a MultiMesh's instances do not carry the rest_*
## instance uniforms. Only types with a cube model, the kit's, are drawn.

## The placements it draws, as Building.build_from takes them: each piece's
## type, its name, the centre of its box in the world, its quarter turns about
## y (yaw_quarters, 0 when left out) and a turn on top of them (turn, the
## identity when left out).
var placements: Array[Dictionary] = []

## The box round its pieces' boxes, once found (box); empty until then.
var _box := AABB()
var _boxed := false


func _init(building_placements: Array[Dictionary]) -> void:
	placements = building_placements


## Draws a piece for each placement, as children named after the pieces,
## when it first enters the tree. A placement's centre is in the world, as
## for Building.build_from, wherever the stand-in is.
func _ready() -> void:
	var to_local := global_transform.affine_inverse()
	for placement in placements:
		var type: PieceType = placement["type"]
		assert(not type.cube_pieces().is_empty(), "%s: a stand-in draws only types with a cube model" % type.id)
		var view := MeshInstance3D.new()
		view.name = placement["name"]
		view.mesh = PieceView.shared_mesh(type)
		view.transform = to_local * _frame_of(placement)
		add_child(view)
		BuildingPiece.pin_wear(view, view.global_transform)
		view.set_instance_shader_parameter(&"crack", 0.0)


## The box round its pieces' boxes, in the world: the same as the box round
## the pieces of a real building built from its placements while they are
## undamaged (BuildingPiece.box), to the last bit.
func box() -> AABB:
	if not _boxed:
		for i in placements.size():
			var piece_box := _box_of(placements[i])
			_box = piece_box if i == 0 else _box.merge(piece_box)
		_boxed = true
	return _box


## Where a placement's piece stands in the world: its basis is its turn times
## its quarter turns, as BuildingPiece.setup gives it.
static func _frame_of(placement: Dictionary) -> Transform3D:
	var quarters := Basis(Vector3.UP, posmod(placement.get("yaw_quarters", 0), 4) * PI * 0.5)
	var turn: Basis = placement.get("turn", Basis.IDENTITY)
	return Transform3D(turn * quarters, placement["center"])


## The box of a placement's piece, undamaged, in the world: its type's cell box
## placed as BuildingPiece._placed places it.
static func _box_of(placement: Dictionary) -> AABB:
	var type: PieceType = placement["type"]
	var local := PieceView.shared_cell_box(type)
	var turn: Basis = placement.get("turn", Basis.IDENTITY)
	if turn != Basis.IDENTITY:
		return _frame_of(placement) * local
	var quarters := Basis(Vector3.UP, posmod(placement.get("yaw_quarters", 0), 4) * PI * 0.5)
	quarters = Basis(quarters.x.round(), quarters.y.round(), quarters.z.round())
	var a := quarters * local.position
	var b := quarters * local.end
	var centre: Vector3 = placement["center"]
	return AABB(centre + a.min(b), (b - a).abs())
