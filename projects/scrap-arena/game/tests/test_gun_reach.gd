extends SceneTree

## What the crosshair says when the gun cannot reach the aim (#351,
## docs/scrap-arena/gun-reach-design.md): too low, too high, and nothing when a
## shot would go, including while the turret is still turning. Run headless from
## the game folder:
##   godot --headless --path . -s res://tests/test_gun_reach.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const TANK := "res://data/robots/tank.tres"
const LOW := "Too low for your gun"
const HIGH := "Too high for your gun"
const SIDE := "Your gun cannot turn that far"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	Arena.enemies_enabled = false
	# Each gun's limits, as the heavy cannon's -10 and +20 degrees and the
	# turret gun's -30 and +85 put them on the ground and in the air.
	await _check(TANK, Vector3(0.0, 0.0, 60.0), "", "the tank, a far point level with it")
	await _check(TANK, Vector3(0.0, 0.0, 8.0), LOW, "the tank, the ground 8 m ahead")
	await _check(TANK, Vector3(0.0, 14.0, 20.0), HIGH, "the tank, high up close by")
	await _check(VEHICLE, Vector3(0.0, 0.0, 60.0), "", "the vehicle, a far point level with it")
	await _check(VEHICLE, Vector3(0.0, 0.0, 4.0), LOW, "the vehicle, the ground 4 m ahead")
	await _check(VEHICLE, Vector3(0.0, 14.0, 20.0), "", "the vehicle, high up: its gun rises that far")
	await _check(TANK, Vector3(0.0, 0.0, -60.0), "", "the tank, behind: the turret is on its way")
	await _check_a_stopped_turret()
	await _check_the_crosshair()
	print("gun reach: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The words for a point given as (sideways, height, metres ahead) of the
## player, and that the fire code agrees: no shot goes where they warn.
func _check(design: String, offset: Vector3, said: String, what: String) -> void:
	var arena := await _arena(design)
	var player := arena.player
	var at := player.global_position
	var point := at + player.global_basis * Vector3(offset.x, 0.0, -offset.z)
	point.y = at.y + offset.y
	var words := GunReach.words(GunReach.of(player, point))
	_expect(words == said, "%s: \"%s\"" % [what, words])
	if not said.is_empty():
		var fired := player.fire_weapons_at(point, Layers.PLAYER_SHOTS, true)
		_expect(fired == 0, "%s: and no shot goes (%d)" % [what, fired])
	arena.free()


## A turret stopped by damage turns no more, so what it faces away from is out
## of reach.
func _check_a_stopped_turret() -> void:
	var arena := await _arena(TANK)
	var player := arena.player
	var ring := player.get_joints()[0]
	for cube in ring.cubes.duplicate():
		if not ring.works():
			break
		player.damage_cube(ring, cube, cube.health)
	var point := player.global_position + player.global_basis * Vector3(0.0, 0.0, 60.0)
	var words := GunReach.words(GunReach.of(player, point))
	_expect(not ring.works() and not player.get_weapons().is_empty() and words == SIDE,
		"the tank, behind with its turret stopped: \"%s\"" % words)
	arena.free()


## The warning on the screen follows where the player looks.
func _check_the_crosshair() -> void:
	var arena := await _arena(TANK)
	var crosshair := arena._crosshair
	arena.camera_rig.pitch = deg_to_rad(-40.0)
	await _frames(20)
	var warning := crosshair.warning
	_expect(warning.visible and warning.text == LOW,
		"looking at the ground by the tank, the crosshair says so: \"%s\"" % warning.text)
	var box := warning.get_theme_stylebox("normal") as StyleBoxFlat
	_expect(warning.get_theme_font_size("font_size") >= 16 and box != null and box.bg_color.a >= 0.6,
		"in words that read: %d px on a backing" % warning.get_theme_font_size("font_size"))
	# The marks of #338 ride round the crosshair out to 73 px at 900 lines.
	_expect(warning.get_global_rect().position.y > root.size.y * 0.5 + 76.0,
		"under the crosshair, clear of the marks round it: %s" % warning.get_global_rect())
	arena.camera_rig.pitch = deg_to_rad(-3.0)
	await _frames(20)
	_expect(not warning.visible, "and says nothing once the gun reaches again")
	arena.free()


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


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
