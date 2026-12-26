class_name Debris
extends RigidBody3D

## Pieces that came off a robot. Whole modules keep their types so stage 5 can
## turn them into salvage; the remaining cubes of a destroyed module come off
## with no type, as scrap.

var module_types: Array[ModuleType] = []
## The upgrade level of each module in module_types.
var module_levels: Array[int] = []
var scrap_cubes := 0
## The middle of its pieces, in its own space, where it was when it came off.
var local_center := Vector3.ZERO
## How far its pieces reach from that middle, in metres.
var radius := 0.5
## Where each of its cubes is, in its own space.
var cube_points := PackedVector3Array()
## Set by the arena when the pieces can be collected (see Salvage).
var salvage := false


## The middle of its pieces in the world.
func center_global() -> Vector3:
	return global_transform * local_center


## The cube nearest a world point across the floor, in the world.
func nearest_cube_global(point: Vector3) -> Vector3:
	var best := center_global()
	var best_distance := INF
	for local in cube_points:
		var at := global_transform * local
		var distance := Vector2(at.x - point.x, at.z - point.z).length_squared()
		if distance < best_distance:
			best = at
			best_distance = distance
	return best
