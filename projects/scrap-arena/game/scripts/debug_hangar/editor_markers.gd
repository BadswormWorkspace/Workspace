class_name EditorMarkers
extends Node3D

## Markers the debug hangar's editor draws on the model: a sphere at the
## design's centre of mass, and for each weapon a flat translucent fan of the
## directions it can fire in, from its muzzle. A few unshaded meshes that cast
## no shadow, rebuilt by show_for when the design changes. The node stands at
## the origin of the world, as the workshop does, so what it draws is placed
## through the robot's place.

const CENTRE_RADIUS := 0.18
const CENTRE_COLOR := Color(1.0, 0.9, 0.15, 0.9)
## How far a fan reaches from the muzzle, in metres.
const FAN_RADIUS := 6.0
## The widest angle between two rim points of a fan, in degrees.
const FAN_STEP_DEGREES := 10.0
const FAN_COLOR := Color(0.35, 0.8, 1.0, 0.3)

var _centre: MeshInstance3D
var _fan_material: StandardMaterial3D


func _init() -> void:
	name = "EditorMarkers"
	var sphere := SphereMesh.new()
	sphere.radius = CENTRE_RADIUS
	sphere.height = CENTRE_RADIUS * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_centre = MeshInstance3D.new()
	_centre.name = "CentreOfMass"
	_centre.mesh = sphere
	# Seen through the hull, which it sits inside.
	_centre.material_override = _material(CENTRE_COLOR, true)
	_centre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_centre)
	_fan_material = _material(FAN_COLOR, false)


## Puts the markers on a design standing at a place: the sphere at its centre
## of mass, and one fan for each weapon that can fire level.
func show_for(design: RobotDesign, place: Transform3D) -> void:
	for child in get_children():
		if child != _centre:
			child.free()
	_centre.position = place * (DesignStats.of(design)["com"] as Vector3)
	var index := 0
	for module in DesignRules.modules_of(design.modules):
		if module and module.type.is_weapon():
			var fan := _fan(module, place)
			if fan:
				fan.name = "Arc%d" % index
				add_child(fan)
			index += 1


## The fan of a weapon's arc, level with its muzzle, or null when the weapon
## cannot fire level (WeaponArc says so). A weapon facing up or down covers
## every direction round it. One on a joint that turns about the vertical
## covers its arc swung as far as the joint turns each way, a full circle at
## most: the vehicle's gun, on a rotor that turns all the way round, fires all
## round. The fan is drawn from the muzzle in the design pose. The apex is the
## first vertex.
func _fan(module: RobotModule, place: Transform3D) -> MeshInstance3D:
	var facing := Vector3(module.facing)
	var all_round := module.facing.y != 0
	var middle := Vector3.FORWARD if all_round else facing
	if not WeaponArc.contains(module, middle):
		return null
	var span := 360.0 if all_round else minf(module.type.arc_degrees + 2.0 * _yaw_reach_degrees(module), 360.0)
	var steps := maxi(ceili(span / FAN_STEP_DEGREES), 1)
	var apex := place * module.muzzle_local()
	var vertices := PackedVector3Array([apex])
	for i in steps + 1:
		var turn := deg_to_rad(-span * 0.5 + span * i / steps)
		vertices.append(apex + place.basis * (Basis(Vector3.UP, turn) * middle) * FAN_RADIUS)
	var indices := PackedInt32Array()
	for i in steps:
		indices.append_array([0, i + 1, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _fan_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## How far the joint a module sits on turns it about the vertical each way, in
## degrees: 0 on the hull, on a plate, or on a joint whose axis is not
## vertical.
static func _yaw_reach_degrees(module: RobotModule) -> float:
	var joint := module.mount
	if joint == null or joint.type.joint_kind == ModuleType.JointKind.PLATE:
		return 0.0
	if absf(joint.joint_axis().dot(Vector3.UP)) < 0.999:
		return 0.0
	return joint.type.yaw_limit_degrees


static func _material(color: Color, through_the_model: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.no_depth_test = through_the_model
	return material
