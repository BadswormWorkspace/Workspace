extends SceneTree

## Checks of the global mute (#262): the game starts silent on every audio bus;
## M and the button at the top right turn the sound on and off, while the game
## is paused too and across a restart of the scene; the button says which it is,
## has no keyboard focus and is left out of measuring and capture runs; a
## click on it neither fires nor reaches the game; and in the workshop a click,
## Space and Enter do not turn the sound on by mistake.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_sound_mute.gd
## With "-- --sound", the option for audio tests, it checks that the game
## starts with the sound on instead.
## Prints one line per check and exits with code 0 only when all pass.

const MUTE_SCRIPT := "res://scripts/sound_mute.gd"
const DISTRICT_SCENE := "res://scenes/district.tscn"
## Where a click means firing: the middle of the window, away from the button.
const ELSEWHERE := Vector2(0.5, 0.5)
## The headless window is 64 pixels square: this is the size the button's are
## given for.
const WINDOW := Vector2i(1600, 900)
## A panel message no action of the workshop says.
const UNTOUCHED := "untouched"

var _failures := 0
var _mute: Node


## Counts the mouse presses no control has taken: what the camera rig and the
## workshop get to read.
class Listener extends Node:
	var presses := 0

	func _unhandled_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed:
			presses += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	_mute = root.get_node_or_null("SoundMute")
	_expect(_mute != null, "the game loads SoundMute on its own")
	if _mute == null:
		quit(1)
		return
	root.size = WINDOW
	_check_the_options()

	var sound := "--sound" in OS.get_cmdline_user_args()
	_expect(_silent_buses() == (0 if sound else AudioServer.bus_count),
		"at start every bus is %s" % ("audible" if sound else "silent"))
	_expect(_text() == ("Sound: on  [M]" if sound else "Sound: off  [M]"), "at start the button says so")

	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	# It aims, and so fires, though no window captures the mouse here.
	arena.camera_rig.force_aim = true
	await _physics_frames(30)
	_expect(_silent_buses() == (0 if sound else AudioServer.bus_count), "a district that has started changes nothing")
	if sound:
		await _press_key(KEY_M)

	await _check_the_key()
	_check_the_button()
	await _check_a_click(arena)
	await _check_the_workshop(arena)

	_mute.call("toggle")
	reload_current_scene()
	await _physics_frames(10)
	_expect(current_scene != arena and _silent_buses() == 0 and _text() == "Sound: on  [M]",
		"a restart keeps the sound on")

	current_scene.free()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _check_the_options() -> void:
	var script: GDScript = load(MUTE_SCRIPT)
	_expect(script.starts_muted(PackedStringArray()) and script.starts_muted(PackedStringArray(["--hold-fire"])),
		"without --sound the game starts muted")
	_expect(not script.starts_muted(PackedStringArray(["--sound"])), "--sound starts it with the sound on")
	_expect(script.shows_indicator(PackedStringArray(["--path", ".", "--hold-fire", "--sound"])),
		"the button is shown in play")
	for argument in ["--bench=500", "--bench-collapse", "--capture=a.png", "--capture-dir=a", "--autoplay=a",
			"res://scenes/scale_bench.tscn", "res://tests/capture_cannon_shot.gd", "res://tests/bench_cannon_shot.gd"]:
		_expect(not script.shows_indicator(PackedStringArray([argument])), "no button with %s" % argument)


func _check_the_key() -> void:
	await _press_key(KEY_M)
	_expect(_silent_buses() == 0 and _text() == "Sound: on  [M]", "M turns the sound on")
	await _press_key(KEY_M)
	_expect(_silent_buses() == AudioServer.bus_count and _text() == "Sound: off  [M]", "M again turns it off")
	await _press_key(KEY_M, true)
	_expect(_silent_buses() == AudioServer.bus_count, "a key held down toggles once only")
	paused = true
	await _press_key(KEY_M)
	_expect(_silent_buses() == 0, "M works while the game is paused")
	await _press_key(KEY_M)
	paused = false


func _check_the_button() -> void:
	var button := _button()
	_expect(button != null and button.is_visible_in_tree() and button.focus_mode == Control.FOCUS_NONE,
		"the button is on the screen, and keys cannot press it")
	var rect := button.get_global_rect()
	var window := root.get_visible_rect().size
	_expect(rect.size.y >= 40.0 and button.get_theme_font_size("font_size") >= 16
		and is_equal_approx(rect.position.y, 16.0) and absf(window.x - rect.end.x - 16.0) < 1.0,
		"it is at least 40 pixels high, 16 from the top right, its text 16 or more: %s in %s" % [rect, window])


## A click on the button toggles and does nothing else; one elsewhere, to show
## that the check sees a shot when there is one, fires.
func _check_a_click(arena: Arena) -> void:
	var listener := Listener.new()
	root.add_child(listener)
	var middle := root.get_visible_rect().size * ELSEWHERE

	var shots := arena.player.shots_fired
	await _click(middle, 0)
	await _physics_frames(5)
	_expect(arena.player.shots_fired > shots and listener.presses == 1, "a click elsewhere fires")
	await _physics_frames(90)

	var button := _button().get_global_rect().get_center()
	for held: int in [0, 30]:
		var muted := AudioServer.is_bus_mute(0)
		shots = arena.player.shots_fired
		var presses := listener.presses
		await _click(button, held)
		await _physics_frames(5)
		var how := "a short click" if held == 0 else "a click held down"
		_expect(AudioServer.is_bus_mute(0) != muted, "%s on the button toggles the sound" % how)
		_expect(arena.player.shots_fired == shots, "%s on it does not fire" % how)
		_expect(listener.presses == presses, "%s on it goes no further than the button" % how)
		await _physics_frames(90)

	shots = arena.player.shots_fired
	await _click(middle, 0)
	await _physics_frames(5)
	_expect(arena.player.shots_fired > shots, "the next click elsewhere fires again")
	listener.free()


## In the workshop: a click on the robot is the workshop's and leaves the sound
## alone, one on the button never reaches the workshop, and Space and Enter,
## right after that click, do not press the button; Enter still ends the
## workshop. The sound is off on entering, and off again on leaving.
func _check_the_workshop(arena: Arena) -> void:
	arena.phase = Arena.Phase.CLEARED
	arena.open_workshop()
	await _physics_frames(10)
	var workshop := arena.workshop
	_expect(workshop != null and AudioServer.is_bus_mute(0), "the workshop opens with the sound off")
	if workshop == null:
		return

	workshop.last_message = UNTOUCHED
	await _click(workshop.camera.unproject_position(workshop.preview.get_center_global()), 0)
	await _physics_frames(5)
	_expect(workshop.last_message != UNTOUCHED and AudioServer.is_bus_mute(0),
		"a click in the workshop is the workshop's, and leaves the sound off: %s" % workshop.last_message)

	var modules := workshop.design.modules.size()
	workshop.last_message = UNTOUCHED
	await _click(_button().get_global_rect().get_center(), 0)
	await _physics_frames(5)
	_expect(not AudioServer.is_bus_mute(0), "a click on the button turns the sound on in the workshop")
	_expect(workshop.last_message == UNTOUCHED and workshop.design.modules.size() == modules,
		"that click does not reach the workshop")

	# Off again, by the button, so that a key that pressed it would turn it on.
	await _click(_button().get_global_rect().get_center(), 0)
	await _physics_frames(5)
	await _press_key(KEY_SPACE)
	_expect(AudioServer.is_bus_mute(0) and arena.workshop == workshop,
		"Space, right after a click on the button, does not press it")
	# Each key on its own: two presses of the button would cancel each other.
	var muted := AudioServer.is_bus_mute(0)
	await _press_key(KEY_ENTER)
	_expect(AudioServer.is_bus_mute(0) == muted, "nor does Enter")
	_expect(arena.workshop == null, "and Enter still ends the workshop")


## How many buses nothing can be heard from: muted, or sending to one that is.
func _silent_buses() -> int:
	var count := 0
	for i in AudioServer.bus_count:
		var bus := i
		while bus > 0 and not AudioServer.is_bus_mute(bus):
			bus = AudioServer.get_bus_index(AudioServer.get_bus_send(bus))
		if AudioServer.is_bus_mute(maxi(bus, 0)):
			count += 1
	return count


func _button() -> Button:
	return _mute.find_child("Indicator", true, false) as Button


func _text() -> String:
	var button := _button()
	return button.text if button else ""


func _click(at: Vector2, held_frames: int) -> void:
	# The pointer goes there first, as a real one does.
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await physics_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		if pressed:
			await _physics_frames(held_frames)
	Input.flush_buffered_events()


## With both codes, as a real key sends: the game's actions read the physical
## one, and the GUI's ui_accept, which presses a focused button, the other.
## Flushed at once: headless, two physics frames can pass in a single turn of the
## main loop, before Input has delivered the key.
func _press_key(key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _physics_frames(2)
	var release := InputEventKey.new()
	release.keycode = key
	release.physical_keycode = key
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await _physics_frames(2)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		_failures += 1
