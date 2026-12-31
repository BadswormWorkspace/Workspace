class_name TelegraphView
extends Node3D

## What an enemy shows while it telegraphs an attack: a line from each weapon
## that will fire to where it aims, or a glow growing at each muzzle. Both turn
## solid and wider once the aim is locked, the glow flashing. An enemy with no
## weapon left, about to charge, shows a line along the ground to its target,
## and its whole body pulses in its colour, then stays lit once locked: from
## close the line is hidden (docs/scrap-arena/disarmed-enemy-design.md).

## Opacity of a line as the telegraph begins and just before the lock.
const LINE_ALPHA_START := 0.25
const LINE_ALPHA_END := 0.6
const GLOW_RADIUS_START := 0.15
const GLOW_RADIUS_END := 0.7
const FLASH_SECONDS := 0.08
## The width of the line of a charge, and its height above the ground.
const RAM_LINE_WIDTH := 0.5
const RAM_LINE_LIFT := 0.1
## How much its colour covers the body before a charge, from 0 to 1.
const BODY_LIGHT := 0.6
## How long the body is lit, and then not, in each pulse, in seconds. A whole
## robot must flash less than three times a second.
const BODY_PULSE_SECONDS := 0.2

var enemy: EnemyRobot

var _material: StandardMaterial3D
var _marks: Array[MeshInstance3D] = []
var _ram_mark: MeshInstance3D
var _lit: Array[ModuleView] = []


func _init(owner_enemy: EnemyRobot) -> void:
	enemy = owner_enemy
	name = "Telegraph"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = enemy.enemy_type.color
	_material.emission_enabled = true
	_material.emission = enemy.enemy_type.color
	_material.emission_energy_multiplier = 3.0
	_material.no_depth_test = false
	_ram_mark = _new_mark(BoxMesh.new())
	visible = false


## How many marks are showing, for checks.
func shown_marks() -> int:
	return (_marks + [_ram_mark]).filter(func(mark: MeshInstance3D) -> bool: return mark.visible).size() if visible else 0


## How much of its colour covers the body now, from 0 to 1.
func body_light() -> float:
	if not enemy.is_warning_of_ram():
		return 0.0
	return BODY_LIGHT if enemy.is_locked() or int(enemy.telegraph_time / BODY_PULSE_SECONDS) % 2 == 0 else 0.0


func _exit_tree() -> void:
	_light_the_body(0.0)


func _process(_delta: float) -> void:
	_light_the_body(body_light())
	visible = enemy.is_telegraphing()
	if not visible:
		return
	_ram_mark.visible = enemy.is_warning_of_ram()
	if _ram_mark.visible:
		_show_the_charge()
		return
	var weapons := enemy.attack_weapons()
	while _marks.size() < weapons.size():
		var line := enemy.enemy_type.telegraph == EnemyType.Telegraph.LINE
		_marks.append(_new_mark(BoxMesh.new() if line else SphereMesh.new()))
	var progress := enemy.telegraph_progress()
	var locked := enemy.is_locked()
	var robot := enemy.get_global_transform_interpolated()
	var color := enemy.enemy_type.color
	for i in _marks.size():
		var mark := _marks[i]
		mark.visible = i < weapons.size()
		if not mark.visible:
			continue
		var weapon := weapons[i]
		var muzzle := robot * (weapon.pose() * weapon.muzzle_local())
		if enemy.enemy_type.telegraph == EnemyType.Telegraph.LINE:
			var to_aim := enemy.aim_point - muzzle
			var length := to_aim.length()
			if length < 0.01:
				mark.visible = false
				continue
			var width := enemy.enemy_type.line_width * (2.0 if locked else 1.0)
			var up := Vector3.UP if absf(to_aim.normalized().y) < 0.99 else Vector3.FORWARD
			mark.global_transform = Transform3D(Basis.looking_at(to_aim, up) * Basis.from_scale(Vector3(width, width, length)),
				muzzle + to_aim * 0.5)
			color.a = 1.0 if locked else lerpf(LINE_ALPHA_START, LINE_ALPHA_END, progress)
		else:
			var radius := lerpf(GLOW_RADIUS_START, GLOW_RADIUS_END, progress)
			mark.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * radius * 2.0), muzzle)
			var flash := int(enemy.telegraph_time / FLASH_SECONDS) % 2 == 0
			color.a = (1.0 if flash else 0.35) if locked else lerpf(0.5, 0.9, progress)
	_material.albedo_color = color


## The line of a charge, from under the enemy to its target, on the ground.
func _show_the_charge() -> void:
	for mark in _marks:
		mark.visible = false
	var locked := enemy.is_locked()
	var from := enemy.get_global_transform_interpolated().origin + Vector3.UP * RAM_LINE_LIFT
	var to := Vector3(enemy.aim_point.x, from.y, enemy.aim_point.z)
	var length := from.distance_to(to)
	if length < 0.01:
		_ram_mark.visible = false
		return
	var width := RAM_LINE_WIDTH * (2.0 if locked else 1.0)
	_ram_mark.global_transform = Transform3D(Basis.looking_at(to - from) * Basis.from_scale(Vector3(width, 0.02, length)),
		(from + to) * 0.5)
	var color := enemy.enemy_type.color
	color.a = 1.0 if locked else lerpf(LINE_ALPHA_START, LINE_ALPHA_END, enemy.telegraph_progress())
	_material.albedo_color = color


## Lights the modules still on the enemy, and puts out those knocked off it. A
## destroyed one has no mesh left.
func _light_the_body(strength: float) -> void:
	var lit: Array[ModuleView] = []
	if strength > 0.0:
		for module in enemy.get_modules():
			lit.append(module.view)
	for view in _lit:
		if view not in lit and is_instance_valid(view.mesh):
			view.light_up(enemy.enemy_type.color, 0.0)
	for view in lit:
		if view not in _lit:
			view.light_up(enemy.enemy_type.color, strength)
	_lit = lit


func _new_mark(mesh: Mesh) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = mesh
	mark.material_override = _material
	mark.top_level = true
	mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	return mark
