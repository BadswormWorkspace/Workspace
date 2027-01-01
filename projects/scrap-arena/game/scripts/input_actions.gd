class_name InputActions
extends RefCounted

## Keyboard-and-mouse actions for M1, registered at startup. Physical key codes
## keep the WASD positions on any keyboard layout.

const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const FIRE := &"fire"
## Held, the mouse turns the view and leaves the aim where it is.
const LOOK_ROUND := &"look_round"
const RELEASE_MOUSE := &"release_mouse"
const RESTART := &"restart"
## Restart the arena with the first, second, third or fourth design.
const CHOOSE_DESIGN: Array[StringName] = [&"choose_design_1", &"choose_design_2", &"choose_design_3",
	&"choose_design_4"]
## Go on: from a cleared wave to the workshop, from the workshop to the next wave.
const CONTINUE := &"continue"
## Workshop: choose, turn, upgrade and scrap modules.
const PREVIOUS_PART := &"previous_part"
const NEXT_PART := &"next_part"
const TURN_PART := &"turn_part"
const UPGRADE := &"upgrade"
const SCRAP := &"scrap"
## Debug hangar: drive the copy of the design in the yard, and come back to the
## editor. Only the debug hangar reads it.
const TEST_DRIVE := &"test_drive"
## The global mute: sound off and on (SoundMute).
const TOGGLE_SOUND := &"toggle_sound"
## The next version of the tank's sounds (ImpactSounds).
const NEXT_GUN_SOUND := &"next_gun_sound"
## The next version of the engines' sounds (DriveSounds).
const NEXT_ENGINE_SOUND := &"next_engine_sound"


static func ensure() -> void:
	_add_key(MOVE_FORWARD, KEY_W)
	_add_key(MOVE_BACK, KEY_S)
	_add_key(MOVE_LEFT, KEY_A)
	_add_key(MOVE_RIGHT, KEY_D)
	_add_mouse_button(FIRE, MOUSE_BUTTON_LEFT)
	_add_mouse_button(LOOK_ROUND, MOUSE_BUTTON_RIGHT)
	_add_key(RELEASE_MOUSE, KEY_ESCAPE)
	_add_key(RESTART, KEY_R)
	_add_key(CHOOSE_DESIGN[0], KEY_1)
	_add_key(CHOOSE_DESIGN[1], KEY_2)
	_add_key(CHOOSE_DESIGN[2], KEY_3)
	_add_key(CHOOSE_DESIGN[3], KEY_4)
	_add_key(CONTINUE, KEY_ENTER)
	_add_key(CONTINUE, KEY_KP_ENTER)
	_add_key(PREVIOUS_PART, KEY_Q)
	_add_key(NEXT_PART, KEY_E)
	_add_key(TURN_PART, KEY_F)
	_add_key(UPGRADE, KEY_U)
	_add_key(SCRAP, KEY_X)
	_add_key(TEST_DRIVE, KEY_T)
	_add_key(TOGGLE_SOUND, KEY_M)
	_add_key(NEXT_GUN_SOUND, KEY_N)
	_add_key(NEXT_ENGINE_SOUND, KEY_B)


## Adds a key to an action, creating the action if needed; a key it already
## has is not added twice.
static func _add_key(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
			return
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)


static func _add_mouse_button(action: StringName, button: MouseButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)
