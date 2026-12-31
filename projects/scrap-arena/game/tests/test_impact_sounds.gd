extends SceneTree

## Checks of the sounds of hits, collapses and explosions (#100): a hit plays
## its surface's sound where it hits, on the call that throws its burst; the
## limits on how many play at once hold; a repeated hit changes take; a strike
## sounds as heavy as it is, and a building that collapses rumbles; a blast
## plays, ends and is used again; and the sounds go through the Effects bus to
## a master bus that ends in a limiter. How they sound is not checked here.
## The files are not in the repository (see ImpactSounds). Without those of
## steel and concrete, silent takes made here stand in for them, as the limits
## need something to play; without the others, the checks are that nothing plays
## and nothing fails.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_impact_sounds.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const SHOT_SPEED := 70.0
## Physics frames between two hits that are both to be heard.
const APART := 5
## The sounds that get stand-ins without their files, how many and how long.
const STAND_INS: Array[StringName] = [&"steel", &"concrete"]
const STAND_IN_TAKES := 4
const STAND_IN_SECONDS := 1.6

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	_check_the_buses()
	Arena.player_design_path = VEHICLE_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	_stand_in(arena.effects.sounds)
	await _check_each_surface(arena)
	await _check_the_limits(arena)
	await _check_the_takes(arena)
	await _check_the_strikes(arena)
	await _check_the_blast(arena)
	await _check_a_collapse(arena)
	arena.free()
	print("impact sounds: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_buses() -> void:
	var bus := AudioServer.get_bus_index(ImpactSounds.BUS)
	var limited := false
	for i in AudioServer.get_bus_effect_count(0):
		limited = limited or AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter
	_expect(bus > 0 and AudioServer.get_bus_send(bus) == &"Master" and limited,
		"the bus %s (%d) goes to the master bus, which has a limiter (%s)" % [ImpactSounds.BUS, bus, limited])


## What each surface plays, where, and as loud as the burst is big.
func _check_each_surface(arena: Arena) -> void:
	var sounds := arena.effects.sounds
	var container := _piece_of(arena, "ContainerW0", "Container0")
	var wall := _piece_of(arena, "Workshop", "Bay1GroundWallRight0")
	var pillar := _piece_of(arena, "Annex", "PillarFrontLeft")
	var window := _piece_of(arena, "Annex", "WallFront1")
	var cases := [
		_on_face("a container's side (steel)", container, Vector3(0.5, 0.0, 0.0), Vector3.RIGHT, &"steel"),
		_on_face("a brick wall", wall, Vector3(0.0, 0.0, 0.5), Vector3.BACK, &"concrete"),
		_on_face("a concrete pillar", pillar, Vector3(0.0, 0.0, 0.5), Vector3.BACK, &"concrete"),
		_on_face("a window wall's glass", window, Vector3(0.0, 0.1, 0.5), Vector3.BACK, _here(sounds, &"glass")),
		["the asphalt", arena.get_node("Floor"), Vector3(6.0, 0.0, 12.0), Vector3.UP, &"concrete"],
		["the vehicle", arena.player, arena.player.get_center_global(), Vector3.UP, &"steel"],
	]
	var wrong := PackedStringArray()
	for case: Array in cases:
		await _physics_frames(APART)
		sounds.clear()
		arena.effects.on_hit(case[1], case[2], case[3], -(case[3] as Vector3) * SHOT_SPEED)
		var played := _playing(sounds)
		var expected: Array[StringName] = []
		if case[4] != &"":
			expected.append(case[4])
		if played != expected:
			wrong.append("%s played %s" % [case[0], played])
		elif not expected.is_empty() and not _newest(sounds, case[4]).player.global_position.is_equal_approx(case[2]):
			wrong.append("%s played elsewhere" % case[0])
	_expect(wrong.is_empty(), "steel and robots play the steel sound, brick, concrete and asphalt the concrete one, at the point hit, and glass its own if its files are here (wrong: %s)" % [
		", ".join(wrong) if not wrong.is_empty() else "none"])

	await _physics_frames(APART)
	sounds.play_hit(&"steel", Vector3.ZERO)
	var shot := _newest(sounds, &"steel").player.volume_db
	await _physics_frames(APART)
	sounds.play_hit(&"steel", Vector3.ZERO, 2.0)
	var ram := _newest(sounds, &"steel").player.volume_db
	_expect(ram > shot, "a hit twice as strong is louder (%.1f dB against %.1f)" % [ram, shot])

	# The face of a cut has the material "cut": it must sound as its piece.
	_expect(arena.effects._piece_surface(container) == &"steel" and arena.effects._piece_surface(pillar) == &"concrete",
		"a cut in a container sounds of steel and one in a pillar of concrete")
	sounds.clear()


## Hits of one frame make one sound, a stream of them never more than VOICES,
## and one out of reach none.
func _check_the_limits(arena: Arena) -> void:
	var sounds := arena.effects.sounds
	var near := arena.camera_rig.camera.global_position
	await _physics_frames(APART)
	for i in 50:
		sounds.play_hit(&"steel", near)
	var in_a_frame := sounds.active_count()
	var most := 0
	for i in 120:
		await physics_frame
		sounds.play_hit(&"steel", near)
		most = maxi(most, sounds.active_count_of(&"steel"))
	_expect(in_a_frame == 1 and most == ImpactSounds.VOICES,
		"50 hits in a frame make %d sound, and hits every frame for 2 s fill the %d players and no more (%d)" % [in_a_frame, ImpactSounds.VOICES, most])
	sounds.clear()
	var after_clear := sounds.active_count()
	await _physics_frames(APART)
	var far := sounds.play_hit(&"steel", near + Vector3(ImpactSounds.MAX_DISTANCE + 5.0, 0.0, 0.0))
	_expect(after_clear == 0 and not far, "clear ends them all (%d left), and a hit over %.0f m from the camera plays nothing" % [after_clear, ImpactSounds.MAX_DISTANCE])


## No take twice running, and all of them in turn; a sound ends by itself.
func _check_the_takes(arena: Arena) -> void:
	var sounds := arena.effects.sounds
	var near := arena.camera_rig.camera.global_position
	var heard := {}
	var repeats := 0
	var last: AudioStream = null
	for i in 40:
		await _physics_frames(APART)
		sounds.play_hit(&"concrete", near)
		var take := _newest(sounds, &"concrete").player.stream
		heard[take] = true
		if take == last:
			repeats += 1
		last = take
	_expect(repeats == 0 and heard.size() == sounds.takes[&"concrete"].size(),
		"40 hits play all %d takes and never one twice running (%d repeats)" % [heard.size(), repeats])
	var seconds := last.get_length() / (1.0 - ImpactSounds.PITCH_SPREAD)
	await _physics_frames(ceili(seconds * Engine.physics_ticks_per_second) + 3)
	_expect(sounds.active_count() == 0, "%.1f s after the last hit none plays (%d)" % [seconds, sounds.active_count()])


## A strike plays by its damage and its surface; a sound with no files here
## plays nothing.
func _check_the_strikes(arena: Arena) -> void:
	var sounds := arena.effects.sounds
	var near := arena.camera_rig.camera.global_position
	var crash := ImpactEffects.CRASH_FROM_DAMAGE
	var steel := ImpactEffects.STEEL_CRASH_FROM_DAMAGE
	var debris := ImpactEffects.DEBRIS_FROM_DAMAGE
	var wrong := PackedStringArray()
	for case: Array in [
		["a heavy wall", crash, &"concrete", &"collapse"],
		["a heavy beam", crash, &"steel", &"steel_crash"],
		["a middling beam", steel, &"steel", &"steel_crash"],
		["a middling wall", steel, &"brick", &"debris"],
		["a light beam", debris, &"steel", &"debris"],
		["a crumb", debris * 0.5, &"brick", &""],
	]:
		await _physics_frames(30)
		sounds.clear()
		arena.effects.on_struck(near, case[1], case[2])
		var expected: Array[StringName] = []
		if _here(sounds, case[3]) != &"":
			expected.append(case[3])
		if _playing(sounds) != expected:
			wrong.append("%s played %s" % [case[0], _playing(sounds)])
	_expect(wrong.is_empty(), "a strike sounds by its damage and its surface (wrong: %s)" % [", ".join(wrong) if not wrong.is_empty() else "none"])
	sounds.clear()
	var kept: Variant = sounds.takes.get(&"collapse")
	sounds.takes.erase(&"collapse")
	await _physics_frames(30)
	var without := sounds.play(&"collapse", near)
	if kept != null:
		sounds.takes[&"collapse"] = kept
	_expect(not without, "a sound without files plays nothing and fails nothing")


## A blast looks, sounds and shakes on one call, ends by itself, and ten of
## them use MAX_BLASTS nodes.
func _check_the_blast(arena: Arena) -> void:
	var effects := arena.effects
	var sounds := effects.sounds
	var rig := arena.camera_rig
	await _physics_frames(60)
	var at := rig.camera.global_position - rig.camera.global_basis.z * 6.0
	effects.blast(at)
	var played := sounds.active_count_of(&"blast") + sounds.active_count_of(&"blast_metal")
	var lasts := effects._blasts[0].seconds
	var expected := int(_here(sounds, &"blast") != &"") + int(_here(sounds, &"blast_metal") != &"")
	_expect(effects.active_blasts() == 1 and rig.shake > 0.0 and played == expected,
		"a blast plays (%d), shakes the camera (%.2f) and sounds with its metal (%d of %d)" % [effects.active_blasts(), rig.shake, played, expected])
	for i in 10:
		await _physics_frames(2)
		effects.blast(at)
	var most := effects.active_blasts()
	await _physics_frames(ceili(lasts * Engine.physics_ticks_per_second) + 3)
	_expect(most == ImpactEffects.MAX_BLASTS and effects.active_blasts() == 0 and lasts <= ImpactEffects.MAX_CLOUD_SECONDS,
		"ten more never have over %d playing (%d), and %.1f s after the last none does (%d)" % [ImpactEffects.MAX_BLASTS, most, lasts, effects.active_blasts()])
	effects.blast(at)
	effects.clear()
	_expect(effects.active_blasts() == 0 and sounds.active_count() == 0, "clear ends a blast and its sounds")


## The workshop brought down rumbles, groans and crashes, no sound ever with
## more than its players.
func _check_a_collapse(arena: Arena) -> void:
	var sounds := arena.effects.sounds
	arena.teleport_player(Vector3(-13.0, 0.05, -20.0), 0.0)
	await _physics_frames(60)
	var workshop := arena.layout.largest_building
	Building.batch(func() -> void:
		for piece in workshop.ground_pieces():
			workshop.break_piece(piece))
	var heard := {}
	var over := PackedStringArray()
	for i in 3 * Engine.physics_ticks_per_second:
		await physics_frame
		for sound: StringName in sounds.takes:
			var count := sounds.active_count_of(sound)
			if count > 0:
				heard[sound] = maxi(count, heard.get(sound, 0))
			if count > int((ImpactSounds.SETTINGS.get(sound, {}) as Dictionary).get("voices", ImpactSounds.VOICES)):
				over.append(sound)
	var missing := PackedStringArray()
	for sound: StringName in [&"rumble", &"steel_bend", &"collapse", &"debris"]:
		if _here(sounds, sound) != &"" and not heard.has(sound):
			missing.append(sound)
	_expect(missing.is_empty() and over.is_empty(), "the workshop's collapse is heard (missing: %s), each sound within its players (at most %s)" % [
		", ".join(missing) if not missing.is_empty() else "none", heard])


## Gives silent takes to the sounds of STAND_INS that have no files here.
func _stand_in(sounds: ImpactSounds) -> void:
	for sound in STAND_INS:
		if sounds.takes.has(sound):
			continue
		var made := []
		for i in STAND_IN_TAKES:
			var take := AudioStreamWAV.new()
			take.format = AudioStreamWAV.FORMAT_16_BITS
			take.mix_rate = 48000
			var silence := PackedByteArray()
			silence.resize(int(STAND_IN_SECONDS * take.mix_rate) * 2)
			take.data = silence
			made.append(take)
		sounds.takes[sound] = made
		print("note  no files of %s here: %d silent takes stand in" % [sound, STAND_IN_TAKES])


## A sound if its files are here, else none.
static func _here(sounds: ImpactSounds, sound: StringName) -> StringName:
	return sound if sounds.takes.has(sound) else &""


static func _playing(sounds: ImpactSounds) -> Array[StringName]:
	var playing: Array[StringName] = []
	for sound: StringName in sounds.takes:
		if sounds.active_count_of(sound) > 0:
			playing.append(sound)
	return playing


static func _newest(sounds: ImpactSounds, sound: StringName) -> ImpactSounds.Voice:
	var newest: ImpactSounds.Voice = null
	for voice: ImpactSounds.Voice in sounds._voices[sound]:
		if newest == null or voice.started > newest.started:
			newest = voice
	return newest


static func _on_face(what: String, piece: BuildingPiece, share: Vector3, normal: Vector3, sound: StringName) -> Array:
	return [what, piece, piece.global_transform * (share * piece.type.size), piece.global_basis * normal, sound]


static func _piece_of(arena: Arena, building_name: String, piece_name: String) -> BuildingPiece:
	return (arena.get_node(building_name) as Building).find_piece(piece_name)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
