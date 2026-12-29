class_name SupportGraph
extends RefCounted

## Which pieces of a structure still stand, read on their cubes. A piece
## stands while it keeps a cube on the ground, or while its centre of mass
## (D7) lies inside the area spanned by its contacts with standing pieces,
## further than EPSILON from its edge: a floor stands on three of its four
## corner pillars, or on two at opposite corners, but not on the two of one
## side; a piece with its centre right on the edge of that area, such as a
## pillar half on a floor, does not stand. A contact is where a cube of one
## piece rests on a cube of another (CubeContacts), found once when the
## building is built and only lost after (D8): as cubes are destroyed
## (drop_cells), or move to a part of their piece (split). Only resting
## counts; nothing hangs from its side. Pure logic, so tests can drive it
## without physics.

## Tolerance, in metres, for faces meeting; a centre must be further than this
## inside its area.
const EPSILON := 0.01

## By piece: its cells on the ground (a set), its centre of mass in plan view,
## and how high its lowest standing cube is (the order settle reads them in).
var _ground := {}
var _centres := {}
var _bottoms := {}
## The contacts of each piece resting on another, by the upper piece's id and
## then the lower's: each [top_cell, below_cell, points]. And, by the lower
## piece's id, the set of the pieces resting on it.
var _contacts := {}
var _above := {}
## The convex hull of the points of every contact between two pieces, by the
## upper piece's id and then the lower's: what settle reads.
var _hulls := {}


## Adds a piece, with its cells on the ground and its centre of mass in plan
## view, and bottom, the height of its lowest standing cube (the order settle
## reads pieces in). Adding a piece again sets these anew and keeps its
## contacts.
func add(id: int, ground_cells: Array[Vector3i], centre: Vector2, bottom := 0.0) -> void:
	var ground := {}
	for cell in ground_cells:
		ground[cell] = true
	_ground[id] = ground
	_centres[id] = centre
	_bottoms[id] = bottom
	if not _contacts.has(id):
		_contacts[id] = {}
		_hulls[id] = {}
	if not _above.has(id):
		_above[id] = {}


## Adds the contacts where cubes of top_id rest on cubes of below_id, each
## [top_cell, below_cell, points] (CubeContacts.between).
func add_contacts(top_id: int, below_id: int, contacts: Array) -> void:
	if contacts.is_empty() or not has(top_id) or not has(below_id) or top_id == below_id:
		return
	var by_below: Dictionary = _contacts[top_id]
	if not by_below.has(below_id):
		by_below[below_id] = []
	(by_below[below_id] as Array).append_array(contacts)
	(_above[below_id] as Dictionary)[top_id] = true
	_rehull(top_id, below_id)


## Forgets cells of a piece, its cubes destroyed: their contacts, from above
## and below, and their ground are gone.
func drop_cells(id: int, cells: Array[Vector3i]) -> void:
	if cells.is_empty() or not has(id):
		return
	var gone := {}
	for cell in cells:
		gone[cell] = true
		(_ground[id] as Dictionary).erase(cell)
	for below: int in (_contacts[id] as Dictionary).keys():
		_keep(id, below, func(contact: Array) -> bool: return not gone.has(contact[0]))
	for top: int in (_above[id] as Dictionary).keys():
		_keep(top, id, func(contact: Array) -> bool: return not gone.has(contact[1]))


## Moves the contacts and ground of cells of a piece to a part made of them,
## added if it is not yet in the graph (with the piece's bottom and centre
## until set_centre and set_bottom give its own).
func split(id: int, part_id: int, cells: Array[Vector3i]) -> void:
	if not has(id):
		return
	if not has(part_id):
		add(part_id, [], _centres[id], _bottoms[id])
	var moving := {}
	for cell in cells:
		moving[cell] = true
		if (_ground[id] as Dictionary).has(cell):
			(_ground[id] as Dictionary).erase(cell)
			(_ground[part_id] as Dictionary)[cell] = true
	for below: int in (_contacts[id] as Dictionary).keys():
		var moved := _keep(id, below, func(contact: Array) -> bool: return not moving.has(contact[0]))
		add_contacts(part_id, below, moved)
	for top: int in (_above[id] as Dictionary).keys():
		var moved := _keep(top, id, func(contact: Array) -> bool: return not moving.has(contact[1]))
		add_contacts(top, part_id, moved)


## A piece's centre of mass in plan view (D7), in world x and z.
func set_centre(id: int, centre: Vector2) -> void:
	if has(id):
		_centres[id] = centre


## How high a piece's lowest standing cube is, in metres.
func set_bottom(id: int, bottom: float) -> void:
	if has(id):
		_bottoms[id] = bottom


## Takes a piece out, with every contact from above and below.
func remove(id: int) -> void:
	if not has(id):
		return
	for below: int in (_contacts[id] as Dictionary):
		(_above[below] as Dictionary).erase(id)
	for top: int in (_above[id] as Dictionary):
		(_contacts[top] as Dictionary).erase(id)
		(_hulls[top] as Dictionary).erase(id)
	for table: Dictionary in [_ground, _centres, _bottoms, _contacts, _above, _hulls]:
		table.erase(id)


func has(id: int) -> bool:
	return _ground.has(id)


func size() -> int:
	return _ground.size()


## The cells of a piece the graph holds: those on the ground and those in its
## contacts, from above and below, each once.
func cells_of(id: int) -> Array[Vector3i]:
	var cells := {}
	if not has(id):
		return []
	for cell: Vector3i in _ground[id]:
		cells[cell] = true
	for below: int in _contacts[id]:
		for contact: Array in _contacts[id][below]:
			cells[contact[0]] = true
	for top: int in _above[id]:
		for contact: Array in _contacts[top][id]:
			cells[contact[1]] = true
	var listed: Array[Vector3i] = []
	listed.assign(cells.keys())
	return listed


## The pieces a piece rests on, standing or not, by id.
func rests_on(id: int) -> Array[int]:
	var below: Array[int] = []
	if has(id):
		below.assign((_contacts[id] as Dictionary).keys())
		below.sort()
	return below


func on_ground(id: int) -> bool:
	return has(id) and not (_ground[id] as Dictionary).is_empty()


## Removes the pieces that no longer stand and returns them, lowest first, by
## their lowest standing cubes (then by id). A piece is read once the pieces
## it might rest on have been, so lowest first; a piece lower than what holds
## it, as one resting on a pillar that stands on a block, is read again once
## the rest have been.
func settle() -> Array[int]:
	var order: Array[int] = []
	order.assign(_ground.keys())
	order.sort_custom(func(a: int, b: int) -> bool:
		return _bottoms[a] < _bottoms[b] or _bottoms[a] == _bottoms[b] and a < b)
	var standing := {}
	var pending := order
	while true:
		var left: Array[int] = []
		for id in pending:
			if _stands(id, standing):
				standing[id] = true
			else:
				left.append(id)
		var done := left.size() == pending.size()
		pending = left
		if done or pending.is_empty():
			break
	for id in pending:
		remove(id)
	return pending


func _stands(id: int, standing: Dictionary) -> bool:
	if on_ground(id):
		return true
	var points := PackedVector2Array()
	var hulls: Dictionary = _hulls[id]
	for below: int in hulls:
		if standing.has(below):
			points.append_array(hulls[below])
	if points.is_empty():
		return false
	return _inside_hull(_centres[id], points)


## Keeps the contacts of top on below that keep says to keep, and returns the
## others; a pair left with none is forgotten.
func _keep(top: int, below: int, keep: Callable) -> Array:
	var by_below: Dictionary = _contacts[top]
	var kept := []
	var others := []
	for contact: Array in by_below.get(below, []):
		if keep.call(contact):
			kept.append(contact)
		else:
			others.append(contact)
	if others.is_empty():
		return others
	if kept.is_empty():
		by_below.erase(below)
		(_hulls[top] as Dictionary).erase(below)
		(_above[below] as Dictionary).erase(top)
	else:
		by_below[below] = kept
		_rehull(top, below)
	return others


func _rehull(top: int, below: int) -> void:
	var points := PackedVector2Array()
	for contact: Array in _contacts[top][below]:
		points.append_array(contact[2])
	(_hulls[top] as Dictionary)[below] = Geometry2D.convex_hull(points)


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
