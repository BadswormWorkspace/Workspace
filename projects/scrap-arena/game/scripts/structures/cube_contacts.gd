class_name CubeContacts
extends RefCounted

## Where building pieces rest on each other and on the ground, read by
## geometry on their cubes: the lowest face of a cube of the upper piece on
## the highest face of a cube of the lower one, and the lowest faces of a
## piece's bottom cubes on the level's static ground. Pieces may be turned by
## any angle and lie sloped. A piece without cubes (D12), as the M1 arena's
## boxes, counts as one cube, cell Vector3i.ZERO, its box. The building finds
## these once, when it is built (D8), and gives them to its SupportGraph.

## Most bodies a ray down from a bottom cube passes through, building pieces
## all of them, before it gives up looking for the ground under it.
const PIECES_UNDER := 8
## Most bodies the query round a piece's box reports, when looking whether any
## static ground lies there at all (see ground_cells).
const NEAR_BODIES := 32
## Two faces whose boxes in plan view overlap by less than this on either axis,
## in metres, only touch: between does not work out their contact. The overlap
## of the faces lies inside that of their boxes, so it is less than EPSILON
## across and never a contact (face_contact); half of EPSILON leaves the other
## half to rounding.
const TOUCH := SupportGraph.EPSILON / 2.0


## The contacts where a cube of top rests on a cube of below, as
## [top_cell, below_cell, points], points being the corners of the contact
## in world x and z (see face_contact). Only the cubes in the box where the
## two pieces' boxes meet are read, and faces that only touch, as a cell's
## neighbours do, are passed over (TOUCH).
static func between(top: BuildingPiece, below: BuildingPiece) -> Array:
	var contacts := []
	var region := top.box().grow(SupportGraph.EPSILON).intersection(below.box().grow(SupportGraph.EPSILON))
	if region.size == Vector3.ZERO:
		return contacts
	var lows := faces(top, false, region)
	var highs := faces(below, true, region)
	if lows.is_empty() or highs.is_empty():
		return contacts
	# The highest faces by the 0.5 m squares of plan view they cover.
	var buckets := {}
	for i in highs.size():
		for key in _buckets((highs[i][2] as Rect2).grow(SupportGraph.EPSILON)):
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(i)
	for low: Array in lows:
		var rect: Rect2 = low[2]
		var near := {}
		for key in _buckets(rect):
			for i: int in buckets.get(key, []):
				near[i] = true
		var candidates := near.keys()
		candidates.sort()
		for i: int in candidates:
			var high: Array = highs[i]
			# Without size where the boxes do not meet. This skip saves time only:
			# face_contact gives such a pair nothing, so no test fails without it.
			var shared := (high[2] as Rect2).intersection(rect).size
			if shared.x < TOUCH or shared.y < TOUCH:
				continue
			var points := face_contact(low[1], high[1])
			if not points.is_empty():
				contacts.append([low[0], high[0], points])
	return contacts


## The cells of a piece whose lowest face lies on the level's static ground:
## a StaticBody3D on Layers.WORLD that is not a BuildingPiece, its surface
## within SupportGraph.EPSILON of the face, found by a ray straight down
## through the middle of the face of each bottom cube. The piece must be in
## the tree. A first query round the piece's box skips the rays where no
## static ground lies near it at all, as under a floor slab on pillars.
static func ground_cells(piece: BuildingPiece) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	if not piece.is_inside_tree():
		return cells
	var space := piece.get_world_3d().direct_space_state
	var near := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	var box := piece.box().grow(SupportGraph.EPSILON)
	shape.size = box.size
	near.shape = shape
	near.transform = Transform3D(Basis.IDENTITY, box.get_center())
	near.collision_mask = Layers.WORLD
	near.exclude = [piece.get_rid()]
	var bodies := space.intersect_shape(near, NEAR_BODIES)
	if bodies.size() < NEAR_BODIES and not bodies.any(func(hit: Dictionary) -> bool: return _is_ground(hit["collider"])):
		return cells
	for face: Array in faces(piece, false, box):
		var corners: PackedVector3Array = face[1]
		var middle := (corners[0] + corners[1] + corners[2] + corners[3]) / 4.0
		if _ground_under(space, piece, middle):
			cells.append(face[0])
	return cells


## The exposed lowest faces (highest, with up) of a piece's standing cubes
## within region, in the world: each [cell, its four corners in order, the
## box of the corners in plan view]. A cube's lowest face is the face of its
## cell whose normal points most nearly down in the world; it is exposed when
## the piece has no standing cube beyond it. A piece without cubes has one,
## cell Vector3i.ZERO, the bottom (or top) of its box.
static func faces(piece: BuildingPiece, up: bool, region: AABB) -> Array:
	var found := []
	if piece.cubes == null:
		var box := piece.box()
		var y := box.end.y if up else box.position.y
		var corners := PackedVector3Array([Vector3(box.position.x, y, box.position.z), Vector3(box.end.x, y, box.position.z),
			Vector3(box.end.x, y, box.end.z), Vector3(box.position.x, y, box.end.z)])
		found.append([Vector3i.ZERO, corners, _plan_box(corners)])
		return found
	var place := piece.global_transform
	var basis := place.basis
	var axis := 0
	for i in 3:
		if absf(basis[i].y) > absf(basis[axis].y):
			axis = i
	var side := 1 if (basis[axis].y > 0.0) == up else -1
	var step := Vector3i.ZERO
	step[axis] = side
	var size := piece.type.size
	var grid := Vector3i((size / PieceType.CELL).round())
	var local := place.affine_inverse() * region
	var low := Vector3i(((local.position + size / 2.0) / PieceType.CELL).floor()).clamp(Vector3i.ZERO, grid - Vector3i.ONE)
	var high := Vector3i(((local.end + size / 2.0) / PieceType.CELL).ceil() - Vector3.ONE).clamp(Vector3i.ZERO, grid - Vector3i.ONE)
	var across := [(axis + 1) % 3, (axis + 2) % 3]
	for y in range(low.y, high.y + 1):
		for z in range(low.z, high.z + 1):
			for x in range(low.x, high.x + 1):
				var cell := Vector3i(x, y, z)
				if not piece.cubes.is_standing(cell) or piece.cubes.is_standing(cell + step):
					continue
				var corner := -size / 2.0 + Vector3(cell) * PieceType.CELL
				corner[axis] += PieceType.CELL if side > 0 else 0.0
				var u := Vector3.ZERO
				u[across[0]] = PieceType.CELL
				var v := Vector3.ZERO
				v[across[1]] = PieceType.CELL
				var corners := PackedVector3Array([place * corner, place * (corner + u), place * (corner + u + v), place * (corner + v)])
				found.append([cell, corners, _plan_box(corners)])
	return found


## Where a face lying above rests on a face below, both given by their four
## corners in the world: the part of where they overlap in plan view in which
## the upper face is within SupportGraph.EPSILON of the lower, as the corners
## of a polygon in world x and z; empty where they do not meet, or meet over
## less than EPSILON across in plan view, as a face beside another, or not
## within EPSILON anywhere, as a gap. Level faces meet over all their overlap
## or nowhere; a tilted face meeting an edge meets along that edge, over the
## strip where the two are within EPSILON, however thin, at any angle between
## the faces up to where a face is itself under EPSILON across in plan view,
## as a face beside another: acos(EPSILON / 0.5) = 88.85 degrees for a 0.5 m
## cell face.
static func face_contact(upper: PackedVector3Array, lower: PackedVector3Array) -> PackedVector2Array:
	var none := PackedVector2Array()
	# Worked out round a corner of the upper face: vectors hold 32-bit numbers,
	# too coarse for areas and offsets read from the world's origin over about
	# a kilometre away (issue #107).
	var origin := upper[0]
	var near_upper := _moved(upper, -origin)
	var near_lower := _moved(lower, -origin)
	var a := _height_plane(near_upper)
	var b := _height_plane(near_lower)
	if a.is_empty() or b.is_empty():
		return none
	var overlap := _plan(near_upper)
	var clip := _plan(near_lower)
	var turn := signf(_area(clip))
	for i in clip.size():
		var from := clip[i]
		var edge := clip[(i + 1) % clip.size()] - from
		# Inside is to the left of each edge of a counter-clockwise polygon.
		var normal := Vector2(edge.y, -edge.x) * turn
		overlap = _clip(overlap, normal, -normal.dot(from))
		if overlap.size() < 3:
			return none
	# Faces side by side overlap less than EPSILON across in plan view, as the
	# box graph had it. The test is on the overlap, before the gap clip below:
	# the strip that clip leaves along an edge is EPSILON / tan(a) wide, a the
	# angle between the faces, so it would drop every edge past 45 degrees.
	if _width(overlap) < SupportGraph.EPSILON:
		return none
	# The gap between the faces over a point p of plan view, gap = g . p + c.
	var g := Vector2(b[0] - a[0], b[1] - a[1])
	var c := a[2] - b[2]
	overlap = _clip(overlap, g, c - SupportGraph.EPSILON)
	overlap = _clip(overlap, -g, -c - SupportGraph.EPSILON)
	if overlap.size() < 3:
		return none
	for i in overlap.size():
		overlap[i] += Vector2(origin.x, origin.z)
	return overlap


## The contact of a box resting on another, as face_contact gives it for
## their bottom and top faces: as two pieces without cubes meet.
static func box_contact(upper: AABB, lower: AABB) -> PackedVector2Array:
	var bottom := PackedVector3Array([upper.position, Vector3(upper.end.x, upper.position.y, upper.position.z),
		Vector3(upper.end.x, upper.position.y, upper.end.z), Vector3(upper.position.x, upper.position.y, upper.end.z)])
	var y := lower.end.y
	var top := PackedVector3Array([Vector3(lower.position.x, y, lower.position.z), Vector3(lower.end.x, y, lower.position.z),
		Vector3(lower.end.x, y, lower.end.z), Vector3(lower.position.x, y, lower.end.z)])
	return face_contact(bottom, top)


## Whether the ray straight down through point, from EPSILON above it to
## EPSILON below, meets the static ground, passing through building pieces.
static func _ground_under(space: PhysicsDirectSpaceState3D, piece: BuildingPiece, point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * SupportGraph.EPSILON,
		point + Vector3.DOWN * SupportGraph.EPSILON, Layers.WORLD, [piece.get_rid()])
	ray.hit_from_inside = true
	for i in PIECES_UNDER:
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return false
		if _is_ground(hit["collider"]):
			return true
		var exclude := ray.exclude
		exclude.append(hit["rid"])
		ray.exclude = exclude
	return false


static func _is_ground(body: Variant) -> bool:
	return body is StaticBody3D and not body is BuildingPiece


## A face's height over plan view as [u, w, k]: y = k - u x - w z; empty for a
## face standing on its edge.
static func _height_plane(corners: PackedVector3Array) -> PackedFloat64Array:
	var normal := (corners[1] - corners[0]).cross(corners[3] - corners[0])
	if absf(normal.y) < 1e-6 * normal.length():
		return PackedFloat64Array()
	var u := normal.x / normal.y
	var w := normal.z / normal.y
	return PackedFloat64Array([u, w, corners[0].y + u * corners[0].x + w * corners[0].z])


static func _moved(corners: PackedVector3Array, by: Vector3) -> PackedVector3Array:
	var moved := PackedVector3Array()
	for corner in corners:
		moved.append(corner + by)
	return moved


static func _plan(corners: PackedVector3Array) -> PackedVector2Array:
	var plan := PackedVector2Array()
	for corner in corners:
		plan.append(Vector2(corner.x, corner.z))
	return plan


static func _plan_box(corners: PackedVector3Array) -> Rect2:
	var low := Vector2(corners[0].x, corners[0].z)
	var high := low
	for corner in corners:
		low = low.min(Vector2(corner.x, corner.z))
		high = high.max(Vector2(corner.x, corner.z))
	return Rect2(low, high - low)


## The 0.5 m squares of plan view a box in it covers.
static func _buckets(rect: Rect2) -> Array[Vector2i]:
	var first := Vector2i((rect.position / PieceType.CELL).floor())
	var last := Vector2i((rect.end / PieceType.CELL).floor())
	var keys: Array[Vector2i] = []
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			keys.append(Vector2i(x, z))
	return keys


## The part of a convex polygon where normal . p + offset <= 0.
static func _clip(polygon: PackedVector2Array, normal: Vector2, offset: float) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for i in polygon.size():
		var p := polygon[i]
		var q := polygon[(i + 1) % polygon.size()]
		var dp := normal.dot(p) + offset
		var dq := normal.dot(q) + offset
		if dp <= 0.0:
			kept.append(p)
		if (dp < 0.0 and dq > 0.0) or (dp > 0.0 and dq < 0.0):
			kept.append(p + (q - p) * (dp / (dp - dq)))
	return kept


## Twice the signed area of a polygon: positive counter-clockwise.
static func _area(polygon: PackedVector2Array) -> float:
	var area := 0.0
	for i in polygon.size():
		area += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return area


## The width of a convex polygon: the least, over its edges, of how far its
## farthest corner lies from the edge's line; 0 for one that is a point, as
## where two turned faces meet at one corner.
static func _width(polygon: PackedVector2Array) -> float:
	var width := INF
	for i in polygon.size():
		var edge := polygon[(i + 1) % polygon.size()] - polygon[i]
		if edge.length() < 1e-9:
			continue
		var normal := Vector2(-edge.y, edge.x).normalized()
		var far := 0.0
		for p in polygon:
			far = maxf(far, absf(normal.dot(p - polygon[i])))
		width = minf(width, far)
	return width if width < INF else 0.0
