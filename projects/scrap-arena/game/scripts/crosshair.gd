class_name Crosshair
extends Control

## A plain crosshair at the centre of the screen. The camera's aim ray goes
## through the same point.

@export var color := Color(1.0, 1.0, 1.0, 0.9)
@export var gap := 5.0
@export var arm := 9.0
@export var thickness := 2.0


func _ready() -> void:
	# Anchors and offsets together: set_anchors_preset alone keeps the current
	# zero-size rect, which draws the crosshair in the top-left corner.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + direction * gap, c + direction * (gap + arm), color, thickness)
	draw_circle(c, 1.5, color)
