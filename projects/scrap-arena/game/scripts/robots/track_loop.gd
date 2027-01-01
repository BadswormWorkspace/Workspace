class_name TrackLoop
extends RefCounted

## The closed line a track's links run along: round its wheels and straight
## from one to the next (ModuleType.tread_wheels). From it each point of a
## link gets where it is half a link further on and half a link back; the
## shader moves it between the two. As the links are all alike, a track that
## starts again a link behind looks as if it ran on, and the model needs no
## change. Dark links all alike hardly show that they move, and seem to run
## backwards when they pass fast, so one in MARK_EVERY is worn lighter. All of it is in module space, in the plane of z and y.

## How far the links reach inside and outside the line, with their grousers,
## and where they end across the track, in metres.
const INSIDE := 0.041
const OUTSIDE := 0.075
const ACROSS := Vector2(0.049, 0.951)
## The model's materials: every point of LINKS is a link's; of MIXED only the
## triangles that lie within the band above.
const LINKS := "track"
const MIXED: Array[String] = ["steel", "cut"]

## One link in this many is lighter. It has to divide the links of every track:
## the tank's has 78.
const MARK_EVERY := 6

var length := 0.0
# One entry for each arc and each straight: where it starts along the line,
# its length, and for an arc its centre, radius and first angle, for a
# straight its first point, direction and outward normal.
var _parts: Array[Dictionary] = []


func _init(wheels: Array[Vector3]) -> void:
	var count := wheels.size()
	var normals: Array[Vector2] = []
	for i in count:
		var from := wheels[i]
		var to := wheels[(i + 1) % count]
		var between := Vector2(to.x - from.x, to.y - from.y)
		var along := between.normalized()
		var share := (from.z - to.z) / between.length()
		normals.append(along * share + Vector2(along.y, -along.x) * sqrt(1.0 - share * share))
	for i in count:
		var wheel := wheels[i]
		var center := Vector2(wheel.x, wheel.y)
		var first := normals[(i + count - 1) % count].angle()
		var turn := fposmod(normals[i].angle() - first, TAU)
		_parts.append({"at": length, "length": turn * wheel.z, "center": center, "radius": wheel.z, "angle": first})
		length += turn * wheel.z
		var next := wheels[(i + 1) % count]
		var start := center + normals[i] * wheel.z
		var end := Vector2(next.x, next.y) + normals[i] * next.z
		_parts.append({"at": length, "length": start.distance_to(end), "start": start,
			"along": start.direction_to(end), "normal": normals[i]})
		length += start.distance_to(end)


## Where a point is: how far along the line, and how far outside it.
func locate(point: Vector2) -> Vector2:
	var nearest := Vector2(0.0, INF)
	for part in _parts:
		var found := Vector2(0.0, INF)
		if part.has("radius"):
			var away: Vector2 = point - part["center"]
			var turned := fposmod(away.angle() - part["angle"] + 0.0001, TAU) - 0.0001
			if turned * part["radius"] <= part["length"] + 0.0001:
				found = Vector2(part["at"] + turned * part["radius"], away.length() - part["radius"])
		else:
			var away: Vector2 = point - part["start"]
			var along := away.dot(part["along"])
			if along >= -0.0001 and along <= part["length"] + 0.0001:
				found = Vector2(part["at"] + along, away.dot(part["normal"]))
		if absf(found.y) < absf(nearest.y):
			nearest = found
	return nearest


## The point at a place locate gives, and the outward direction there as an
## angle, as (z, y, angle).
func at(place: Vector2) -> Vector3:
	var along := fposmod(place.x, length)
	for part in _parts:
		if along > part["at"] + part["length"]:
			continue
		if part.has("radius"):
			var angle: float = part["angle"] + (along - part["at"]) / part["radius"]
			var point: Vector2 = part["center"] + Vector2.from_angle(angle) * (part["radius"] + place.y)
			return Vector3(point.x, point.y, angle)
		var on: Vector2 = part["start"] + part["along"] * (along - part["at"]) + part["normal"] * place.y
		return Vector3(on.x, on.y, (part["normal"] as Vector2).angle())
	return at(Vector2(0.0, place.y))


## For each vertex of a piece of the model, whose cube is centred at center:
## how far it goes in half a link ahead (towards the module's facing on the
## upper side) and then in half a link back, as x, y and z. Then, with the
## first, the turn of its normal about x, which is the opposite going back; with
## the second, which link it is on, from 1. Empty when none is a link's.
func steps_of(arrays: Array, slot: String, center: Vector3, type: ModuleType) -> Array[PackedVector4Array]:
	if slot != LINKS and not MIXED.has(slot):
		return []
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var places := {}
	var links := PackedByteArray()
	links.resize(vertices.size())
	for i in vertices.size():
		var point := vertices[i] + center
		if not places.has(point):
			places[point] = locate(Vector2(point.z, point.y))
		var outside: float = places[point].y
		links[i] = 1 if slot == LINKS or (outside >= -INSIDE and outside <= OUTSIDE
			and point.x >= ACROSS.x and point.x <= ACROSS.y) else 0
	if slot != LINKS:
		_keep_whole_triangles(links, arrays[Mesh.ARRAY_INDEX])
	if not links.has(1):
		return []
	var ahead := PackedVector4Array()
	var back := PackedVector4Array()
	ahead.resize(vertices.size())
	back.resize(vertices.size())
	var steps := {}
	for i in vertices.size():
		if links[i] == 0:
			continue
		var point := vertices[i] + center
		if not steps.has(point):
			var half := type.tread_pitch * 0.5
			var behind := _step(point, places[point], -half)
			behind.w = 1.0 + floorf(places[point].x / type.tread_pitch - type.tread_gap + roundf(length / type.tread_pitch))
			steps[point] = [_step(point, places[point], half), behind]
		ahead[i] = steps[point][0]
		back[i] = steps[point][1]
	return [ahead, back]


func _step(point: Vector3, place: Vector2, by: float) -> Vector4:
	var here := at(place)
	var there := at(place + Vector2(by, 0.0))
	return Vector4(0.0, there.y - point.y, there.x - point.z, -angle_difference(here.z, there.z))


## A triangle with a corner that is not a link's is not a link's at all, and
## neither is one that shares a corner with it, and so on.
static func _keep_whole_triangles(links: PackedByteArray, indices: Variant) -> void:
	var count: int = indices.size() if indices != null else links.size()
	var changed := true
	while changed:
		changed = false
		for first in range(0, count - 2, 3):
			var corners := [first, first + 1, first + 2]
			if indices != null:
				corners = [indices[first], indices[first + 1], indices[first + 2]]
			var on := links[corners[0]] + links[corners[1]] + links[corners[2]]
			if on == 1 or on == 2:
				changed = true
				for corner: int in corners:
					links[corner] = 0
