class_name Inventory
extends RefCounted

## What the player has collected and not mounted: whole modules, each with its
## upgrade level, and scrap, which pays for upgrades. It
## lasts the run, across waves and workshops.

## Scrap a module gives when it is scrapped in the workshop, per cube.
const SCRAP_PER_CUBE := 0.5

var scrap := 0
## "type_id:level" -> count.
var _counts := {}


func add(type_id: StringName, level := 1, count := 1) -> void:
	var key := _key(type_id, level)
	_counts[key] = _counts.get(key, 0) + count


## Takes one module of a type and level; false when there is none.
func take(type_id: StringName, level := 1) -> bool:
	var key := _key(type_id, level)
	if _counts.get(key, 0) <= 0:
		return false
	_counts[key] -= 1
	if _counts[key] == 0:
		_counts.erase(key)
	return true


func count(type_id: StringName, level := 1) -> int:
	return _counts.get(_key(type_id, level), 0)


func is_empty() -> bool:
	return _counts.is_empty()


## How many modules it holds, of every kind.
func module_count() -> int:
	var total := 0
	for key: String in _counts:
		total += _counts[key]
	return total


## Every kind held, as {"type": StringName, "level": int, "count": int},
## sorted by type and level.
func entries() -> Array[Dictionary]:
	var keys := _counts.keys()
	keys.sort()
	var result: Array[Dictionary] = []
	for key: String in keys:
		var parts := key.split(":")
		result.append({"type": StringName(parts[0]), "level": parts[1].to_int(), "count": _counts[key]})
	return result


## The scrap a module of a type gives when it is scrapped.
static func scrap_value(type_id: StringName) -> int:
	return int(round(ModuleCatalog.get_type(type_id).cubes.size() * SCRAP_PER_CUBE))


## The scrap a block leaves in the field when it is destroyed, or was still on an
## enemy killed at its core, with that many cubes standing: half for each, and at
## most half of what the workshop pays for a whole one
## (docs/scrap-arena/salvage-rule-design.md). A core leaves none.
static func field_scrap(type: ModuleType, standing: int) -> int:
	if type.is_core():
		return 0
	@warning_ignore("integer_division")
	return mini(int(standing * SCRAP_PER_CUBE), scrap_value(type.id) / 2)


## Turns one module into scrap; returns the scrap it gave, 0 when there is
## none of it.
func scrap_module(type_id: StringName, level := 1) -> int:
	if not take(type_id, level):
		return 0
	var gained := scrap_value(type_id)
	scrap += gained
	return gained


## One line for the HUD, such as "2 cannon, 1 leg L2 | scrap 14".
func summary() -> String:
	var parts := PackedStringArray()
	for entry in entries():
		parts.append("%d %s%s" % [entry["count"], entry["type"], "" if entry["level"] == 1 else " L%d" % entry["level"]])
	return "%s | scrap %d" % [", ".join(parts) if not parts.is_empty() else "no modules", scrap]


static func _key(type_id: StringName, level: int) -> String:
	return "%s:%d" % [type_id, level]
