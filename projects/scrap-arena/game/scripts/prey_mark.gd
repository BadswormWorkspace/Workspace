class_name PreyMark
extends Control

## Shows the first prey (docs/scrap-arena/first-prey-design.md): brackets around
## the neck of the enemy aimed at, the joint that holds its turret, with its
## name, and a line on what breaking it gives. Only until a part has been taken
## off an enemy, ever (Unlocks.part_taken), and never on a leader.

## The least the brackets are wide and tall once closed, at 900 lines.
const LEAST_SIZE := 24.0
## They close by a quarter once the neck loses health.
const OPEN := 4.0 / 3.0
## The room between the brackets and the ring on the core, and round the
## crosshair, at 900 lines.
const GAP := 3.0
const CROSSHAIR := 18.0
const TEXT := "Break the neck: the cannon comes off whole"
const NAME_SIZE := 18.0
const LINE_SIZE := 22.0
## How far above the bottom of the screen the line is.
const LINE_BOTTOM := 175.0

var arena: Arena
var line: Label
var title: Label

var _box := CombatHud._backing_box()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title = mark_name("NECK")
	add_child(title)
	line = CombatHud._label(Color.WHITE)
	line.name = "NeckLine"
	line.text = TEXT
	line.visible = false
	line.add_theme_stylebox_override("normal", _box)
	add_child(line)
	resized.connect(_fit_window)
	_fit_window()


## The word beside a mark of the HUD, outlined to read on any background.
static func mark_name(text: String) -> Label:
	var label := CombatHud._label(Color.WHITE)
	label.text = text
	label.visible = false
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	return label


static func fit_name(label: Label, scale_by: float) -> void:
	label.add_theme_font_size_override("font_size", roundi(NAME_SIZE * scale_by))
	label.add_theme_constant_override("outline_size", roundi(6.0 * scale_by))
	label.reset_size()


## The neck to mark: a joint of the aimed enemy that still holds something that
## works. Null when there is none to show.
func get_neck() -> RobotModule:
	var enemy := arena.aimed_enemy.shown_enemy()
	if enemy == null or Unlocks.part_taken or enemy.enemy_type.leader:
		return null
	for joint in enemy.get_joints():
		if not _held_by(enemy, joint).is_empty():
			return joint
	return null


## The brackets to draw, as {rect, hurt} on the screen; empty when there are none.
func get_mark() -> Dictionary:
	var neck := get_neck()
	if neck == null:
		return {}
	var camera := arena.camera_rig.camera
	var at := arena.aimed_enemy.shown_enemy().get_global_transform_interpolated() * neck.pose()
	var low := Vector3.INF
	var high := -Vector3.INF
	for cell in neck.footprint:
		low = low.min(RobotModule.cell_center(cell))
		high = high.max(RobotModule.cell_center(cell))
	var box := AABB(low, high - low).grow(RobotModule.CELL_SIZE * 0.5)
	var rect := Rect2()
	for i in 8:
		var corner := at * box.get_endpoint(i)
		if camera.is_position_behind(corner):
			return {}
		var point := camera.unproject_position(corner)
		rect = Rect2(point, Vector2.ZERO) if i == 0 else rect.expand(point)
	var scale_by := size.y / CombatHud.BASE_HEIGHT
	var hurt := is_hurt(neck)
	var wanted := rect.size.max(Vector2.ONE * LEAST_SIZE * scale_by) * (1.0 if hurt else OPEN)
	rect = Rect2(rect.get_center() - wanted * 0.5, wanted)
	# From afar the ring on the core would be inside them: they stay above it.
	var core := arena.aimed_enemy.get_rect_of_mark()
	var bottom := core.position.y - GAP * scale_by
	if core.has_area() and rect.end.y > bottom and rect.position.x < core.end.x and rect.end.x > core.position.x:
		rect.position.y = bottom - rect.size.y
	return {"rect": rect, "hurt": hurt}


static func is_hurt(neck: RobotModule) -> bool:
	return neck.cubes.size() < neck.footprint.size() or neck.cubes.any(func(cube: RobotModule.Cube) -> bool:
		return cube.health < neck.max_cube_health())


## Where a word goes beside a mark: centred over its top or under its bottom,
## and off the crosshair.
static func beside(mark: Rect2, word: Vector2, above: bool, crosshair: Vector2, scale_by: float) -> Vector2:
	var at := Vector2(mark.get_center().x - word.x * 0.5, mark.position.y - word.y if above else mark.end.y)
	var keep_off := Rect2(crosshair, Vector2.ZERO).grow(CROSSHAIR * scale_by)
	if keep_off.intersects(Rect2(at, word)):
		at.y = keep_off.position.y - word.y if above else keep_off.end.y
	return at


func _process(_delta: float) -> void:
	var mark := get_mark()
	title.visible = not mark.is_empty()
	if title.visible:
		title.position = beside(mark["rect"], title.size, true, arena.crosshair_at(), size.y / CombatHud.BASE_HEIGHT)
	line.visible = title.visible and _may_say()
	queue_redraw()


## One line at a time: a message, and the warning of a shot, come first.
func _may_say() -> bool:
	var enemy := arena.aimed_enemy.shown_enemy()
	return not arena.is_saying() \
		and _held_by(enemy, get_neck()).any(func(module: RobotModule) -> bool: return module.type.is_weapon()) \
		and not arena.get_enemies().any(func(other: EnemyRobot) -> bool: return other.is_telegraphing())


static func _held_by(enemy: EnemyRobot, joint: RobotModule) -> Array[RobotModule]:
	var held: Array[RobotModule] = []
	for module in enemy.get_modules():
		if module.mount == joint and module.works():
			held.append(module)
	return held


func _draw() -> void:
	var mark := get_mark()
	if mark.is_empty():
		return
	var rect: Rect2 = mark["rect"]
	var stroke := 2.0 * size.y / 720.0
	var arm := minf(rect.size.x, rect.size.y) * 0.3
	for pass_color: Color in [AimedEnemy.EDGE_COLOR, AimedEnemy.COLOR]:
		var width := stroke * 2.0 if pass_color == AimedEnemy.EDGE_COLOR else stroke
		for x: float in [0.0, 1.0]:
			for y: float in [0.0, 1.0]:
				var corner := rect.position + rect.size * Vector2(x, y)
				var inwards := Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y) * arm
				draw_polyline([corner + Vector2(inwards.x, 0.0), corner, corner + Vector2(0.0, inwards.y)], pass_color, width)


func _fit_window() -> void:
	var scale_by := size.y / CombatHud.BASE_HEIGHT
	if scale_by <= 0.0:
		return
	fit_name(title, scale_by)
	line.add_theme_font_size_override("font_size", roundi(LINE_SIZE * scale_by))
	CombatHud._pad(_box, 10.0 * scale_by, 3.0 * scale_by)
	line.reset_size()
	line.position = Vector2((size.x - line.size.x) * 0.5, size.y - LINE_BOTTOM * scale_by - line.size.y)
