class_name Crosshair
extends Control

## The crosshair, where the aim is: at the centre of the screen, through which
## the camera's aim ray goes, and while the player looks round, on the place the
## aim is held on. With that place out of view it stands near the edge on the
## side to turn to, with an open arrowhead pointing outwards
## (docs/scrap-arena/camera-view-design.md).
##
## Where the gun cannot reach the aim, a struck circle stands in place of its
## four arms, with words under it (docs/scrap-arena/gun-reach-design.md).

## How near the sides and the bottom of the screen it goes, in pixels, and how
## near the top, where the arena's lines of text are.
const EDGE_MARGIN := 32.0
const TOP_MARGIN := 176.0
const EDGE_COLOR := Color(0.0, 0.0, 0.0, 0.8)
## The words' size at BASE_HEIGHT lines, and how far under the mark they start.
const WORDS_SIZE := 16.0
const BASE_HEIGHT := 900.0
const WORDS_BELOW := 84.0

@export var color := Color(1.0, 1.0, 1.0, 0.9)
@export var gap := 5.0
@export var arm := 9.0
@export var thickness := 2.0

var camera_rig: CameraRig
## Parts of the HUD the arrow keeps off.
var keep_off: Array[Control] = []
## The words under the crosshair when the gun cannot reach the aim.
var warning := Label.new()

var _reach := GunReach.Reach.OK
var _words_box := StyleBoxFlat.new()
var _was_held := false


func _ready() -> void:
	# Anchors and offsets together: set_anchors_preset alone keeps the current
	# zero-size rect, which draws the crosshair in the top-left corner.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning.visible = false
	warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	_words_box.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	warning.add_theme_stylebox_override("normal", _words_box)
	add_child(warning)


func _process(_delta: float) -> void:
	var held := camera_rig != null and camera_rig.is_aim_held()
	if held or _was_held:
		queue_redraw()
	_was_held = held
	if warning.visible:
		_place_words()


# The aim is a ray cast, which belongs to physics processing.
func _physics_process(_delta: float) -> void:
	var reach := GunReach.Reach.OK
	var robot := (camera_rig.target if camera_rig else null) as RobotBody
	if robot and robot.alive:
		reach = GunReach.of(robot, camera_rig.get_aim_point([robot.get_rid()]))
	if reach == _reach:
		return
	_reach = reach
	warning.text = GunReach.words(reach)
	warning.visible = reach != GunReach.Reach.OK
	queue_redraw()


## The words centred under the mark, or over it at the bottom of the screen.
func _place_words() -> void:
	var scale_by := size.y / BASE_HEIGHT
	warning.add_theme_font_size_override("font_size", roundi(WORDS_SIZE * scale_by))
	_words_box.content_margin_left = 8.0 * scale_by
	_words_box.content_margin_right = 8.0 * scale_by
	warning.reset_size()
	var at: Vector2 = get_mark()["position"]
	var below := at.y + WORDS_BELOW * scale_by
	if below + warning.size.y > size.y:
		below = at.y - WORDS_BELOW * scale_by - warning.size.y
	warning.position = Vector2(clampf(at.x - warning.size.x * 0.5, 0.0, maxf(size.x - warning.size.x, 0.0)), below)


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
	var struck := _reach != GunReach.Reach.OK
	if struck:
		var radius := gap + arm
		var ring := PackedVector2Array()
		for i in 33:
			ring.append(at + Vector2.from_angle(TAU * i / 32.0) * radius)
		var across := Vector2.from_angle(PI * 0.75) * radius
		lines.append(ring)
		lines.append(PackedVector2Array([at - across, at + across]))
	else:
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			lines.append(PackedVector2Array([at + direction * gap, at + direction * (gap + arm)]))
	if arrow != Vector2.ZERO:
		var tip := at + arrow * (gap + arm + 10.0)
		var side := arrow.orthogonal() * 7.0
		lines.append(PackedVector2Array([tip - arrow * 6.0 + side, tip, tip - arrow * 6.0 - side]))
	if arrow != Vector2.ZERO or struck:
		for line in lines:
			draw_polyline(line, EDGE_COLOR, thickness * 2.5)
	for line in lines:
		draw_polyline(line, color, thickness)
	if not struck:
		draw_circle(at, 1.5, color)
