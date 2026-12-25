class_name RobotGraph
extends RefCounted

## Which modules hold together. Two modules are linked when their footprints
## share a face and neither has that face blocked. A module links through its
## whole footprint, lost cubes included, until it is destroyed. Pure functions,
## so tests need no scene.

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
				if modules[i].is_face_open(direction) and modules[other].is_face_open(-direction):
					neighbours.append(other)
		links.append(neighbours)
	return links


## Groups of linked modules, as lists of indices.
static func components(modules: Array[RobotModule]) -> Array[PackedInt32Array]:
	var links := adjacency(modules)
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
