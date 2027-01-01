class_name WavePanel
extends PanelContainer

## What the player got from a wave, once it is cleared and until the workshop
## opens (docs/scrap-arena/first-prey-design.md): the parts to use, the ones only
## unlocked, the scrap and how many parts are left to choose. It adds up every
## pickup of the wave, and follows those made while it is shown.

const TITLE_SIZE := 26.0
const ROW_SIZE := 18.0
const TOP := 130.0
## How wide a row's list of parts gets before it goes on a second line.
const LIST_WIDTH := 520.0
const NOT_TAKEN := "Break what holds a part to use it now"
const LEFT_BEHIND := "Parts are still on the floor. Press Enter again to leave them."

var arena: Arena
var title: Label
## The rows, as {name: [name label, value label]}.
var rows := {}
var note: Label
var keys: Label

## How many of each type were collected in the wave, by id, in order.
var _parts := {}
var _unlocked: Array[StringName] = []
var _scrap := 0
var _warned := false
var _column := VBoxContainer.new()
var _grid := GridContainer.new()
var _box := CombatHud._backing_box()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _box)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_column)
	title = CombatHud._label(SalvageMarker.MODULE_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	_grid.columns = 2
	_column.add_child(_grid)
	for row: String in ["PARTS TO USE", "UNLOCKED", "SCRAP"]:
		var head := CombatHud._label(CombatHud.CREAM)
		head.text = row
		head.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var value := CombatHud._label(Color.WHITE)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_grid.add_child(head)
		_grid.add_child(value)
		rows[row] = [head, value]
	note = CombatHud._label(Color.WHITE)
	_column.add_child(note)
	keys = CombatHud._label(Color.WHITE)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_column.add_child(keys)
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()


## Starts the count of a new wave.
func start_wave() -> void:
	_parts.clear()
	_unlocked.clear()
	_scrap = 0
	_warned = false
	visible = false


func add_part(id: StringName) -> void:
	_parts[id] = _parts.get(id, 0) + 1


func add_scrap(amount: int) -> void:
	_scrap += amount


func add_unlocked(id: StringName) -> void:
	_unlocked.append(id)


## Whether the workshop may open: with salvage left on the ground the first
## press only says so.
func may_leave() -> bool:
	if arena.salvage.is_empty() or _warned:
		return true
	_warned = true
	return false


func _process(_delta: float) -> void:
	# What comes off after the floor was clear is warned of again.
	if arena.salvage.is_empty():
		_warned = false
	if visible:
		refresh()


func refresh() -> void:
	title.text = "WAVE %d CLEARED" % arena.wave
	var names := PackedStringArray()
	for id: StringName in _parts:
		names.append(ModuleCatalog.get_type(id).display_name + (" x%d" % _parts[id] if _parts[id] > 1 else ""))
	var all_unlocked := not _parts.is_empty() and _parts.keys().all(Unlocks.has)
	rows["PARTS TO USE"][0].text = "PARTS TO USE (also unlocked)" if all_unlocked else "PARTS TO USE"
	_show_row("PARTS TO USE", " · ".join(names) if not names.is_empty() else "none")
	_show_row("UNLOCKED", " · ".join(_unlocked.filter(func(id: StringName) -> bool: return not _parts.has(id)).map(
		func(id: StringName) -> String: return ModuleCatalog.get_type(id).display_name)))
	_show_row("SCRAP", str(_scrap))
	var notes := PackedStringArray()
	var picks := arena.picks_left()
	if picks > 0:
		notes.append("%d more part%s to unlock: choose %s in the workshop" % [picks, "" if picks == 1 else "s", "it" if picks == 1 else "them"])
	if not Unlocks.part_taken:
		notes.append(NOT_TAKEN)
	if not arena.salvage.is_empty():
		notes.append(LEFT_BEHIND if _warned else "Drive to the ◆ to take what is on the floor")
	note.text = "\n".join(notes)
	note.visible = not notes.is_empty()
	keys.text = "Enter: workshop"
	# A panel grows by itself and never shrinks.
	if size != get_combined_minimum_size():
		reset_size()


func _show_row(row: String, text: String) -> void:
	for label: Label in rows[row]:
		label.visible = not text.is_empty()
	rows[row][1].text = text


func _fit_window() -> void:
	var scale_by := get_viewport_rect().size.y / CombatHud.BASE_HEIGHT
	if scale_by <= 0.0:
		return
	title.add_theme_font_size_override("font_size", roundi(TITLE_SIZE * scale_by))
	for label: Label in rows.values().reduce(func(all: Array, row: Array) -> Array: return all + row, [note, keys]):
		label.add_theme_font_size_override("font_size", roundi(ROW_SIZE * scale_by))
	for row: Array in rows.values():
		row[1].custom_minimum_size.x = LIST_WIDTH * scale_by
	_grid.add_theme_constant_override("h_separation", roundi(20.0 * scale_by))
	_column.add_theme_constant_override("separation", roundi(6.0 * scale_by))
	CombatHud._pad(_box, 18.0 * scale_by, 10.0 * scale_by)
	offset_top = TOP * scale_by
	reset_size()
