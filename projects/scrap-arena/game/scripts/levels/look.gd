class_name Look
extends RefCounted

## The district's cel-shaded look, chosen by the owner for M2: the light and
## drawing of the reference render
## workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png, made by
## art/studies/cel_study.py ("cel-wasteland"). A warm low sun cut into three
## hard bands with purple shadows (cel_light.gdshaderinc), dark brown outlines
## on everything (outline.gdshader), dust haze that thickens with distance,
## and wear drawn as flat shapes (surface.gdshader). The numbers are the
## study's. The M1 arena keeps its own look: each level sets the shader global
## cel_look, 1 here and 0 there.

## The darkest band's tint, linear; the ambient light has it too, so a
## material not drawn by the cel shaders gets the same shadow colour.
const SHADOW_TINT := Color(0.38, 0.26, 0.42)
const SKY_TOP := Color(0.85, 0.52, 0.35)
const SKY_HORIZON := Color(0.98, 0.72, 0.42)
## How quickly the sky turns from its horizon colour to its top colour.
const SKY_CURVE := 0.2
const HAZE := Color(0.93, 0.70, 0.48)
## The haze starts this far from the camera, in metres, and is as thick as it
## gets at HAZE_END, where it covers HAZE_AMOUNT of what is behind it. The
## study has it from 12 to 70 m for a scene seen from close by; the district
## is fought across 40 to 60 m, so it starts and ends further out here, and
## an enemy across the yard keeps most of its colour.
const HAZE_BEGIN := 15.0
const HAZE_END := 100.0
const HAZE_AMOUNT := 0.6
## The sun's colour, linear.
const SUN_COLOUR := Color(1.0, 0.86, 0.62)
## Towards the sun, from the south-east, about 50 degrees up: low enough that
## walls facing it stay in the middle band and the ground takes the brightest.
const TOWARD_SUN := Vector3(0.55, 1.25, 0.9)
const GLOW_INTENSITY := 0.3

const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")
const SURFACE_SHADER := preload("res://shaders/surface.gdshader")
const MATERIALS := {
	&"asphalt": preload("res://data/materials/asphalt.tres"),
	&"concrete": preload("res://data/materials/concrete.tres"),
	&"brick": preload("res://data/materials/brick.tres"),
	&"steel": preload("res://data/materials/steel.tres"),
	&"glass": preload("res://data/materials/glass.tres"),
	# The faces where a piece's model is cut into cubes, dark and unworn.
	&"cut": preload("res://data/materials/cut.tres"),
	# The earth under the ground's top layer: dry, matte brown.
	&"dirt": preload("res://data/materials/dirt.tres"),
}

## The last value set; the rendering server does not give globals back
## when it runs headless.
static var _cel_look := 0.0
## The materials cel_like has made, by colour, with the metal in alpha.
static var _cel_likes := {}


## Sets the shader global that picks the look: 1 the district's, 0 the M1
## arena's.
static func set_cel_look(value: float) -> void:
	_cel_look = value
	RenderingServer.global_shader_parameter_set(&"cel_look", value)


static func cel_look() -> float:
	return _cel_look


## A warm sky that turns orange towards the horizon, haze in depth, linear
## tonemapping so the bands keep their colours, and a little glow.
static func environment() -> Environment:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = SKY_TOP
	sky_material.sky_horizon_color = SKY_HORIZON
	sky_material.sky_curve = SKY_CURVE
	sky_material.ground_horizon_color = SKY_HORIZON
	sky_material.ground_bottom_color = SKY_HORIZON
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = SHADOW_TINT.linear_to_srgb()
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = true
	environment.glow_intensity = GLOW_INTENSITY
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = HAZE
	environment.fog_sun_scatter = 0.0
	environment.fog_density = HAZE_AMOUNT
	environment.fog_depth_begin = HAZE_BEGIN
	environment.fog_depth_end = HAZE_END
	environment.fog_depth_curve = 1.0
	environment.fog_sky_affect = 0.0
	return environment


## The low warm sun, with shadows. It lights the scene only; the sky draws no
## disc for it.
static func sun() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.light_color = SUN_COLOUR.linear_to_srgb()
	light.shadow_enabled = true
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	light.basis = Basis.looking_at(-TOWARD_SUN.normalized(), Vector3.UP)
	return light


## The outline pass: a quad the outline shader stretches over the whole view,
## a child of the camera. It is drawn after the opaque pass and before
## anything transparent, under the HUD.
static func add_outlines(camera: Camera3D) -> Node:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var material := ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	material.render_priority = Material.RENDER_PRIORITY_MIN
	material.set_shader_parameter(&"haze_colour", HAZE)
	material.set_shader_parameter(&"haze_begin", HAZE_BEGIN)
	material.set_shader_parameter(&"haze_end", HAZE_END)
	material.set_shader_parameter(&"haze_amount", HAZE_AMOUNT)
	var outlines := MeshInstance3D.new()
	outlines.name = "Outlines"
	outlines.mesh = quad
	outlines.material_override = material
	outlines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outlines.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Its vertices are placed on the screen by the shader; this keeps the
	# quad from being culled for any camera, the workshop's included.
	outlines.extra_cull_margin = 16384.0
	outlines.position = Vector3(0.0, 0.0, -1.0)
	camera.add_child(outlines)
	return outlines


## The material of a surface: &"asphalt", &"concrete", &"brick", &"steel",
## &"glass", &"cut" for the cut faces of a piece's cubes, or &"dirt" for the
## ground's layers under its top.
static func material(surface: StringName) -> Material:
	return MATERIALS[surface]


## A material that draws like source in the cel-shaded look: its colour in
## the bands, with a highlight as strong as its metal. For the pieces a shot
## flings off a robot (CubeFragment), drawn by their model's or graybox's own
## materials; the robot itself draws with module.gdshader. Anything but a
## BaseMaterial3D is given back as it is.
static func cel_like(source: Material) -> Material:
	var standard := source as BaseMaterial3D
	if standard == null:
		return source
	var key := Color(standard.albedo_color, standard.metallic)
	if not _cel_likes.has(key):
		var material := ShaderMaterial.new()
		material.shader = SURFACE_SHADER
		material.set_shader_parameter(&"albedo", standard.albedo_color)
		material.set_shader_parameter(&"shine", maxf(standard.metallic, 0.15))
		_cel_likes[key] = material
	return _cel_likes[key]
