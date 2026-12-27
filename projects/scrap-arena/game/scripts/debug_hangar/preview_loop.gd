class_name PreviewLoop
extends RefCounted

## The debug hangar's preview loop, a development tool (see DebugHangar): a
## short fixed drive for the copy of the design in the yard, made of the same
## throttle, steering and fire a player's keys give, through controls of its
## own (see RobotControls), so the copy drives with the game's own handling.
## Made for a car: from the yard start it sprints north, straight up the ramp
## and off its end, makes a tight turn on full steering lock, brakes, then
## stands and fires at the nearest target. The hangar tells it where that
## target is (aim_point); it does not look at the world itself.

## The steps, in order, each held for its seconds: move in the RobotControls
## convention ((0, -1) forward, x to the right), and whether it fires. The
## sprint holds the throttle long enough to take the ramp at speed and land
## past it; the turn coasts on full lock to the right, so it stays tight;
## the brake holds S until the car has stopped, about; the last step stands
## and fires.
const STEPS: Array[Dictionary] = [
	{"name": &"sprint", "seconds": 3.2, "move": Vector2(0.0, -1.0), "fire": false},
	{"name": &"turn", "seconds": 2.2, "move": Vector2(1.0, 0.0), "fire": false},
	{"name": &"brake", "seconds": 0.35, "move": Vector2(0.0, 1.0), "fire": false},
	{"name": &"fire", "seconds": 3.0, "move": Vector2.ZERO, "fire": true},
]

## What the copy is driven by while the loop runs.
var controls := RobotControls.new()
## The step running, an index into STEPS, and the seconds spent in it.
var step_index := 0
var step_time := 0.0
## The seconds since the loop started.
var time := 0.0


func _init() -> void:
	restart()


## The whole loop, in seconds.
static func length() -> float:
	var total := 0.0
	for step: Dictionary in STEPS:
		total += float(step["seconds"])
	return total


## Back to the first step, with the controls let go.
func restart() -> void:
	step_index = 0
	step_time = 0.0
	time = 0.0
	_apply(STEPS[0])


## The step running.
func current() -> Dictionary:
	return STEPS[mini(step_index, STEPS.size() - 1)]


## Advances by delta seconds and sets the controls to the step reached.
## Returns true once the last step has run out; the controls are then let
## go, and stay so until restart.
func step(delta: float) -> bool:
	if step_index >= STEPS.size():
		return true
	time += delta
	step_time += delta
	while step_index < STEPS.size() and step_time >= float(STEPS[step_index]["seconds"]):
		step_time -= float(STEPS[step_index]["seconds"])
		step_index += 1
	if step_index >= STEPS.size():
		controls.move = Vector2.ZERO
		controls.fire = false
		controls.aiming = false
		return true
	_apply(STEPS[step_index])
	return false


func _apply(entry: Dictionary) -> void:
	controls.move = entry["move"]
	controls.fire = entry["fire"]
	controls.aiming = entry["fire"]
