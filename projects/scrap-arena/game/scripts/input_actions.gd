class_name InputActions
extends RefCounted

## Keyboard-and-mouse actions for M1, registered at startup. Physical key codes
## keep the WASD positions on any keyboard layout.

const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const FIRE := &"fire"
const RELEASE_MOUSE := &"release_mouse"
const RESTART := &"restart"
## Restart the arena with the first, second or third design.
const CHOOSE_DESIGN: Array[StringName] = [&"choose_design_1", &"choose_design_2", &"choose_design_3"]


static func ensure() -> void:
	_add_key(MOVE_FORWARD, KEY_W)
	_add_key(MOVE_BACK, KEY_S)
	_add_key(MOVE_LEFT, KEY_A)
	_add_key(MOVE_RIGHT, KEY_D)
	_add_mouse_button(FIRE, MOUSE_BUTTON_LEFT)
	_add_key(RELEASE_MOUSE, KEY_ESCAPE)
	_add_key(RESTART, KEY_R)
	_add_key(CHOOSE_DESIGN[0], KEY_1)
	_add_key(CHOOSE_DESIGN[1], KEY_2)
	_add_key(CHOOSE_DESIGN[2], KEY_3)


static func _add_key(action: StringName, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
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
