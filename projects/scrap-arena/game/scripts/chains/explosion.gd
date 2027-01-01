class_name Explosion
extends RefCounted

## The rule of a blast (docs/scrap-arena/chains-plan.md, Task 2): what is dealt
## at a distance from its centre, behind what stands between. It knows no level:
## Reactor.blast_at applies it to one.

## What each standing cube on the line lets through of the damage (D1).
const SHIELD_SHARE := 0.5
## A line this near a box's faces, in metres, only touches it (crossed).
const TOUCH := 0.001


## The damage at a distance from the centre with so many cubes crossed: linear
## to 0 at the radius.
static func damage_at(reaction: Reaction, distance: float, crossed_cubes: int) -> float:
	if distance >= reaction.blast_radius:
		return 0.0
	return reaction.blast_damage * (1.0 - distance / reaction.blast_radius) * pow(SHIELD_SHARE, crossed_cubes)


## The speed it gives a loose body at a distance, in metres per second: with
## the damage's fall-off, and nothing shields from it.
static func push_at(reaction: Reaction, distance: float) -> float:
	if distance >= reaction.blast_radius:
		return 0.0
	return reaction.blast_push * (1.0 - distance / reaction.blast_radius)


## How many of the boxes the line between two points goes through the inside of,
## all in the same space, leaving out those at the indices in skip. A box it
## only touches, at a face, an edge or a corner, within TOUCH, does not count.
static func crossed(from: Vector3, to: Vector3, boxes: Array[AABB], skip: Array[int]) -> int:
	var count := 0
	for i in boxes.size():
		if not skip.has(i) and boxes[i].grow(-TOUCH).intersects_segment(from, to) != null:
			count += 1
	return count
