extends SceneTree

## Gives every kit piece type its cube model: for each piece type of
## data/structures/ with a model, sets cube_model to
## data/models/kit/<id>_cubes.glb, written by art/kit/build_kit.py, and saves
## the type. Types without a model, the M1 arena's boxes, stay as they are.
## Run headless from the game folder once Godot has imported the models:
##   godot --headless --path . -s res://tools/apply_kit_cubes.gd

const STRUCTURES := "res://data/structures"
const MODELS := "res://data/models/kit"


func _initialize() -> void:
	var failed := false
	var files := Array(DirAccess.get_files_at(STRUCTURES))
	files.sort()
	for file: String in files:
		if file.get_extension() != "tres":
			continue
		var path := "%s/%s" % [STRUCTURES, file]
		var type := load(path) as PieceType
		if type == null or type.model == null:
			continue
		var model_path := "%s/%s_cubes.glb" % [MODELS, type.id]
		var cube_model: PackedScene = load(model_path) if ResourceLoader.exists(model_path) else null
		if cube_model == null:
			push_error("%s: no cube model %s" % [path, model_path])
			failed = true
			continue
		type.cube_model = cube_model
		var error := ResourceSaver.save(type, path)
		if error != OK:
			push_error("%s: not saved (%s)" % [path, error_string(error)])
			failed = true
			continue
		print("%s: cube model %s" % [path, model_path])
	quit(1 if failed else 0)
