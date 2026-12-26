class_name RobotGraph
extends RefCounted

## Which modules hold together. Two modules are linked when their footprints
## share a face and neither has that face blocked. A module links through its
## whole footprint, lost cubes included, until it is destroyed. A module on a
## rotating joint links only to its joint and to other modules on that joint:
## once the joint turns, touching the hull in the design pose means nothing.
## Pure functions, so tests need no scene.
##
## The joints are the graph's moving edges: the links between a joint and the
## modules it carries. A joint that gives way cuts those links (components'
## given_way), and what is left with no path to the core comes off. A brace
## (ModuleType.braces) links across a joint as well, a rigid edge bridging it:
## what the joint carries then keeps a path when the joint gives way, and the
## joint cannot move (is_bridged). No module in play is a brace and no joint in
## play gives way, so every robot in play keeps the rule above; the mount bench
## uses both.

const DIRECTIONS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


## For each module, the indices of the modules it is linked to.
static func adjacency(modules: Array[RobotModule]) -> Array[PackedInt32Array]:
	var owner_by_cell := {}
	for i in modules.size():
		for cell in modules[i].footprint:
			owner_by_cell[cell] = i
	var links: Array[PackedInt32Array] = []
	for i in modules.size():
		var neighbours := PackedInt32Array()
		for cell in modules[i].footprint:
			for direction in DIRECTIONS:
				var other: int = owner_by_cell.get(cell + direction, -1)
				if other < 0 or other == i or neighbours.has(other):
					continue
				if not _same_part(modules[i], modules[other]):
					continue
				if modules[i].is_face_open(direction) and modules[other].is_face_open(-direction):
					neighbours.append(other)
		links.append(neighbours)
	return links


static func _same_part(a: RobotModule, b: RobotModule) -> bool:
	return a.mount == b.mount or a.mount == b or b.mount == a or a.type.braces or b.type.braces


## Groups of linked modules, as lists of indices. The joints whose indices are
## in given_way have given way: each no longer holds the modules mounted on it,
## which stay only through another path, such as a brace.
static func components(modules: Array[RobotModule], given_way := PackedInt32Array()) -> Array[PackedInt32Array]:
	var links := adjacency(modules)
	for joint in given_way:
		_cut(modules, links, joint)
	var seen := PackedByteArray()
	seen.resize(modules.size())
	var groups: Array[PackedInt32Array] = []
	for start in modules.size():
		if seen[start]:
			continue
		var group := PackedInt32Array([start])
		seen[start] = 1
		var next := 0
		while next < group.size():
			for neighbour in links[group[next]]:
				if not seen[neighbour]:
					seen[neighbour] = 1
					group.append(neighbour)
			next += 1
		groups.append(group)
	return groups


## True when what a joint carries keeps a path to the joint without the
## joint's own links: a rigid link bridges it, so it cannot move. False for a
## joint that carries nothing. The joints in given_way have given way too.
static func is_bridged(modules: Array[RobotModule], joint: int, given_way := PackedInt32Array()) -> bool:
	var cut := given_way.duplicate()
	if not cut.has(joint):
		cut.append(joint)
	for group in components(modules, cut):
		if group.has(joint):
			for i in group:
				if modules[i].mount == modules[joint]:
					return true
	return false


## Removes the links between a joint and the modules mounted on it.
static func _cut(modules: Array[RobotModule], links: Array[PackedInt32Array], joint: int) -> void:
	for i in modules.size():
		if modules[i].mount == modules[joint]:
			links[i] = _without(links[i], joint)
			links[joint] = _without(links[joint], i)


static func _without(indices: PackedInt32Array, removed: int) -> PackedInt32Array:
	var kept := PackedInt32Array()
	for i in indices:
		if i != removed:
			kept.append(i)
	return kept
