class_name TrackMotion
extends RefCounted

## Runs the tracks of a robot as drawn: each at the speed its own side goes
## over the ground, so that turning on the spot they run opposite ways. One
## that has stopped stands still and is dragged. Only the links move (see
## TrackLoop). One per robot, as it remembers the last heading.

## Slower than this, in metres per second, a track stands still.
const STANDING := 0.02

var _last_yaw := NAN


func update(robot: RobotBody, delta: float) -> void:
	var yaw := robot.rotation.y
	var turning := angle_difference(_last_yaw, yaw) / delta if not is_nan(_last_yaw) and delta > 0.0 else 0.0
	_last_yaw = yaw
	for module in robot.get_modules():
		if module.type.tread_pitch <= 0.0 or not module.works():
			continue
		var away := robot.global_basis * module.footprint_center()
		var over_ground := robot.velocity + Vector3(0.0, turning, 0.0).cross(away)
		var speed := over_ground.dot(robot.global_basis * Vector3(module.facing))
		if absf(speed) < STANDING:
			continue
		var half := TrackLoop.MARK_EVERY * 0.5
		module.tread = wrapf(module.tread + speed * delta / module.type.tread_pitch, -half, half)
		module.view.run_tread(module.tread)
