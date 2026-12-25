extends SceneTree

## Applies a model layout written by a Blender build script, such as
## art/tank/build_tank.py: sets the cubes and the model of each module type it
## names, and the muzzle of a weapon, then writes the design. The module types
## must exist already; their health, mass and function stay as they are. Run
## headless from the game folder once Godot has imported the models:
##   godot --headless --path . -s res://tools/apply_model_layout.gd -- <layout.json> <design.tres>


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("usage: -- <layout.json> <design.tres>")
		quit(2)
		return
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var failed := false
	for type_id: String in layout["types"]:
		var entry: Dictionary = layout["types"][type_id]
		var path := "res://data/modules/%s.tres" % type_id
		var type: ModuleType = load(path) if ResourceLoader.exists(path) else null
		var model: PackedScene = load(entry["model"]) if ResourceLoader.exists(entry["model"]) else null
		if type == null or model == null:
			push_error("missing module type %s or model %s" % [path, entry["model"]])
			failed = true
			continue
		var cubes: Array[Vector3i] = []
		for cell: Array in entry["cubes"]:
			cubes.append(_cell(cell))
		type.cubes = cubes
		type.model = model
		if entry.has("muzzle_cube"):
			type.muzzle_cube = _cell(entry["muzzle_cube"])
			var offset: Array = entry["muzzle_offset"]
			type.muzzle_offset = Vector3(offset[0], offset[1], offset[2])
		ResourceSaver.save(type, path)
		print("%s: %d cubes, model %s" % [type_id, cubes.size(), entry["model"]])
	var design: RobotDesign = load(args[1])
	var modules: Array[Dictionary] = []
	for entry: Dictionary in layout["design"]:
		var module := {"type": StringName(entry["type"]), "cell": _cell(entry["cell"]), "facing": _cell(entry["facing"])}
		if entry.has("mount"):
			module["mount"] = _cell(entry["mount"])
		modules.append(module)
	design.modules = modules
	ResourceSaver.save(design, args[1])
	_one_module_per_line(args[1], modules)
	print("%s: %d modules" % [args[1], modules.size()])
	quit(1 if failed else 0)


## Rewrites a saved design's modules one to a line, as the designs are kept,
## so a change to one module is one line in a diff.
static func _one_module_per_line(path: String, modules: Array[Dictionary]) -> void:
	var text := FileAccess.get_file_as_string(path)
	var start := text.find("modules = Array[Dictionary]([")
	var end := text.find("])", start) + 2
	var lines := PackedStringArray()
	for module in modules:
		var fields := PackedStringArray()
		for key in ["type", "cell", "facing", "mount"]:
			if module.has(key):
				fields.append('"%s": %s' % [key, var_to_str(module[key])])
		lines.append("{%s}" % ", ".join(fields))
	text = text.substr(0, start) + "modules = Array[Dictionary]([\n" + ",\n".join(lines) + "\n])" + text.substr(end)
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


static func _cell(values: Array) -> Vector3i:
	return Vector3i(int(values[0]), int(values[1]), int(values[2]))
