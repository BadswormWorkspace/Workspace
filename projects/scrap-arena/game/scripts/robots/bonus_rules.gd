class_name BonusRules
extends RefCounted

## The bonuses modules give each other by where they sit, the same for every
## robot. Neighbour bonuses go between linked modules that both give bonuses
## (intact or working); a circuit needs every module along it intact, so the
## first hit on one breaks it.
##   shielded      a module linked to one that shields its neighbours (armour)
##                 takes SHIELDED_DAMAGE of the damage that reaches it
##   paired        a weapon linked to another weapon deals PAIRED_DAMAGE
##   fire control  a weapon reached from a module that leads fire control (a
##                 head) through intact modules fires FIRE_CONTROL_INTERVAL as
##                 often, its interval shortened
## Pure functions over RobotModule, so tests need no scene.

const SHIELDED_DAMAGE := 0.75
const PAIRED_DAMAGE := 1.2
const FIRE_CONTROL_INTERVAL := 0.8

## The checks of the stages before bonuses turn them off.
static var enabled := true


## Sets every module's bonuses from the modules around it.
static func apply(modules: Array[RobotModule]) -> void:
	for module in modules:
		module.bonuses = 0
	if not enabled:
		return
	var links := RobotGraph.adjacency(modules)
	for i in modules.size():
		var module := modules[i]
		if not module.gives_bonuses():
			continue
		for j in links[i]:
			var other := modules[j]
			if not other.gives_bonuses():
				continue
			if other.type.shields_neighbours:
				module.bonuses |= RobotModule.SHIELDED
			if module.type.is_weapon() and other.type.is_weapon():
				module.bonuses |= RobotModule.PAIRED
	for i in modules.size():
		if modules[i].type.leads_fire_control and modules[i].counts_for_circuits():
			for j in _reached_through_intact(modules, links, i):
				if modules[j].type.is_weapon():
					modules[j].bonuses |= RobotModule.FIRE_CONTROL


## Indices of the intact modules reached from one through intact modules.
static func _reached_through_intact(modules: Array[RobotModule], links: Array[PackedInt32Array], start: int) -> PackedInt32Array:
	var reached := PackedInt32Array([start])
	var next := 0
	while next < reached.size():
		for neighbour in links[reached[next]]:
			if not reached.has(neighbour) and modules[neighbour].counts_for_circuits():
				reached.append(neighbour)
		next += 1
	return reached


## Short names of the bonuses a module holds, for the HUD.
static func names(module: RobotModule) -> PackedStringArray:
	var found := PackedStringArray()
	if module.has_bonus(RobotModule.SHIELDED):
		found.append("shielded")
	if module.has_bonus(RobotModule.PAIRED):
		found.append("paired")
	if module.has_bonus(RobotModule.FIRE_CONTROL):
		found.append("fire control")
	return found
