class_name ThreatIndicator
extends Control

## Arrows round the middle of the screen pointing at enemies out of view:
## straight up is ahead of the view, straight down is behind. An enemy telegraphing an attack gets a large
## arrow in its attack's colour, ringed as the attack nears; any other a small
## grey one. An enemy in view gets none: its telegraph shows in the world. From the
## gunner's seat a telegraphing one has its arrow in view too: the machine may
## hide what it warns with.

## Radius of the ring of arrows, as a share of the shorter side of the screen.
const RING_SHARE := 0.34
## A point this close to the edge of the screen counts as out of view.
const EDGE_MARGIN := 24.0
const THREAT_SIZE := 22.0
const IDLE_SIZE := 10.0
const IDLE_COLOR := Color(0.9, 0.9, 0.9, 0.55)

var arena: Arena


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## The arrows to draw, as {enemy, direction, position, threat, progress}, with
## direction a unit vector on the screen from its middle.
func get_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	if arena == null or arena.camera_rig == null or arena.camera_rig.camera == null:
		return markers
	var camera := arena.camera_rig.camera
	var view := Rect2(Vector2.ZERO, size).grow(-EDGE_MARGIN)
	var centre := size * 0.5
	var radius := minf(size.x, size.y) * RING_SHARE
	for enemy in arena.get_enemies():
		var point := enemy.get_center_global()
		var always := arena.camera_rig.in_gunner_seat() and enemy.is_telegraphing()
		if not always and not camera.is_position_behind(point) and view.has_point(camera.unproject_position(point)):
			continue
		var local := camera.global_transform.affine_inverse() * point
		var angle := atan2(local.x, -local.z)
		var direction := Vector2(sin(angle), -cos(angle))
		markers.append({
			"enemy": enemy, "direction": direction, "position": centre + direction * radius,
			"threat": enemy.is_telegraphing(), "progress": enemy.telegraph_progress(),
		})
	return markers


func _draw() -> void:
	for marker in get_markers():
		var threat: bool = marker["threat"]
		var direction: Vector2 = marker["direction"]
		var at: Vector2 = marker["position"]
		var length := THREAT_SIZE if threat else IDLE_SIZE
		var color: Color = (marker["enemy"] as EnemyRobot).enemy_type.color if threat else IDLE_COLOR
		var side := direction.orthogonal() * length * 0.7
		var points := PackedVector2Array([at + direction * length, at - direction * length * 0.5 + side, at - direction * length * 0.5 - side])
		draw_colored_polygon(points, color)
		if threat:
			var progress: float = marker["progress"]
			draw_arc(at, length * 1.5, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, color, 3.0, true)
