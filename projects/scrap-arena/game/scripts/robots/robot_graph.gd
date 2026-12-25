class_name RobotGraph
extends RefCounted

## Which blocks hold together. Two blocks are linked when they share a face
## and neither has that face blocked. Pure functions, so tests need no scene.

const DIRECTIONS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


## For each block, the indices of the blocks it is linked to.
static func adjacency(blocks: Array[RobotBlock]) -> Array[PackedInt32Array]:
	var owner_by_cell := {}
	for i in blocks.size():
		for occupied in blocks[i].occupied_cells():
			owner_by_cell[occupied] = i
	var links: Array[PackedInt32Array] = []
	for i in blocks.size():
		var neighbours := PackedInt32Array()
		for occupied in blocks[i].occupied_cells():
			for direction in DIRECTIONS:
				var other: int = owner_by_cell.get(occupied + direction, -1)
				if other < 0 or other == i or neighbours.has(other):
					continue
				if blocks[i].is_face_open(direction) and blocks[other].is_face_open(-direction):
					neighbours.append(other)
		links.append(neighbours)
	return links


## Groups of linked blocks, as lists of indices.
static func components(blocks: Array[RobotBlock]) -> Array[PackedInt32Array]:
	var links := adjacency(blocks)
	var seen := PackedByteArray()
	seen.resize(blocks.size())
	var groups: Array[PackedInt32Array] = []
	for start in blocks.size():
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
