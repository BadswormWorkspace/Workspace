class_name DebugHangarCatalog
extends RefCounted

## What the debug hangar offers to mount: every module type there is, bar the
## parts of a base and the core, at each upgrade level, none of it running out.

## Every module on offer as {"type": StringName, "level": int, "count": 1}, the
## shape of Inventory.entries(): one for each type that is neither a base part
## nor a core and each level from 1 to RobotModule.MAX_LEVEL, sorted by
## display name, then level.
static func entries() -> Array[Dictionary]:
	var types: Array[ModuleType] = []
	for type in ModuleCatalog.all_types():
		if not type.base_part and not type.is_core():
			types.append(type)
	# The id breaks a tie between two types of one display name, so that the
	# order never depends on how the catalogue was loaded.
	types.sort_custom(func(a: ModuleType, b: ModuleType) -> bool:
		if a.display_name != b.display_name:
			return a.display_name < b.display_name
		return String(a.id) < String(b.id))
	var result: Array[Dictionary] = []
	for type in types:
		for level in range(1, RobotModule.MAX_LEVEL + 1):
			result.append({"type": type.id, "level": level, "count": 1})
	return result
