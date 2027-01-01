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
## The tank's shot and its shell's blast come in versions (VERSIONS), for the
## owner to choose between while playing (#347): N goes to the next, and a label
## says which is on. The choice stays across a restart, not across a start.
##
## Everything goes to the bus BUS, and the master bus ends in a limiter
## (default_bus_layout.tres), so many at once do not clip.
##
## None of the files is in the repository, which is public. Each sound plays
## the takes whose files are here, and one with none is silent, so the game and
## its tests run without them.
##
## The files, where they come from and their licence are listed in
## projects/scrap-arena/audio/README.md.

const BUS := &"Effects"
const SoundMute := preload("res://scripts/sound_mute.gd")
## Where each sound's takes are: files <path>_1.wav, <path>_2.wav and so on.
const FILES := {
	&"steel": "res://data/audio/impact/impact_steel",
	&"concrete": "res://data/audio/impact/impact_concrete",
	&"rumble": "res://data/audio/library/rumble",
	&"collapse": "res://data/audio/library/collapse",
	&"steel_bend": "res://data/audio/library/steel_bend",
	&"steel_crash": "res://data/audio/library/steel_crash",
	&"debris": "res://data/audio/library/debris",
	&"glass": "res://data/audio/library/glass",
	&"glass_burst": "res://data/audio/library/glass_burst",
	&"blast": "res://data/audio/library/blast",
	&"blast_metal": "res://data/audio/library/blast_metal",
}
## The versions of the sounds that have them, and where each one's takes are.
## A is a real tank's shots and a library's explosion, B the same shots heavier
## and explosions with a real crack and debris, C one gun of the libraries
## (audio/build_tank.py).
const VERSIONS: Array[String] = ["A", "B", "C"]
const VERSIONED := {
	&"cannon": ["res://data/audio/tank/a/shot", "res://data/audio/tank/b/shot",
		"res://data/audio/library/tank_c_shot"],
	&"shell_blast": ["res://data/audio/library/tank_a_blast", "res://data/audio/library/tank_b_blast",
		"res://data/audio/library/tank_c_blast"],
}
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
	&"shell_blast": {"voices": 4, "gap": 0.08, "db": 0.0, "near": 30.0, "reach": 300.0},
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

## Which of VERSIONS is on.
static var version := 0

## The takes of each sound there are files for, by sound.
var takes := {}

## The takes of each version of the sounds of VERSIONED, by sound.
var _versions := {}
var _version_label: Label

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
	for sound: StringName in FILES:
		var found := _takes_at(FILES[sound])
		if not found.is_empty():
			takes[sound] = found
	for sound: StringName in VERSIONED:
		_versions[sound] = (VERSIONED[sound] as Array).map(_takes_at)
	for sound: StringName in FILES.keys() + VERSIONED.keys():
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
	InputActions.ensure()
	_add_the_version_label()
	use_version(version)


func _unhandled_key_input(event: InputEvent) -> void:
	# A key held down repeats as echoes, which is_action_pressed leaves out.
	if event.is_action_pressed(InputActions.NEXT_GUN_SOUND):
		use_version(version + 1)
		get_viewport().set_input_as_handled()


## Puts on a version of the sounds of VERSIONED, counting round.
func use_version(number: int) -> void:
	version = wrapi(number, 0, VERSIONS.size())
	for sound: StringName in VERSIONED:
		var own := takes_of(sound, version)
		if own.is_empty():
			takes.erase(sound)
		else:
			takes[sound] = own
		_last_take[sound] = -1
	_version_label.text = "Gun sound: %s  [N]" % VERSIONS[version]


## The takes of one version of a sound of VERSIONED; empty without its files.
func takes_of(sound: StringName, number: int) -> Array:
	return _versions[sound][number]


## At the top right, under the sound button, and left out where that is.
func _add_the_version_label() -> void:
	var layer := CanvasLayer.new()
	layer.visible = SoundMute.shows_indicator(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	add_child(layer)
	_version_label = Label.new()
	_version_label.name = "Version"
	_version_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_version_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version_label.add_theme_color_override("font_color", Color.WHITE)
	_version_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_version_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_version_label)
	get_viewport().size_changed.connect(_fit_the_version_label)
	_fit_the_version_label()


## Keeps the label 10 pixels under the sound button, growing as it does.
func _fit_the_version_label() -> void:
	var scale_by := maxf(1.0, get_viewport().get_visible_rect().size.y / SoundMute.FULL_SIZE_HEIGHT)
	var margin := roundf(SoundMute.MARGIN * scale_by)
	_version_label.add_theme_font_size_override("font_size", roundi(SoundMute.FONT_SIZE * scale_by))
	_version_label.offset_left = -margin
	_version_label.offset_right = -margin
	_version_label.offset_top = margin + roundf((SoundMute.HEIGHT + 10.0) * scale_by)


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


## The takes whose files are here, of the sound with this path.
static func _takes_at(path: String) -> Array:
	var found := []
	var file := path + "_1.wav"
	while _is_here(file):
		found.append(load(file))
		file = "%s_%d.wav" % [path, found.size() + 1]
	return found


## Whether a sound file can be loaded. Its .import file is in the repository and
## is enough for ResourceLoader, so outside an exported game, which holds no
## source files, the file itself is looked for too.
static func _is_here(file: String) -> bool:
	return ResourceLoader.exists(file) and (OS.has_feature("template") or FileAccess.file_exists(file))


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
