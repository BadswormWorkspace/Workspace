class_name UnlockPick
extends VBoxContainer

## Asks which one type of block to unlock after an enemy is killed at its core
## (docs/scrap-arena/salvage-rule-design.md): a card for each, with its picture,
## its name and what it is for, chosen with a click or the card's number. While
## it is there no other key of the game answers but the sound's and the one that
## frees the mouse, so the choice cannot be skipped by mistake.

signal chosen(id: StringName)

const COLUMNS := 4
const CARD := Vector2(270.0, 166.0)
const PICTURE := Vector2i(246, 76)
const MARGIN := 8.0

var choices: Array[StringName] = []
var title: Label
var buttons: Array[Button] = []


func _init(types: Array[StringName]) -> void:
	name = "UnlockPick"
	choices = types
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 10)
	title = _label("Choose one to unlock", 28)
	add_child(title)
	# Rows, each in the middle, so a short last one is not to the left.
	var row: HBoxContainer
	for i in types.size():
		if i % COLUMNS == 0:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 10)
			add_child(row)
		var card := _card(i, ModuleCatalog.get_type(types[i]))
		buttons.append(card)
		row.add_child(card)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventAction):
		return
	if event.is_action(InputActions.TOGGLE_SOUND) or event.is_action(InputActions.RELEASE_MOUSE):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	for i in InputActions.CHOOSE_DESIGN.size():
		if event.is_action(InputActions.CHOOSE_DESIGN[i]):
			choose(i)
			return
	var key := event as InputEventKey
	if key and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9:
		choose(key.physical_keycode - KEY_1)


## Chooses a card by its place, from 0; one that is not there does nothing.
func choose(index: int) -> void:
	if index >= 0 and index < choices.size():
		chosen.emit(choices[index])


func _card(index: int, type: ModuleType) -> Button:
	var card := Button.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(choose.bind(index))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	column.add_child(ModulePicture.new(type, PICTURE))
	column.add_child(_label("%d  %s" % [index + 1, type.display_name], 18))
	var purpose := _label(type.purpose, 14)
	purpose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	purpose.custom_minimum_size.x = CARD.x - MARGIN * 2.0
	purpose.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	column.add_child(purpose)
	return card


static func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
