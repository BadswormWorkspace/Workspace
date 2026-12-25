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


static func ensure() -> void:
	_add_key(MOVE_FORWARD, KEY_W)
	_add_key(MOVE_BACK, KEY_S)
	_add_key(MOVE_LEFT, KEY_A)
	_add_key(MOVE_RIGHT, KEY_D)
	_add_mouse_button(FIRE, MOUSE_BUTTON_LEFT)
	_add_key(RELEASE_MOUSE, KEY_ESCAPE)
	_add_key(RESTART, KEY_R)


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
