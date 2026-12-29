class_name BuildingPiece
extends StaticBody3D

## One standing piece of a building: a box of some kind (pillar, floor, wall)
## with its own health, drawn and collided as its type's 0.5 m cubes where it
## has a cube model (see PieceView), else drawn as its type's model where it
## has one. Shots wear it down and darken it, or crack it where it is drawn
## with its type's surface material; at zero it breaks into its type's
## fragments, or into rubble without them, and its building works out what no
## longer stands.

## Colour a piece fades towards as it loses health.
const WORN := Color(0.16, 0.14, 0.12)
## Pieces collide this much narrower than their place, so the sides of
## neighbours never touch: a falling piece would stick by friction to a
## standing neighbour's face. Tops and bottoms stay full, so pieces rest on
## each other. Graybox pieces are drawn as narrow; pieces with a surface
## material are drawn to their full place, so the outline pass finds no gap
## between neighbours to draw.
const JOINT := 0.05
## A piece shows cracks from this share of its health down, more as it loses
## the rest.
const CRACK_FROM := 0.6

var type: PieceType
## Its box's size in the world. A piece turned a quarter has its model's x
## and z swapped here; the box itself never turns.
var size := Vector3.ONE
## How many quarter turns about y its model is turned.
var yaw_quarters := 0
var health := 0.0
var max_health := 0.0
var piece_id := -1
var building: Building
## Where the piece stood: its global transform once its building placed it.
## Its wear is drawn in this frame (see pin_wear), so a falling piece keeps
## its patches, rust and brick courses: it takes over the piece's mesh, and
## with it the frame. Anything else drawn from the piece copies this value: a
## mesh placed at `local` in the piece, as a chunk of rubble or a fragment,
## is pinned to `rest_frame * local`.
var rest_frame := Transform3D.IDENTITY

## Its mesh: its cubes' mesh, its type's model, or its box.
var view: MeshInstance3D
## Its cubes, which draw and collide it, where its type has a cube model;
## null otherwise.
var cubes: PieceView

## Its own graybox material, darkened as it loses health; null when it is
## drawn with its type's shared surface material.
var _material: StandardMaterial3D


## Sets the piece up as a piece of a type, piece_size being the size of its
## model, turned by yaw quarters about y. A piece drawn from cubes has its
## type's size, as its cubes do.
func setup(piece_type: PieceType, piece_size: Vector3, yaw := 0) -> void:
	type = piece_type
	yaw_quarters = posmod(yaw, 4)
	size = Vector3(piece_size.z, piece_size.y, piece_size.x) if yaw_quarters % 2 == 1 else piece_size
	basis = Basis(Vector3.UP, yaw_quarters * PI * 0.5)
	max_health = type.health_per_cubic_metre * volume()
	health = max_health
	collision_layer = Layers.WORLD
	collision_mask = 0
	if not type.cube_pieces().is_empty():
		assert(size_problem(type, piece_size) == "", size_problem(type, piece_size))
		cubes = PieceView.new(type, self)
		view = cubes.mesh
		return
	var narrow := piece_size - Vector3(JOINT, 0.0, JOINT)
	if type.model_mesh():
		view = MeshInstance3D.new()
		view.mesh = type.model_mesh()
	elif type.material:
		view = Graybox.box_mesh_instance(piece_size, type.material)
	else:
		_material = Graybox.make_material(type.color)
		view = Graybox.box_mesh_instance(narrow, _material)
	add_child(view)
	add_child(Graybox.box_collider(narrow))


## What is wrong with a piece's size for its type, or "" when nothing is: a
## type with a cube model is drawn and hit from cubes cut from its box, so its
## pieces must be the type's size, before any turn.
static func size_problem(piece_type: PieceType, piece_size: Vector3) -> String:
	if piece_type.cube_pieces().is_empty() or piece_size.is_equal_approx(piece_type.size):
		return ""
	return "%s: a piece of %s, but its cubes are cut from %s" % [piece_type.id, piece_size, piece_type.size]


## Records where the piece stands as its rest frame and pins its mesh's wear
## there. Its building calls it once the piece is placed.
func record_rest_frame() -> void:
	rest_frame = global_transform
	pin_wear(view, rest_frame * view.transform)


## Draws a mesh's wear as it was with the mesh at `frame` in the world, however
## the mesh moves after (the surface shader's rest_* instance uniforms). A
## mesh never pinned draws its wear where it is, as scenery that never moves.
static func pin_wear(view: GeometryInstance3D, frame: Transform3D) -> void:
	view.set_instance_shader_parameter(&"rest_x", frame.basis.x)
	view.set_instance_shader_parameter(&"rest_y", frame.basis.y)
	view.set_instance_shader_parameter(&"rest_z", frame.basis.z)
	view.set_instance_shader_parameter(&"rest_origin", frame.origin)


func volume() -> float:
	return size.x * size.y * size.z


func mass() -> float:
	return type.density * volume()


## Its box in the world; buildings are not turned, and a turned piece's box
## is its model's box turned.
func box() -> AABB:
	return AABB(global_position - size * 0.5, size)


## Its type's colour, darkened by the health it has lost.
func current_color() -> Color:
	return type.color.lerp(WORN, (1.0 - health / max_health) * 0.6)


## How cracked it is drawn: 0 down to CRACK_FROM of its health, rising to 1
## as it loses the rest.
func crack_amount() -> float:
	return clampf((CRACK_FROM - health / max_health) / CRACK_FROM, 0.0, 1.0)


## Called by the projectile system and by falling pieces.
func take_hit(damage: float, _hit_position: Vector3, velocity: Vector3) -> void:
	if health <= 0.0:
		return
	health = maxf(health - damage, 0.0)
	if _material:
		_material.albedo_color = current_color()
	else:
		view.set_instance_shader_parameter(&"crack", crack_amount())
	if health <= 0.0 and building:
		building.break_piece(self, velocity)
