class_name ModulePicture
extends TextureRect

## A still picture of a type of block, whole and unpainted, as the game draws it,
## seen from its front right and a little above. It is drawn once.

const FROM := Vector3(0.8, 0.55, -1.0)
## The part of the picture the block fills, across or along.
const FILLS := 0.9

var _module: RobotModule


func _init(type: ModuleType, pixels: Vector2i) -> void:
	custom_minimum_size = pixels
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.size = pixels * 2
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var stand := Node3D.new()
	viewport.add_child(stand)
	_module = RobotModule.new(type, Vector3i.ZERO)
	_module.view = ModuleView.new(_module, stand, RobotBody.model_pieces(type))
	for cube in _module.cubes:
		_module.view.set_color(cube, Color.WHITE if _module.view.has_piece(cube) else type.color, false)
	_module.view.upload()
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.look_at_from_position(Vector3(0.3, 1.2, -0.9), Vector3.ZERO)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color.WHITE
	surroundings.environment.ambient_light_energy = 0.6
	viewport.add_child(surroundings)
	viewport.add_child(_camera_on(_module.view.mesh.get_aabb(), float(pixels.x) / pixels.y))
	texture = viewport.get_texture()


## A camera without perspective that just holds a box, for a picture that many
## times as wide as it is high.
static func _camera_on(box: AABB, aspect: float) -> Camera3D:
	var camera := Camera3D.new()
	var middle := box.get_center()
	var reach := box.size.length()
	camera.look_at_from_position(middle + FROM.normalized() * (reach + 1.0), middle)
	var half := Vector2.ZERO
	for i in 8:
		var corner := camera.transform.affine_inverse() * box.get_endpoint(i)
		half = half.max(Vector2(absf(corner.x), absf(corner.y)))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.0 * maxf(half.y, half.x / aspect) / FILLS
	camera.near = 0.05
	camera.far = reach * 2.0 + 2.0
	return camera
