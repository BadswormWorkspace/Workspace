class_name ImpactSounds
extends Node3D

## The sounds of heavy guns, hits, rams, collapses and explosions, played where
## they happen, on the same call that throws their burst (see ImpactEffects). A
## surface plays one of its sound's takes, never the same twice running, a
## little higher or lower each time.
##
## Each sound has a few players (SETTINGS, or VOICES), made with this node;
## past that, the oldest is reused, so the start of a new one is heard over the
## tail of an old one. A sound starts at most once every so many seconds
## (SETTINGS, or MIN_GAP), so the two barrels of a gun hitting together make
## one blow, not one twice as loud, and a building of thirty pieces falling
## makes a few heavy ones. One further from the camera than its reach plays
## nothing and takes no player.
##
## Everything goes to the bus BUS, and the master bus ends in a limiter
## (default_bus_layout.tres), so many at once do not clip.
##
## The sounds in LIBRARY come from libraries that may not be in the public
## repository. Their files are in LIBRARY_DIR where they have been cut
## (audio/cut_library.py), and a sound whose files are missing is silent.
##
## The files, where they come from and their licence are listed in
## projects/scrap-arena/audio/README.md.

const BUS := &"Effects"
const TAKES := {
	&"steel": [
		preload("res://data/audio/impact/impact_steel_1.wav"),
		preload("res://data/audio/impact/impact_steel_2.wav"),
		preload("res://data/audio/impact/impact_steel_3.wav"),
		preload("res://data/audio/impact/impact_steel_4.wav"),
	],
	&"concrete": [
		preload("res://data/audio/impact/impact_concrete_1.wav"),
		preload("res://data/audio/impact/impact_concrete_2.wav"),
		preload("res://data/audio/impact/impact_concrete_3.wav"),
		preload("res://data/audio/impact/impact_concrete_4.wav"),
	],
	&"cannon": [
		preload("res://data/audio/cannon/cannon_1.wav"),
		preload("res://data/audio/cannon/cannon_2.wav"),
		preload("res://data/audio/cannon/cannon_3.wav"),
		preload("res://data/audio/cannon/cannon_4.wav"),
		preload("res://data/audio/cannon/cannon_5.wav"),
	],
}
const LIBRARY_DIR := "res://data/audio/library"
## The library's sounds, each in files <sound>_1.wav, <sound>_2.wav and so on.
const LIBRARY: Array[StringName] = [
	&"rumble", &"collapse", &"steel_bend", &"steel_crash", &"debris",
	&"glass", &"glass_burst", &"blast", &"blast_metal",
]
## What a sound has other than VOICES, MIN_GAP, HIT_DB, UNIT_SIZE and
## MAX_DISTANCE: its players, the seconds between two starts, its level, and
## in metres how far it is at full level and how far it reaches.
const SETTINGS := {
	&"rumble": {"voices": 2, "gap": 3.0, "db": -9.0, "near": 25.0, "reach": 220.0},
	&"collapse": {"voices": 4, "gap": 0.2, "db": -3.0, "near": 22.0, "reach": 220.0},
	&"steel_bend": {"voices": 2, "gap": 1.2, "db": -9.0, "near": 18.0, "reach": 160.0},
	&"steel_crash": {"voices": 3, "gap": 0.25, "db": -5.0, "near": 20.0, "reach": 200.0},
	&"debris": {"voices": 8, "gap": 0.07, "db": -8.0},
	&"glass": {"db": -9.0},
	&"glass_burst": {"voices": 2, "gap": 0.2, "db": -8.0},
	&"blast": {"voices": 4, "gap": 0.08, "db": 0.0, "near": 30.0, "reach": 300.0},
	&"blast_metal": {"voices": 4, "gap": 0.08, "db": -7.0, "near": 20.0, "reach": 200.0},
	&"cannon": {"voices": 6, "gap": 0.08, "db": 0.0, "near": 30.0, "reach": 300.0},
}
## The sound of each surface (see Look.MATERIALS and ImpactEffects.ROBOT). A
## surface missing here plays OTHER_SOUND.
const SOUND_BY_SURFACE := {
	&"steel": &"steel",
	&"robot": &"steel",
	&"brick": &"concrete",
	&"concrete": &"concrete",
	&"asphalt": &"concrete",
	&"glass": &"glass",
}
const OTHER_SOUND := &"concrete"
const VOICES := 6
const MIN_GAP := 0.05
## A shot's hit plays this loud; a ram up to twice as strong is louder by its
## burst's scale (see ImpactEffects.on_rammed).
const HIT_DB := -6.0
## How far a take is shifted in pitch at most, either way.
const PITCH_SPREAD := 0.04
## Within this distance, in metres, a sound is at full level.
const UNIT_SIZE := 14.0
const MAX_DISTANCE := 140.0

## The takes of each sound there are files for, by sound.
var takes := {}

## The players of each sound, as Voices, by sound.
var _voices := {}
## Physics time, in seconds, since this node began.
var _time := 0.0
## When each sound last started, and the take it played, by sound.
var _last_start := {}
var _last_take := {}


## One player, and when its take started and ends, in this node's time.
class Voice:
	var player: AudioStreamPlayer3D
	var started := -INF
	var ends := -INF


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	takes = TAKES.duplicate()
	for sound in LIBRARY:
		var found := _library_takes(sound)
		if not found.is_empty():
			takes[sound] = found
	for sound: StringName in takes:
		var voices: Array[Voice] = []
		for i in int(_setting(sound, "voices", VOICES)):
			var voice := Voice.new()
			voice.player = AudioStreamPlayer3D.new()
			voice.player.name = "%s%d" % [String(sound).to_pascal_case(), i]
			voice.player.bus = BUS
			voice.player.unit_size = _setting(sound, "near", UNIT_SIZE)
			voice.player.max_distance = _setting(sound, "reach", MAX_DISTANCE)
			add_child(voice.player)
			voices.append(voice)
		_voices[sound] = voices
		_last_start[sound] = -INF
		_last_take[sound] = -1


func _physics_process(delta: float) -> void:
	_time += delta


## Something hit a surface at a point, as hard as strength says (1 for a
## shot). Returns whether it played.
func play_hit(surface: StringName, at: Vector3, strength := 1.0) -> bool:
	return play(SOUND_BY_SURFACE.get(surface, OTHER_SOUND), at, strength)


## Plays a sound at a point, as loud as strength says (1 for its own level).
## Returns whether it played: not when it has no files here, started too
## recently or is out of reach.
func play(sound: StringName, at: Vector3, strength := 1.0) -> bool:
	if not takes.has(sound) or _time - float(_last_start[sound]) < float(_setting(sound, "gap", MIN_GAP)) \
			or not _in_reach(at, _setting(sound, "reach", MAX_DISTANCE)):
		return false
	_last_start[sound] = _time
	var voice := _voice_for(sound)
	var player := voice.player
	player.stream = _next_take(sound)
	player.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.volume_db = float(_setting(sound, "db", HIT_DB)) + linear_to_db(maxf(strength, 0.01))
	player.global_position = at
	player.play()
	voice.started = _time
	voice.ends = _time + player.stream.get_length() / player.pitch_scale
	return true


## Ends every sound at once.
func clear() -> void:
	for sound: StringName in _voices:
		for voice: Voice in _voices[sound]:
			voice.player.stop()
			voice.ends = -INF


## The players of a sound that are playing.
func active_count_of(sound: StringName) -> int:
	var count := 0
	for voice: Voice in _voices.get(sound, []):
		if voice.ends > _time:
			count += 1
	return count


## The players playing, of every sound.
func active_count() -> int:
	var count := 0
	for sound: StringName in _voices:
		count += active_count_of(sound)
	return count


func _in_reach(at: Vector3, reach: float) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera == null or camera.global_position.distance_to(at) <= reach


## A take of a sound other than the one it played last.
func _next_take(sound: StringName) -> AudioStream:
	var own: Array = takes[sound]
	var last: int = _last_take[sound]
	var take := randi() % own.size() if last < 0 or own.size() == 1 else (last + 1 + randi() % (own.size() - 1)) % own.size()
	_last_take[sound] = take
	return own[take]


static func _setting(sound: StringName, what: String, otherwise: float) -> float:
	return (SETTINGS.get(sound, {}) as Dictionary).get(what, otherwise)


## The takes of a library sound whose files are here.
static func _library_takes(sound: StringName) -> Array:
	var found := []
	var path := "%s/%s_1.wav" % [LIBRARY_DIR, sound]
	while ResourceLoader.exists(path):
		found.append(load(path))
		path = "%s/%s_%d.wav" % [LIBRARY_DIR, sound, found.size() + 1]
	return found


## A voice for a new take of a sound: one that is over, else the oldest.
func _voice_for(sound: StringName) -> Voice:
	var voices: Array[Voice] = _voices[sound]
	var oldest := voices[0]
	for voice in voices:
		if voice.ends <= _time:
			return voice
		if voice.started < oldest.started:
			oldest = voice
	return oldest
