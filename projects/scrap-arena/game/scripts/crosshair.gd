class_name Crosshair
extends Control

## The crosshair, where the aim is: at the centre of the screen, through which
## the camera's aim ray goes, and while the player looks round, on the place the
## aim is held on. With that place out of view it stands near the edge on the
## side to turn to, with an open arrowhead pointing outwards
## (docs/scrap-arena/camera-view-design.md).

## How near the sides and the bottom of the screen it goes, in pixels, and how
## near the top, where the arena's lines of text are.
const EDGE_MARGIN := 32.0
const TOP_MARGIN := 176.0
const EDGE_COLOR := Color(0.0, 0.0, 0.0, 0.8)

@export var color := Color(1.0, 1.0, 1.0, 0.9)
@export var gap := 5.0
@export var arm := 9.0
@export var thickness := 2.0

var camera_rig: CameraRig
## Parts of the HUD the arrow keeps off.
var keep_off: Array[Control] = []

var _was_held := false


func _ready() -> void:
	# Anchors and offsets together: set_anchors_preset alone keeps the current
	# zero-size rect, which draws the crosshair in the top-left corner.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var held := camera_rig != null and camera_rig.is_aim_held()
	if held or _was_held:
		queue_redraw()
	_was_held = held


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


## Where it is drawn, as {position, arrow}: arrow is the unit vector its
## arrowhead points along, zero with the place in view.
func get_mark() -> Dictionary:
	var centre := size * 0.5
	if camera_rig == null or not camera_rig.is_aim_held():
		return {"position": centre, "arrow": Vector2.ZERO}
	var camera := camera_rig.camera
	var point := camera_rig.get_aim_point([])
	var local := camera.global_transform.affine_inverse() * point
	var arrow := Vector2(local.x, -local.y)
	if camera.is_position_behind(point):
		# As on the ring of threats: straight down is behind.
		arrow = Vector2(local.x, local.z)
	else:
		var at := camera.unproject_position(point)
		if Rect2(Vector2.ZERO, size).grow(-EDGE_MARGIN).has_point(at):
			return {"position": at, "arrow": Vector2.ZERO}
	arrow = arrow.normalized() if arrow.length_squared() > 0.0001 else Vector2.DOWN
	return {"position": _at_the_edge(arrow), "arrow": arrow}


## Where the line from the centre along a direction leaves the part of the
## screen the arrow may be in, moved up off a part of the HUD there.
func _at_the_edge(direction: Vector2) -> Vector2:
	var centre := size * 0.5
	var low := Vector2(EDGE_MARGIN, TOP_MARGIN)
	var high := size - Vector2.ONE * EDGE_MARGIN
	var reach := INF
	for axis in 2:
		if not is_zero_approx(direction[axis]):
			reach = minf(reach, ((high if direction[axis] > 0.0 else low)[axis] - centre[axis]) / direction[axis])
	var at := centre + direction * reach
	for control in keep_off:
		var taken := control.get_global_rect().grow(EDGE_MARGIN)
		if control.is_visible_in_tree() and taken.has_point(at):
			at.y = taken.position.y
	return at


func _draw() -> void:
	var mark := get_mark()
	var at: Vector2 = mark["position"]
	var arrow: Vector2 = mark["arrow"]
	var lines: Array[PackedVector2Array] = []
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		lines.append(PackedVector2Array([at + direction * gap, at + direction * (gap + arm)]))
	if arrow != Vector2.ZERO:
		var tip := at + arrow * (gap + arm + 10.0)
		var side := arrow.orthogonal() * 7.0
		lines.append(PackedVector2Array([tip - arrow * 6.0 + side, tip, tip - arrow * 6.0 - side]))
		for line in lines:
			draw_polyline(line, EDGE_COLOR, thickness * 2.5)
	for line in lines:
		draw_polyline(line, color, thickness)
	draw_circle(at, 1.5, color)
