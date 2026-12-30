extends SceneTree

## Checks of the impact sounds (#100): a hit plays its surface's sound where it
## hits, on the call that throws its burst; the limits on how many play at once
## hold; a repeated hit changes take; and the sounds go through the Effects bus
## to a master bus that ends in a limiter. How they sound is not checked here.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_impact_sounds.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const SHOT_SPEED := 70.0
## Physics frames between two hits that are both to be heard.
const APART := 5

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
	await _check_each_surface(arena)
	await _check_the_limits(arena)
	await _check_the_takes(arena)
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
		_on_face("a window wall's glass", window, Vector3(0.0, 0.1, 0.5), Vector3.BACK, &""),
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
	_expect(wrong.is_empty(), "steel and robots play the steel sound, brick, concrete and asphalt the concrete one, at the point hit, and glass none (wrong: %s)" % [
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
	_expect(repeats == 0 and heard.size() == ImpactSounds.TAKES[&"concrete"].size(),
		"40 hits play all %d takes and never one twice running (%d repeats)" % [heard.size(), repeats])
	var seconds := last.get_length() / (1.0 - ImpactSounds.PITCH_SPREAD)
	await _physics_frames(ceili(seconds * Engine.physics_ticks_per_second) + 3)
	_expect(sounds.active_count() == 0, "%.1f s after the last hit none plays (%d)" % [seconds, sounds.active_count()])


static func _playing(sounds: ImpactSounds) -> Array[StringName]:
	var playing: Array[StringName] = []
	for sound: StringName in ImpactSounds.TAKES:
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
