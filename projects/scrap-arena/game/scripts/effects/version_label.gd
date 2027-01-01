class_name VersionLabel
extends CanvasLayer

## A line at the top right, under the sound button, that says which version of
## some sounds is on (ImpactSounds, DriveSounds). It grows with the window as
## the button does, and is left out where the button is.

const SoundMute := preload("res://scripts/sound_mute.gd")
## Pixels between one line and the next, and under the button, at full size.
const GAP := 10.0

var _line: int
var _label := Label.new()


## line is 0 for the first under the button, 1 for the one below it.
func _init(line := 0) -> void:
	_line = line
	_label.name = "Version"
	_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)


func _ready() -> void:
	visible = SoundMute.shows_indicator(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	get_viewport().size_changed.connect(_fit)
	_fit()


func show_text(text: String) -> void:
	_label.text = text


func _fit() -> void:
	var scale_by := maxf(1.0, get_viewport().get_visible_rect().size.y / SoundMute.FULL_SIZE_HEIGHT)
	var margin := roundf(SoundMute.MARGIN * scale_by)
	_label.add_theme_font_size_override("font_size", roundi(SoundMute.FONT_SIZE * scale_by))
	_label.offset_left = -margin
	_label.offset_right = -margin
	# A line of text takes about one and a half times its font's size.
	var line_height := SoundMute.FONT_SIZE * 1.5 + GAP
	_label.offset_top = margin + roundf((SoundMute.HEIGHT + GAP + _line * line_height) * scale_by)
