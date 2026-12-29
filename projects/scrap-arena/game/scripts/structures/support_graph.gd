class_name SupportGraph
extends RefCounted

## Which pieces of a structure still stand. A piece stands on the ground, or
## rests on standing pieces whose tops meet its bottom, with its centre inside
## the area those contacts span: a floor stands on three of its four corner
## pillars, or on two at opposite corners, whose contact squares still span its
## centre, but not on the two of one side. A piece with its centre right on the
## edge of that area, such as a pillar half on a floor, does not stand. Pieces
## are axis-aligned boxes; only resting counts, nothing hangs from its side.
## Pure logic, so tests can drive it without physics.

## Tolerance, in metres, for faces meeting; a centre must be further than this
## inside its area.
const EPSILON := 0.01

var ground_y := 0.0
var _boxes := {}


func add(id: int, box: AABB) -> void:
	_boxes[id] = box


func remove(id: int) -> void:
	_boxes.erase(id)


## The box a piece was added with, or an empty box.
func box_of(id: int) -> AABB:
	return _boxes.get(id, AABB())


func has(id: int) -> bool:
	return _boxes.has(id)


func size() -> int:
	return _boxes.size()


## The pieces a piece rests on, standing or not.
func rests_on(id: int) -> Array[int]:
	var below: Array[int] = []
	for other: int in _boxes:
		if other != id and _contact(_boxes[id], _boxes[other]).has_area():
			below.append(other)
	return below


func on_ground(id: int) -> bool:
	return absf((_boxes[id] as AABB).position.y - ground_y) < EPSILON


## Removes the pieces that no longer stand and returns them, lowest first.
func settle() -> Array[int]:
	var order := _boxes.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return (_boxes[a] as AABB).position.y < (_boxes[b] as AABB).position.y)
	var standing := {}
	var fallen: Array[int] = []
	for id: int in order:
		if _stands(id, standing):
			standing[id] = true
		else:
			fallen.append(id)
	for id in fallen:
		_boxes.erase(id)
	return fallen


func _stands(id: int, standing: Dictionary) -> bool:
	if on_ground(id):
		return true
	var box: AABB = _boxes[id]
	var corners := PackedVector2Array()
	for other: int in standing:
		var contact := _contact(box, _boxes[other])
		if contact.has_area():
			corners.append_array([contact.position, contact.position + Vector2(contact.size.x, 0.0),
				contact.end, contact.position + Vector2(0.0, contact.size.y)])
	if corners.is_empty():
		return false
	var centre := box.get_center()
	return _inside_hull(Vector2(centre.x, centre.z), corners)


## Where the bottom of top meets the top of below, as a rectangle in x and z,
## or an empty one.
static func _contact(top: AABB, below: AABB) -> Rect2:
	if absf(top.position.y - below.end.y) > EPSILON:
		return Rect2()
	var a := Rect2(top.position.x, top.position.z, top.size.x, top.size.z)
	var b := Rect2(below.position.x, below.position.z, below.size.x, below.size.z)
	var overlap := a.intersection(b)
	if overlap.size.x < EPSILON or overlap.size.y < EPSILON:
		return Rect2()
	return overlap


static func _inside_hull(point: Vector2, points: PackedVector2Array) -> bool:
	var hull := Geometry2D.convex_hull(points)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	if hull.size() < 3 or not Geometry2D.is_point_in_polygon(point, hull):
		return false
	for i in hull.size():
		var edge_end := hull[(i + 1) % hull.size()]
		if Geometry2D.get_closest_point_to_segment(point, hull[i], edge_end).distance_to(point) <= EPSILON:
			return false
	return true
