class_name ArenaLayout
extends RefCounted

## What a level of the arena sets, as it built it: the spots the arena puts the
## player, the dummy and the enemies at, the two spots that checks and captures
## stage an enemy from, the area a robot can drive in, the designs the player
## can choose and what the hint calls them, the waves of a run, whether a dummy
## stands there and its design, and its largest building. Each level of the
## arena returns one (see M1Level and DistrictLevel).

## Where the player's robot starts, facing -Z.
var player_spawn := Vector3.ZERO
## Where the dummy starts, and where a new one first looks for room. Unused in
## a level with no dummy.
var dummy_spawn := Vector3.ZERO
## Where the enemy in each place of a wave first appears.
var enemy_spawns: Array[Vector3] = []
## Where stage_enemy puts the player: from the first an enemy ahead has a clear
## line at any range, from the second an enemy behind.
var enemy_view_spot := Vector3.ZERO
var enemy_behind_view_spot := Vector3.ZERO
## The drivable area: from the floor up to the top of the perimeter.
var bounds := AABB()
## The designs keys 1, 2... choose, as paths. The first is the one the player
## starts with when none is chosen.
var player_designs: Array[String] = []
## What the hint on the screen calls each of those designs, by path.
var design_labels := {}
## The waves of a run, in order: each an Array[String] of enemy-type paths, one
## enemy of each entry. The last is the final wave, which brings the leader.
var waves: Array = []
## The only wave of a bench run (DevRunOptions.is_bench), as an entry of waves.
## Empty, a bench has the level's waves.
var bench_wave: Array[String] = []
## Whether a target dummy stands in the level, and its design, as a path.
var has_dummy := true
var dummy_design := ""
## The level's largest building, which the collapse bench brings down (see
## DevRunOptions): the M1 house, the district's workshop.
var largest_building: Building
