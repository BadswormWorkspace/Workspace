class_name WaitingMarker
extends Node3D

## A square drawn on the ground where an enemy waits to appear, as wide as the
## room it needs, with a cross in the middle: what stands on it is in the way.
## Flat and blue, where salvage is marked by green and yellow diamonds that
## float (see SalvageMarker).

const COLOR := Color(0.35, 0.75, 1.0)
## How wide its lines are, how thick, and how high over the ground, in metres.
const LINE_WIDTH := 0.2
const LINE_HEIGHT := 0.04
const LIFT := 0.06
## How long each arm of the cross is, against the square's shorter side.
const CROSS := 0.25

## The square's sides along x and z, in metres.
var size := Vector2.ZERO


func _init(at: Vector3, room: Vector2) -> void:
	name = "WaitingMarker"
	size = room
	position = at + Vector3.UP * LIFT


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR
	for side: float in [1.0, -1.0]:
		_line(Vector3(0.0, 0.0, side * (size.y - LINE_WIDTH) * 0.5), size.x, 0.0, material)
		_line(Vector3(side * (size.x - LINE_WIDTH) * 0.5, 0.0, 0.0), size.y, PI * 0.5, material)
		_line(Vector3.ZERO, minf(size.x, size.y) * CROSS, side * PI * 0.25, material)


func _line(at: Vector3, length: float, yaw: float, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length, LINE_HEIGHT, LINE_WIDTH)
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.material_override = material
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.position = at
	line.rotation.y = yaw
	add_child(line)
