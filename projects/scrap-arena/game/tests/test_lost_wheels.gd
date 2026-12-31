extends SceneTree

## How a vehicle that lost wheels stands, as drawn (issue #147): its body leans
## to the corners with no wheel, while its colliders, its aim and its driving
## stay as they were. Run headless from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_lost_wheels.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE := "res://data/robots/vehicle.tres"
const NEAR := 0.01

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_the_body_leans_to_a_lost_wheel()
	await _check_no_corner_drops_too_far()
	await _check_without_wheels_it_lies_on_the_ground()
	await _check_a_lost_part_falls_as_it_is_hit()
	await _check_the_workshop_shows_the_lean()
	await _check_wheels_mounted_again_stand_on_the_ground()
	print("lost wheels: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_body_leans_to_a_lost_wheel() -> void:
	var arena := await _arena()
	var vehicle := arena.player
	var whole := _drops(vehicle)
	var chassis := vehicle.find_module_at(Vector3i(0, 1, 2))
	var colliders := _collider_places(vehicle)
	var gun: RobotModule = vehicle.get_weapons()[0]
	var muzzle := gun.pose() * gun.muzzle_local()
	vehicle.destroy_module(_wheel(vehicle, -1, -1))
	await _physics_frames(1)
	var at_once := _drops(vehicle)
	await _physics_frames(60)
	var after := _drops(vehicle)
	_expect(_biggest(whole) < NEAR, "a whole vehicle stands level (%.3f m)" % _biggest(whole))
	_expect(after[0] > 0.18 and after[0] <= WheelMotion.LOST_DROP + 0.001 and absf(after[3]) < 0.03
		and after[1] > 0.05 and after[1] < after[0] and after[2] > 0.05 and after[2] < after[0],
		"without its front left wheel it drops %.2f m there, %.2f and %.2f at the corners beside it and %.2f at the far one" % [
			after[0], after[1], after[2], after[3]])
	_expect(at_once[0] > 0.0 and at_once[0] < after[0] * 0.5, "it gets there fast, not at once (%.2f m after a step)" % at_once[0])
	_expect(chassis != null and _collider_places(vehicle, colliders.keys()) == colliders
		and (gun.pose() * gun.muzzle_local()).is_equal_approx(muzzle),
		"its colliders and its muzzle stay where they were")
	arena.free()


## Every set of wheels lost but all four.
func _check_no_corner_drops_too_far() -> void:
	var most := 0.0
	var held_most := 0.0
	var lost_least := INF
	var least := INF
	var flat := 0
	for lost in range(1, 15):
		var arena := await _arena()
		var wheels := WheelMotion.wheels_of(arena.player)
		# By corner, as _drops gives them.
		var gone: Array[bool] = [false, false, false, false]
		for i in 4:
			if lost & (1 << i):
				var hub := wheels[i].footprint_center()
				gone[(2 if hub.z > 0.0 else 0) + (1 if hub.x > 0.0 else 0)] = true
				arena.player.destroy_module(wheels[i])
		await _physics_frames(60)
		var drops := _drops(arena.player)
		for i in 4:
			if gone[i]:
				lost_least = minf(lost_least, drops[i])
			else:
				held_most = maxf(held_most, drops[i])
		most = maxf(most, _biggest(drops))
		least = minf(least, drops.min())
		if drops.max() < 0.1:
			flat += 1
		arena.free()
	_expect(most <= WheelMotion.LOST_DROP + 0.005 and least > -NEAR and flat == 0,
		"whichever wheels it lost, no corner drops more than %.3f m, none rises (%.3f m), and it always shows (%d do not)" % [most, -least, flat])
	_expect(held_most < WheelMotion.TRAVEL and lost_least > 0.1,
		"a corner with its wheel drops %.3f m at most, less than the suspension's travel, and one without at least %.3f m" % [held_most, lost_least])


func _check_without_wheels_it_lies_on_the_ground() -> void:
	var arena := await _arena()
	var vehicle := arena.player
	for wheel in WheelMotion.wheels_of(vehicle):
		vehicle.destroy_module(wheel)
	await _physics_frames(90)
	var at := vehicle.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_FORWARD)
	var low := vehicle.global_position.y + vehicle.get_bounds().position.y
	_expect(absf(low) < 0.02 and _biggest(_drops(vehicle)) < NEAR and vehicle.global_position.distance_to(at) < NEAR,
		"without wheels its lowest cubes are on the ground (%.3f m), drawn where they are, and it does not move" % low)
	arena.free()


## A part that comes off a leaning body falls with its mesh on its colliders.
func _check_a_lost_part_falls_as_it_is_hit() -> void:
	var arena := await _arena()
	var vehicle := arena.player
	vehicle.destroy_module(_wheel(vehicle, -1, -1))
	await _physics_frames(60)
	var gun: RobotModule = vehicle.get_weapons()[0]
	var view := gun.view
	vehicle.give_way(gun.mount)
	_expect(view.lean == Transform3D.IDENTITY and view.mesh.get_parent() is Debris
		and view.mesh.transform.is_equal_approx(gun.pose() * view.motion),
		"a gun that comes off is drawn where it is hit")
	arena.free()


func _check_the_workshop_shows_the_lean() -> void:
	var arena := await _arena()
	var vehicle := arena.player
	vehicle.destroy_module(_wheel(vehicle, -1, -1))
	vehicle.destroy_module(_wheel(vehicle, -1, 1))
	await _physics_frames(60)
	var design := DesignRules.design_of(vehicle)
	arena.free()
	for sandbox: bool in [false, true]:
		var workshop := Workshop.new(design, Inventory.new(), Transform3D.IDENTITY)
		workshop.sandbox = sandbox
		root.add_child(workshop)
		await _physics_frames(2)
		var up := workshop.preview.global_basis.y
		if sandbox:
			_expect(up.is_equal_approx(Vector3.UP), "the hangar's editor keeps a design level")
		else:
			var wheel := WheelMotion.wheels_of(workshop.preview)[0]
			_expect(up.x < -0.05 and absf(up.z) < 0.03, "the workshop shows a vehicle with no wheels on its left leaning to it (%s)" % up)
			_expect((wheel.view.mesh.global_transform).is_equal_approx(wheel.pose()), "its wheels stay upright on the ground there")
		workshop.free()


func _check_wheels_mounted_again_stand_on_the_ground() -> void:
	var arena := await _arena()
	arena.keep_only_enemy(&"none")
	var vehicle := arena.player
	for wheel in WheelMotion.wheels_of(vehicle):
		vehicle.destroy_module(wheel)
	await _physics_frames(90)
	arena.phase = Arena.Phase.CLEARED
	arena.open_workshop()
	await _physics_frames(2)
	var shown := arena.workshop.preview.global_position.y + arena.workshop.preview.get_bounds().position.y
	var bare := arena.workshop.design.duplicate()
	arena.replace_player(bare, arena.workshop.place)
	await _physics_frames(60)
	var turned := arena.player.rotation.y
	Input.action_press(InputActions.MOVE_RIGHT)
	await _physics_frames(60)
	Input.action_release(InputActions.MOVE_RIGHT)
	turned = absf(angle_difference(turned, arena.player.rotation.y))
	_expect(turned < NEAR, "built again without wheels, it does not turn on the spot either (%.2f rad)" % turned)
	arena.player.free()
	arena.player = null
	arena._close_workshop(load(VEHICLE).duplicate())
	await _physics_frames(1)
	var start := arena.player.global_position.y
	_expect(absf(shown) < 0.03, "the workshop shows a vehicle without wheels lying on the ground (%.3f m)" % shown)
	_expect(absf(start) < 0.06, "with wheels again it starts the next wave on the ground, not in it (%.3f m)" % start)
	arena.free()


## How far the drawn body is below where it was built, in metres, at the front
## left, front right, rear left and rear right corner of the chassis.
func _drops(robot: RobotBody) -> Array[float]:
	var chassis := robot.find_module_at(Vector3i(0, 1, 2))
	var box := AABB(Vector3(chassis.cubes[0].cell), Vector3.ONE)
	for cube in chassis.cubes:
		box = box.merge(AABB(Vector3(cube.cell), Vector3.ONE))
	var drops: Array[float] = []
	for z: float in [box.position.z, box.end.z]:
		for x: float in [box.position.x, box.end.x]:
			var corner := Vector3(x, box.position.y, z) * RobotModule.CELL_SIZE
			drops.append(corner.y - (chassis.view.mesh.transform * chassis.pose().affine_inverse() * corner).y)
	return drops


static func _biggest(drops: Array[float]) -> float:
	return drops.map(func(drop: float) -> float: return absf(drop)).max()


## The wheel at a corner: -1 for left and front, 1 for right and rear.
func _wheel(robot: RobotBody, side: int, end: int) -> RobotModule:
	for wheel in WheelMotion.wheels_of(robot):
		var hub := wheel.footprint_center()
		if signf(hub.x) == side and signf(hub.z) == end:
			return wheel
	return null


func _collider_places(robot: RobotBody, only: Array = []) -> Dictionary:
	var places := {}
	for module in robot.get_modules():
		if module.type.is_locomotion():
			continue
		for collider in module.view.colliders:
			if only.is_empty() or only.has(collider):
				places[collider] = collider.transform
	return places


func _arena() -> Arena:
	Arena.player_design_path = VEHICLE
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	for enemy in arena.get_enemies():
		enemy.attacks_enabled = false
	await _physics_frames(20)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
