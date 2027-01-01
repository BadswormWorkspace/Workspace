extends CanvasLayer

## The game's global mute (#262), an autoload, so every scene and every test run
## has it. The game starts muted: the Master bus, which every other bus sends
## to, is closed until the player opens it, with M or with the button at the top
## right, which says which it is. For audio tests, start with the sound on:
##   godot --path . -- --sound
##
## A click on the button stops there: the GUI consumes its event, and the robot,
## which reads Input and not events, asks has_the_click() before it fires.

const SOUND_OPTION := "--sound"
const MASTER := 0
## Command lines that measure or capture: the button is left out of them, so
## their frames compare with those already recorded. The options by how they
## start, the scripts and scenes by the start of their file name.
const QUIET_OPTIONS: Array[String] = ["--bench", "--capture", "--autoplay"]
const QUIET_FILES: Array[String] = ["bench_", "capture_", "scale_bench."]
## The button's sizes, in pixels of a window FULL_SIZE_HEIGHT high or lower;
## they grow with a higher one.
const FULL_SIZE_HEIGHT := 900.0
const FONT_SIZE := 18.0
const HEIGHT := 40.0
const MARGIN := 16.0
const PADDING := 12.0
const BACKGROUND := Color(0.09, 0.09, 0.11)
const BACKGROUND_UNDER_POINTER := Color(0.2, 0.2, 0.24)

## The last physics frame that could still read a click taken by the button,
## and whether that click is still held.
static var _click_frame := -2
static var _click_held := false

var _button: Button


## Whether a run with these arguments after "--" starts muted.
static func starts_muted(arguments: PackedStringArray) -> bool:
	return not arguments.has(SOUND_OPTION)


## Whether a run with these arguments, the engine's and the game's, shows the
## button.
static func shows_indicator(arguments: PackedStringArray) -> bool:
	for argument in arguments:
		for option in QUIET_OPTIONS:
			if argument.begins_with(option):
				return false
		for file in QUIET_FILES:
			if argument.get_file().begins_with(file):
				return false
	return true


## Whether the left button's press is the sound button's, and so not to be read
## as firing: while it is held, and in the physics frame that sees it pressed.
static func has_the_click() -> bool:
	return _click_held or Engine.get_physics_frames() <= _click_frame


func _ready() -> void:
	# M and the button work on the end screen too, which pauses the game.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Above the HUD, the workshop and the end screen.
	layer = 100
	InputActions.ensure()
	_button = Button.new()
	_button.name = "Indicator"
	# Enter and Space belong to "Play again" and to the workshop.
	_button.focus_mode = Control.FOCUS_NONE
	_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = BACKGROUND if state == "normal" else BACKGROUND_UNDER_POINTER
		box.set_corner_radius_all(4)
		box.content_margin_left = PADDING
		box.content_margin_right = PADDING
		_button.add_theme_stylebox_override(state, box)
		_button.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, Color.WHITE)
	_button.gui_input.connect(_take_click)
	_button.pressed.connect(toggle)
	add_child(_button)
	visible = shows_indicator(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	get_viewport().size_changed.connect(_fit)
	_set_muted(starts_muted(OS.get_cmdline_user_args()))


## Before the GUI sees it: a left button pressed or let go ends the last click.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_click_held = false


func _unhandled_key_input(event: InputEvent) -> void:
	# A key held down repeats as echoes, which is_action_pressed leaves out.
	if event.is_action_pressed(InputActions.TOGGLE_SOUND):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_set_muted(not AudioServer.is_bus_mute(MASTER))


func _take_click(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		_click_held = true
		# A press read between two physics frames shows in the next one.
		_click_frame = Engine.get_physics_frames() + 1


func _set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(MASTER, muted)
	_button.text = "Sound: off  [M]" if muted else "Sound: on  [M]"
	_fit()


## Sizes the button for the window and puts it back at its corner.
func _fit() -> void:
	var scale_by := maxf(1.0, get_viewport().get_visible_rect().size.y / FULL_SIZE_HEIGHT)
	_button.add_theme_font_size_override("font_size", roundi(FONT_SIZE * scale_by))
	_button.custom_minimum_size = Vector2(0.0, roundf(HEIGHT * scale_by))
	var margin := roundf(MARGIN * scale_by)
	# No width of its own: the text gives it one, growing leftwards.
	_button.offset_left = -margin
	_button.offset_right = -margin
	_button.offset_top = margin
	_button.offset_bottom = margin
