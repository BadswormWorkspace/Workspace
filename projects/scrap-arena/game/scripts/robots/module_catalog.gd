class_name ModuleCatalog
extends RefCounted

## Loads every ModuleType in res://data/modules once and finds them by id.
## Adding a module type means adding a .tres file there; no code changes.

const MODULES_DIR := "res://data/modules"

static var _types: Dictionary = {}


static func get_type(id: StringName) -> ModuleType:
	_ensure_loaded()
	if not _types.has(id):
		push_error("Unknown module type '%s'" % id)
		return null
	return _types[id]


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


static func _ensure_loaded() -> void:
	if not _types.is_empty():
		return
	for file in DirAccess.get_files_at(MODULES_DIR):
		# Exported builds list resources as "<name>.tres.remap".
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var type := load(MODULES_DIR.path_join(file_name)) as ModuleType
		if type == null:
			push_error("Not a ModuleType: %s" % file_name)
			continue
		if _types.has(type.id):
			push_error("Duplicate module type id '%s' in %s" % [type.id, file_name])
			continue
		_types[type.id] = type
