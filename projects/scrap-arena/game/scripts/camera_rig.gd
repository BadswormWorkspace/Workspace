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
## same with it as without. The recoil of the robot's own heavy gun (add_kick)
## is the same kind of jolt: the view widens, as if thrown back, and jumps up,
## about the same crosshair point.
##
## The view looks up at most max_pitch_degrees, except under a structure: a
## world body within cover_height of the pivot, straight above it or along the
## view raised to max_pitch_under_cover_degrees, such as the water tower's tank
## from between its legs or just outside them. There it looks up to that
## limit, so the crosshair can reach what stands over the robot. The limit is
## as high as the vehicle gun can still use: higher, the crosshair point lies
## above or behind its muzzle and its arc refuses the shot. Leaving cover
## with the view raised past max_pitch_degrees brings it down to that limit at
## COVER_RELEASE_DEGREES_PER_SECOND.

## How far the view moves at the shake's strongest, in metres; it moves as the
## square of the shake, so a light one barely shows.
const SHAKE_OFFSET := 0.22
## The shake dies away from 1 to 0 in this long, in seconds.
const SHAKE_SECONDS := 0.5
## How often the shake's direction turns, a second.
const SHAKE_RATE := 9.0
## A full kick widens the view by this many degrees and lifts it by this many
## metres; it comes on over KICK_IN_SECONDS and dies away over the rest of
## KICK_SECONDS.
const KICK_FOV_DEGREES := 8.0
const KICK_LIFT := 0.24
const KICK_IN_SECONDS := 0.03
const KICK_SECONDS := 0.5
const FOV := 70.0
## How fast a view the mouse raised under cover comes down to
## max_pitch_degrees once out of cover, in degrees a second.
const COVER_RELEASE_DEGREES_PER_SECOND := 120.0

@export var mouse_sensitivity := 0.0025
@export var min_pitch_degrees := -55.0
@export var max_pitch_degrees := 25.0
## The upward limit while a structure is overhead (see the class notes).
@export var max_pitch_under_cover_degrees := 65.0
## How far above the pivot a structure still counts as overhead, in metres.
@export var cover_height := 20.0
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

## How strong the kick is, from 0 (none) to 1, and the seconds since it came;
## see add_kick.
var kick := 0.0
var _kick_age := INF

var spring_arm: SpringArm3D
var camera: Camera3D
var _pitch_pivot: Node3D
## Seconds of shaking, which the wandering of its direction follows.
var _shake_time := 0.0
var _shake_noise := FastNoiseLite.new()
## Whether a structure was overhead at the last physics frame.
var _under_cover := false
## Whether the mouse raised the view past max_pitch_degrees under cover, so
## it comes down once out of cover; a pitch set directly stays as set.
var _raised_under_cover := false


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
	camera.fov = FOV
	camera.current = true
	spring_arm.add_child(camera)

	_follow_target()
	if capture_mouse_on_start and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_follow_target()
	_lower_after_cover(delta)
	_shake_view(delta)


func _physics_process(_delta: float) -> void:
	_under_cover = _structure_overhead()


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
		turn_by(motion.relative)


## Turns the view as a mouse move of relative pixels does, within the limits.
## Out of cover a view still above max_pitch_degrees may come down but not go
## higher, while _lower_after_cover brings it down.
func turn_by(relative: Vector2) -> void:
	yaw = wrapf(yaw - relative.x * mouse_sensitivity, -PI, PI)
	var upper := upper_pitch_limit()
	if not _under_cover:
		upper = maxf(upper, minf(pitch, deg_to_rad(max_pitch_under_cover_degrees)))
	pitch = clampf(pitch - relative.y * mouse_sensitivity, deg_to_rad(min_pitch_degrees), upper)
	if _under_cover and pitch > deg_to_rad(max_pitch_degrees):
		_raised_under_cover = true


## The highest the view may look now, in radians: higher under cover.
func upper_pitch_limit() -> float:
	return deg_to_rad(max_pitch_under_cover_degrees if _under_cover else max_pitch_degrees)


## Whether a structure was overhead at the last physics frame.
func is_under_cover() -> bool:
	return _under_cover


## True when the player's aim input should count.
func is_aim_active() -> bool:
	return force_aim or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Shakes the view, as strongly as strength says (1 is the strongest) on top
## of a shake already going, up to 1; it dies away within SHAKE_SECONDS.
func add_shake(strength: float) -> void:
	shake = clampf(shake + strength, 0.0, 1.0)


## Kicks the view back, as strongly as strength says (1 is the strongest); it
## is still again within KICK_SECONDS. A new kick starts over.
func add_kick(strength: float) -> void:
	kick = clampf(strength, 0.0, 1.0)
	_kick_age = 0.0


## How far the view is kicked back now, from 0 to 1.
func kicked() -> float:
	if _kick_age >= KICK_SECONDS:
		return 0.0
	if _kick_age < KICK_IN_SECONDS:
		return kick * _kick_age / KICK_IN_SECONDS
	return kick * pow(1.0 - (_kick_age - KICK_IN_SECONDS) / (KICK_SECONDS - KICK_IN_SECONDS), 2.0)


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


## A world body within cover_height of the pivot, straight above it or along
## the view raised to max_pitch_under_cover_degrees. Robots, props and debris
## are on other layers, so only structures count.
func _structure_overhead() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var raised := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(max_pitch_under_cover_degrees)) * Vector3.FORWARD
	for direction: Vector3 in [Vector3.UP, raised]:
		var query := PhysicsRayQueryParameters3D.create(global_position, global_position + direction * cover_height,
			Layers.WORLD)
		if not space.intersect_ray(query).is_empty():
			return true
	return false


## Brings a view the mouse raised under cover down to max_pitch_degrees once
## out of cover.
func _lower_after_cover(delta: float) -> void:
	if not _raised_under_cover or _under_cover:
		return
	var limit := deg_to_rad(max_pitch_degrees)
	pitch = move_toward(pitch, minf(pitch, limit), deg_to_rad(COVER_RELEASE_DEGREES_PER_SECOND) * delta)
	if pitch <= limit:
		_raised_under_cover = false


func _follow_target() -> void:
	if target == null:
		return
	var origin := target.get_global_transform_interpolated().origin
	global_position = origin + Vector3.UP * pivot_height
	rotation = Vector3(0.0, yaw, 0.0)
	if _pitch_pivot:
		_pitch_pivot.rotation = Vector3(pitch, 0.0, 0.0)


## Offsets the view by the shake and the kick, which die away meanwhile; the
## shake's direction wanders, so the view jolts about rather than circling.
func _shake_view(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta / SHAKE_SECONDS)
	_kick_age += delta
	if camera == null:
		return
	var back := kicked()
	camera.fov = FOV + back * KICK_FOV_DEGREES
	camera.h_offset = 0.0
	camera.v_offset = back * KICK_LIFT
	if shake <= 0.0:
		return
	_shake_time += delta
	var turn := _shake_noise.get_noise_1d(_shake_time * SHAKE_RATE) * TAU * 2.0
	var reach := shake * shake * SHAKE_OFFSET
	camera.h_offset = cos(turn) * reach
	camera.v_offset += sin(turn) * reach
