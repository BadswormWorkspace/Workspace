extends SceneTree

## Checks for issue #28, two play-feel fixes from the plan 1a gate play test:
## - under a structure the view looks up past its usual limit, so from under
##   the water tower's legs the crosshair reaches the tank, and the vehicle,
##   its gun now firing up to 85 deg, hits it there; away from structures the
##   limit is unchanged, and a view raised under cover comes back down to it
##   once out of cover;
## - a click shorter than a physics frame fires once, the click that captures
##   the mouse again after R or Esc included. Headless the mouse is never
##   captured, so every click here takes the camera rig's recapture path.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_aim_and_recapture.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const VEHICLE_GUN := "res://data/modules/vehicle_gun.tres"
const HEAVY_CANNON := "res://data/modules/heavy_cannon.tres"
## A mouse move up, in pixels, far larger than any limit needs.
const LOOK_FULLY_UP := Vector2(0.0, -100000.0)
## Open ground south of the yard, nothing overhead.
const OPEN_GROUND := Vector3(0.0, 0.6, 20.0)

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	BonusRules.enabled = false
	Arena.enemies_enabled = false
	Arena.player_design_path = VEHICLE_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _frames(10)
	await _check_the_tank_is_aimable_from_under_the_legs(arena)
	await _check_the_vehicle_hits_the_tank_from_under_the_legs(arena)
	await _check_the_limit_away_from_structures(arena)
	await _check_the_view_comes_down_out_of_cover(arena)
	await _check_a_quick_click_fires_once(arena)
	arena.free()
	await _frames(2)

	print("aim and recapture: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_tank_is_aimable_from_under_the_legs(arena: Arena) -> void:
	var rig := arena.camera_rig
	await _place(arena, DistrictBuildings.WATER_TOWER_BASE + Vector3(0.0, 0.6, 1.5), 0.0, deg_to_rad(-15.0))
	_expect(rig.is_under_cover(), "between the water tower's legs the tank is overhead")
	var tank := _tank_box(arena)
	var at_old_limit := false
	var reached := false
	var highest := rig.pitch
	while rig.pitch < rig.upper_pitch_limit() - 0.001:
		rig.turn_by(Vector2(0.0, -20.0))
		await _frames(1)
		var on_tank := tank.has_point(rig.get_aim_point([arena.player.get_rid()]))
		reached = reached or on_tank
		if rig.pitch <= deg_to_rad(rig.max_pitch_degrees) + 0.001:
			at_old_limit = at_old_limit or on_tank
		highest = rig.pitch
	_expect(not at_old_limit, "up to the usual limit (%.0f deg) the crosshair stays off the tank there, as in the play test" % rig.max_pitch_degrees)
	_expect(reached and is_equal_approx(highest, deg_to_rad(rig.max_pitch_under_cover_degrees)),
		"raising the view there reaches the tank under the crosshair, up to %.0f deg" % rad_to_deg(highest))


## The vehicle, its view raised as far as it goes, fires at the tank and hits
## it: between the legs, by a leg, and just outside them, facing the middle.
## A hit damages the tank's cubes (cube structures 1b, task 1), so their
## health share falls.
func _check_the_vehicle_hits_the_tank_from_under_the_legs(arena: Arena) -> void:
	var rig := arena.camera_rig
	var gun := load(VEHICLE_GUN) as ModuleType
	var cannon := load(HEAVY_CANNON) as ModuleType
	_expect(is_equal_approx(gun.max_pitch_degrees, 85.0) and is_equal_approx(cannon.max_pitch_degrees, 20.0),
		"the vehicle gun fires up to 85 deg (was 45), the tank's heavy cannon still up to 20 deg")
	var tank: BuildingPiece = arena.get_node("WaterTower").find_child("Tank", true, false)
	rig.force_aim = true
	for distance in [1.5, 3.0, 4.5]:
		await _place(arena, DistrictBuildings.WATER_TOWER_BASE + Vector3(0.0, 0.6, distance), 0.0, deg_to_rad(-15.0))
		rig.turn_by(LOOK_FULLY_UP)
		await _frames(30)
		var health := tank.cubes.health_share()
		var shots := arena.player.shots_fired
		Input.action_press(InputActions.FIRE)
		await _frames(60)
		Input.action_release(InputActions.FIRE)
		await _frames(30)
		_expect(arena.player.shots_fired > shots and tank.cubes.health_share() < health,
			"%.1f m from the middle, the view fully up (%.0f deg), 1 s of fire hits the tank (%d shots, its cubes' health share %.4f to %.4f)" % [
				distance, rad_to_deg(rig.pitch), arena.player.shots_fired - shots, health, tank.cubes.health_share()])
	rig.force_aim = false


func _check_the_limit_away_from_structures(arena: Arena) -> void:
	var rig := arena.camera_rig
	await _place(arena, OPEN_GROUND, 0.0, deg_to_rad(-15.0))
	rig.turn_by(LOOK_FULLY_UP)
	_expect(not rig.is_under_cover() and is_equal_approx(rig.pitch, deg_to_rad(rig.max_pitch_degrees)),
		"on open ground the view looks up at most %.0f deg, as before (%.1f deg)" % [rig.max_pitch_degrees, rad_to_deg(rig.pitch)])
	rig.pitch = deg_to_rad(40.0)
	await _frames(30)
	_expect(is_equal_approx(rig.pitch, deg_to_rad(40.0)), "a pitch set directly out of cover, as captures do, stays as set")


func _check_the_view_comes_down_out_of_cover(arena: Arena) -> void:
	var rig := arena.camera_rig
	await _place(arena, DistrictBuildings.WATER_TOWER_BASE + Vector3(0.0, 0.6, 1.5), 0.0, deg_to_rad(-15.0))
	rig.turn_by(LOOK_FULLY_UP)
	var raised := rig.pitch
	arena.player.global_position = OPEN_GROUND
	await _frames(10)
	rig.turn_by(Vector2(0.0, -50.0))
	var after_move_up := rig.pitch
	await _frames(60)
	_expect(raised > deg_to_rad(rig.max_pitch_degrees + 1.0) and after_move_up <= raised + 0.001,
		"out of cover a raised view does not go higher (%.0f then %.0f deg)" % [rad_to_deg(raised), rad_to_deg(after_move_up)])
	_expect(is_equal_approx(rig.pitch, deg_to_rad(rig.max_pitch_degrees)),
		"and within a second it is back at the usual limit (%.1f deg)" % rad_to_deg(rig.pitch))


func _check_a_quick_click_fires_once(arena: Arena) -> void:
	var rig := arena.camera_rig
	await _place(arena, OPEN_GROUND, 0.0, deg_to_rad(-5.0))
	rig.force_aim = true
	await _frames(60)
	var before := arena.player.shots_fired
	_click(true)
	_click(false)
	await _frames(60)
	var quick := arena.player.shots_fired - before
	_expect(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and quick == 1,
		"with the mouse not captured, a click pressed and released within one physics frame fires once (%d shots)" % quick)
	before = arena.player.shots_fired
	_click(true)
	await _frames(4)
	_click(false)
	await _frames(60)
	var held := arena.player.shots_fired - before
	_expect(held == 1, "a click held for a few frames still fires once (%d shots)" % held)
	rig.force_aim = false


## Puts the player's robot at a point, standing still and facing yaw, with the
## view at that yaw and pitch, and lets the rig see what is overhead.
func _place(arena: Arena, point: Vector3, yaw: float, pitch: float) -> void:
	var player := arena.player
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0.0, yaw, 0.0)
	arena.camera_rig.yaw = yaw
	arena.camera_rig.pitch = pitch
	await _frames(10)


## The water tower's tank as a world box, a little grown so a hit on its skin
## counts.
func _tank_box(arena: Arena) -> AABB:
	var tower := arena.get_node("WaterTower")
	var tank: Node3D = tower.find_child("Tank", true, false)
	var size: Vector3 = DistrictBuildings.TOWER_TANK.size
	return AABB(tank.global_position - size * 0.5, size).grow(0.1)


func _click(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
