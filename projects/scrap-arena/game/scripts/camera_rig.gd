class_name CameraRig
extends Node3D

## Third-person camera behind the robot, and the view from its gunner's seat.
## The rig follows its target, turns with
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
##
## CHANGE_SEAT moves the view into the gunner's seat and back at once, the
## crosshair staying on its point (docs/scrap-arena/first-person-design.md).
## There the rig itself is the eye, with no arm behind it: SEAT_ASIDE to the left
## of the axis the gun's turret turns on, as the aim looks, and SEAT_OVER_TOP
## over the machine. A ceiling brings it down and a wall brings it in. It
## follows the machine's place, not its tilt, and steps are smoothed. The edges
## of a small cabin stand round the view and turn with the aim; they go when the
## turret does. A machine destroyed is seen from behind.

## The gunner's eye: to the left of the turret's axis and over the machine's top,
## in metres.
const SEAT_ASIDE := 1.0
const SEAT_OVER_TOP := 1.0
## How strong a shake or a kick is there, against behind the machine.
const SEAT_JOLT := 0.5
## How fast the eye follows the machine up and down a step, a second, and how far
## behind it may be, in metres.
const STEP_FOLLOW := 12.0
const STEP_LAG := 0.5
## Radius of the ball that keeps the eye out of walls, in metres.
const EYE_RADIUS := 0.15
## How many times a change of place works out the view and what is in its way,
## which hang on each other.
const PLACING_ROUNDS := 6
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
## Whether this arena has the gunner's seat.
var has_gunner_seat := true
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
## The cabin's edges, seen from the gunner's seat only.
var edges: GunnerEdges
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
## Whether the view is in the gunner's seat; the axis it turns about there, in
## the robot's own space, and the turret on that axis, null without one.
var _seated := false
var _seat_axis := Vector3.ZERO
var _seat_turret: RobotModule
var _eye_ball := SphereShape3D.new()
## How far aside a wall lets the eye be and how far it is, in metres.
var _aside_to := SEAT_ASIDE
var _aside := SEAT_ASIDE
## How far the eye is behind the robot's height, above it, while steps are
## smoothed, and the robot's height it was worked out for.
var _step_lag := 0.0
var _last_height := 0.0
## How long the arm was when _keep_off_walls last cast it.
var _arm_length := 0.0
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


func _init() -> void:
	# Before _ready: the arena has it follow the robot first, which paints them.
	edges = GunnerEdges.new()
	edges.top_level = true
	edges.visible = false
	add_child(edges)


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
	_eye_ball.radius = EYE_RADIUS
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
	_take_place()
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
	if _seated != _wants_seat():
		_take_place()
	_lowered = _near(_lowered, _lower_to, delta)
	_aside = _near(_aside, _aside_to, delta)
	_smooth_steps(delta)
	if _seated:
		_keep_the_eye_clear()
	_follow_target()
	_rise_over_robot(delta)
	_lower_after_cover(delta)
	_shake_view(delta)
	_place_edges()


func _physics_process(_delta: float) -> void:
	_under_cover = _structure_overhead()
	# The eye in the seat looks for itself at every frame it is drawn.
	if not _seated:
		_keep_under_ceiling()
		_keep_off_walls()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.RELEASE_MOUSE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event.is_action_pressed(InputActions.LOOK_ROUND) and is_aim_active():
		_look_round()
		return
	if event.is_action_pressed(InputActions.CHANGE_SEAT):
		change_seat()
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
	_seat_turret = null
	for joint in robot.get_joints():
		if robot.get_weapons().any(func(weapon: RobotModule) -> bool: return weapon.mount == joint):
			_seat_turret = joint
			break
	var under := _seat_turret if _seat_turret else robot.get_core()
	if under:
		_seat_axis = under.footprint_center() * Vector3(1.0, 0.0, 1.0)
		edges.paint(_edge_color(robot, under))
	_last_height = robot.global_position.y
	_step_lag = 0.0
	look_ahead(heading)
	_take_place()


## Goes into the gunner's seat, or back behind the machine, and keeps the choice.
## Nothing where there is no seat to go to.
func change_seat() -> void:
	if not has_gunner_seat or not _has_live_target():
		return
	ViewChoice.choose(not ViewChoice.gunner_seat)
	var held: Variant = null
	if not is_aim_held():
		held = get_aim_point(_own_body())
	_take_place(held)


## Whether the view is from the gunner's seat now.
func in_gunner_seat() -> bool:
	return _seated


func _wants_seat() -> bool:
	return has_gunner_seat and ViewChoice.gunner_seat and _has_live_target()


func _has_live_target() -> bool:
	var robot := target as RobotBody
	return robot != null and robot.alive


## Puts the view where it belongs at once, in the seat or behind the machine,
## with everything in its way already reckoned with; given a point, with the
## crosshair on it.
func _take_place(point: Variant = null) -> void:
	if target == null or not is_inside_tree():
		return
	_seated = _wants_seat()
	spring_arm.spring_length = 0.0 if _seated else spring_length
	_step_lag = 0.0
	_aside = SEAT_ASIDE
	_lowered = 0.0
	_rise = 0.0
	for i in PLACING_ROUNDS:
		_follow_target()
		_keep_under_ceiling()
		_lowered = _lower_to
		_aside = _aside_to
		_follow_target()
		_keep_off_walls()
		_rise = _rise_limit
		if point != null:
			_aim_at(point)
	_follow_target()
	# The spring arm gets there itself only at the next physics step.
	_mount.position = Vector3(0.0, 0.0, _arm_length)
	_rise_over_robot(0.0)
	_place_edges()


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
		_held_point = get_aim_point(_own_body())
		_view = Vector2(yaw, pitch)
	_look = Look.ROUND


## Turns the aim's own angles to the place it is held on, seen from here, and
## the view a step towards them.
func _turn_back(delta: float) -> void:
	_aim_at(_held_point, _turned_since)
	_back_left -= delta
	if _back_left <= 0.0:
		_look = Look.AHEAD
		return
	var share := smoothstep(0.0, 1.0, 1.0 - _back_left / LOOK_BACK_SECONDS)
	_view = Vector2(lerp_angle(_back_from.x, yaw, share), lerpf(_back_from.y, pitch, share))


## Turns the aim's own angles to a point, seen from here, and a turn more.
func _aim_at(point: Vector3, turn := Vector2.ZERO) -> void:
	# The line the camera looks along when it is behind the aim: through the
	# pivot, or as far over it as the camera has risen. From the seat it passes
	# the axis as far to the left as the eye is, which hangs on the aim itself.
	var from := _axis_global() if _seated else global_position
	var aside := _aside if _seated else 0.0
	var to_point := point - Vector3(from.x, global_position.y + _rise, from.z)
	var away := Vector2(to_point.x, to_point.z).length()
	var past := asin(aside / away) if away > aside else 0.0
	var ahead := sqrt(maxf(away * away - aside * aside, 0.0))
	yaw = wrapf(atan2(-to_point.x, -to_point.z) - past + turn.x, -PI, PI)
	pitch = clampf(atan2(to_point.y, ahead) + turn.y, deg_to_rad(min_pitch_degrees), upper_pitch_limit())


## The robot it follows, for a ray that is to pass through it.
func _own_body() -> Array[RID]:
	var robot := target as RobotBody
	var exclude: Array[RID] = []
	if robot:
		exclude.append(robot.get_rid())
	return exclude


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
	if _seated:
		global_position = _axis_global() + Vector3.UP * (_top + _eye_over_top() - _lowered) + _left() * _aside
	else:
		global_position = target.get_global_transform_interpolated().origin + Vector3.UP * (pivot_height - _lowered)
	var angles := view_angles()
	rotation = Vector3(0.0, angles.x, 0.0)
	if _pitch_pivot:
		_pitch_pivot.rotation = Vector3(angles.y, 0.0, 0.0)


## The seat's axis where the robot stands, at the height of its origin. A robot's
## tilt does not move it.
func _axis_global() -> Vector3:
	var place := target.get_global_transform_interpolated()
	return place.origin + Basis(Vector3.UP, place.basis.get_euler().y) * _seat_axis


## The player's left, as the aim looks.
func _left() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.LEFT


## The eye over the robot's top with nothing in the way, in metres.
func _eye_over_top() -> float:
	return maxf(SEAT_OVER_TOP + _step_lag, 0.0)


## Lets the eye fall behind the robot's height, and catch up with it.
func _smooth_steps(delta: float) -> void:
	if target == null:
		return
	var height := target.get_global_transform_interpolated().origin.y
	_step_lag = clampf(_step_lag + _last_height - height, -STEP_LAG, STEP_LAG)
	_step_lag = _near(_step_lag, 0.0, delta, STEP_FOLLOW)
	_last_height = height


## The cabin's edges turn with the aim, not with the head, and jolt with the
## view.
func _place_edges() -> void:
	edges.visible = _seated and (_seat_turret == null or _seat_turret.view != null)
	if not edges.visible:
		return
	var aim := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var view := camera.global_basis
	edges.global_transform = Transform3D(aim, global_position + view.x * camera.h_offset + view.y * camera.v_offset)
	edges.fit(camera)


## The colour of the part under the seat, as the robot is painted.
static func _edge_color(robot: RobotBody, under: RobotModule) -> Color:
	return under.type.color * (robot.design.tint if robot.design else Color.WHITE)


## Finds how far a ceiling over the robot brings the pivot down: as far as the
## arm, looking down, is to go up. What would touch the lens brings it down at
## once.
func _keep_under_ceiling() -> void:
	if target == null:
		return
	if _seated:
		_keep_the_eye_clear()
		return
	var span := maxf(pivot_height - _top, 0.0)
	var from := target.global_position + Vector3.UP * (pivot_height - span)
	var up := span + maxf(-sin(view_angles().y), 0.0) * spring_arm.spring_length
	_lower_to = clampf(up - _free_way(from, Vector3.UP, up), 0.0, span) if span > 0.0 else 0.0
	if _lowered < _lower_to:
		_lowered = clampf(span - _free_way(from, Vector3.UP, span, _lens), _lowered, _lower_to)


## Finds how far a ceiling brings the gunner's eye down, to the robot's top at
## the lowest, and how far in a wall brings it: up over the axis first, which
## the robot itself keeps clear, and then aside. What would touch it moves it at
## once. Called where the eye is moved, since each move of it is to be clear.
func _keep_the_eye_clear() -> void:
	var over := _eye_over_top()
	var top := _axis_global() + Vector3.UP * _top
	_lower_to = over - _free_way(top, Vector3.UP, over, _eye_ball)
	_lowered = maxf(_lowered, _lower_to)
	_aside_to = _free_way(top + Vector3.UP * (over - _lowered), _left(), SEAT_ASIDE, _eye_ball)
	_aside = minf(_aside, _aside_to)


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
	_arm_length = length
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
static func _near(height: float, wanted: float, delta: float, rate := RISE_FOLLOW) -> float:
	var next := lerpf(height, wanted, 1.0 - exp(-rate * delta))
	return wanted if absf(next - wanted) < 0.001 else next


## Offsets the view by the shake and the kick, which die away meanwhile; the
## shake's direction wanders, so the view jolts about rather than circling.
func _shake_view(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta / SHAKE_SECONDS)
	_kick_age += delta
	if camera == null:
		return
	var jolt := SEAT_JOLT if _seated else 1.0
	var back := kicked() * jolt
	camera.fov = FOV + back * KICK_FOV_DEGREES
	camera.h_offset = 0.0
	camera.v_offset = back * KICK_LIFT
	if shake <= 0.0:
		return
	_shake_time += delta
	var turn := _shake_noise.get_noise_1d(_shake_time * SHAKE_RATE) * TAU * 2.0
	var reach := shake * shake * SHAKE_OFFSET * jolt
	camera.h_offset = cos(turn) * reach
	camera.v_offset += sin(turn) * reach
