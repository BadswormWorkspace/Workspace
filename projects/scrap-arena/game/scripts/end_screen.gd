class_name EndScreen
extends Control

## The screen at the end of a run, won or lost: a title, a line on how it
## ended, what the run came to, and a button to play again. It keeps working
## while the game is stopped. Enter, R and the design keys are handled by the
## arena, so the button takes no keyboard focus and Enter cannot press it twice.

signal restart_requested

const WON_COLOR := Color(0.55, 1.0, 0.65)
const LOST_COLOR := Color(1.0, 0.45, 0.4)
const HINT := "Enter or R to play again"

var won := false
var title: Label
var reason: Label
var summary: Label
var restart_button: Button
var hint: Label

var _column: VBoxContainer


func _init() -> void:
	name = "EndScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_column = VBoxContainer.new()
	var column := _column
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	title = _label(56)
	title.name = "Title"
	column.add_child(title)
	reason = _label(28)
	reason.name = "Reason"
	column.add_child(reason)
	summary = _label(20)
	summary.name = "Summary"
	summary.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	column.add_child(summary)
	restart_button = Button.new()
	restart_button.name = "PlayAgain"
	restart_button.text = "Play again"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.custom_minimum_size = Vector2(220.0, 48.0)
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_button.add_theme_font_size_override("font_size", 24)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	column.add_child(restart_button)
	hint = _label(18)
	hint.name = "Hint"
	hint.text = HINT
	hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.8))
	column.add_child(hint)


## Adds to the hint the keys that start again with another robot, such as
## "1 vehicle".
func show_design_keys(keys: PackedStringArray) -> void:
	hint.text = HINT if keys.is_empty() else "%s, or with a robot: %s" % [HINT, ", ".join(keys)]


## Shows the screen: the title in green for a win, red for a loss, the line on
## how it ended and the lines on what the run came to.
func show_result(run_won: bool, heading: String, how: String, lines: PackedStringArray) -> void:
	won = run_won
	var color := WON_COLOR if won else LOST_COLOR
	title.text = heading
	title.add_theme_color_override("font_color", color)
	reason.text = how
	reason.add_theme_color_override("font_color", color)
	show_lines(lines)
	visible = true


## Replaces the lines on what the run came to.
func show_lines(lines: PackedStringArray) -> void:
	summary.text = "\n".join(lines)
	summary.visible = not lines.is_empty()


## Asks something in place of the button to play again, until stop_asking.
func ask(question: Control) -> void:
	restart_button.visible = false
	hint.visible = false
	_column.add_child(question)


func stop_asking() -> void:
	restart_button.visible = true
	hint.visible = true


static func _label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
