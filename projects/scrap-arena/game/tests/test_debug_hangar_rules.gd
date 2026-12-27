extends SceneTree

## Debug hangar rules: the base lock and the sandbox catalogue. With lock_base,
## DesignRules refuses to place or remove a module that is part of a base (the
## core, the wheels, the chassis, the cabin, the hull, the tracks, the engine
## deck) and still lets any other one go on and come off; without it nothing
## changes. DebugHangarCatalog lists every module a hangar offers: each type
## that is neither a base part nor a core, at each upgrade level. Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_rules.gd
## Prints one line per check and exits with code 0 only when all pass. The two
## checks on an unknown module print the "Unknown module type" error ModuleCatalog
## reports for it; they pass all the same.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const BASE_REFUSAL := "it is part of the base"
## The module types the base of a machine is made of.
const BASE_TYPES: Array[StringName] = [&"core", &"wheel", &"vehicle_chassis", &"vehicle_cabin", &"hull", &"track",
	&"engine_deck"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_the_flag()
	_check_placing()
	_check_removing()
	_check_the_catalogue()
	print("debug hangar rules: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The base types, and only they, are flagged as base parts.
func _check_the_flag() -> void:
	var wrong := PackedStringArray()
	for type in ModuleCatalog.all_types():
		if type.base_part != BASE_TYPES.has(type.id):
			wrong.append(String(type.id))
	var missing := PackedStringArray()
	for id in BASE_TYPES:
		if not ModuleCatalog.has_type(id):
			missing.append(String(id))
	_expect(wrong.is_empty() and missing.is_empty(),
		"exactly the core, wheel, chassis, cabin, hull, track and engine deck are base parts (wrong: %s, missing: %s)" % [wrong, missing])


## A module that is not part of the base mounts where it fits with the lock on;
## a base part placed where it would fit is refused with the lock on, and
## accepted without it.
func _check_placing() -> void:
	var design := _vehicle()
	var gun := _take(design, &"vehicle_gun")
	_expect(DesignRules.check_place(design, gun, true) == DesignRules.OK and DesignRules.check_place(design, gun) == DesignRules.OK,
		"the turret gun mounts back on the turret with the lock on and off")
	for id in [&"wheel", &"vehicle_chassis"]:
		var spot := _vehicle()
		var entry := _take(spot, id)
		var locked := DesignRules.check_place(spot, entry, true)
		var free := DesignRules.check_place(spot, entry)
		_expect(locked == BASE_REFUSAL and free == DesignRules.OK,
			"a %s that would fit is refused with the lock on ('%s') and accepted without it ('%s')" % [id, locked, free])
	var core := _vehicle()
	var core_entry := _take(core, &"core")
	_expect(DesignRules.check_place(core, core_entry, true) == BASE_REFUSAL,
		"the core is refused as part of the base with the lock on")
	_expect(DesignRules.check_place(_vehicle(), {"type": &"no_such_module", "cell": Vector3i.ZERO}, true) == "unknown module",
		"an unknown module is refused as unknown, before the lock")


## Every base module of the vehicle refuses to come off with the lock on; the
## turret gun comes off. Without the lock the rules are as they were.
func _check_removing() -> void:
	var design := _vehicle()
	var refused := PackedStringArray()
	var unlocked := PackedStringArray()
	var base_count := 0
	for i in design.modules.size():
		var type := ModuleCatalog.get_type(design.modules[i]["type"])
		if not type.base_part:
			continue
		base_count += 1
		if DesignRules.check_remove(design, i, true) != BASE_REFUSAL:
			refused.append(String(type.id))
		if DesignRules.check_remove(design, i) == BASE_REFUSAL:
			unlocked.append(String(type.id))
	_expect(base_count > 0 and refused.is_empty(),
		"each base module of the vehicle is refused with the lock on (not refused: %s)" % [refused])
	_expect(unlocked.is_empty(), "without the lock no module is refused as part of the base (refused: %s)" % [unlocked])
	var gun_index := _index_of(design, &"vehicle_gun")
	_expect(gun_index >= 0 and DesignRules.check_remove(design, gun_index, true) == DesignRules.OK,
		"the turret gun comes off with the lock on")
	var odd := _vehicle()
	odd.modules.append({"type": &"no_such_module", "cell": Vector3i.ZERO})
	_expect(DesignRules.check_remove(odd, odd.modules.size() - 1, true) == "unknown module",
		"an unknown module is refused as unknown, before the lock")


## The catalogue holds no base part and no core, the turret gun at every level,
## each type and level once, sorted by display name then level, in the
## inventory's entry shape.
func _check_the_catalogue() -> void:
	var entries := DebugHangarCatalog.entries()
	var flagged := PackedStringArray()
	var seen := {}
	var duplicates := PackedStringArray()
	var shaped := true
	for entry in entries:
		var type := ModuleCatalog.get_type(entry["type"])
		if type.base_part or type.is_core():
			flagged.append(String(type.id))
		var key := "%s:%d" % [entry["type"], entry["level"]]
		if seen.has(key):
			duplicates.append(key)
		seen[key] = true
		shaped = shaped and entry.size() == 3 and entry["type"] is StringName and entry["level"] is int and entry["count"] == 1
	_expect(not entries.is_empty() and flagged.is_empty(), "the catalogue holds no base part and no core (found: %s)" % [flagged])
	_expect(shaped, "each entry is {type: StringName, level: int, count: 1}, as Inventory.entries() gives")
	_expect(duplicates.is_empty(), "each type and level comes once (twice: %s)" % [duplicates])
	var gun_levels := PackedInt32Array()
	for entry in entries:
		if entry["type"] == &"vehicle_gun":
			gun_levels.append(entry["level"])
	_expect(gun_levels == PackedInt32Array([1, 2, 3]), "the turret gun comes at levels 1, 2 and 3 (found: %s)" % [gun_levels])
	var expected_count := 0
	for type in ModuleCatalog.all_types():
		if not type.base_part and not type.is_core():
			expected_count += RobotModule.MAX_LEVEL
	_expect(entries.size() == expected_count,
		"one entry per level for each type that is neither a base part nor a core (%d)" % expected_count)
	var sorted := true
	for i in range(1, entries.size()):
		var before := ModuleCatalog.get_type(entries[i - 1]["type"]).display_name
		var after := ModuleCatalog.get_type(entries[i]["type"]).display_name
		if before > after or (before == after and entries[i - 1]["level"] > entries[i]["level"]):
			sorted = false
	_expect(sorted, "the entries are sorted by display name, then level")


## A copy of the vehicle's design, so that a check can take modules off it.
func _vehicle() -> RobotDesign:
	var design := RobotDesign.new()
	design.modules.assign(load(VEHICLE_DESIGN).modules.duplicate(true))
	return design


## Takes the first module of a type off a design and returns its entry.
func _take(design: RobotDesign, type_id: StringName) -> Dictionary:
	var index := _index_of(design, type_id)
	var entry: Dictionary = design.modules[index]
	design.modules.remove_at(index)
	return entry


func _index_of(design: RobotDesign, type_id: StringName) -> int:
	for i in design.modules.size():
		if design.modules[i]["type"] == type_id:
			return i
	return -1


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
