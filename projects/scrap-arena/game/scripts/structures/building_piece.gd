class_name BuildingPiece
extends StaticBody3D

## One standing piece of a building: a box of some kind (pillar, floor, wall)
## with its own health. Shots wear it down and darken it; at zero it breaks
## into rubble, and its building works out what no longer stands.

## Colour a piece fades towards as it loses health.
const WORN := Color(0.16, 0.14, 0.12)
## Pieces are drawn and collide this much narrower than their place, so the
## sides of neighbours never touch: a falling piece would stick by friction to
## a standing neighbour's face. Tops and bottoms stay full, so pieces rest on
## each other.
const JOINT := 0.05

var type: PieceType
var size := Vector3.ONE
var health := 0.0
var max_health := 0.0
var piece_id := -1
var building: Building

var _material: StandardMaterial3D


func setup(piece_type: PieceType, piece_size: Vector3) -> void:
	type = piece_type
	size = piece_size
	max_health = type.health_per_cubic_metre * volume()
	health = max_health
	collision_layer = Layers.WORLD
	collision_mask = 0
	_material = Graybox.make_material(type.color)
	var drawn := size - Vector3(JOINT, 0.0, JOINT)
	add_child(Graybox.box_mesh_instance(drawn, _material))
	add_child(Graybox.box_collider(drawn))


func volume() -> float:
	return size.x * size.y * size.z


func mass() -> float:
	return type.density * volume()


## Its box in the world; buildings are not turned.
func box() -> AABB:
	return AABB(global_position - size * 0.5, size)


func current_color() -> Color:
	return _material.albedo_color


## Called by the projectile system and by falling pieces.
func take_hit(damage: float, _hit_position: Vector3, velocity: Vector3) -> void:
	if health <= 0.0:
		return
	health = maxf(health - damage, 0.0)
	_material.albedo_color = type.color.lerp(WORN, (1.0 - health / max_health) * 0.6)
	if health <= 0.0 and building:
		building.break_piece(self, velocity)
