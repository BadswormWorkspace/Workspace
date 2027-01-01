extends SceneTree

## Checks of the engines and tracks (#348): a tank standing still idles with its
## tracks silent; driving, its engine takes the load and its tracks follow; on
## the spot they move as it turns; enemy tanks sound too, a wheeled vehicle
## does not, and a destroyed tank falls silent. B goes round the versions of
## the loops, and the choice stays across a restart. How they sound is not
## checked here.
## The sound files are not in the repository (see DriveSounds): a version
## without them gets silent loops made here.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_drive_sounds.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const TANK := "res://data/robots/tank.tres"
const VEHICLE := "res://data/robots/vehicle.tres"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	Arena.player_design_path = TANK
	var arena := await _open()
	var drive := arena.effects.drive

	_expect(DriveSounds.version == 1 and _label(drive) == "Engine sound: B  [B]",
		"every start is on B, the engine the owner accepted whole")
	_check_the_files(drive)
	_stand_in(drive)
	await _check_idle_and_driving(arena)
	await _check_the_key(arena)
	await _check_destroyed()
	await _check_a_vehicle()
	await _check_enemies()

	current_scene.free()
	print("drive sounds: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Before any stand-in: the files that are here play round and round.
func _check_the_files(drive: DriveSounds) -> void:
	var once := PackedStringArray()
	var read := 0
	for version in DriveSounds.VERSIONS.size():
		for loop: StringName in drive.loops[version]:
			read += 1
			var stream := drive.loops[version][loop] as AudioStreamWAV
			if stream == null or stream.loop_mode != AudioStreamWAV.LOOP_FORWARD:
				once.append("%s %s" % [DriveSounds.VERSIONS[version], loop])
	if read == 0:
		print("note  no files of the engines here: that they loop is not checked")
		return
	_expect(once.is_empty(), "every file here (%d) is imported as a loop (not: %s)" % [read, once])


func _check_idle_and_driving(arena: Arena) -> void:
	var drive := arena.effects.drive
	var tank := arena.player
	tank.controls = RobotControls.new()
	await _physics_frames(90)
	var players := drive.players_of(tank)
	_expect(players.size() == 3, "the tank has its three loops")
	if players.size() != 3:
		return
	var idle: AudioStreamPlayer3D = players[&"idle"]
	var loaded: AudioStreamPlayer3D = players[&"load"]
	var tracks: AudioStreamPlayer3D = players[&"tracks"]
	_expect(idle.playing and loaded.playing and tracks.playing and idle.bus == ImpactSounds.BUS,
		"they play, on the effects' bus")
	_expect(drive.load_of(tank) < 0.05 and idle.volume_db > -12.0 and loaded.volume_db < -40.0 and tracks.volume_db < -40.0,
		"standing still it idles, its tracks silent (load %.2f, idle %.0f, load %.0f, tracks %.0f dB)" % [
			drive.load_of(tank), idle.volume_db, loaded.volume_db, tracks.volume_db])
	var idle_pitch := idle.pitch_scale
	var idle_db := idle.volume_db

	tank.controls.move = Vector2(0.0, -1.0)
	await _physics_frames(90)
	_expect(drive.load_of(tank) > 0.6 and loaded.volume_db > -16.0 and idle.volume_db < idle_db - 3.0
		and loaded.pitch_scale > idle_pitch * 1.15,
		"driving, the engine takes the load and rises (load %.2f, load %.0f dB, idle %.0f dB, pitch %.2f from %.2f)" % [
			drive.load_of(tank), loaded.volume_db, idle.volume_db, loaded.pitch_scale, idle_pitch])
	_expect(drive.motion_of(tank) > 0.6 and tracks.volume_db > -18.0,
		"and the tracks are heard (motion %.2f, %.0f dB)" % [drive.motion_of(tank), tracks.volume_db])
	var fast := tracks.pitch_scale
	_expect(loaded.global_position.distance_to(tank.global_position) < 1.0, "the sound goes where the tank goes")

	tank.controls.move = Vector2(0.0, -0.4)
	await _physics_frames(90)
	_expect(drive.motion_of(tank) > 0.1 and drive.motion_of(tank) < 0.7 and tracks.pitch_scale < fast - 0.05,
		"slower, the tracks go slower and lower (motion %.2f, pitch %.2f from %.2f)" % [
			drive.motion_of(tank), tracks.pitch_scale, fast])

	tank.controls.move = Vector2.ZERO
	await _physics_frames(120)
	_expect(drive.load_of(tank) < 0.05 and tracks.volume_db < -40.0, "stopped, it idles again")

	tank.controls.move = Vector2(1.0, 0.0)
	await _physics_frames(60)
	_expect(drive.motion_of(tank) > 0.3 and tracks.volume_db > -18.0,
		"turning where it stands moves its tracks (motion %.2f)" % drive.motion_of(tank))
	tank.controls.move = Vector2.ZERO
	await _physics_frames(60)


func _check_the_key(arena: Arena) -> void:
	var drive := arena.effects.drive
	var tank := arena.player
	var wrong := PackedStringArray()
	var idles: Array = []
	var first := DriveSounds.version
	for turn in DriveSounds.VERSIONS.size() + 1:
		var on: int = (first + turn) % DriveSounds.VERSIONS.size()
		var players := drive.players_of(tank)
		if DriveSounds.version != on or _label(drive) != "Engine sound: %s  [B]" % DriveSounds.VERSIONS[on]:
			wrong.append("turn %d: version %d, label '%s'" % [turn, DriveSounds.version, _label(drive)])
		for loop in DriveSounds.LOOPS:
			var player: AudioStreamPlayer3D = players[loop]
			if player.stream != drive.loops[on][loop] or not player.playing:
				wrong.append("turn %d: %s is not the version's, or is not playing" % [turn, loop])
		idles.append((players[&"idle"] as AudioStreamPlayer3D).stream)
		await _press_key(KEY_B)
	_expect(wrong.is_empty(), "B goes round the versions, and the label and the loops follow (wrong: %s)" % [wrong])
	_expect(idles[0] != idles[1] and idles[1] != idles[2] and idles[3] == idles[0],
		"the three versions are three different idles, and then the first again")
	var chosen := (first + 1) % DriveSounds.VERSIONS.size()
	await _press_key(KEY_B, true)
	_expect(DriveSounds.version == chosen, "a key held down goes no further")

	var gun := arena.effects.sounds.find_child("Version", true, false) as Label
	var engine := drive.find_child("Version", true, false) as Label
	var wrong_place := PackedStringArray()
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = size
		await _physics_frames(3)
		if engine.get_global_rect().position.y < gun.get_global_rect().end.y:
			wrong_place.append("%s: gun %s, engine %s" % [size, gun.get_global_rect(), engine.get_global_rect()])
	_expect(wrong_place.is_empty(), "its label stands under the gun's at 720p, 1080p and 1440p (wrong: %s)" % [wrong_place])

	reload_current_scene()
	await _physics_frames(10)
	var after := (current_scene as Arena).effects.drive
	_expect(DriveSounds.version == chosen and _label(after) == "Engine sound: %s  [B]" % DriveSounds.VERSIONS[chosen],
		"a restart keeps the version chosen")


## On the arena the restart of _check_the_key left.
func _check_destroyed() -> void:
	var arena := current_scene as Arena
	var drive := arena.effects.drive
	await _physics_frames(10)
	var tank := arena.player
	var players := drive.players_of(tank).values()
	tank.alive = false
	await _physics_frames(5)
	var left := players.filter(func(player: Variant) -> bool: return is_instance_valid(player) and player.playing)
	_expect(players.size() == 3 and left.is_empty() and drive.players_of(tank).is_empty(), "a destroyed tank falls silent")


func _check_a_vehicle() -> void:
	Arena.player_design_path = VEHICLE
	var arena := await _open()
	await _physics_frames(20)
	_expect(arena.effects.drive.players_of(arena.player).is_empty(), "a vehicle on wheels has no tracks to hear")


func _check_enemies() -> void:
	Arena.player_design_path = TANK
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	var arena := await _open()
	var drive := arena.effects.drive
	for i in 600:
		if not arena.get_enemies().is_empty():
			break
		await physics_frame
	await _physics_frames(30)
	var enemies := arena.get_enemies()
	var silent := enemies.filter(func(enemy: Variant) -> bool: return drive.players_of(enemy).size() != 3)
	_expect(not enemies.is_empty() and silent.is_empty(),
		"each enemy tank (%d) has its engine and tracks (silent: %d)" % [enemies.size(), silent.size()])


func _open() -> Arena:
	if current_scene:
		current_scene.free()
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _physics_frames(10)
	return arena


## Gives each version without files silent loops of its own.
func _stand_in(drive: DriveSounds) -> void:
	for version in DriveSounds.VERSIONS.size():
		for loop in DriveSounds.LOOPS:
			if drive.loops[version].has(loop):
				continue
			var stream := AudioStreamWAV.new()
			stream.format = AudioStreamWAV.FORMAT_16_BITS
			stream.mix_rate = 48000
			var silence := PackedByteArray()
			silence.resize(48000 * 2)
			stream.data = silence
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = 47999
			drive.loops[version][loop] = stream
	drive.use_version(DriveSounds.version)


func _label(drive: DriveSounds) -> String:
	var label := drive.find_child("Version", true, false) as Label
	return label.text if label else ""


## With both codes, and delivered at once: headless, two physics frames can pass
## in a single turn of the main loop, before Input has delivered the key.
func _press_key(key: Key, echo := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		event.echo = echo and pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _physics_frames(2)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
