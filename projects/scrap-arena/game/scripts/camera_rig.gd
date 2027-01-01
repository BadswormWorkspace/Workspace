class_name CameraRig
extends Node3D

## Third-person camera behind the robot. The rig follows its target, turns with
## the mouse and keeps the camera out of walls through a SpringArm3D.
##
## Hierarchy: rig (yaw) -> pitch pivot -> SpringArm3D -> mount -> Camera3D. The
## spring arm casts along its local +Z axis, which points behind the robot, and
## puts the mount at its end.
##
## The camera is in the middle, so the pivot stands over the robot, which would
## cover the crosshair otherwise. Under a ceiling the pivot comes down, to the
## robot's top at the lowest, so that the arm behind it still has room to go up.
##
## Holding LOOK_ROUND turns the view without moving the aim: yaw and pitch,
## which the robot drives and aims by, stay as they are, and the aim stays on the
## place in the world it was on. Released, the view goes back behind the aim
## within LOOK_BACK_SECONDS, from where the robot is by then
## (docs/scrap-arena/camera-view-design.md).
##
## By a wall the camera keeps off both the wall and the robot. When a wall behind
## shortens the arm to within RISE_WITHIN of the robot, the camera rises over it,
## by up to RISE, looking the same way; a ceiling stops it. The higher the view
## looks above level, the less it rises, and not at all from max_pitch_degrees
## up: the robot is then out of the way, and from higher the crosshair would
## leave the reach of its guns.
##
## A heavy blow shakes the view (add_shake): the camera's view is offset
## sideways and up and down, the camera node itself staying where it is, and
## the aim ignores the shake, so the crosshair's point is the same with it as
## without. The recoil of the robot's own heavy gun (add_kick) is the same kind
## of jolt: the view widens, as if thrown back, and jumps up, about the same
## crosshair point.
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
## Radius of the ball that keeps the camera out of walls, in metres.
const PROBE_RADIUS := 0.35
## Gap kept between that ball and a wall beside or above it, in metres.
const PROBE_GAP := 0.1
## Radius of the ball round the camera itself that a ceiling never enters, in
## metres: a camera already risen comes down at once only for this one. Smaller,
## it comes down more gently past an edge, but grazes a deck it backs under.
const LENS_RADIUS := 0.3
## How near the robot's box a shortened arm's end makes the camera rise, in
## metres.
const RISE_WITHIN := 2.0
## How far it rises when the arm ends at the box or in it, in metres. It rises
## no further than the arm is short.
const RISE := 3.0
## How fast it gets to that height, a second, and the pivot to its own.
const RISE_FOLLOW := 12.0
## The pivot over the robot's top, and the least it is over the ground whatever
## the robot, in metres.
const OVER_TOP := 1.4
const LEAST_PIVOT := 3.0
## How long the view takes to go back behind the aim after looking round.
const LOOK_BACK_SECONDS := 0.15

## Whether the view is the aim's, is turned by itself, or is on its way back.
enum Look { AHEAD, ROUND, BACK }

@export var mouse_sensitivity := 0.0025
@export var min_pitch_degrees := -55.0
@export var max_pitch_degrees := 25.0
## The upward limit while a structure is overhead (see the class notes).
@export var max_pitch_under_cover_degrees := 60.0
## How far above the pivot a structure still counts as overhead, in metres.
@export var cover_height := 20.0
@export var spring_length := 7.0
## The pivot above the target, with no ceiling in the way; see follow.
@export var pivot_height := 3.0
@export var aim_distance := 300.0

## The node to follow.
var target: Node3D
## Horizontal angle of the aim in radians; 0 looks towards -Z. The view has the
## same, but while the player looks round.
var yaw := 0.0
## Vertical angle of the aim in radians; negative looks down.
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
## At the spring arm's end, which moves it; the camera rises from here.
var _mount: Node3D
var _probe := SphereShape3D.new()
var _lens := SphereShape3D.new()
## How far the camera may rise now and how far it has, in metres.
var _rise_limit := 0.0
var _rise := 0.0
## The robot's top above the target, which the pivot never goes under, and how
## far a ceiling is to bring the pivot down and has, in metres.
var _top := 0.0
var _lower_to := 0.0
var _lowered := 0.0
var _look := Look.AHEAD
## The view's own angles while it is not the aim's, as (yaw, pitch).
var _view := Vector2.ZERO
## The place in the world the aim stays on meanwhile.
var _held_point := Vector3.ZERO
## On the way back: the seconds left, where it started, and what the mouse has
## turned the aim by since.
var _back_left := 0.0
var _back_from := Vector2.ZERO
var _turned_since := Vector2.ZERO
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
	spring_arm.spring_length = spring_length
	spring_arm.collision_mask = Layers.WORLD
	spring_arm.margin = 0.2
	_probe.radius = PROBE_RADIUS
	_lens.radius = LENS_RADIUS
	spring_arm.shape = _probe
	_pitch_pivot.add_child(spring_arm)
	_mount = Node3D.new()
	_mount.name = "Mount"
	spring_arm.add_child(_mount)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV
	camera.current = true
	_mount.add_child(camera)

	_follow_target()
	if capture_mouse_on_start and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _look == Look.ROUND and not Input.is_action_pressed(InputActions.LOOK_ROUND):
		_back_from = _view
		_back_left = LOOK_BACK_SECONDS
		_turned_since = Vector2.ZERO
		_look = Look.BACK
	elif _look == Look.BACK:
		_turn_back(delta)
	_lowered = _near(_lowered, _lower_to, delta)
	_follow_target()
	_rise_over_robot(delta)
	_lower_after_cover(delta)
	_shake_view(delta)


func _physics_process(_delta: float) -> void:
	_under_cover = _structure_overhead()
	_keep_under_ceiling()
	_keep_off_walls()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.RELEASE_MOUSE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event.is_action_pressed(InputActions.LOOK_ROUND) and is_aim_active():
		_look_round()
		return
	var mouse_button := event as InputEventMouseButton
	if mouse_button and mouse_button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn_by(motion.relative)


## Follows a robot, its view ahead along heading. The pivot stands OVER_TOP
## above the robot's top, so a taller robot has a higher camera and none covers
## the crosshair.
func follow(robot: RobotBody, heading: float) -> void:
	_top = robot.get_bounds().end.y
	pivot_height = maxf(LEAST_PIVOT, _top + OVER_TOP)
	target = robot
	look_ahead(heading)


## Turns the aim, and the view with it, to a heading, whether or not the player
## was looking round.
func look_ahead(heading: float) -> void:
	_look = Look.AHEAD
	yaw = heading


## Turns the view as a mouse move of relative pixels does, within the limits:
## the aim with it, unless the player looks round. Out of cover a view still
## above max_pitch_degrees may come down but not go higher, while
## _lower_after_cover brings it down.
func turn_by(relative: Vector2) -> void:
	var turn := -relative * mouse_sensitivity
	if _look == Look.BACK:
		_turned_since += turn
		return
	var now := view_angles()
	var upper := upper_pitch_limit()
	if not _under_cover:
		upper = maxf(upper, minf(now.y, deg_to_rad(max_pitch_under_cover_degrees)))
	_set_view(Vector2(wrapf(now.x + turn.x, -PI, PI), clampf(now.y + turn.y, deg_to_rad(min_pitch_degrees), upper)))
	if _under_cover and view_angles().y > deg_to_rad(max_pitch_degrees):
		_raised_under_cover = true


## Where the view looks, as (yaw, pitch) in radians.
func view_angles() -> Vector2:
	return Vector2(yaw, pitch) if _look == Look.AHEAD else _view


## Whether the aim stays on a place in the world, the view being turned away
## from it or on its way back.
func is_aim_held() -> bool:
	return _look != Look.AHEAD


func _set_view(angles: Vector2) -> void:
	if _look == Look.AHEAD:
		yaw = angles.x
		pitch = angles.y
	else:
		_view = angles


func _look_round() -> void:
	if _look == Look.AHEAD:
		var robot := target as RobotBody
		var exclude: Array[RID] = []
		if robot:
			exclude.append(robot.get_rid())
		_held_point = get_aim_point(exclude)
		_view = Vector2(yaw, pitch)
	_look = Look.ROUND


## Turns the aim's own angles to the place it is held on, seen from here, and
## the view a step towards them.
func _turn_back(delta: float) -> void:
	# The line the camera looks along when it is behind the aim: through the
	# pivot, or as far over it as the camera has risen.
	var to_point := _held_point - global_position - Vector3.UP * _rise
	yaw = wrapf(atan2(-to_point.x, -to_point.z) + _turned_since.x, -PI, PI)
	pitch = clampf(atan2(to_point.y, Vector2(to_point.x, to_point.z).length()) + _turned_since.y,
		deg_to_rad(min_pitch_degrees), upper_pitch_limit())
	_back_left -= delta
	if _back_left <= 0.0:
		_look = Look.AHEAD
		return
	var share := smoothstep(0.0, 1.0, 1.0 - _back_left / LOOK_BACK_SECONDS)
	_view = Vector2(lerp_angle(_back_from.x, yaw, share), lerpf(_back_from.y, pitch, share))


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


## Flat forward direction of the aim (towards -Z at yaw 0).
func get_flat_forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


## The world point under the crosshair, or a far point along the view ray,
## as without shake: the ray starts where the view would be unshaken. While the
## player looks round it stays the point it was.
## Call from physics processing.
func get_aim_point(exclude: Array[RID]) -> Vector3:
	return get_aim_hit(exclude)["position"]


## What the crosshair's ray meets first, as intersect_ray gives it; only the
## far point, as position, when it meets nothing, and only the point the aim is
## held on while the player looks round.
func get_aim_hit(exclude: Array[RID]) -> Dictionary:
	if is_aim_held():
		return {"position": _held_point}
	var center := get_viewport().get_visible_rect().size * 0.5
	var view := camera.global_transform.orthonormalized().basis
	var origin := camera.project_ray_origin(center) - view.x * camera.h_offset - view.y * camera.v_offset
	var far_point := origin + camera.project_ray_normal(center) * aim_distance
	var query := PhysicsRayQueryParameters3D.create(origin, far_point, Layers.AIMABLE, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return {"position": far_point} if hit.is_empty() else hit


## A world body within cover_height of the pivot, straight above it or along
## the view raised to max_pitch_under_cover_degrees. Robots, props and debris
## are on other layers, so only structures count.
func _structure_overhead() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var raised := Basis(Vector3.UP, view_angles().x) * Basis(Vector3.RIGHT, deg_to_rad(max_pitch_under_cover_degrees)) * Vector3.FORWARD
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
	var now := view_angles()
	now.y = move_toward(now.y, minf(now.y, limit), deg_to_rad(COVER_RELEASE_DEGREES_PER_SECOND) * delta)
	_set_view(now)
	if now.y <= limit:
		_raised_under_cover = false


func _follow_target() -> void:
	if target == null:
		return
	var origin := target.get_global_transform_interpolated().origin
	global_position = origin + Vector3.UP * (pivot_height - _lowered)
	var angles := view_angles()
	rotation = Vector3(0.0, angles.x, 0.0)
	if _pitch_pivot:
		_pitch_pivot.rotation = Vector3(angles.y, 0.0, 0.0)


## Finds how far a ceiling over the robot brings the pivot down: as far as the
## arm, looking down, is to go up. What would touch the lens brings it down at
## once.
func _keep_under_ceiling() -> void:
	if target == null:
		return
	var span := maxf(pivot_height - _top, 0.0)
	var from := target.global_position + Vector3.UP * (pivot_height - span)
	var up := span + maxf(-sin(view_angles().y), 0.0) * spring_arm.spring_length
	_lower_to = clampf(up - _free_way(from, Vector3.UP, up), 0.0, span) if span > 0.0 else 0.0
	if _lowered < _lower_to:
		_lowered = clampf(span - _free_way(from, Vector3.UP, span, _lens), _lowered, _lower_to)


## Finds how far the camera may rise from the end of the arm. The arm is cast
## anew here, for the view as it is now: the arm's own end is a step old, and
## once the view has turned it can lie in a wall or a ceiling, which a cast from
## there does not see. A camera already higher than that comes down with
## _rise_over_robot, or at once from what would touch it on the way.
func _keep_off_walls() -> void:
	if spring_arm == null:
		return
	var wanted := 0.0
	var from := spring_arm.global_position
	var back := spring_arm.global_basis.z
	var length := _free_way(from, back, spring_arm.spring_length)
	var short := spring_arm.spring_length - length
	var arm_end := from + back * length
	var robot := target as RobotBody
	if robot and short > 0.01:
		var bounds := robot.get_bounds()
		var end := robot.to_local(arm_end)
		var away := end.distance_to(end.clamp(bounds.position, bounds.end))
		wanted = minf(RISE * clampf(1.0 - away / RISE_WITHIN, 0.0, 1.0), short)
		wanted *= clampf(1.0 - view_angles().y / deg_to_rad(max_pitch_degrees), 0.0, 1.0)
	_rise_limit = _free_way(arm_end, Vector3.UP, wanted) if wanted > 0.0 else 0.0
	if _rise > _rise_limit:
		_rise = maxf(_free_way(arm_end, Vector3.UP, _rise, _lens), _rise_limit)


## How far, up to length, the camera's ball, or another, can go from a point
## before it is PROBE_GAP from a wall.
func _free_way(from: Vector3, direction: Vector3, length: float, ball := _probe) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = from
	query.motion = direction * (length + PROBE_GAP)
	query.collision_mask = Layers.WORLD
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	return clampf(safe * (length + PROBE_GAP) - PROBE_GAP, 0.0, length) if safe < 1.0 else length


## Raises the camera towards its height over the end of the arm.
func _rise_over_robot(delta: float) -> void:
	if camera == null:
		return
	_rise = _near(_rise, _rise_limit, delta)
	camera.position = Basis(Vector3.RIGHT, -view_angles().y) * Vector3(0.0, _rise, 0.0)


## A height a step nearer the one it is to get to.
static func _near(height: float, wanted: float, delta: float) -> float:
	var next := lerpf(height, wanted, 1.0 - exp(-RISE_FOLLOW * delta))
	return wanted if absf(next - wanted) < 0.001 else next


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
