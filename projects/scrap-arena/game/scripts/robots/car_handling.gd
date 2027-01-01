class_name CarHandling
extends RefCounted

## How a robot on wheels drives: like a car. The front wheels steer, by less
## the faster it goes; it turns along the arc they set, so it cannot turn on
## the spot; it carries its momentum, so it slides a little out of a turn
## until its tyres grip again; and S brakes it, then backs it up. Pure state,
## so a check can drive it without a scene: PlayerRobot steps it each physics
## frame and moves the robot with its velocity.
##
## Throttle and steering run from -1 to 1: throttle 1 forward, -1 back; steer 1
## to the left. Speeds are in metres per second, angles in radians, yaw
## counter-clockwise seen from above.

## Steering lock at a standstill and at top speed.
const MAX_STEER := deg_to_rad(34.0)
const MIN_STEER := deg_to_rad(9.0)
## How fast the front wheels turn towards the lock the input asks for.
const STEER_RATE := deg_to_rad(120.0)
## Top speed backwards, as a share of top speed forwards.
const REVERSE_SHARE := 0.4
## Deceleration while braking against the way it moves, and while it scrapes
## along with nothing to drive it (top speed 0: no wheels left that turn).
const BRAKE := 22.0
## Deceleration while rolling with the throttle eased off.
const DRAG := 2.5
## How fast the tyres take out sideways speed: the share left after a second is
## exp(-GRIP).
const GRIP := 6.0
## Shortest wheelbase it allows, so a tiny or damaged vehicle does not spin.
const MIN_WHEELBASE := 1.0

## Speed along its heading, positive forwards.
var forward_speed := 0.0
## Speed across its heading, positive to its right: the slide.
var lateral_speed := 0.0
## How far the front wheels are steered now, positive to the left.
var steer_angle := 0.0


## Advances by one step and returns how far it turns, in radians.
## pull is how far it turns by itself for each metre it drives (see SidePull).
func step(throttle: float, steer_input: float, top_speed: float, acceleration: float, wheelbase: float,
		delta: float, pull := 0.0) -> float:
	throttle = clampf(throttle, -1.0, 1.0)
	steer_input = clampf(steer_input, -1.0, 1.0)
	var share := clampf(absf(forward_speed) / top_speed, 0.0, 1.0) if top_speed > 0.0 else 0.0
	var lock := lerpf(MAX_STEER, MIN_STEER, share)
	steer_angle = move_toward(steer_angle, steer_input * lock, STEER_RATE * delta)
	var target := throttle * top_speed * (REVERSE_SHARE if throttle < 0.0 else 1.0)
	var rate := acceleration
	if top_speed <= 0.0 or (forward_speed != 0.0 and signf(target) != signf(forward_speed) and target != 0.0):
		rate = BRAKE
	elif absf(target) < absf(forward_speed):
		rate = DRAG if is_zero_approx(throttle) else maxf(acceleration, DRAG)
	forward_speed = move_toward(forward_speed, target, rate * delta)
	var yaw := forward_speed * (tan(steer_angle) / maxf(wheelbase, MIN_WHEELBASE) + pull) * delta
	# The body turns under its momentum: what was ahead is now partly sideways.
	var along := forward_speed
	forward_speed = along * cos(yaw) - lateral_speed * sin(yaw)
	lateral_speed = lateral_speed * cos(yaw) + along * sin(yaw)
	lateral_speed *= exp(-GRIP * delta)
	return yaw


## The horizontal velocity in world space, for a heading in world space.
func velocity(heading: Basis) -> Vector3:
	return heading * Vector3(lateral_speed, 0.0, -forward_speed)
