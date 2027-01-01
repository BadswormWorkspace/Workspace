class_name CombatHud
extends Control

## The fight's HUD (docs/scrap-arena/combat-hud-handoff.md): the core as a bar
## with its number, what fires, how the robot goes and what it has collected, in
## a panel bottom left; the wave under the keys, top left. Every text stands on
## a dark backing, and its size and margins follow the window's height.

## The window height the sizes below are given at.
const BASE_HEIGHT := 900.0
const BACKING := Color(0.0, 0.0, 0.0, 0.6)
const CREAM := Color(1.0, 0.92, 0.7)
const BAR_HIT := Color(1.0, 0.35, 0.3)
## How long the bar stays red after the core loses health.
const FLASH_SECONDS := 0.25
const BAR_SIZE := Vector2(320.0, 20.0)
const HANDLING_NAMES := {
	ModuleType.Handling.FREE: "Free movement",
	ModuleType.Handling.TRACKS: "Tank steering",
	ModuleType.Handling.CAR: "Car steering",
}

var arena: Arena
## The line of keys, which the arena writes; set before the HUD enters the tree.
var keys: Label
## The wave and the enemies left, and in the M1 level what the dummy has.
var wave: Label
var panel: PanelContainer
var core_bar: ProgressBar
var core_number: Label
var state: Label
var salvage: Label

var _core_name: Label
var _column: VBoxContainer
var _core_row: HBoxContainer
var _panel_box := _backing_box()
var _keys_box := _backing_box()
var _wave_box := _backing_box()
var _bar_fill := StyleBoxFlat.new()
var _watched: PlayerRobot
var _health := 0.0
var _flash_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys.add_theme_stylebox_override("normal", _keys_box)
	keys.add_theme_color_override("font_color", Color.WHITE)
	wave = _label(CREAM)
	wave.name = "Wave"
	wave.add_theme_stylebox_override("normal", _wave_box)
	add_child(wave)

	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_box)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_column)
	_core_row = HBoxContainer.new()
	_core_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_core_row)
	_core_name = _label(Color.WHITE)
	_core_name.text = "CORE"
	_core_row.add_child(_core_name)
	core_bar = ProgressBar.new()
	core_bar.show_percentage = false
	core_bar.step = 0.0
	core_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var empty := StyleBoxFlat.new()
	empty.bg_color = BACKING
	empty.set_border_width_all(1)
	empty.border_color = Color(1.0, 1.0, 1.0, 0.7)
	_bar_fill.bg_color = CREAM
	core_bar.add_theme_stylebox_override("background", empty)
	core_bar.add_theme_stylebox_override("fill", _bar_fill)
	_core_row.add_child(core_bar)
	core_number = _label(Color.WHITE)
	_core_row.add_child(core_number)
	state = _label(CREAM)
	_column.add_child(state)
	salvage = _label(CREAM)
	_column.add_child(salvage)

	resized.connect(_fit_window)
	_fit_window()
	_refresh()


func _process(delta: float) -> void:
	_flash_left -= delta
	_refresh()


## Whether the bar is showing a hit on the core.
func is_flashing() -> bool:
	return _flash_left > 0.0


func _refresh() -> void:
	var player := arena.player
	wave.text = _wave_text()
	wave.visible = player != null and not wave.text.is_empty()
	panel.visible = player != null
	if player == null:
		return
	var health := player.core_health()
	if player != _watched:
		_watched = player
		_flash_left = 0.0
	elif health < _health:
		_flash_left = FLASH_SECONDS
	_health = health
	core_bar.max_value = player.core_max_health()
	core_bar.value = health
	_bar_fill.bg_color = BAR_HIT if is_flashing() else CREAM
	core_number.text = "%d / %d" % [ceili(health), roundi(player.core_max_health())]
	if arena.debug_hangar and not player.alive:
		state.text = "Core destroyed - press T for the editor"
	else:
		state.text = "Weapons %d · Mobility %d%% · %s" % [player.get_weapons().size(),
			roundi(player.get_mobility() * 100.0), HANDLING_NAMES[player.get_handling()]]
	salvage.visible = arena.enemies_on
	salvage.text = "Parts %d · Scrap %d" % [arena.inventory.module_count(), arena.inventory.scrap]


func _wave_text() -> String:
	var parts := PackedStringArray()
	if arena.enemies_on:
		var wave_name := "Final wave" if arena.is_final_wave() else "Wave %d" % arena.wave
		parts.append("%s · enemies %d/%d" % [wave_name, arena.get_enemies().size(), arena.enemies.size()])
	if arena.layout.has_dummy:
		if arena.dummy and arena.dummy.alive:
			parts.append("Dummy weapons %d" % arena.dummy.get_weapons().size())
		else:
			parts.append("Dummy destroyed, a new one is coming")
	return " · ".join(parts)


## Sizes and margins for the window as it is now.
func _fit_window() -> void:
	var scale_by := size.y / BASE_HEIGHT
	if scale_by <= 0.0:
		return
	var sizes := {keys: 16.0, wave: 18.0, _core_name: 18.0, core_number: 22.0, state: 18.0, salvage: 16.0}
	for label: Label in sizes:
		label.add_theme_font_size_override("font_size", roundi(sizes[label] * scale_by))
	for box: StyleBoxFlat in [_keys_box, _wave_box]:
		_pad(box, 8.0 * scale_by, 2.0 * scale_by)
	_pad(_panel_box, 12.0 * scale_by, 8.0 * scale_by)
	_column.add_theme_constant_override("separation", roundi(2.0 * scale_by))
	_core_row.add_theme_constant_override("separation", roundi(10.0 * scale_by))
	core_bar.custom_minimum_size = BAR_SIZE * scale_by
	keys.position = Vector2(16.0, 12.0) * scale_by
	keys.reset_size()
	wave.position = Vector2(16.0 * scale_by, keys.position.y + keys.get_combined_minimum_size().y + 4.0 * scale_by)
	wave.reset_size()
	panel.offset_left = 24.0 * scale_by
	panel.offset_right = panel.offset_left
	panel.offset_bottom = -24.0 * scale_by
	panel.offset_top = panel.offset_bottom


static func _pad(box: StyleBoxFlat, across: float, down: float) -> void:
	box.content_margin_left = across
	box.content_margin_right = across
	box.content_margin_top = down
	box.content_margin_bottom = down


static func _backing_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BACKING
	return box


static func _label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label
