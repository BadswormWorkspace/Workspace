extends SceneTree

## What the heavy cannon's shot costs a frame (#103), the worst the game shows
## of it: MAX_MUZZLE_BLASTS tanks in view of the player's camera, the player's
## among them, all firing on the same tick at their own rate. It runs on a
## checkout without the effect too, so the two can be compared. Run from the
## game folder with a window:
##   godot --path . --resolution 1600x900 -s res://tests/bench_cannon_shot.gd
## It prints the frame times over the whole run, and over the SHOT_SECONDS
## after each volley. It is not part of the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const TANK_DESIGN := "res://data/robots/tank.tres"
const PLACE := Vector3(7.0, 0.05, -18.0)
const OTHERS: Array[Vector3] = [Vector3(-8.0, 0.0, -6.0), Vector3(-14.0, 0.0, -2.0), Vector3(8.0, 0.0, -6.0)]
const WARMUP_SECONDS := 3.0
const VOLLEYS := 10
const EVERY_SECONDS := 1.5
const SHOT_SECONDS := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Arena.player_design_path = TANK_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.camera_rig.force_aim = false
	# So that the mouse neither turns the turret nor fires.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arena.teleport_player(PLACE, 0.0)
	var tanks: Array[RobotBody] = [arena.player]
	for offset in OTHERS:
		var tank := RobotBody.new()
		tank.design = load(TANK_DESIGN)
		tank.projectiles = arena.projectiles
		tank.position = PLACE + offset
		if arena.effects.has_method(&"on_fired"):
			tank.weapon_fired.connect(Callable(arena.effects, &"on_fired").bind(tank))
		arena.add_child(tank)
		tanks.append(tank)
	await create_timer(WARMUP_SECONDS).timeout
	var all := PackedFloat64Array()
	var during := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	for volley in VOLLEYS:
		await physics_frame
		var shots := 0
		for tank in tanks:
			shots += tank.fire_weapons_at(tank.get_center_global() + Vector3(0.0, 6.0, -40.0), Layers.PLAYER_SHOTS, true)
		if shots != tanks.size():
			push_error("only %d of %d tanks fired" % [shots, tanks.size()])
		var fired := Time.get_ticks_usec()
		while Time.get_ticks_usec() - fired < EVERY_SECONDS * 1e6:
			await process_frame
			var now := Time.get_ticks_usec()
			all.append((now - last) / 1000.0)
			if now - fired < SHOT_SECONDS * 1e6:
				during.append((now - last) / 1000.0)
			last = now
	_tell("whole run", all)
	_tell("%.1f s after each volley" % SHOT_SECONDS, during)
	quit()


static func _tell(what: String, times: PackedFloat64Array) -> void:
	times.sort()
	var sum := 0.0
	for time in times:
		sum += time
	print("frame time ms, %s (%d frames): mean %.3f | p50 %.3f | p95 %.3f | p99 %.3f | max %.3f" % [
		what, times.size(), sum / times.size(), times[times.size() / 2], times[int(times.size() * 0.95)],
		times[int(times.size() * 0.99)], times[-1]])
