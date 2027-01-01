class_name Unlocks
extends RefCounted

## The types of block the player has unlocked, for the machines later runs start
## with (docs/scrap-arena/salvage-rule-design.md). They outlive the arena, so a
## run keeps those of the one before, lost or won, and in play the game: keep_in
## names the file they are kept in. Checks, benches and captures name none, so
## they never change what the player has.

const PATH := "user://unlocks.cfg"
const SECTION := "unlocks"
const KEY := "types"
const KEY_PART_TAKEN := "part_taken"

## Whether a working part has ever been taken off an enemy, which ends the help
## on how to (docs/scrap-arena/first-prey-design.md). Kept with the unlocks.
static var part_taken := false

static var _types: Array[StringName] = []
static var _path := ""


## Whether the game runs to be played, from the engine's arguments: not headless
## and not a script of its own, as benches and captures are.
static func is_for_play(arguments: PackedStringArray, headless: bool) -> bool:
	return not (headless or arguments.has("-s") or arguments.has("--script"))


## Keeps the unlocks in a file from now on, adding what it holds; in none with an
## empty path.
static func keep_in(path: String) -> void:
	_path = path
	var file := ConfigFile.new()
	if path.is_empty() or file.load(path) != OK:
		return
	part_taken = part_taken or file.get_value(SECTION, KEY_PART_TAKEN, false) == true
	var held: Variant = file.get_value(SECTION, KEY, [])
	if not held is Array:
		return
	var known := ModuleCatalog.all_types().filter(func(type: ModuleType) -> bool: return not type.is_core()).map(
		func(type: ModuleType) -> String: return String(type.id))
	for id: Variant in held:
		if id is String and known.has(id) and not _types.has(StringName(id)):
			_types.append(StringName(id))


static func has(id: StringName) -> bool:
	return _types.has(id)


## Every type unlocked, in the order they were.
static func all() -> Array[StringName]:
	return _types.duplicate()


## Unlocks a type; false when it was already.
static func add(id: StringName) -> bool:
	if _types.has(id):
		return false
	_types.append(id)
	_save()
	return true


## A working part came off an enemy.
static func take_part() -> void:
	if not part_taken:
		part_taken = true
		_save()


## Empties the list, and leaves the file as it is. Used by checks.
static func forget() -> void:
	_types.clear()
	part_taken = false


static func _save() -> void:
	if _path.is_empty():
		return
	var names: Array[String] = []
	for id in _types:
		names.append(String(id))
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY, names)
	file.set_value(SECTION, KEY_PART_TAKEN, part_taken)
	var error := file.save(_path)
	if error != OK:
		push_warning("The unlocked blocks were not kept: %s" % error_string(error))
