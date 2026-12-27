extends SceneTree

## Native captures of the debug hangar's editor (Workshop in sandbox mode),
## for the evidence of Task 4 of the debug hangar plan: the panel with its
## stats block, and the markers on the model. The hangar scene does not exist
## yet, so the workshop stands on a bare floor under a sun, with the game's own
## camera and panel; the state is set through the calls the mouse and the keys
## make (select, hover_face, place_selected), not through a copy of them. Run
## from the game folder with a window (rendering needs one), the folder where
## the PNGs go first:
##   godot --path . --resolution 1600x900 -s res://tests/capture_debug_hangar_editor.gd -- <folder>
## Saves, in the folder:
##   debug-hangar-stage-4-editor.png      the vehicle, nothing shown: stats as "now"
##   debug-hangar-stage-4-candidate.png   a heavy cannon shown where it fits: "now → with it"
##   debug-hangar-stage-4-edited.png      the cannon mounted: the markers have moved
##   debug-hangar-stage-4-above.png       the same, seen from above: the two fans
##   debug-hangar-stage-4-side.png        the same, seen from the side: the height of the sphere
##   debug-hangar-stage-4-refused.png     a cannon shown where it overlaps the chassis: red, stats as "now"
## It is not part of the test suite and prints where each capture went.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0),
	Vector3i(0, 0, -1), Vector3i(0, -1, 0)]
## Frames the workshop gets to place its camera and panel before each capture.
const SETTLE_FRAMES := 6

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <folder for the PNGs>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	InputActions.ensure()
	_build_world()
	var workshop := Workshop.new(_vehicle(), Inventory.new(), Transform3D.IDENTITY)
	workshop.sandbox = true
	root.add_child(workshop)
	await _settle()

	workshop.select(&"heavy_cannon", 2)
	workshop._point_at_nothing()
	await _capture(args[0], "editor")

	if _hover_fitting_face(workshop):
		await _capture(args[0], "candidate")
		workshop.place_selected()
		workshop._point_at_nothing()
		await _capture(args[0], "edited")
		# The orbit camera's own angles, as A and W would turn them.
		workshop._pitch = deg_to_rad(-75.0)
		await _capture(args[0], "above")
		workshop._yaw = deg_to_rad(90.0)
		workshop._pitch = deg_to_rad(-3.0)
		await _capture(args[0], "side")
		workshop._yaw = deg_to_rad(35.0)
		workshop._pitch = deg_to_rad(-25.0)
	else:
		push_error("no face where the heavy cannon fits")
		_failures += 1

	# Against the top of a wheel the cannon would sit inside the chassis.
	workshop.select(&"heavy_cannon", 2)
	workshop.hover_face(_cell_of_type(workshop.design, &"wheel"), Vector3i(0, 1, 0))
	await _capture(args[0], "refused")
	quit(_failures)


func _capture(folder: String, name: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var path := "%s/debug-hangar-stage-4-%s.png" % [folder, name]
	var error := root.get_texture().get_image().save_png(path)
	print("%s: %s" % [path, "saved" if error == OK else "failed with error %d" % error])
	if error != OK:
		_failures += 1


func _settle() -> void:
	for i in SETTLE_FRAMES:
		await process_frame


func _vehicle() -> RobotDesign:
	var source: RobotDesign = load(VEHICLE_DESIGN)
	var copy := RobotDesign.new()
	copy.display_name = source.display_name
	for entry in source.modules:
		copy.modules.append(entry.duplicate())
	return copy


## Points the workshop at the first face where the selected module fits, the
## tops first.
func _hover_fitting_face(workshop: Workshop) -> bool:
	var cells: Array[Vector3i] = []
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			cells.append_array(module.footprint)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, a.z, a.x] < [-b.y, b.z, b.x])
	for normal in NORMALS:
		for cell in cells:
			workshop.hover_face(cell, normal)
			if not workshop.candidate.is_empty() and workshop.candidate_reason == DesignRules.OK:
				return true
	return false


## A cell that a module of a type fills in a design.
func _cell_of_type(design: RobotDesign, type_id: StringName) -> Vector3i:
	for entry in design.modules:
		if entry["type"] == type_id:
			return RobotModule.new(ModuleCatalog.get_type(type_id), entry["cell"], entry["facing"]).footprint[0]
	return Vector3i.ZERO


func _build_world() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	root.add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	root.add_child(sun)
	root.add_child(Graybox.static_box("Floor", Vector3(400, 1, 400), Vector3(0, -0.5, 0), Color(0.32, 0.34, 0.36)))
