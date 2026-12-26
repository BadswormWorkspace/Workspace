class_name CubeFragment
extends RigidBody3D

## The piece of a cube that a shot destroyed, flung off its robot, or a chunk
## of rubble from a broken building piece. It touches only the world, nothing
## can shoot it, and it shrinks away after a few seconds. A destroyed module's
## remaining cubes are not fragments: they fall as Debris, which stays.

const LIFETIME := 4.0
const SHRINK_SECONDS := 0.6
## At most this many at once; the oldest goes first.
const MAX_ALIVE := 160

static var _alive: Array = []

## The mesh it shows.
var view: MeshInstance3D

var _age := 0.0


## A new fragment showing a cube's mesh where the cube was, flying off with
## the push and a little spin.
static func break_off(robot: RobotBody, local: Transform3D, mesh: Mesh, push: Vector3, piece_mass: float) -> CubeFragment:
	return spawn(robot.get_parent(), robot.global_transform * local, mesh, robot.velocity + push, piece_mass, RobotModule.CELL_SIZE)


## A new fragment of about `size` metres showing a mesh at a place in the
## world, flying off with a velocity, a little scatter and spin.
static func spawn(parent: Node, place: Transform3D, mesh: Mesh, velocity: Vector3, piece_mass: float, size: float) -> CubeFragment:
	var fragment := CubeFragment.new()
	fragment.name = "Fragment"
	fragment.collision_layer = 0
	fragment.collision_mask = Layers.WORLD
	fragment.mass = maxf(piece_mass, 0.2)
	var shape := Graybox.box_collider(Vector3.ONE * size * 0.8)
	fragment.add_child(shape)
	fragment.view = MeshInstance3D.new()
	fragment.view.mesh = mesh
	# In the district the fragment is drawn in the same bands as its robot.
	if Look.cel_look() > 0.5:
		for surface in mesh.get_surface_count():
			fragment.view.set_surface_override_material(surface, Look.cel_like(mesh.surface_get_material(surface)))
	fragment.add_child(fragment.view)
	parent.add_child(fragment)
	fragment.global_transform = place
	fragment.reset_physics_interpolation()
	var scatter := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	fragment.linear_velocity = velocity + scatter + Vector3.UP * randf_range(1.5, 3.0)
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
