class_name StandInField
extends Node

## The buildings of a level that stand in for real ones while they are far from
## the player (StandIn), and the radius inside which every building must be
## real (cube structures plan 1c, D2 and D3). In this plan only the scale
## bench uses it (D1).

## What a blast or a fire reaches beyond the farthest shot, in metres: the
## largest blast radius in the chains plan's first values, the storage tank's
## 8 m, plus the largest spread radius there, rubber's 2.5 m
## (docs/scrap-arena/chains-plan.md). No blast or fire exists in the game yet;
## the chains plan on cubes replaces this with the largest radius in its
## reaction data.
const BLAST_AND_FIRE_MARGIN := 10.5
## The enemy types, read as ModuleCatalog reads its folder.
const ENEMIES_DIR := "res://data/enemies"


## The farthest a damaging thing can reach from the player, in metres,
## computed from the data at each call (D2): the fastest shot of every module
## type in ModuleCatalog for the projectiles' lifetime (ProjectileSystem.LIFETIME),
## plus the farthest an enemy type attacks from (an enemy's shot starts up to
## there from the player and flies toward and past them), plus
## BLAST_AND_FIRE_MARGIN.
static func real_radius() -> float:
	var speed := 0.0
	for type in ModuleCatalog.all_types():
		speed = maxf(speed, type.projectile_speed)
	return speed * ProjectileSystem.LIFETIME + _farthest_attack() + BLAST_AND_FIRE_MARGIN


## The highest max_attack_range of the enemy types in ENEMIES_DIR. Exported
## builds list resources as "<name>.tres.remap".
static func _farthest_attack() -> float:
	var reach := 0.0
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var enemy := load(ENEMIES_DIR.path_join(file_name)) as EnemyType
		if enemy == null:
			push_error("Not an EnemyType: %s" % file_name)
			continue
		reach = maxf(reach, enemy.max_attack_range)
	return reach
