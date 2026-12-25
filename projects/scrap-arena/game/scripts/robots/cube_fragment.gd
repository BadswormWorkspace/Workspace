class_name CubeFragment
extends RigidBody3D

## The piece of a cube that a shot destroyed, flung off its robot. It touches
## only the world, nothing can shoot it, and it shrinks away after a few
## seconds. A destroyed module's remaining cubes are not fragments: they fall
## as Debris, which stays.

const LIFETIME := 4.0
const SHRINK_SECONDS := 0.6
## At most this many at once; the oldest goes first.
const MAX_ALIVE := 160

static var _alive: Array = []

var _age := 0.0


## A new fragment showing a cube's mesh where the cube was, flying off with
## the push and a little spin.
static func break_off(robot: RobotBody, local: Transform3D, mesh: Mesh, push: Vector3, piece_mass: float) -> CubeFragment:
	var fragment := CubeFragment.new()
	fragment.name = "Fragment"
	fragment.collision_layer = 0
	fragment.collision_mask = Layers.WORLD
	fragment.mass = maxf(piece_mass, 0.2)
	var shape := Graybox.box_collider(Vector3.ONE * RobotModule.CELL_SIZE * 0.8)
	fragment.add_child(shape)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	fragment.add_child(view)
	robot.get_parent().add_child(fragment)
	fragment.global_transform = robot.global_transform * local
	fragment.reset_physics_interpolation()
	var scatter := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	fragment.linear_velocity = robot.velocity + push + scatter + Vector3.UP * randf_range(1.5, 3.0)
	fragment.angular_velocity = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 6.0
	_alive.append(fragment)
	_trim()
	return fragment


static func count_alive() -> int:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]):
			_alive.remove_at(i)
	return _alive.size()


static func _trim() -> void:
	count_alive()
	while _alive.size() > MAX_ALIVE:
		var oldest: Object = _alive.pop_front()
		if is_instance_valid(oldest):
			(oldest as Node).queue_free()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		_alive.erase(self)
		queue_free()
		return
	var left := LIFETIME - _age
	if left < SHRINK_SECONDS:
		for child in get_children():
			if child is MeshInstance3D:
				child.scale = Vector3.ONE * maxf(left / SHRINK_SECONDS, 0.01)
