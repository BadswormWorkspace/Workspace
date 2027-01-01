class_name Workshop
extends Node3D

## The workshop between waves, with no enemies: the robot stands whole again,
## repaired, with the modules it lost still missing, and the player edits it.
## Point at a face of the robot to see where the selected module would go: a
## green ghost where it fits, a red one where it does not. Left click mounts
## it, from the inventory; right click takes the module pointed at off, back
## into the inventory. Only positions linked to the core are allowed (see
## DesignRules). U upgrades the module pointed at with scrap, X turns the
## selected inventory module into scrap. Enter ends the workshop.
##
## A wheel the robot lost since the run began stands see-through in its place:
## U buys the one pointed at back with scrap (DesignRules.lost_wheels and
## wheel_price). A module can still be mounted on what lies behind it.
##
## Controls: Q and E choose the module, F turns it, A and D turn the camera
## round the robot, W and S raise and lower it, the mouse wheel zooms.
##
## The panel carries the stats of the design (see DesignStats), as "now" and,
## while a module that fits is shown, "now → with it".
##
## In sandbox mode, the debug hangar's editor, the catalogue of the hangar
## replaces the inventory and nothing is used up: mounting takes nothing and
## taking off adds nothing, U takes the module pointed at through its levels
## for free, X does nothing, and the parts of a base cannot be mounted or
## taken off (see DesignRules). Markers on the model show the centre of mass
## and the arc of each weapon (see EditorMarkers).

signal finished(design: RobotDesign)
## The design was edited: a module was mounted or taken off, or one changed
## level. Not emitted for an edit that was refused.
signal design_changed(design: RobotDesign)

## The directions F turns a module through, starting with forward.
const FACINGS: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)]
const FACING_NAMES: Array[String] = ["forward", "left", "back", "right"]
const ORBIT_SPEED := 1.6
const ZOOM_STEP := 0.8
## How far inside a face the pointed cell is looked up, in metres.
const FACE_PROBE := 0.1
const GHOST_OK := Color(0.3, 1.0, 0.45, 0.45)
const GHOST_REFUSED := Color(1.0, 0.25, 0.2, 0.45)
## A lost wheel, neither of the ghost's colours.
const OFFER_COLOR := Color(0.75, 0.78, 0.82, 0.4)
## Said before the player points at anything: without a wheel it cannot drive.
const NO_WHEELS := "No wheels: point at a see-through wheel, U buys it back"
## How many rows of the catalogue the sandbox panel shows at once.
const CATALOGUE_ROWS := 9
const SANDBOX_TITLE := "DEBUG HANGAR: T drives it, Enter leaves."
## The stats the panel shows: the key of DesignStats.of, the name, the unit
## and the decimals shown. The centre of mass moves by centimetres with a
## module, so its height has two.
const STATS: Array[Array] = [
	["mass", "Mass", "kg", 1],
	["top_speed", "Top speed", "m/s", 1],
	["acceleration", "Acceleration", "m/s²", 1],
	["com_height", "Centre of mass height", "m", 2],
	["firepower", "Firepower", "dmg/s", 1],
]

var design: RobotDesign
## What the player holds. In sandbox mode it is not used.
var inventory: Inventory
## True in the debug hangar: see the header. Set before the workshop is ready.
var sandbox := false
## Where the robot stands, facing -Z of this transform.
var place: Transform3D
## Shown on the panel: the wave the workshop leads to, and who leads it when
## it is the final wave.
var next_wave := 2
var next_leader := ""
## The design the run began with; without one, no lost wheel is offered. Set
## before the workshop is ready.
var started_with: RobotDesign

var preview: RobotBody
var camera: Camera3D
## The markers on the model, in sandbox mode only.
var markers: EditorMarkers
## Index into mountable_entries() of the module to mount.
var selected := 0
var facing_index := 0
## The module entry the ghost shows, or empty.
var candidate := {}
## Why the candidate cannot go there, or DesignRules.OK.
var candidate_reason := ""
## Index in design.modules of the module pointed at, or -1.
var hovered := -1
## The lost wheels that can be bought back, as design entries, and the index of
## the one pointed at, or -1.
var offers: Array[Dictionary] = []
var offered := -1
## The types taken since the last workshop that the player never had.
var new_types: Array[StringName] = []
## What the last action did, for the panel.
var last_message := ""

var _yaw := deg_to_rad(35.0)
var _pitch := deg_to_rad(-25.0)
var _distance := 9.0
var _ghost: MultiMeshInstance3D
var _ghost_material: StandardMaterial3D
var _panel: Label
## A see-through wheel for each of offers.
var _offer_bodies: Array[StaticBody3D] = []
var _offer_material: StandardMaterial3D
var _mouse := Vector2(-1.0, -1.0)
var _pointing := false
var _beside := Vector3i.ZERO
var _normal := Vector3i.ZERO
## The catalogue of the sandbox, which does not change.
var _catalogue: Array[Dictionary] = []
## The stats of the design, and of the design with the candidate when that fits.
var _stats_now := {}
var _stats_with := {}
## The candidate that _stats_with was worked out for.
var _stats_for := {}


func _init(robot_design: RobotDesign, held: Inventory, at: Transform3D) -> void:
	design = robot_design
	inventory = held
	place = at
	name = "Workshop"


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "WorkshopCamera"
	camera.fov = 60.0
	add_child(camera)
	camera.current = true
	_ghost_material = StandardMaterial3D.new()
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.albedo_color = GHOST_OK
	_offer_material = _ghost_material.duplicate()
	_offer_material.albedo_color = OFFER_COLOR
	var box := BoxMesh.new()
	box.size = Vector3.ONE * RobotModule.CELL_SIZE * 0.96
	box.material = _ghost_material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	_ghost = MultiMeshInstance3D.new()
	_ghost.name = "Ghost"
	_ghost.multimesh = multimesh
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)
	var hud := CanvasLayer.new()
	hud.name = "WorkshopHUD"
	add_child(hud)
	_panel = Label.new()
	_panel.position = Vector2(16.0, 12.0)
	_panel.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	_panel.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_panel.add_theme_constant_override("outline_size", 4)
	var backing := CombatHud._backing_box()
	CombatHud._pad(backing, 8.0, 4.0)
	_panel.add_theme_stylebox_override("normal", backing)
	hud.add_child(_panel)
	if sandbox:
		markers = EditorMarkers.new()
		add_child(markers)
		design_changed.connect(_show_markers)
	_select_a_new_part()
	_rebuild()
	_show_markers()
	_update_panel()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var turn := Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT)
	var tilt := Input.get_axis(InputActions.MOVE_BACK, InputActions.MOVE_FORWARD)
	_yaw = wrapf(_yaw - turn * ORBIT_SPEED * delta, -PI, PI)
	_pitch = clampf(_pitch - tilt * ORBIT_SPEED * delta, deg_to_rad(-80.0), deg_to_rad(10.0))
	_place_camera()
	if _mouse.x >= 0.0:
		hover_screen(_mouse)
	_update_panel()


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_mouse = motion.position
		return
	var button := event as InputEventMouseButton
	if button and button.pressed:
		_mouse = button.position
		hover_screen(_mouse)
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				place_selected()
			MOUSE_BUTTON_RIGHT:
				remove_hovered()
			MOUSE_BUTTON_WHEEL_UP:
				_distance = maxf(_distance - ZOOM_STEP, 4.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_distance = minf(_distance + ZOOM_STEP, 20.0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(InputActions.NEXT_PART):
		choose(selected + 1)
	elif event.is_action_pressed(InputActions.PREVIOUS_PART):
		choose(selected - 1)
	elif event.is_action_pressed(InputActions.TURN_PART):
		turn()
	elif event.is_action_pressed(InputActions.UPGRADE):
		upgrade_hovered()
	elif event.is_action_pressed(InputActions.SCRAP):
		scrap_selected()
	elif event.is_action_pressed(InputActions.CONTINUE):
		finish()
	else:
		return
	get_viewport().set_input_as_handled()


## What can be mounted: the inventory's modules, or in sandbox mode the
## catalogue of the hangar.
func mountable_entries() -> Array[Dictionary]:
	if not sandbox:
		return inventory.entries()
	if _catalogue.is_empty():
		_catalogue = DebugHangarCatalog.entries()
	return _catalogue


## The entry selected, or empty when there is nothing to mount.
func selected_entry() -> Dictionary:
	var entries := mountable_entries()
	if entries.is_empty():
		return {}
	selected = clampi(selected, 0, entries.size() - 1)
	return entries[selected]


func choose(index: int) -> void:
	var count := mountable_entries().size()
	selected = wrapi(index, 0, count) if count > 0 else 0
	_refresh_candidate()


## Selects the entry of a type and level; false when there is none.
func select(type_id: StringName, level := 1) -> bool:
	var entries := mountable_entries()
	for i in entries.size():
		if entries[i]["type"] == type_id and entries[i]["level"] == level:
			choose(i)
			return true
	return false


func turn() -> void:
	facing_index = (facing_index + 1) % FACINGS.size()
	_refresh_candidate()


## Points at what lies under a screen position.
func hover_screen(point: Vector2) -> void:
	var origin := camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(point) * 100.0, Layers.PLAYER)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	var offer := _offer_bodies.find(hit.get("collider") as StaticBody3D)
	if offer >= 0:
		query.exclude = _offer_bodies.map(func(body: StaticBody3D) -> RID: return body.get_rid())
		hit = space.intersect_ray(query)
	_point_at_robot(hit)
	if offer >= 0:
		hover_offer(offer)


## Points at what a ray hit of the robot, or at nothing.
func _point_at_robot(hit: Dictionary) -> void:
	if hit.is_empty() or hit["collider"] != preview:
		_point_at_nothing()
		return
	var local_normal := preview.global_basis.inverse() * (hit["normal"] as Vector3)
	var axis := Vector3i.ZERO
	var biggest := local_normal.abs().max_axis_index()
	axis[biggest] = 1 if local_normal[biggest] > 0.0 else -1
	var inside := RobotModule.cell_at(preview.to_local(hit["position"]) - Vector3(axis) * FACE_PROBE)
	hover_face(inside, axis)


## Points at the face of a robot cell that looks along a direction, as the
## mouse would.
func hover_face(cell: Vector3i, normal: Vector3i) -> void:
	_pointing = true
	offered = -1
	_beside = cell + normal
	_normal = normal
	hovered = DesignRules.index_at(design, cell)
	_refresh_candidate()


## Points at a lost wheel. The module behind it is not pointed at, but the
## ghost stays on it.
func hover_offer(index: int) -> void:
	offered = index
	hovered = -1


## Mounts the selected module where the ghost shows it. Returns DesignRules.OK
## or why it was refused.
func place_selected() -> String:
	if candidate.is_empty():
		last_message = "Point at the robot to mount a module" if _pointing or not selected_entry().is_empty() else "No modules in the inventory"
		return last_message
	if candidate_reason != DesignRules.OK:
		last_message = "Cannot mount it here: %s" % candidate_reason
		return candidate_reason
	if not sandbox:
		inventory.take(candidate["type"], candidate["level"])
	design.modules.append(candidate)
	last_message = "Mounted %s" % _label(candidate)
	_rebuild()
	design_changed.emit(design)
	return DesignRules.OK


## Takes the module pointed at off, into the inventory. Returns DesignRules.OK
## or why it was refused.
func remove_hovered() -> String:
	if hovered < 0:
		last_message = "Point at a module to take it off"
		return last_message
	var reason := DesignRules.check_remove(design, hovered, sandbox)
	if reason != DesignRules.OK:
		last_message = "Cannot take it off: %s" % reason
		return reason
	var entry: Dictionary = design.modules[hovered]
	design.modules.remove_at(hovered)
	if not sandbox:
		inventory.add(entry["type"], entry.get("level", 1))
	last_message = "Took off %s" % _label(entry)
	hovered = -1
	_rebuild()
	design_changed.emit(design)
	return DesignRules.OK


## Buys back the lost wheel pointed at. Returns DesignRules.OK or why it was
## refused.
func buy_offered() -> String:
	var price := DesignRules.wheel_price(design, inventory)
	if inventory.scrap < price:
		last_message = "A wheel needs %d scrap, you have %d" % [price, inventory.scrap]
		return last_message
	inventory.scrap -= price
	design.modules.append(offers[offered])
	last_message = "Bought back %s for %d scrap" % [_label(offers[offered]), price]
	offered = -1
	_rebuild()
	design_changed.emit(design)
	return DesignRules.OK


## Raises the level of the module pointed at, paying scrap, or buys back the
## lost wheel pointed at. In sandbox mode it
## takes the level to the next, from the highest back to the first, for free.
## Returns DesignRules.OK or why it was refused.
func upgrade_hovered() -> String:
	if offered >= 0:
		return buy_offered()
	if hovered < 0:
		last_message = "Point at a module to upgrade it" if not sandbox else "Point at a module to change its level"
		return last_message
	var entry: Dictionary = design.modules[hovered]
	var level: int = entry.get("level", 1)
	if sandbox:
		entry["level"] = _next_level(level)
		last_message = "Level set: %s" % _label(entry)
		_rebuild()
		design_changed.emit(design)
		return DesignRules.OK
	var cost := DesignRules.upgrade_cost(level)
	if cost < 0:
		last_message = "%s is at the highest level" % _label(entry)
		return last_message
	if inventory.scrap < cost:
		last_message = "Upgrading %s needs %d scrap, you have %d" % [_label(entry), cost, inventory.scrap]
		return last_message
	inventory.scrap -= cost
	entry["level"] = level + 1
	last_message = "Upgraded to %s" % _label(entry)
	_rebuild()
	design_changed.emit(design)
	return DesignRules.OK


## Turns the selected inventory module into scrap. Returns the scrap gained;
## in sandbox mode, where nothing is scrap, it does nothing.
func scrap_selected() -> int:
	if sandbox:
		return 0
	var entry := selected_entry()
	if entry.is_empty():
		last_message = "No modules to scrap"
		return 0
	var gained := inventory.scrap_module(entry["type"], entry["level"])
	last_message = "Scrapped %s for %d scrap" % [_label(entry), gained]
	# A wheel scrapped is lost too.
	_show_offers()
	choose(selected)
	return gained


func finish() -> void:
	finished.emit(design)


## Builds the robot shown, whole, from the design, and points at it again.
func _rebuild() -> void:
	if preview:
		preview.free()
	preview = RobotBody.new()
	preview.name = "WorkshopRobot"
	preview.design = design
	preview.collision_layer = Layers.PLAYER
	preview.collision_mask = 0
	preview.transform = place
	add_child(preview)
	if not sandbox:
		_stand_on_its_wheels()
		_show_offers()
	_place_camera()
	if _pointing and hovered >= design.modules.size():
		hovered = -1
	_stats_now = DesignStats.of(design)
	_stats_for = {}
	_refresh_candidate()


## Stands the model as the robot stands in a fight: leaning to the corners it
## has no wheel at, or lying on the ground when nothing carries it. The whole
## model leans, so that what is pointed at is what is seen; the wheels are
## drawn upright.
func _stand_on_its_wheels() -> void:
	if preview.get_modules().is_empty():
		return
	if not RobotBody.locomotion_of(preview.get_modules())["has_locomotion"]:
		preview.transform = place.translated_local(Vector3.DOWN * preview.get_bounds().position.y)
		return
	var lean := WheelMotion.lean_transform(WheelMotion.lean_of(preview))
	preview.transform = place * lean
	for wheel in WheelMotion.wheels_of(preview):
		wheel.view.lean = lean.affine_inverse()
		wheel.view.place()


## Stands a see-through wheel on the ground at the place of each lost one.
func _show_offers() -> void:
	for body in _offer_bodies:
		body.free()
	_offer_bodies.clear()
	offered = -1
	offers.clear()
	if started_with:
		offers = DesignRules.lost_wheels(design, started_with, inventory)
	for entry in offers:
		var body := StaticBody3D.new()
		body.name = "LostWheel"
		body.collision_layer = Layers.PLAYER
		body.collision_mask = 0
		body.transform = place
		add_child(body)
		var wheel := RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"], entry["facing"])
		wheel.view = ModuleView.new(wheel, body, RobotBody.model_pieces(wheel.type))
		wheel.view.mesh.material_override = _offer_material
		wheel.view.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_offer_bodies.append(body)


func _point_at_nothing() -> void:
	_pointing = false
	offered = -1
	hovered = -1
	_refresh_candidate()


## The module the ghost shows: the selected one against the face pointed at,
## and whether it fits there.
func _refresh_candidate() -> void:
	candidate = {}
	candidate_reason = DesignRules.OK
	var entry := selected_entry()
	if _pointing and not entry.is_empty():
		var type := ModuleCatalog.get_type(entry["type"])
		var facing := FACINGS[facing_index]
		candidate = {"type": entry["type"], "facing": facing, "level": entry["level"],
			"cell": DesignRules.origin_against(type, facing, _beside, _normal)}
		var mount: Variant = _mount_for_face()
		if mount != null:
			candidate["mount"] = mount
		candidate_reason = DesignRules.check_place(design, candidate, sandbox)
	_refresh_stats_with()
	_show_ghost()


## The stats of the design with the candidate mounted, when it fits; empty
## otherwise. Worked out again only when the candidate changes.
func _refresh_stats_with() -> void:
	if candidate.is_empty() or candidate_reason != DesignRules.OK:
		_stats_with = {}
		_stats_for = {}
	elif candidate != _stats_for:
		var trial := RobotDesign.new()
		trial.modules.append_array(design.modules)
		trial.modules.append(candidate)
		_stats_with = DesignStats.of(trial)
		_stats_for = candidate.duplicate()


func _show_markers(_edited: RobotDesign = null) -> void:
	if markers:
		markers.show_for(design, place)


## A module set against a module on a joint goes on that joint too, and one
## set on the top of a joint goes on the joint. Null for the hull. The mount is
## a cell the joint fills, the cube pointed at: a mount is found by the cell,
## and a joint's own cell may be empty, as the tank's turret ring's is.
func _mount_for_face() -> Variant:
	if hovered < 0:
		return null
	var pointed: Dictionary = design.modules[hovered]
	if pointed.has("mount"):
		return pointed["mount"]
	if ModuleCatalog.get_type(pointed["type"]).is_joint() and _normal == Vector3i(0, 1, 0):
		return _beside - _normal
	return null


## Shows the candidate's cubes. The multimesh only grows, and shows as many
## instances as the candidate has cubes: reallocating it while the mouse moves
## would free buffers the renderer may still be updating.
func _show_ghost() -> void:
	var multimesh := _ghost.multimesh
	_ghost.visible = not candidate.is_empty()
	if candidate.is_empty():
		return
	var module := RobotModule.new(ModuleCatalog.get_type(candidate["type"]), candidate["cell"], candidate["facing"])
	if multimesh.instance_count < module.footprint.size():
		multimesh.instance_count = module.footprint.size()
	multimesh.visible_instance_count = module.footprint.size()
	for i in module.footprint.size():
		multimesh.set_instance_transform(i, Transform3D(preview.basis, preview.transform * RobotModule.cell_center(module.footprint[i])))
	_ghost_material.albedo_color = GHOST_OK if candidate_reason == DesignRules.OK else GHOST_REFUSED


func _place_camera() -> void:
	var center := preview.get_center_global() if preview and not preview.get_modules().is_empty() else place.origin + Vector3.UP
	var offset := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3(0.0, 0.0, _distance)
	camera.global_position = center + offset
	camera.look_at(center, Vector3.UP)


func _update_panel() -> void:
	var lines := PackedStringArray()
	if sandbox:
		lines.append(SANDBOX_TITLE)
		lines.append("Catalogue (Q/E choose, F turn, left click mount):")
		_append_catalogue(lines)
		lines.append("Facing: %s" % FACING_NAMES[facing_index])
	else:
		if next_leader.is_empty():
			lines.append("WORKSHOP: wave %d comes next. Enter starts it." % next_wave)
		else:
			lines.append("WORKSHOP: the final wave comes next, led by the %s. Enter starts it." % next_leader)
		lines.append("Inventory (Q/E choose, F turn, left click mount, X scrap):")
		var entries := inventory.entries()
		if entries.is_empty():
			lines.append("   no modules")
		for i in entries.size():
			lines.append("%s %d x %s" % [">" if i == selected else " ", entries[i]["count"], _label(entries[i]) + ("   NEW" if new_types.has(entries[i]["type"]) else "")])
			if i == selected and ModuleCatalog.get_type(entries[i]["type"]).is_weapon():
				lines.append("     %s" % _weapon_text(entries[i]))
		lines.append("Scrap: %d   Facing: %s" % [inventory.scrap, FACING_NAMES[facing_index]])
		if not offers.is_empty() and not DesignRules.has_wheel(design):
			lines.append(NO_WHEELS)
	if hovered >= 0:
		var entry: Dictionary = design.modules[hovered]
		var module: RobotModule = preview.find_module_at(entry["cell"]) if preview else null
		var bonus_names := BonusRules.names(module) if module else PackedStringArray()
		var level: int = entry.get("level", 1)
		var cost := DesignRules.upgrade_cost(level)
		lines.append("Pointing at: %s%s | U %s | right click take off" % [_label(entry),
			" (%s)" % ", ".join(bonus_names) if not bonus_names.is_empty() else "",
			"level %d" % _next_level(level) if sandbox else "upgrade: %s" % ("%d scrap" % cost if cost >= 0 else "highest level")])
	if offered >= 0:
		lines.append("Wheel lost | U buy back: %s" % _wheel_price_text())
	if not candidate.is_empty() and candidate_reason != DesignRules.OK:
		lines.append("Does not fit here: %s" % candidate_reason)
	if not last_message.is_empty():
		lines.append(last_message)
	_append_stats(lines)
	lines.append("A/D turn the camera, W/S raise it, wheel zoom")
	_panel.text = "\n".join(lines)
	_panel.reset_size()


## The first thing in hand is what is new, a weapon before the rest.
func _select_a_new_part() -> void:
	for weapons: bool in [true, false]:
		for entry in mountable_entries():
			if new_types.has(entry["type"]) and (not weapons or ModuleCatalog.get_type(entry["type"]).is_weapon()):
				select(entry["type"], entry["level"])
				return


## What a weapon in the inventory does, against the first one on the robot.
func _weapon_text(entry: Dictionary) -> String:
	var gun := _as_module(entry)
	var mounted: RobotModule
	for other: Dictionary in design.modules:
		if ModuleCatalog.get_type(other["type"]).is_weapon():
			mounted = _as_module(other)
			break
	var text := "damage a second %.0f%s · arc %.0f°%s" % [gun.damage() / gun.fire_interval(),
		" (now %.0f)" % (mounted.damage() / mounted.fire_interval()) if mounted else "",
		gun.type.arc_degrees, " (now %.0f°)" % mounted.type.arc_degrees if mounted else ""]
	return text + (" · explodes: opens walls" if gun.type.blast_radius > 0.0 else "")


static func _as_module(entry: Dictionary) -> RobotModule:
	return RobotModule.new(ModuleCatalog.get_type(entry["type"]), Vector3i.ZERO, RobotDesign.DEFAULT_FACING, entry.get("level", 1))


func _wheel_price_text() -> String:
	var price := DesignRules.wheel_price(design, inventory)
	if price == DesignRules.WHEEL_PRICE:
		return "%d scrap" % price
	return "the %d scrap you have" % price if price > 0 else "free, you have no scrap"


## The rows of the catalogue around the one selected, with a dot row on a side
## where there are more.
func _append_catalogue(lines: PackedStringArray) -> void:
	var entries := mountable_entries()
	var first := clampi(selected - CATALOGUE_ROWS / 2, 0, maxi(entries.size() - CATALOGUE_ROWS, 0))
	var last := mini(first + CATALOGUE_ROWS, entries.size())
	lines.append("   ..." if first > 0 else "")
	for i in range(first, last):
		lines.append("%s %s" % [">" if i == selected else " ", _label(entries[i])])
	lines.append("   ..." if last < entries.size() else "")


## What the design comes to, as "now", and "now → with it" while the module
## shown fits.
func _append_stats(lines: PackedStringArray) -> void:
	var versus := not _stats_with.is_empty()
	lines.append("Stats (now → with it):" if versus else "Stats (now):")
	for stat in STATS:
		var number := "%%.%df %%s" % stat[3]
		var now := number % [_stats_now[stat[0]], stat[2]]
		lines.append("   %s: %s" % [stat[1], "%s → %s" % [now, number % [_stats_with[stat[0]], stat[2]]] if versus else now])


## The level an upgrade in sandbox mode takes a module to: the next, and the
## first after the highest.
static func _next_level(level: int) -> int:
	return level % RobotModule.MAX_LEVEL + 1


static func _label(entry: Dictionary) -> String:
	var type := ModuleCatalog.get_type(entry["type"])
	var level: int = entry.get("level", 1)
	return "%s L%d" % [type.display_name if type else String(entry["type"]), level]
