extends SceneTree

## Checks of the versions of the tank's shot and shell blast (#347): N goes
## round them and the screen says which is on; the shot and the shell's blast
## take their sound from it, and a barrel's blast does not; the choice stays
## across a restart; and a shot's takes are over before the heavy cannon fires
## again. How they sound is not checked here.
## The sound files are not in the repository (see ImpactSounds): a version
## without them gets silent takes made here, and its length is not checked.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_tank_sounds.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const HEAVY_CANNON := "res://data/modules/heavy_cannon.tres"
const STAND_IN_SECONDS := 0.5

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _physics_frames(10)
	var sounds := arena.effects.sounds

	await _check_the_label_is_under_the_button(sounds)
	_check_the_lengths(sounds)
	_stand_in(sounds)
	await _check_the_key(sounds)
	await _check_who_plays_what(arena)
	await _check_a_restart()

	current_scene.free()
	print("tank sounds: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The label does not cover the sound button, whatever the window's height.
func _check_the_label_is_under_the_button(sounds: ImpactSounds) -> void:
	var label := sounds.find_child("Version", true, false) as Label
	var button := root.get_node("SoundMute").find_child("Indicator", true, false) as Button
	var wrong := PackedStringArray()
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = size
		await _physics_frames(3)
		var under := label.get_global_rect()
		var over := button.get_global_rect()
		if under.position.y < over.end.y or absf(under.end.x - over.end.x) > 1.0:
			wrong.append("%s: label %s, button %s" % [size, under, over])
	_expect(wrong.is_empty(), "the label stands under the sound button at 720p, 1080p and 1440p (wrong: %s)" % [wrong])


## Before any stand-in: the files that are here.
func _check_the_lengths(sounds: ImpactSounds) -> void:
	var interval: float = (load(HEAVY_CANNON) as ModuleType).fire_interval
	var long := PackedStringArray()
	var read := 0
	for version in ImpactSounds.VERSIONS.size():
		for take: AudioStream in sounds.takes_of(&"cannon", version):
			read += 1
			if take.get_length() / (1.0 - ImpactSounds.PITCH_SPREAD) >= interval:
				long.append("%s %.2f s" % [ImpactSounds.VERSIONS[version], take.get_length()])
	if read == 0:
		print("note  no files of the shot here: their length is not checked")
		return
	_expect(long.is_empty(), "every shot take (%d) is over before the next shot, %.1f s later (long: %s)" % [read, interval, long])


func _check_the_key(sounds: ImpactSounds) -> void:
	var seen: Array = []
	var wrong := PackedStringArray()
	for turn in ImpactSounds.VERSIONS.size() + 1:
		var on: int = turn % ImpactSounds.VERSIONS.size()
		if ImpactSounds.version != on or _label(sounds) != "Gun sound: %s  [N]" % ImpactSounds.VERSIONS[on]:
			wrong.append("turn %d: version %d, label '%s'" % [turn, ImpactSounds.version, _label(sounds)])
		for sound: StringName in ImpactSounds.VERSIONED:
			if sounds.takes.get(sound) != sounds.takes_of(sound, on):
				wrong.append("turn %d: %s has another version's takes" % [turn, sound])
		seen.append(sounds.takes[&"cannon"][0])
		await _press_key(KEY_N)
	_expect(wrong.is_empty(), "N goes round the versions, and the label and the takes follow (wrong: %s)" % [wrong])
	_expect(seen[0] != seen[1] and seen[1] != seen[2] and seen[3] == seen[0],
		"the three versions are three different shots, and then the first again")
	await _press_key(KEY_N, true)
	_expect(ImpactSounds.version == 1, "a key held down goes no further")


func _check_who_plays_what(arena: Arena) -> void:
	var effects := arena.effects
	var sounds := effects.sounds
	var at := arena.camera_rig.camera.global_position - arena.camera_rig.camera.global_basis.z * 6.0
	await _physics_frames(30)
	sounds.clear()
	var blast := Reaction.new()
	blast.blast_radius = 2.0
	effects.on_blasted(at, blast)
	_expect(sounds.active_count_of(&"shell_blast") == 1 and sounds.active_count_of(&"blast") == 0,
		"a shell going off plays the version's blast, not a barrel's")
	await _physics_frames(30)
	sounds.clear()
	effects.blast(at)
	_expect(sounds.active_count_of(&"shell_blast") == 0, "a barrel's blast does not play the shell's")
	sounds.clear()


func _check_a_restart() -> void:
	var before := ImpactSounds.version
	reload_current_scene()
	await _physics_frames(10)
	var sounds := (current_scene as Arena).effects.sounds
	_expect(ImpactSounds.version == before and _label(sounds) == "Gun sound: %s  [N]" % ImpactSounds.VERSIONS[before],
		"a restart keeps the version chosen")


## Gives each version without files a silent take of its own.
func _stand_in(sounds: ImpactSounds) -> void:
	for sound: StringName in ImpactSounds.VERSIONED:
		for version in ImpactSounds.VERSIONS.size():
			var own := sounds.takes_of(sound, version)
			if not own.is_empty():
				continue
			var take := AudioStreamWAV.new()
			take.format = AudioStreamWAV.FORMAT_16_BITS
			take.mix_rate = 48000
			var silence := PackedByteArray()
			silence.resize(int(STAND_IN_SECONDS * take.mix_rate) * 2)
			take.data = silence
			own.append(take)
	sounds.use_version(ImpactSounds.version)


func _label(sounds: ImpactSounds) -> String:
	var label := sounds.find_child("Version", true, false) as Label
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
