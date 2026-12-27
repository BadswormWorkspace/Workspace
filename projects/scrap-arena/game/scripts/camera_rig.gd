class_name CameraRig
extends Node3D

## Third-person camera behind the robot. The rig follows its target, turns with
## the mouse and keeps the camera out of walls through a SpringArm3D.
##
## Hierarchy: rig (yaw) -> pitch pivot -> SpringArm3D (shoulder offset) -> Camera3D.
## The spring arm casts along its local +Z axis, which points behind the robot.
##
## A heavy blow shakes the view (add_shake): the camera's view is offset
## sideways and up and down, the camera node itself staying where the spring
## arm puts it, and the aim ignores the shake, so the crosshair's point is the
## same with it as without.

## How far the view moves at the shake's strongest, in metres; it moves as the
## square of the shake, so a light one barely shows.
const SHAKE_OFFSET := 0.22
## The shake dies away from 1 to 0 in this long, in seconds.
const SHAKE_SECONDS := 0.5
## How often the shake's direction turns, a second.
const SHAKE_RATE := 9.0

@export var mouse_sensitivity := 0.0025
@export var min_pitch_degrees := -55.0
@export var max_pitch_degrees := 25.0
@export var spring_length := 7.0
## Pivot above the robot's top, so the crosshair line clears the robot.
@export var pivot_height := 3.0
## Sideways offset that keeps the robot left of the crosshair.
@export var shoulder_offset := 1.8
@export var aim_distance := 300.0

## The node to follow.
var target: Node3D
## Horizontal angle in radians; 0 looks towards -Z.
var yaw := 0.0
## Vertical angle in radians; negative looks down.
var pitch := deg_to_rad(-15.0)
## Capture the mouse when the arena starts (off in tests and evidence runs).
var capture_mouse_on_start := true
## Lets tests and evidence runs fire without a captured mouse.
var force_aim := false
## How strong the shake is now, from 0 (none) to 1; see add_shake.
var shake := 0.0

var spring_arm: SpringArm3D
var camera: Camera3D
var _pitch_pivot: Node3D
## Seconds of shaking, which the wandering of its direction follows.
var _shake_time := 0.0
var _shake_noise := FastNoiseLite.new()


func _ready() -> void:
	# The rig is moved every rendered frame, so it must not be interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shake_noise.frequency = 1.0
	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "PitchPivot"
	add_child(_pitch_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.name = "SpringArm"
	spring_arm.position = Vector3(shoulder_offset, 0.0, 0.0)
	spring_arm.spring_length = spring_length
	spring_arm.collision_mask = Layers.WORLD
	spring_arm.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.35
	spring_arm.shape = probe
	_pitch_pivot.add_child(spring_arm)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 70.0
	camera.current = true
	spring_arm.add_child(camera)

	_follow_target()
	if capture_mouse_on_start and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_follow_target()
	_shake_view(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.RELEASE_MOUSE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var mouse_button := event as InputEventMouseButton
	if mouse_button and mouse_button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - motion.relative.x * mouse_sensitivity, -PI, PI)
		pitch = clampf(pitch - motion.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))


## True when the player's aim input should count.
func is_aim_active() -> bool:
	return force_aim or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Shakes the view, as strongly as strength says (1 is the strongest) on top
## of a shake already going, up to 1; it dies away within SHAKE_SECONDS.
func add_shake(strength: float) -> void:
	shake = clampf(shake + strength, 0.0, 1.0)


## Flat forward direction of the camera (towards -Z at yaw 0).
func get_flat_forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


## The world point under the crosshair, or a far point along the view ray,
## as without shake: the ray starts where the view would be unshaken.
## Call from physics processing.
func get_aim_point(exclude: Array[RID]) -> Vector3:
	var center := get_viewport().get_visible_rect().size * 0.5
	var view := camera.global_transform.orthonormalized().basis
	var origin := camera.project_ray_origin(center) - view.x * camera.h_offset - view.y * camera.v_offset
	var far_point := origin + camera.project_ray_normal(center) * aim_distance
	var query := PhysicsRayQueryParameters3D.create(origin, far_point, Layers.AIMABLE, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return far_point
	var position_hit: Vector3 = hit["position"]
	return position_hit


func _follow_target() -> void:
	if target == null:
		return
	var origin := target.get_global_transform_interpolated().origin
	global_position = origin + Vector3.UP * pivot_height
	rotation = Vector3(0.0, yaw, 0.0)
	if _pitch_pivot:
		_pitch_pivot.rotation = Vector3(pitch, 0.0, 0.0)


## Offsets the view by the shake, which dies away meanwhile; the direction
## wanders, so the view jolts about rather than circling.
func _shake_view(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta / SHAKE_SECONDS)
	if camera == null:
		return
	if shake <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	_shake_time += delta
	var turn := _shake_noise.get_noise_1d(_shake_time * SHAKE_RATE) * TAU * 2.0
	var reach := shake * shake * SHAKE_OFFSET
	camera.h_offset = cos(turn) * reach
	camera.v_offset = sin(turn) * reach
