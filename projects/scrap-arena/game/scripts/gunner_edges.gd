class_name GunnerEdges
extends Node3D

## The edges of the small cabin round the view from the gunner's seat: two
## posts, a lower edge and a roof edge, in the outer part of the screen and in
## the machine's colour (docs/scrap-arena/first-person-design.md). Plain bars,
## until the art side has a model for them. Nobody else sees them: they are no
## module, take no hits and cast no shadow.
##
## They are built for a view one metre wide and high at one metre, and stretched
## to the camera's (fit), so they are at the same place on a screen of any shape
## and while a kick widens the view.

## How far in from the middle of the view each bar begins and where it ends, as
## shares of half the view: 0.7 is where the screen's outer 15% begins, and past
## 1 is out of view.
const POST := Vector2(0.94, 1.3)
const ROOF := Vector2(0.95, 1.3)
const LOWER := Vector2(0.94, 1.3)
## How far from the eye their near and far faces are, in metres.
const NEAR := 0.3
const FAR := 0.36

var _bars: Array[MeshInstance3D] = []


func _init() -> void:
	name = "GunnerEdges"
	_add_bar("PostLeft", Vector2(-POST.y, -LOWER.y), Vector2(-POST.x, ROOF.y))
	_add_bar("PostRight", Vector2(POST.x, -LOWER.y), Vector2(POST.y, ROOF.y))
	_add_bar("Roof", Vector2(-POST.y, ROOF.x), Vector2(POST.y, ROOF.y))
	_add_bar("Lower", Vector2(-POST.y, -LOWER.y), Vector2(POST.y, -LOWER.x))


## Paints them in a colour, in the look of the level.
func paint(color: Color) -> void:
	var source := StandardMaterial3D.new()
	source.albedo_color = color
	var material := Look.cel_like(source)
	for bar in _bars:
		bar.material_override = material


## Stretches them to what a camera sees.
func fit(camera: Camera3D) -> void:
	var screen := camera.get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(camera.fov * 0.5))
	scale = Vector3(high * screen.x / screen.y, high, 1.0)


## A bar between two corners given as shares of half the view. They hold at its
## far face: the near one is further out on the screen.
func _add_bar(bar_name: String, low: Vector2, high: Vector2) -> void:
	var mesh := BoxMesh.new()
	var size := (high - low) * FAR
	mesh.size = Vector3(size.x, size.y, FAR - NEAR)
	var bar := MeshInstance3D.new()
	bar.name = bar_name
	bar.mesh = mesh
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var middle := (low + high) * 0.5 * FAR
	bar.position = Vector3(middle.x, middle.y, -(NEAR + FAR) * 0.5)
	add_child(bar)
	_bars.append(bar)
