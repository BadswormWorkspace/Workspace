class_name BlockCatalog
extends RefCounted

## Loads every BlockType in res://data/blocks once and finds them by id.
## Adding a block type means adding a .tres file there; no code changes.

const BLOCKS_DIR := "res://data/blocks"

static var _types: Dictionary = {}


static func get_type(id: StringName) -> BlockType:
	_ensure_loaded()
	if not _types.has(id):
		push_error("Unknown block type '%s'" % id)
		return null
	return _types[id]


static func all_types() -> Array[BlockType]:
	_ensure_loaded()
	var result: Array[BlockType] = []
	for type: BlockType in _types.values():
		result.append(type)
	return result


static func _ensure_loaded() -> void:
	if not _types.is_empty():
		return
	for file in DirAccess.get_files_at(BLOCKS_DIR):
		# Exported builds list resources as "<name>.tres.remap".
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var type := load(BLOCKS_DIR.path_join(file_name)) as BlockType
		if type == null:
			push_error("Not a BlockType: %s" % file_name)
			continue
		if _types.has(type.id):
			push_error("Duplicate block type id '%s' in %s" % [type.id, file_name])
			continue
		_types[type.id] = type
