class_name Debris
extends RigidBody3D

## Pieces that came off a robot. Whole modules keep their types so stage 5 can
## turn them into salvage; the remaining cubes of a destroyed module come off
## with no type, as scrap.

var module_types: Array[ModuleType] = []
var scrap_cubes := 0
