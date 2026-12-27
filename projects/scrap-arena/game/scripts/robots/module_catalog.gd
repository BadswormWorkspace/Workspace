class_name ModuleCatalog
extends RefCounted

## Loads every ModuleType in res://data/modules once and finds them by id.
## Adding a module type means adding a .tres file there; no code changes.
## Types kept elsewhere, such as the test fixtures' or a bench's, are added
## for a run with register or register_folder; the game adds none.

const MODULES_DIR := "res://data/modules"

static var _types: Dictionary = {}


static func get_type(id: StringName) -> ModuleType:
	_ensure_loaded()
	if not _types.has(id):
		push_error("Unknown module type '%s'" % id)
		return null
	return _types[id]


## Whether a type of that id is known, without the error get_type gives.
static func has_type(id: StringName) -> bool:
	_ensure_loaded()
	return _types.has(id)


static func all_types() -> Array[ModuleType]:
	_ensure_loaded()
	var result: Array[ModuleType] = []
	for type: ModuleType in _types.values():
		result.append(type)
	return result


## Adds a type that is not in the data folder, such as one made by a test.
static func register(type: ModuleType) -> void:
	_ensure_loaded()
	_types[type.id] = type


## Adds every ModuleType in a folder other than the data folder, for this run.
## Adding the same folder again changes nothing.
static func register_folder(dir: String) -> void:
	_ensure_loaded()
	_load_folder(dir)


static func _ensure_loaded() -> void:
	if not _types.is_empty():
		return
	_load_folder(MODULES_DIR)


static func _load_folder(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		# Exported builds list resources as "<name>.tres.remap".
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var type := load(dir.path_join(file_name)) as ModuleType
		if type == null:
			push_error("Not a ModuleType: %s" % file_name)
			continue
		if _types.get(type.id) == type:
			continue
		if _types.has(type.id):
			push_error("Duplicate module type id '%s' in %s" % [type.id, file_name])
			continue
		_types[type.id] = type
