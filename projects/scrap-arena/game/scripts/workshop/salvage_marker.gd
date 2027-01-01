class_name SalvageMarker
extends Node3D

## A spinning diamond floating over collectable debris, so salvage stands out
## among the scrap and rubble on the floor: a large green one over whole
## modules, a small yellow one over scrap. It follows the debris without
## turning with it, above the highest its pieces can reach.

const MODULE_COLOR := Color(0.3, 1.0, 0.55)
const SCRAP_COLOR := Color(1.0, 0.85, 0.25)
## How far above the debris's reach it floats.
const HEIGHT := 0.6
const SPIN := 2.5
const BOB := 0.15
## The name of what lies there, over the diamond: as tall on the screen from any
## distance, 20 pixels at 900 lines with the fight's camera.
const FONT_SIZE := 48
const NAME_PIXEL := 0.00065
const NAME_ABOVE := 0.45

var debris: Debris

var _time := 0.0
var _name: Label3D


func _init(target: Debris) -> void:
	debris = target
	name = "SalvageMarker"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var modules := not debris.module_types.is_empty()
	var color := MODULE_COLOR if modules else SCRAP_COLOR
	scale = Vector3.ONE * (1.5 if modules else 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	# Two square pyramids base to base.
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.32
	mesh.height = 0.4
	mesh.radial_segments = 4
	mesh.rings = 1
	for side: float in [1.0, -1.0]:
		var half := MeshInstance3D.new()
		half.mesh = mesh
		half.material_override = material
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		half.position.y = side * 0.2
		half.rotation.x = 0.0 if side > 0.0 else PI
		add_child(half)
	if modules:
		_name = Label3D.new()
		_name.text = named_after(debris.module_types).display_name
		_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name.fixed_size = true
		_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_name.pixel_size = NAME_PIXEL / scale.x
		_name.position.y = NAME_ABOVE
		_name.modulate = MODULE_COLOR
		_name.outline_modulate = Color.BLACK
		_name.font_size = FONT_SIZE
		_name.outline_size = 14
		add_child(_name)
	_follow()


## The part a pile is named after: a weapon if it has one, or its first.
static func named_after(types: Array[ModuleType]) -> ModuleType:
	for type in types:
		if type.is_weapon():
			return type
	return types[0]


func _process(delta: float) -> void:
	_time += delta
	_follow()


func _follow() -> void:
	if not is_instance_valid(debris):
		queue_free()
		return
	global_position = debris.get_global_transform_interpolated() * debris.local_center + Vector3.UP * (debris.radius + HEIGHT + sin(_time * 3.0) * BOB)
	rotation.y = _time * SPIN
