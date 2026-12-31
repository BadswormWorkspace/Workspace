class_name BlastBench
extends Node3D

## A scene to look at and listen to the exploding barrel (#100) before
## anything in the game explodes: a barrel on the asphalt in the district's
## look, which goes off every REPEAT_SECONDS, and on Space at once. Escape
## closes it. Run it with
##   godot --path . res://scenes/blast_bench.tscn

const REPEAT_SECONDS := 5.0
## The barrel is gone from the blast until this long before the next.
const BACK_SECONDS := 1.0
const FIRST_AFTER := 1.5
const BARREL_SIZE := Vector2(0.45, 1.3)
const CAMERA_FROM := Vector3(7.0, 3.4, 10.0)

var effects: ImpactEffects
var barrel: MeshInstance3D
var _until_next := FIRST_AFTER


func _ready() -> void:
	Look.set_cel_look(1.0)
	var world := WorldEnvironment.new()
	world.environment = Look.environment()
	add_child(world)
	add_child(Look.sun())
	var camera := Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(CAMERA_FROM, Vector3(0.0, 1.8, 0.0))
	Look.add_outlines(camera)
	_add(_box(Vector3(80.0, 1.0, 80.0)), Vector3(0.0, -0.5, 0.0), &"asphalt")
	_add(_box(Vector3(0.5, 3.0, 6.0)), Vector3(-7.0, 1.5, -2.0), &"concrete")
	_add(_box(Vector3(6.0, 2.6, 2.4)), Vector3(4.0, 1.3, -8.0), &"steel")
	var drum := CylinderMesh.new()
	drum.top_radius = BARREL_SIZE.x
	drum.bottom_radius = BARREL_SIZE.x
	drum.height = BARREL_SIZE.y
	barrel = _add(drum, Vector3(0.0, BARREL_SIZE.y / 2.0, 0.0), &"steel")
	effects = ImpactEffects.new()
	add_child(effects)


func _physics_process(delta: float) -> void:
	_until_next -= delta
	if _until_next <= BACK_SECONDS:
		barrel.visible = true
	if _until_next <= 0.0:
		explode()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).physical_keycode:
		KEY_SPACE:
			explode()
		KEY_ESCAPE:
			get_tree().quit()


func explode() -> void:
	barrel.visible = false
	effects.blast(barrel.global_position)
	_until_next = REPEAT_SECONDS


func _add(mesh: Mesh, at: Vector3, surface: StringName) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = Look.material(surface)
	view.position = at
	add_child(view)
	return view


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box
