class_name DesignStats
extends RefCounted

## What a design comes to, worked out from the design alone: no robot is built
## and no node is made. The debug hangar shows these before and after an edit.

## The stats of a design, as a dictionary:
##   mass          kilograms, the sum of its modules' masses
##   top_speed     metres per second its locomotion reaches at its mobility
##   acceleration  metres per second each second, at its mobility
##   com           robot-space centre of mass, cube by cube, the same the game
##                 steers its wheels by (WheelMotion.center_of_mass_of); the
##                 zero vector without mass
##   com_height    the y of com, in metres
##   firepower     damage per second: for each weapon, the damage of a shot over
##                 the seconds between shots, at its level and with the bonuses
##                 its neighbours give it (see BonusRules)
## A module that overlaps an earlier one is left out, as a RobotBody leaves it
## out. A module not linked to the core is kept (a RobotBody drops it); the
## editor's designs are always linked. The design is not changed.
static func of(design: RobotDesign) -> Dictionary:
	var modules: Array[RobotModule] = []
	for module in DesignRules.modules_of(design.modules):
		if module != null:
			modules.append(module)
	BonusRules.apply(modules)
	var mass := 0.0
	var firepower := 0.0
	for module in modules:
		mass += module.mass()
		if module.type.is_weapon():
			firepower += module.damage() / module.fire_interval()
	var locomotion := RobotBody.locomotion_of(modules)
	var com := WheelMotion.center_of_mass_of(modules)
	return {
		"mass": mass,
		"top_speed": locomotion["top_speed"] * locomotion["mobility"],
		"acceleration": locomotion["acceleration"] * locomotion["mobility"],
		"com": com,
		"com_height": com.y,
		"firepower": firepower,
	}
