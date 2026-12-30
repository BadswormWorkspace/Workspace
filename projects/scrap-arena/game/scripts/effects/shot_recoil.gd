class_name ShotRecoil
extends RefCounted

## The recoil of heavy guns, as it is seen: the gun slides back along its
## barrel and returns, and the machine is shoved back and rocks on its wheels,
## tracks or legs, which stay where they are. Only the modules' meshes move
## (ModuleView.set_kick). Colliders, muzzles, aim and the machine's own motion
## are as without it.
##
## ImpactEffects.on_fired starts it and its physics frames carry it on.

## How far the gun slides back, in metres, how fast, and how long it takes to
## return.
const SLIDE := 0.65
const SLIDE_SECONDS := 0.05
const RETURN_SECONDS := 0.7
## How far the machine is shoved back, in metres, and tipped, in degrees, the
## muzzle rising. It gets there in ROCK_IN_SECONDS, then swings back and past,
## ROCK_RATE swings a second, and is still after ROCK_SECONDS.
const SHOVE := 0.16
const TIP_DEGREES := 3.4
const ROCK_IN_SECONDS := 0.06
const ROCK_SECONDS := 1.1
const ROCK_RATE := 1.5
const ROCK_DAMPING := 3.5


## One gun's slide: seconds since its shot, and where that shot found it.
class Slide:
	var age := 0.0
	var from := 0.0


## One machine's recoil.
class Jolt:
	var robot: RobotBody
	var age := 0.0
	var from := 0.0
	## In robot space: the way it is shoved, the axis it tips about, and a
	## point of that axis.
	var push := Vector3.ZERO
	var axis := Vector3.RIGHT
	var pivot := Vector3.ZERO
	## The guns sliding, as Slides, by module.
	var slides := {}


var _jolts: Array[Jolt] = []


## A robot's gun fired in a direction, in world space.
func fire(robot: RobotBody, gun: RobotModule, direction: Vector3) -> void:
	var jolt := _jolt_of(robot)
	if jolt == null:
		jolt = Jolt.new()
		jolt.robot = robot
		_jolts.append(jolt)
	else:
		jolt.from = _rock(jolt.age, jolt.from)
	jolt.age = 0.0
	var local := robot.global_basis.inverse() * direction
	local.y = 0.0
	if local.length_squared() > 0.0001:
		jolt.push = -local.normalized()
		jolt.axis = local.normalized().cross(Vector3.UP)
	jolt.pivot = _pivot_of(robot)
	var slide := Slide.new()
	if jolt.slides.has(gun):
		var last: Slide = jolt.slides[gun]
		slide.from = _slid(last.age, last.from)
	jolt.slides[gun] = slide


func update(delta: float) -> void:
	for jolt: Jolt in _jolts.duplicate():
		if not is_instance_valid(jolt.robot):
			_jolts.erase(jolt)
			continue
		jolt.age += delta
		for gun: RobotModule in jolt.slides.keys():
			var slide: Slide = jolt.slides[gun]
			slide.age += delta
			if slide.age >= SLIDE_SECONDS + RETURN_SECONDS:
				jolt.slides.erase(gun)
		if jolt.age >= ROCK_SECONDS and jolt.slides.is_empty():
			_settle(jolt)
			_jolts.erase(jolt)
		else:
			_place(jolt)


## Ends every recoil at once, with every machine drawn where it is.
func clear() -> void:
	for jolt in _jolts:
		if is_instance_valid(jolt.robot):
			_settle(jolt)
	_jolts.clear()


## The machines recoiling.
func active_count() -> int:
	return _jolts.size()


func _place(jolt: Jolt) -> void:
	var rock := _rock(jolt.age, jolt.from)
	var turn := Basis(jolt.axis, deg_to_rad(TIP_DEGREES) * rock)
	var sway := Transform3D(turn, jolt.pivot - turn * jolt.pivot + jolt.push * SHOVE * rock)
	for module in jolt.robot.get_modules():
		if module.view == null or module.type.kind == ModuleType.Kind.LOCOMOTION:
			continue
		var kick := sway
		if jolt.slides.has(module):
			var slide: Slide = jolt.slides[module]
			var back := module.view.lean.basis * module.pose().basis * -Vector3(module.facing) * SLIDE * _slid(slide.age, slide.from)
			kick = sway * Transform3D(Basis.IDENTITY, back)
		module.view.set_kick(kick)


func _settle(jolt: Jolt) -> void:
	for module in jolt.robot.get_modules():
		if module.view:
			module.view.set_kick(Transform3D.IDENTITY)


func _jolt_of(robot: RobotBody) -> Jolt:
	for jolt in _jolts:
		if jolt.robot == robot:
			return jolt
	return null


## How far back a gun is, from 0 to 1, that long after its shot.
static func _slid(age: float, from: float) -> float:
	if age < SLIDE_SECONDS:
		return lerpf(from, 1.0, age / SLIDE_SECONDS)
	return 1.0 - smoothstep(0.0, 1.0, (age - SLIDE_SECONDS) / RETURN_SECONDS)


## How far the machine is rocked, 1 at most and below 0 as it swings past.
static func _rock(age: float, from: float) -> float:
	if age < ROCK_IN_SECONDS:
		return lerpf(from, 1.0, age / ROCK_IN_SECONDS)
	if age >= ROCK_SECONDS:
		return 0.0
	var after := age - ROCK_IN_SECONDS
	return exp(-ROCK_DAMPING * after) * cos(TAU * ROCK_RATE * after) * (1.0 - age / ROCK_SECONDS)


## The top of the middle of what carries the machine, which it rocks about.
static func _pivot_of(robot: RobotBody) -> Vector3:
	var middle := Vector3.ZERO
	var top := 0.0
	var count := 0
	for module in robot.get_modules():
		if module.type.kind != ModuleType.Kind.LOCOMOTION:
			continue
		for cell in module.footprint:
			var center := RobotModule.cell_center(cell)
			middle += center
			top = maxf(top, center.y)
			count += 1
	if count == 0:
		return Vector3.ZERO
	return Vector3(middle.x / count, top, middle.z / count)
