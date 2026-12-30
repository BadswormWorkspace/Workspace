class_name ImpactSounds
extends Node3D

## The sounds of shots and rams on what they hit, played where they hit, on
## the same call that throws the burst (see ImpactEffects.on_hit). A surface
## plays one of its sound's takes, never the same twice running, a little
## higher or lower each time.
##
## Each sound has VOICES players, made with this node; past that, the oldest
## is reused, so the start of a new hit is heard over the tail of an old one.
## A sound starts at most once every MIN_GAP seconds, so the two barrels of a
## gun hitting together make one blow, not one twice as loud. A hit further
## than MAX_DISTANCE from the camera plays nothing and takes no player.
##
## Everything goes to the bus BUS, and the master bus ends in a limiter
## (default_bus_layout.tres), so many at once do not clip.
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
}
## The sound of each surface (see Look.MATERIALS and ImpactEffects.ROBOT). A
## surface missing here plays OTHER_SOUND; one with an empty sound is silent:
## glass has no sound of its own yet.
const SOUND_BY_SURFACE := {
	&"steel": &"steel",
	&"robot": &"steel",
	&"brick": &"concrete",
	&"concrete": &"concrete",
	&"asphalt": &"concrete",
	&"glass": &"",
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
	for sound: StringName in TAKES:
		var voices: Array[Voice] = []
		for i in VOICES:
			var voice := Voice.new()
			voice.player = AudioStreamPlayer3D.new()
			voice.player.name = "%s%d" % [String(sound).to_pascal_case(), i]
			voice.player.bus = BUS
			voice.player.unit_size = UNIT_SIZE
			voice.player.max_distance = MAX_DISTANCE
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
	var sound: StringName = SOUND_BY_SURFACE.get(surface, OTHER_SOUND)
	if sound == &"" or _time - float(_last_start[sound]) < MIN_GAP or not _in_reach(at):
		return false
	_last_start[sound] = _time
	var voice := _voice_for(sound)
	var player := voice.player
	player.stream = _next_take(sound)
	player.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.volume_db = HIT_DB + linear_to_db(maxf(strength, 0.01))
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


func _in_reach(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera == null or camera.global_position.distance_to(at) <= MAX_DISTANCE


## A take of a sound other than the one it played last.
func _next_take(sound: StringName) -> AudioStream:
	var takes: Array = TAKES[sound]
	var last: int = _last_take[sound]
	var take := randi() % takes.size() if last < 0 else (last + 1 + randi() % (takes.size() - 1)) % takes.size()
	_last_take[sound] = take
	return takes[take]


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
