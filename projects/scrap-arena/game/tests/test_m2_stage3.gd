extends SceneTree

## M2 stage 3 checks: the district drawn cel shaded, the M1 arena as it was.
## In the district the shader global cel_look is 1, the environment has the
## haze and linear tonemapping, one screen pass draws the outlines, building
## pieces have surfaces drawn by surface.gdshader with their wear pinned to
## where they stood, and the vehicle's modules show dirt low down. In the M1
## arena cel_look is 0 and nothing of this is there. Run headless from the game
## folder:
##   godot --headless --path . -s res://tests/test_m2_stage3.gd
## Prints one line per check and exits with code 0 only when all pass.

const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const SURFACE_SHADER := "res://shaders/surface.gdshader"
const SURFACES: Array[StringName] = [&"asphalt", &"concrete", &"brick", &"steel", &"glass"]
## The vehicle's own module types; its core is the generic one every design
## shares, which stays clean.
const VEHICLE_TYPES: Array[StringName] = [&"vehicle_chassis", &"vehicle_cabin", &"vehicle_ram", &"wheel",
	&"vehicle_turret", &"vehicle_gun"]
## The surface shader's instance uniforms that pin a mesh's wear to its rest frame.
const REST_UNIFORMS: Array[StringName] = [&"rest_x", &"rest_y", &"rest_z", &"rest_origin"]
## Broken, they drop the workshop's left bay above them, brick walls included.
const FRONT_LEFT_PILLARS: Array[String] = ["Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	_check_the_global_is_declared()
	_check_the_materials()
	await _check_the_district_look()
	await _check_the_m1_look_is_unchanged()
	await _check_district_pieces_have_surfaces()
	await _check_wear_stays_with_the_pieces()
	await _check_the_m1_house_keeps_its_colours()
	await _check_the_vehicle_gets_grime_and_the_starter_none()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 3: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_global_is_declared() -> void:
	var declared: Variant = ProjectSettings.get_setting("shader_globals/cel_look")
	_expect(declared is Dictionary and declared.get("type") == "float" and is_zero_approx(float(declared.get("value", -1.0))),
		"project.godot declares the shader global cel_look, a float that is 0 by default (%s)" % [declared])


func _check_the_materials() -> void:
	var wrong := PackedStringArray()
	for surface in SURFACES:
		var material := load("res://data/materials/%s.tres" % surface) as ShaderMaterial
		if material == null or material.shader == null or material.shader.resource_path != SURFACE_SHADER:
			wrong.append(String(surface))
	_expect(wrong.is_empty(), "asphalt, concrete, brick, steel and glass are materials of surface.gdshader (wrong: %s)" % [wrong if not wrong.is_empty() else "none"])
	var colours := {}
	for surface in SURFACES:
		var material := load("res://data/materials/%s.tres" % surface) as ShaderMaterial
		if material:
			colours[material.get_shader_parameter(&"albedo")] = true
	_expect(colours.size() == SURFACES.size(), "each surface has its own colour (%d colours)" % colours.size())


func _check_the_district_look() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	_expect(is_equal_approx(Look.cel_look(), 1.0), "in the district cel_look is 1 (%.1f)" % Look.cel_look())
	var environment := _environment(arena)
	_expect(environment != null and environment.fog_enabled and environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR,
		"the district's environment has fog and linear tonemapping (fog %s, tonemap %d)" % [
			environment.fog_enabled if environment else "-", environment.tonemap_mode if environment else -1])
	var sun := arena.get_node_or_null("Sun") as DirectionalLight3D
	_expect(sun != null and sun.shadow_enabled and sun.light_color.r > sun.light_color.b,
		"its sun is warm and casts shadows (%s)" % [sun.light_color if sun else "no sun"])
	var outlines := _outlines(arena)
	_expect(outlines.size() == 1 and outlines[0].get_parent() == arena.camera_rig.camera,
		"the district has one outline pass, on the game camera (%d)" % outlines.size())
	arena.free()


func _check_the_m1_look_is_unchanged() -> void:
	var arena := await _arena(M1_SCENE)
	_expect(is_zero_approx(Look.cel_look()), "in the M1 arena cel_look is 0 (%.1f)" % Look.cel_look())
	var environment := _environment(arena)
	_expect(environment != null and not environment.fog_enabled and environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC
		and environment.background_mode == Environment.BG_SKY and environment.sky.sky_material is ProceduralSkyMaterial,
		"the M1 environment is unchanged: the procedural sky, filmic tonemapping and no fog")
	_expect(_outlines(arena).is_empty(), "the M1 arena has no outline pass")
	arena.free()


func _check_district_pieces_have_surfaces() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var brick: BuildingPiece
	var missing := PackedStringArray()
	for building: Building in arena.find_children("*", "Building", false, false):
		for piece in building.get_pieces():
			if piece.type.surface.is_empty() or piece.type.material == null:
				missing.append(String(piece.name))
			elif piece.type.surface == &"brick" and brick == null:
				brick = piece
	_expect(missing.is_empty(), "every piece of the district's buildings has a surface and a material (missing: %s)" % [
		", ".join(missing.slice(0, 5)) if not missing.is_empty() else "none"])
	var material := _material_of(brick) if brick else null
	_expect(brick != null and material != null and material.resource_path == "res://data/materials/brick.tres"
		and (material as ShaderMaterial).shader.resource_path == SURFACE_SHADER,
		"a district piece of brick draws with data/materials/brick.tres, a surface.gdshader material (%s: %s)" % [
			brick.name if brick else "no brick piece", material.resource_path if material else "no material"])
	arena.free()


## Wear is drawn in the frame a piece stood in, not where its mesh is now: a
## standing piece is pinned where it stands, a falling piece keeps the frame
## of the piece it was however it turns, and a fragment keeps the place in the
## piece it came from (since cube structures 1b, task 1, a district piece
## breaks into its cubes, which fly off as cube fragments; from M2 stage 4 to
## then, into its kit fragments).
func _check_wear_stays_with_the_pieces() -> void:
	var code := (load(SURFACE_SHADER) as Shader).code
	var undeclared := REST_UNIFORMS.filter(func(uniform: StringName) -> bool:
		return not code.contains("instance uniform vec3 %s " % uniform))
	_expect(undeclared.is_empty(), "surface.gdshader declares the instance uniforms rest_x, rest_y, rest_z and rest_origin (missing: %s)" % [
		undeclared if not undeclared.is_empty() else "none"])
	var arena := await _arena(DISTRICT_SCENE)
	var unpinned := PackedStringArray()
	var pieces := 0
	for building: Building in arena.find_children("*", "Building", false, false):
		for piece in building.get_pieces():
			pieces += 1
			if not piece.rest_frame.is_equal_approx(piece.global_transform) \
					or not _same_frame(_pinned_frame(_view_of(piece)), piece.global_transform):
				unpinned.append(String(piece.name))
	_expect(pieces > 0 and unpinned.is_empty(),
		"every standing district piece has its own transform as its rest frame, and its mesh is pinned to it (wrong: %s)" % [
			", ".join(unpinned.slice(0, 5)) if not unpinned.is_empty() else "none"])

	var workshop := arena.get_node("Workshop") as Building
	var frames := {}
	for piece in workshop.get_pieces():
		frames[String(piece.name)] = piece.rest_frame
	var pillar := workshop.find_piece(FRONT_LEFT_PILLARS[0])
	var thrown: Array[CubeFragment] = []
	var on_spawn := func(node: Node) -> void:
		if node is CubeFragment:
			thrown.append(node)
	arena.child_entered_tree.connect(on_spawn)
	# Where the pillar stood: its box is its standing cubes' (cube structures
	# 1b, task 2), so it is read before they go.
	var stood := pillar.box()
	workshop.break_piece(pillar)
	arena.child_entered_tree.disconnect(on_spawn)
	var stray := PackedStringArray()
	# The pillar's cube fragments, just thrown, where its cubes stood.
	for fragment in thrown:
		var frame: Variant = _pinned_frame(fragment.view)
		if not _same_frame(frame, fragment.global_transform) or not stood.grow(0.001).has_point(fragment.global_position):
			stray.append(str(frame))
	_expect(thrown.size() == pillar.type.cube_cells().size() and workshop.get_falling().is_empty() and stray.is_empty(),
		"each cube of a broken pillar flies off pinned to where it was in the pillar, and nothing falls (%d of %d cubes, wrong: %s)" % [
			thrown.size(), pillar.type.cube_cells().size(), ", ".join(stray) if not stray.is_empty() else "none"])

	var fallen: Array[FallingPiece] = []
	workshop.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void: fallen.append_array(bodies))
	workshop.break_piece(workshop.find_piece(FRONT_LEFT_PILLARS[1]))
	await _physics_frames(45)
	var moved := 0
	var lost := PackedStringArray()
	for body in fallen:
		var rest: Transform3D = frames.get(String(body.name), Transform3D())
		if not _same_frame(_pinned_frame(_view_of(body)), rest):
			lost.append(String(body.name))
		if body.global_position.distance_to(rest.origin) > 0.5:
			moved += 1
	var walls := fallen.filter(func(body: FallingPiece) -> bool: return String(body.kind).ends_with("wall")).size()
	_expect(walls > 0 and moved > 0 and lost.is_empty(),
		"the pieces that fall keep the rest frame of the pieces they were, after %d of them moved more than 0.5 m (%d fell, %d walls; lost: %s)" % [
			moved, fallen.size(), walls, ", ".join(lost) if not lost.is_empty() else "none"])
	arena.free()


func _check_the_m1_house_keeps_its_colours() -> void:
	var arena := await _arena(M1_SCENE)
	var wrong := PackedStringArray()
	for piece in arena.house.get_pieces():
		var material := _material_of(piece) as StandardMaterial3D
		if not piece.type.surface.is_empty() or material == null or material.albedo_color != piece.type.color:
			wrong.append(String(piece.name))
	_expect(not arena.house.get_pieces().is_empty() and wrong.is_empty(),
		"every M1 house piece still draws with a StandardMaterial3D in its type's colour (wrong: %s)" % [
			", ".join(wrong.slice(0, 5)) if not wrong.is_empty() else "none"])
	arena.free()


func _check_the_vehicle_gets_grime_and_the_starter_none() -> void:
	Arena.player_design_path = VEHICLE_DESIGN
	var vehicle := await _arena(DISTRICT_SCENE, false)
	var clean := PackedStringArray()
	for module in vehicle.player.get_modules():
		if module.type.id in VEHICLE_TYPES and _grime_values(module).any(func(grime: float) -> bool: return grime <= 0.0):
			clean.append(String(module.type.id))
	var types := VEHICLE_TYPES.filter(func(id: StringName) -> bool: return (load("res://data/modules/%s.tres" % id) as ModuleType).grime > 0.0)
	_expect(types.size() == VEHICLE_TYPES.size() and clean.is_empty(),
		"every vehicle module type has grime, and its modules' materials have grime_amount above 0 (without: %s)" % [clean if not clean.is_empty() else "none"])
	vehicle.free()
	Arena.player_design_path = STARTER_DESIGN
	var starter := await _arena(DISTRICT_SCENE, false)
	var dirty := PackedStringArray()
	for module in starter.player.get_modules():
		if _grime_values(module).any(func(grime: float) -> bool: return grime != 0.0):
			dirty.append(String(module.type.id))
	_expect(not starter.player.get_modules().is_empty() and dirty.is_empty(),
		"the starter's modules' materials have grime_amount 0 (with grime: %s)" % [dirty if not dirty.is_empty() else "none"])
	starter.free()


## The grime_amount of each of a module's materials.
static func _grime_values(module: RobotModule) -> Array[float]:
	var values: Array[float] = []
	var mesh := module.view.mesh.mesh
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface) as ShaderMaterial
		values.append(float(material.get_shader_parameter(&"grime_amount")) if material else -1.0)
	return values


static func _environment(arena: Arena) -> Environment:
	var world := arena.get_node_or_null("WorldEnvironment") as WorldEnvironment
	return world.environment if world else null


static func _outlines(arena: Arena) -> Array[Node]:
	return arena.find_children("Outlines", "", true, false)


## A building piece's or a falling piece's mesh.
static func _view_of(body: Node3D) -> MeshInstance3D:
	for child in body.get_children():
		if child is MeshInstance3D:
			return child
	return null


## The rest frame a mesh's wear is pinned to, or null when it is not pinned.
static func _pinned_frame(view: GeometryInstance3D) -> Variant:
	if view == null:
		return null
	var columns := []
	for uniform in REST_UNIFORMS:
		columns.append(view.get_instance_shader_parameter(uniform))
	if not columns.all(func(column: Variant) -> bool: return column is Vector3):
		return null
	return Transform3D(Basis(columns[0], columns[1], columns[2]), columns[3])


static func _same_frame(frame: Variant, expected: Transform3D) -> bool:
	return frame is Transform3D and (frame as Transform3D).is_equal_approx(expected)


## The material a building piece's box is drawn with.
static func _material_of(piece: BuildingPiece) -> Material:
	for child in piece.get_children():
		var view := child as MeshInstance3D
		if view:
			return view.material_override if view.material_override else view.mesh.surface_get_material(0)
	return null


## A new arena of a scene, after it has run a few physics frames. The design
## stays as set unless reset is on.
func _arena(scene: String, reset := true) -> Arena:
	if reset:
		Arena.player_design_path = STARTER_DESIGN
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
