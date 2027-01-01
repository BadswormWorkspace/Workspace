class_name FightMarks
extends Control

## Two marks round the middle of the screen, behind the machine and in the
## gunner's seat alike (docs/scrap-arena/first-person-design.md):
## - a small open chevron at the angle of the machine's nose, only while that is
##   more than NOSE_OFF_DEGREES off the aim;
## - an arc on the side a hit came from, fading over HIT_SECONDS.
## Straight up is where the view looks, straight down is behind, as on the ring
## of threats (ThreatIndicator); the three differ by shape.

const NOSE_OFF_DEGREES := 15.0
const HIT_SECONDS := 1.0
## How many arcs there may be at once; the oldest goes first.
const MOST_HITS := 3
## A hit within this angle of an arc's side is from the same side, and how wide
## an arc is.
const HIT_DEGREES := 40.0
## The sizes, in pixels of a screen FULL_SIZE_HEIGHT high; they go with its
## height.
const FULL_SIZE_HEIGHT := 900.0
const NOSE_RADIUS := 36.0
const NOSE_SIZE := 7.0
const NOSE_THICKNESS := 2.5
const HIT_RADIUS := 70.0
const HIT_THICKNESS := 6.0
const EDGE := 2.0
const NOSE_COLOR := Color(1.0, 1.0, 1.0, 0.95)
const HIT_COLOR := Color(1.0, 0.36, 0.12)
const EDGE_COLOR := Color(0.0, 0.0, 0.0, 0.8)

var arena: Arena
## The machine whose hits are shown.
var _watched: PlayerRobot
## The hits shown, oldest first, as [where from, level in the world, seconds left].
var _hits: Array[Array] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	for hit in _hits:
		hit[1] -= delta
	_hits = _hits.filter(func(hit: Array) -> bool: return hit[1] > 0.0)
	if arena.player != _watched:
		_watched = arena.player
		_hits.clear()
		if _watched:
			_watched.struck.connect(_on_struck)
	queue_redraw()


## Where the machine's nose points, as a unit vector on the screen from its
## middle; zero while it is near enough to the aim, or with no machine.
func nose_direction() -> Vector2:
	if _watched == null or not _watched.alive:
		return Vector2.ZERO
	var nose := _watched.global_rotation.y
	if absf(angle_difference(arena.camera_rig.yaw, nose)) <= deg_to_rad(NOSE_OFF_DEGREES):
		return Vector2.ZERO
	return _on_screen(Basis(Vector3.UP, nose) * Vector3.FORWARD)


## Where the hits shown came from, oldest first, as unit vectors on the screen
## from its middle.
func hit_directions() -> PackedVector2Array:
	var directions := PackedVector2Array()
	for hit in _hits:
		directions.append(_on_screen(hit[0]))
	return directions


func _on_struck(push: Vector3) -> void:
	var from := -Vector3(push.x, 0.0, push.z)
	if from.length() < 0.01 * push.length() or push.is_zero_approx():
		return
	from = from.normalized()
	_hits = _hits.filter(func(hit: Array) -> bool: return (hit[0] as Vector3).angle_to(from) > deg_to_rad(HIT_DEGREES))
	_hits.append([from, HIT_SECONDS])
	if _hits.size() > MOST_HITS:
		_hits.pop_front()


## A level direction in the world, as the view sees it from above.
func _on_screen(direction: Vector3) -> Vector2:
	var local := Basis(Vector3.UP, -arena.camera_rig.view_angles().x) * direction
	return Vector2(local.x, local.z).normalized()


func _draw() -> void:
	var middle := size * 0.5
	var scale_by := size.y / FULL_SIZE_HEIGHT
	var directions := hit_directions()
	for i in directions.size():
		var fade := clampf(_hits[i][1] / HIT_SECONDS, 0.0, 1.0)
		var half := deg_to_rad(HIT_DEGREES * 0.5)
		var at := directions[i].angle()
		# The dark edge, all round: a little longer and thicker.
		var over := EDGE / HIT_RADIUS
		draw_arc(middle, HIT_RADIUS * scale_by, at - half - over, at + half + over, 24,
			Color(EDGE_COLOR, EDGE_COLOR.a * fade), (HIT_THICKNESS + EDGE * 2.0) * scale_by, true)
		draw_arc(middle, HIT_RADIUS * scale_by, at - half, at + half, 24, Color(HIT_COLOR, fade), HIT_THICKNESS * scale_by, true)
	var nose := nose_direction()
	if nose == Vector2.ZERO:
		return
	var tip := middle + nose * (NOSE_RADIUS + NOSE_SIZE * 0.5) * scale_by
	var back := nose * NOSE_SIZE * scale_by
	var line := PackedVector2Array([tip - back + back.orthogonal(), tip, tip - back - back.orthogonal()])
	draw_polyline(line, EDGE_COLOR, (NOSE_THICKNESS + EDGE * 2.0) * scale_by, true)
	draw_polyline(line, NOSE_COLOR, NOSE_THICKNESS * scale_by, true)
