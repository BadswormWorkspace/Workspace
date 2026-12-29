class_name HoleRule
extends RefCounted

## The rule a hit digs by, on a robot's cubes (RobotBody.take_hit) as on a
## building piece's (CubeHits): the hit damages the cube it enters, and the
## damage left over goes to the standing cubes nearest the entry point, deeper
## along the shot sooner than to the sides, so a strong hit digs a hole twice
## as deep as it is wide. One rule, so robots and pieces cannot drift apart.

## How far a hit point is pushed along the shot to find the cube it entered.
const PROBE := 0.05
## Leftover damage goes to the standing cubes nearest the hit, measuring
## distance along the shot at this share, so a hole is twice as deep as wide.
const DEPTH_WEIGHT := 0.5
## How far from the hit, so measured, leftover damage can reach.
const REACH := 1.5


## The weighted distance from the entry point of a cube whose centre is at
## offset from it, for a shot along direction (a unit vector, or zero for a
## hit with no direction) on cubes of edge cell: its distance across the shot,
## and along it at DEPTH_WEIGHT. INF for a cube behind the surface, its centre
## more than half a cube back along the shot.
static func distance(offset: Vector3, direction: Vector3, cell: float) -> float:
	var along := offset.dot(direction)
	if along < -cell * 0.5:
		return INF
	var across := offset - direction * along
	return sqrt(across.length_squared() + pow(along * DEPTH_WEIGHT, 2.0))
