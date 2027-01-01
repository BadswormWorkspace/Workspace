class_name AimedEnemy
extends Control

## What the screen shows of the enemy the player aims at: a ring over its core,
## seen through the hull, and a line with how much of the core is left. The
## aimed enemy is the living one the crosshair's ray meets first, and stays so
## for HOLD_SECONDS after the crosshair leaves it, or until another takes its
## place; behind a building it is not shown
## (docs/scrap-arena/enemy-core-readout-design.md).

const HOLD_SECONDS := 2.0
## How long the ring is filled in after the core loses health.
const FILL_SECONDS := 0.1
## The ring is as wide as a core cube looks from there, but no less than this
## at 720 lines, in pixels.
const LEAST_WIDTH := 10.0
const COLOR := Color(1.0, 1.0, 1.0, 0.95)
const EDGE_COLOR := Color(0.0, 0.0, 0.0, 0.8)
const LINE_TOP := 100.0
## Where the line goes while the leader's is above it.
const LINE_TOP_UNDER_LEADER := 138.0

var arena: Arena
## The aimed enemy, shown or not; null when there is none.
var enemy: EnemyRobot
var line: Label
## The word under the ring.
var core_name: Label

var _shown := false
var _hold_left := 0.0
var _fill_left := 0.0
var _core_health := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	line = Arena._centred_label(20, Color.WHITE)
	line.name = "AimedEnemyLabel"
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	line.visible = false
	add_child(line)
	core_name = PreyMark.mark_name("CORE")
	add_child(core_name)
	resized.connect(_fit_window)
	_fit_window()


## An enemy's name, core and weapons, as the leader's line has them too.
static func text_of(robot: EnemyRobot) -> String:
	return "%s   |   Core %d/%d   |   Weapons %d" % [String(robot.enemy_type.display_name).to_upper(),
		ceili(robot.core_health()), roundi(robot.core_max_health()), robot.get_weapons().size()]


func _physics_process(delta: float) -> void:
	_fill_left -= delta
	_hold_left -= delta
	var fighting := arena.phase == Arena.Phase.FIGHT and arena.player != null and arena.player.alive
	var met := _enemy_under_crosshair() if fighting else null
	if met:
		if met != enemy:
			_core_health = met.core_health()
			_fill_left = 0.0
		enemy = met
		_hold_left = HOLD_SECONDS
	elif not fighting or _hold_left <= 0.0 or not is_instance_valid(enemy) or not enemy.alive:
		enemy = null
	_shown = enemy != null and (met != null or not _behind_a_building())
	if enemy:
		var health := enemy.core_health()
		if health < _core_health:
			_fill_left = FILL_SECONDS
		_core_health = health


func _process(_delta: float) -> void:
	var living := _living()
	line.visible = living and enemy != arena.leader
	if line.visible:
		line.text = text_of(enemy)
		line.offset_top = LINE_TOP_UNDER_LEADER if arena.is_leader_shown() else LINE_TOP
		line.add_theme_color_override("font_color", enemy.enemy_type.color)
	var mark := get_rect_of_mark()
	core_name.visible = mark.has_area()
	if core_name.visible:
		core_name.position = PreyMark.beside(mark, core_name.size, false, arena.crosshair_at(), size.y / CombatHud.BASE_HEIGHT)
	queue_redraw()


func _fit_window() -> void:
	if size.y > 0.0:
		PreyMark.fit_name(core_name, size.y / CombatHud.BASE_HEIGHT)


## The aimed enemy while the screen shows it, or null.
func shown_enemy() -> EnemyRobot:
	return enemy if _living() else null


## What the ring takes of the screen; no area when there is none.
func get_rect_of_mark() -> Rect2:
	var mark := get_mark()
	return Rect2() if mark.is_empty() else Rect2(mark["position"], Vector2.ZERO).grow(mark["width"] * 0.5)


## The ring to draw, as {position, width, filled} on the screen; empty when
## there is none.
func get_mark() -> Dictionary:
	if not _living():
		return {}
	var camera := arena.camera_rig.camera
	var core := enemy.get_global_transform_interpolated() * enemy.to_local(enemy.get_core_global())
	if camera.is_position_behind(core):
		return {}
	var at := camera.unproject_position(core)
	var across := camera.unproject_position(core + camera.global_basis.x.normalized() * RobotModule.CELL_SIZE)
	return {"position": at, "width": maxf(at.distance_to(across), LEAST_WIDTH * size.y / 720.0), "filled": _fill_left > 0.0}


func _draw() -> void:
	var mark := get_mark()
	if mark.is_empty():
		return
	var at: Vector2 = mark["position"]
	var radius: float = mark["width"] * 0.5
	var stroke := 2.0 * size.y / 720.0
	if mark["filled"]:
		draw_circle(at, radius, COLOR)
	draw_arc(at, radius, 0.0, TAU, 32, EDGE_COLOR, stroke * 2.0, true)
	draw_arc(at, radius, 0.0, TAU, 32, COLOR, stroke, true)


func _living() -> bool:
	return _shown and is_instance_valid(enemy) and enemy.alive


func _enemy_under_crosshair() -> EnemyRobot:
	var met := arena.camera_rig.get_aim_hit([arena.player.get_rid()]).get("collider") as EnemyRobot
	return met if met and met.alive else null


## Whether a structure stands between the camera and its core.
func _behind_a_building() -> bool:
	var query := PhysicsRayQueryParameters3D.create(arena.camera_rig.camera.global_position, enemy.get_core_global(), Layers.WORLD)
	return not get_viewport().world_3d.direct_space_state.intersect_ray(query).is_empty()
