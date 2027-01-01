class_name Explosion
extends RefCounted

## The rule of a blast (docs/scrap-arena/chains-plan.md, Task 2): what is dealt
## at a distance from its centre, behind what stands between. It knows no level:
## Reactor.blast_at applies it to one.

## What each standing cube on the line lets through of the damage (D1).
const SHIELD_SHARE := 0.5
## What a brick cube lets through instead to the cubes of buildings behind it:
## brick crumbles, so it hardly protects them
## (docs/scrap-arena/brick-and-sheet-metal-design.md).
const BRICK_SHARE := 0.9
## A line this near a box's faces, in metres, only touches it (crossed).
const TOUCH := 0.001


## The damage at a distance from the centre, linear to 0 at the radius, with so
## many cubes crossed that let SHIELD_SHARE through and so many that let
## BRICK_SHARE. It is the amount before the material of what takes it.
static func damage_at(reaction: Reaction, distance: float, crossed_cubes: int, crossed_brick := 0) -> float:
	if distance >= reaction.blast_radius:
		return 0.0
	return reaction.blast_damage * (1.0 - distance / reaction.blast_radius) \
		* pow(SHIELD_SHARE, crossed_cubes) * pow(BRICK_SHARE, crossed_brick)


## The speed it gives a loose body at a distance, in metres per second: with
## the damage's fall-off, and nothing shields from it.
static func push_at(reaction: Reaction, distance: float) -> float:
	if distance >= reaction.blast_radius:
		return 0.0
	return reaction.blast_push * (1.0 - distance / reaction.blast_radius)


## How many of the boxes the line between two points goes through the inside of,
## all in the same space. A box it only touches, at a face, an edge or a corner,
## within TOUCH, does not count.
static func crossed(from: Vector3, to: Vector3, boxes: Array[AABB]) -> int:
	var count := 0
	for box in boxes:
		if box.grow(-TOUCH).intersects_segment(from, to) != null:
			count += 1
	return count
