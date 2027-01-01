extends SceneTree

## The two marks round the crosshair (issue #338, designed in
## docs/scrap-arena/first-person-design.md), behind the machine and in the
## gunner's seat alike:
## - a chevron at the angle of the machine's nose, only when that is more than
##   15 degrees off the aim;
## - an arc on the side a hit came from, for a second, three at most; the
##   machine's own rams show none.
## Run headless from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_fight_marks.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT := "res://scenes/district.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const OPEN_GROUND := Vector3(0.0, 0.05, 24.0)
const EXPECTED_CHECKS := 15

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	root.size = Vector2i(1280, 720)
	BonusRules.enabled = false
	Arena.enemies_enabled = false
	for seated: bool in [false, true]:
		ViewChoice.gunner_seat = seated
		await _check_the_nose("in the seat" if seated else "behind the machine")
	ViewChoice.gunner_seat = false
	await _check_the_hits()
	await _check_who_hits()
	_expect(_checks == EXPECTED_CHECKS - 1, "every check ran (%d of %d)" % [_checks + 1, EXPECTED_CHECKS])
	print("fight marks: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_nose(view: String) -> void:
	var arena := await _arena()
	var marks := arena.fight_marks
	var rig := arena.camera_rig
	arena.player.set_physics_process(false)
	var wrong := PackedStringArray()
	for hull in range(-180, 180, 30):
		arena.player.rotation.y = deg_to_rad(hull)
		arena.player.reset_physics_interpolation()
		for off: float in [-170.0, -90.0, -16.0, -14.0, 0.0, 14.0, 16.0, 90.0]:
			rig.yaw = deg_to_rad(hull - off)
			await process_frame
			# The nose `off` to the left of the aim is as far to the left of up.
			var expected := Vector2.UP.rotated(-deg_to_rad(off)) if absf(off) > 15.0 else Vector2.ZERO
			if not marks.nose_direction().is_equal_approx(expected):
				wrong.append("hull %d, %d off: %s" % [hull, off, marks.nose_direction()])
	_expect(wrong.is_empty(), "%s the chevron is at the nose's angle, past 15 deg off the aim (%d wrong, first: %s)" % [
		view, wrong.size(), wrong[0] if not wrong.is_empty() else "none"])
	arena.free()
	await _frames(1)


func _check_the_hits() -> void:
	var arena := await _arena()
	var marks := arena.fight_marks
	var rig := arena.camera_rig
	arena.player.set_physics_process(false)
	rig.yaw = 0.0
	await process_frame
	_expect(marks.hit_directions().is_empty(), "before a hit there is no arc")
	# Shots flying towards -X came from +X, the right; and so on.
	arena.player.take_hit(0.1, arena.player.get_center_global(), Vector3(-30.0, -5.0, 0.0))
	await process_frame
	_expect(_are(marks, [Vector2.RIGHT]), "a hit from the right has its arc on the right (%s)" % [marks.hit_directions()])
	rig.yaw = PI * 0.5
	await process_frame
	_expect(_are(marks, [Vector2.DOWN]), "turning away from it, it is behind (%s)" % [marks.hit_directions()])
	rig.yaw = 0.0
	await _frames(40)
	arena.player.take_hit(0.1, arena.player.get_center_global(), Vector3(-30.0, 0.0, 3.0))
	await _frames(40)
	_expect(marks.hit_directions().size() == 1, "another from that side starts it over (%d)" % marks.hit_directions().size())
	await _frames(25)
	_expect(marks.hit_directions().is_empty(), "after a second it is gone")
	for velocity: Vector3 in [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK]:
		arena.player.take_hit(0.1, arena.player.get_center_global(), velocity * 30.0)
		await _frames(2)
	_expect(_are(marks, [Vector2.DOWN, Vector2.RIGHT, Vector2.UP]), "of four at once the last three stay (%s)" % [marks.hit_directions()])
	arena.player.take_hit(0.1, arena.player.get_center_global(), Vector3.DOWN * 30.0)
	await process_frame
	_expect(marks.hit_directions().size() == 3, "one from straight above has no side")
	arena._set_fight_hud(false)
	_expect(not marks.is_visible_in_tree(), "the marks go with the fight's HUD")
	arena._set_fight_hud(true)
	_expect(marks.is_visible_in_tree(), "and come back with it")
	arena.free()
	await _frames(1)


## Hits as they come in a fight: an enemy's shots, and the player's own ram.
func _check_who_hits() -> void:
	Arena.enemies_enabled = true
	var arena := await _arena()
	var marks := arena.fight_marks
	var enemy := arena.keep_only_enemy(arena.enemies[0].enemy_type.id)
	arena.stage_enemy(enemy, true)
	var seen := Vector2.ZERO
	for step in 600:
		await _frames(1)
		if not marks.hit_directions().is_empty():
			seen = marks.hit_directions()[0]
			break
	_expect(seen.dot(Vector2.DOWN) > 0.9, "an enemy behind hits, and the arc is behind (%s)" % seen)
	arena.free()
	await _frames(1)
	Arena.enemies_enabled = false
	arena = await _arena()
	marks = arena.fight_marks
	var rams: Array[float] = []
	arena.player.rammed.connect(func(_what: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3, blow: float) -> void:
		rams.append(blow))
	# Into the yard's face of the western containers.
	arena.teleport_player(Vector3(-36.0, 0.05, -14.0), PI * 0.5)
	arena.camera_rig.force_aim = true
	Input.action_press(InputActions.MOVE_FORWARD)
	var arcs := 0
	for step in 120:
		await _frames(1)
		arcs = maxi(arcs, marks.hit_directions().size())
	Input.action_release(InputActions.MOVE_FORWARD)
	_expect(not rams.is_empty() and arcs == 0, "the machine's own ram has no arc (%d rams, %d arcs)" % [rams.size(), arcs])
	# A new machine, as after the workshop, is watched too.
	arena.replace_player(load(VEHICLE), Transform3D(Basis.IDENTITY, OPEN_GROUND))
	await _frames(2)
	arena.player.take_hit(0.1, arena.player.get_center_global(), Vector3(-30.0, 0.0, 0.0))
	await process_frame
	_expect(marks.hit_directions().size() == 1, "a new machine's hits show too")
	arena.free()
	await _frames(1)


static func _are(marks: FightMarks, expected: Array) -> bool:
	var found := marks.hit_directions()
	if found.size() != expected.size():
		return false
	for i in found.size():
		if found[i].distance_to(expected[i]) > 0.01:
			return false
	return true


func _arena() -> Arena:
	Arena.player_design_path = VEHICLE
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	await _frames(5)
	arena.teleport_player(OPEN_GROUND, 0.0)
	await _frames(1)
	return arena


func _expect(condition: bool, description: String) -> void:
	_checks += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame
