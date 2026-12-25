class_name BlockType
extends Resource

## One kind of robot block, defined as data in res://data/blocks/*.tres.
## A cube today; the same fields can describe a realistic technological or
## biological module later, with its own model.

enum Kind { STRUCTURE, CORE, PROPULSION, WEAPON }

## Unique key used by robot designs.
@export var id: StringName
@export var display_name := ""
@export var kind: Kind = Kind.STRUCTURE
## Footprint in cells, axis-aligned to the robot.
@export var size := Vector3i.ONE
@export var max_health := 50.0
@export var mass := 8.0
@export var color := Color(0.5, 0.5, 0.5)
## Faces that cannot attach to a neighbour, in block space where the block's
## facing is -Z. A weapon blocks its muzzle face, a wheel its bottom face.
@export var blocked_faces: Array[Vector3i] = []

@export_group("Propulsion")
## Thrust that moves this much mass at full speed.
@export var thrust := 0.0

@export_group("Weapon")
@export var fire_interval := 0.5
@export var projectile_speed := 50.0
@export var damage := 10.0
## Horizontal width of the firing arc, centred on the facing. A weapon facing
## up is a turret: any horizontal direction, limited only by pitch.
@export var arc_degrees := 150.0
@export var min_pitch_degrees := -30.0
@export var max_pitch_degrees := 45.0


func is_weapon() -> bool:
	return kind == Kind.WEAPON


func is_core() -> bool:
	return kind == Kind.CORE


func is_propulsion() -> bool:
	return kind == Kind.PROPULSION
