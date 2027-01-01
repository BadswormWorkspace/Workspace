extends SceneTree

## The player's gun tilts towards the aim (#351,
## docs/scrap-arena/gun-reach-design.md): within its limits, with what is hit
## moving along, not once it has stopped, and no enemy's. Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_gun_tilt.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const TANK := "res://data/robots/tank.tres"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	await _check_the_tank_follows_the_aim()
	await _check_the_raised_barrel_is_what_is_hit()
	await _check_a_stopped_gun_stays()
	await _check_the_vehicle()
	await _check_no_enemy_gun_tilts()
	print("gun tilt: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_tank_follows_the_aim() -> void:
	var arena := await _arena(TANK)
	var player := arena.player
	var gun := player.get_weapons()[0]
	var point := await _aim(arena, Vector3(0.0, 6.0, 40.0))
	var muzzle := player.to_global(gun.pose() * gun.muzzle_local())
	var wanted := _pitch_of(muzzle.direction_to(point))
	_expect(absf(_pitch(player, gun) - wanted) < 1.5 and wanted > 3.0,
		"the barrel points where the aim is: %.1f for %.1f degrees" % [_pitch(player, gun), wanted])
	await _aim(arena, Vector3(0.0, 14.0, 20.0))
	_expect(absf(_pitch(player, gun) - 20.0) < 0.5, "no higher than it shoots: %.1f" % _pitch(player, gun))
	await _aim(arena, Vector3(0.0, 0.0, 8.0))
	_expect(absf(_pitch(player, gun) + 10.0) < 0.5, "no lower than it shoots: %.1f" % _pitch(player, gun))
	player.put_back(player.global_transform)
	_expect(absf(_pitch(player, gun)) < 0.1, "put back, it is level again: %.1f" % _pitch(player, gun))
	arena.free()


func _check_the_raised_barrel_is_what_is_hit() -> void:
	var arena := await _arena(TANK)
	var player := arena.player
	var gun := player.get_weapons()[0]
	var cube := gun.cube_at(gun.muzzle_cell())
	var level := player.to_global(gun.pose() * RobotModule.cell_center(cube.cell))
	await _aim(arena, Vector3(0.0, 14.0, 20.0))
	var raised := player.to_global(gun.pose() * RobotModule.cell_center(cube.cell))
	_expect(raised.y > level.y + 0.3, "the end of the barrel rises: %.2f to %.2f m" % [level.y, raised.y])
	var found := player.find_cube_at_point(player.to_local(raised))
	_expect(not found.is_empty() and found[0] == gun and found[1] == cube, "the cube drawn there is the one found there")
	var query := PhysicsRayQueryParameters3D.create(raised + Vector3.UP * 3.0, raised, Layers.PLAYER)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	_expect(not hit.is_empty() and hit["position"].y > raised.y,
		"and a shot meets it there: %s" % [hit.get("position", "nothing")])
	arena.free()


func _check_a_stopped_gun_stays() -> void:
	var arena := await _arena(TANK)
	var player := arena.player
	var gun := player.get_weapons()[0]
	await _aim(arena, Vector3(0.0, 14.0, 20.0))
	for cube in gun.cubes.duplicate():
		if not gun.works():
			break
		player.damage_cube(gun, cube, cube.health)
	var before := _pitch(player, gun)
	await _aim(arena, Vector3(0.0, 0.0, 8.0))
	_expect(not gun.works() and before > 15.0 and absf(_pitch(player, gun) - before) < 0.1,
		"a stopped gun stays as it was: %.1f then %.1f" % [before, _pitch(player, gun)])
	arena.free()


func _check_the_vehicle() -> void:
	var arena := await _arena(VEHICLE)
	await _aim(arena, Vector3(0.0, 30.0, 16.0))
	var pitch := _pitch(arena.player, arena.player.get_weapons()[0])
	_expect(pitch > 45.0, "the vehicle's gun rises far higher: %.1f" % pitch)
	arena.free()


func _check_no_enemy_gun_tilts() -> void:
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var arena := await _arena(TANK)
	await _frames(90)
	var worst := 0.0
	for enemy in arena.get_enemies():
		for gun in enemy.get_weapons():
			worst = maxf(worst, absf(_pitch(enemy, gun)))
	_expect(not arena.get_enemies().is_empty() and worst < 0.1, "no enemy's gun tilts: %.1f" % worst)
	arena.free()
	Arena.enemies_enabled = false


## Aims the player at a point given as (sideways, height, metres ahead), gives
## the gun time to get there, and returns the point.
func _aim(arena: Arena, offset: Vector3) -> Vector3:
	var player := arena.player
	var point := player.global_position + player.global_basis * Vector3(offset.x, 0.0, -offset.z)
	point.y = player.global_position.y + offset.y
	var controls := RobotControls.new()
	controls.aiming = true
	controls.aim_point = point
	player.controls = controls
	await _frames(90)
	return point


func _arena(design: String) -> Arena:
	Arena.player_design_path = design
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _frames(30)
	return arena


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


## How far above level a gun points, in degrees.
static func _pitch(robot: RobotBody, gun: RobotModule) -> float:
	return _pitch_of(robot.global_basis * (gun.pose().basis * Vector3(gun.facing)))


static func _pitch_of(direction: Vector3) -> float:
	return rad_to_deg(asin(clampf(direction.normalized().y, -1.0, 1.0)))


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
