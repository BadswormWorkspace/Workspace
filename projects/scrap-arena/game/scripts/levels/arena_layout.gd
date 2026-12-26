class_name ArenaLayout
extends RefCounted

## Where things start in an arena, as its level built them: the spots the
## arena puts the player, the dummy and the enemies at, the two spots that
## checks and captures stage an enemy from, and the area a robot can drive in.
## Each level of the arena returns one (see M1Level and DistrictLevel).

## Where the player's robot starts, facing -Z.
var player_spawn := Vector3.ZERO
## Where the dummy starts, and where a new one first looks for room.
var dummy_spawn := Vector3.ZERO
## Where the enemy in each place of a wave first appears.
var enemy_spawns: Array[Vector3] = []
## Where stage_enemy puts the player: from the first an enemy ahead has a clear
## line at any range, from the second an enemy behind.
var enemy_view_spot := Vector3.ZERO
var enemy_behind_view_spot := Vector3.ZERO
## The drivable area: from the floor up to the top of the perimeter.
var bounds := AABB()
