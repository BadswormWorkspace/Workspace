extends SceneTree

## Debug hangar editor: the M1 workshop in sandbox mode, with a stats block and
## markers on the model. In sandbox the catalogue of the hangar replaces the
## inventory and nothing is used up, a module's level cycles for free, the base
## of the machine is locked, and the panel says where the player is. The panel
## shows mass, top speed, acceleration, the height of the centre of mass and
## firepower, as "now → with it" while a fitting module is shown and as "now"
## alone otherwise; the markers show the centre of mass and the arc of each
## weapon. design_changed fires after each edit, in both modes, and the
## non-sandbox workshop is the one the arena has always had. Run headless from
## the game folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_editor.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const BASE_REFUSAL := "it is part of the base"
const SANDBOX_TITLE := "DEBUG HANGAR: T drives it, Enter leaves."
## Where the workshops stand: turned and off the origin, so that a marker in
## robot space and one in the world differ.
const PLACE := Transform3D(Basis(Vector3.UP, 0.6), Vector3(3.0, 0.0, -2.0))
const TOLERANCE := 0.001
## The faces a module is looked for on, the top first.
const NORMALS: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0),
	Vector3i(0, 0, -1), Vector3i(0, -1, 0)]
## A cell far from the robot, which links to nothing.
const THIN_AIR := Vector3i(100, 100, 100)
## The stats lines of the panel, in the order they come.
const STAT_NAMES: Array[String] = ["Mass", "Top speed", "Acceleration", "Centre of mass height", "Firepower"]

const CHECKS: Array[StringName] = [
	&"_check_the_catalogue_is_selectable",
	&"_check_mounting_uses_nothing_up",
	&"_check_the_base_is_locked",
	&"_check_levels_cycle_for_free",
	&"_check_scrap_does_nothing",
	&"_check_design_changed",
	&"_check_the_panel_title",
	&"_check_the_stats_block",
	&"_check_the_centre_marker",
	&"_check_the_arc_markers",
	&"_check_the_workshop_between_waves",
	# Last: these register test module types in the global catalogue, where
	# they stay for the rest of the run; no check before them sees them.
	&"_check_an_arc_on_a_joint",
	&"_check_an_arc_all_round_and_none",
]

var _failures := 0
## How many checks have run to their end.
var _finished := 0
## How many times design_changed fired since the last reset, and with what.
var _changes := 0
var _changed_with: Array[RobotDesign] = []
## The face the last _hover_fitting_face pointed at.
var _face_cell := Vector3i.ZERO
var _face_normal := Vector3i.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for check in CHECKS:
		var before := _finished
		call(check)
		# A script error inside a check ends it early without failing anything.
		_expect(_finished == before + 1, "%s ran to its end" % check)
	print("debug hangar editor: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Every module the hangar offers can be selected, with an inventory that
## holds nothing: the entries are the catalogue's, in its order.
func _check_the_catalogue_is_selectable() -> void:
	var workshop := _workshop(true)
	var entries := DebugHangarCatalog.entries()
	var missed := PackedStringArray()
	for entry in entries:
		if not workshop.select(entry["type"], entry["level"]) or workshop.selected_entry()["type"] != entry["type"] \
				or workshop.selected_entry()["level"] != entry["level"]:
			missed.append("%s L%d" % [entry["type"], entry["level"]])
	_expect(not entries.is_empty() and missed.is_empty() and workshop.inventory.is_empty(),
		"every entry of the debug hangar's catalogue can be selected with nothing in the inventory (not selectable: %s)" % [missed])
	workshop.choose(entries.size())
	_expect(workshop.selected == 0, "choosing past the last entry of the catalogue comes round to the first")
	workshop.free()
	_end_of_check()


## Mounting a turret gun twice in a row works with one gun in the inventory,
## and the inventory and its scrap are as they were afterwards: the hangar's
## modules come from the catalogue, not from what is held.
func _check_mounting_uses_nothing_up() -> void:
	var held := Inventory.new()
	held.add(&"vehicle_gun")
	held.scrap = 5
	var workshop := _workshop(true, held)
	var modules := workshop.design.modules.size()
	_expect(workshop.select(&"vehicle_gun"), "the turret gun is on offer")
	var first := _hover_fitting_face(workshop)
	var one := workshop.place_selected()
	var second := _hover_fitting_face(workshop)
	var two := workshop.place_selected()
	_expect(first and second and one == DesignRules.OK and two == DesignRules.OK and workshop.design.modules.size() == modules + 2
		and held.count(&"vehicle_gun") == 1 and held.module_count() == 1 and held.scrap == 5,
		"a turret gun mounts twice in a row (%s, %s) with one in the inventory, the design gains two modules (%d to %d) and the inventory keeps its gun and %d scrap" % [
			one, two, modules, workshop.design.modules.size(), held.scrap])
	_expect(workshop.last_message.begins_with("Mounted") and workshop.preview.get_modules().size() == modules + 2,
		"the robot shown has the two guns (%s)" % workshop.last_message)
	workshop.free()
	_end_of_check()


## A part of the base cannot come off, whatever it holds up, and nothing
## changes; a module that is not part of it comes off and goes nowhere.
func _check_the_base_is_locked() -> void:
	var held := Inventory.new()
	held.add(&"vehicle_gun")
	var workshop := _workshop(true, held)
	var modules := workshop.design.modules.size()
	var wheel := _cell_of_type(workshop.design, &"wheel")
	workshop.hover_face(wheel, Vector3i(-1, 0, 0))
	var refusal := workshop.remove_hovered()
	_expect(refusal == BASE_REFUSAL and workshop.design.modules.size() == modules and held.count(&"wheel") == 0,
		"taking off a wheel is refused with \"%s\", the design keeps its %d modules and no wheel is held (answer: \"%s\")" % [
			BASE_REFUSAL, modules, refusal])
	_expect(workshop.last_message == "Cannot take it off: %s" % BASE_REFUSAL, "the panel says why: \"%s\"" % workshop.last_message)

	var gun := _cell_of_type(workshop.design, &"vehicle_gun")
	workshop.hover_face(gun, Vector3i(0, 1, 0))
	var taken := workshop.remove_hovered()
	_expect(taken == DesignRules.OK and workshop.design.modules.size() == modules - 1 and held.count(&"vehicle_gun") == 1 and held.module_count() == 1,
		"the turret gun, which is not part of the base, comes off and adds nothing to the inventory (answer: \"%s\", %d modules, %d held)" % [
			taken, workshop.design.modules.size(), held.module_count()])
	workshop.free()
	_end_of_check()


## U takes the module pointed at from level 1 to 2 to 3 and back to 1, whatever
## scrap there is: the scrap stays as it was.
func _check_levels_cycle_for_free() -> void:
	var workshop := _workshop(true)
	workshop.inventory.scrap = 3
	var gun := _cell_of_type(workshop.design, &"vehicle_gun")
	workshop.hover_face(gun, Vector3i(0, 1, 0))
	var levels: Array[int] = []
	var answers := PackedStringArray()
	for i in 4:
		answers.append(workshop.upgrade_hovered())
		levels.append(workshop.preview.find_module_at(gun).level)
	_expect(levels == [2, 3, 1, 2] and answers == PackedStringArray(["", "", "", ""]) and workshop.inventory.scrap == 3,
		"U takes the gun's level to 2, 3, 1 and 2 again, each answered with OK (%s, %s) and the scrap stays %d" % [
			levels, answers, workshop.inventory.scrap])
	workshop.free()

	workshop = _workshop(true)
	workshop.select(&"vehicle_gun", 3)
	_hover_fitting_face(workshop)
	var cell := workshop.candidate["cell"] as Vector3i
	var mounted := workshop.place_selected()
	workshop.hover_face(cell, Vector3i(0, 1, 0))
	var before := workshop.preview.find_module_at(cell).level
	var wrapped := workshop.upgrade_hovered()
	var after := workshop.preview.find_module_at(cell).level
	_expect(mounted == DesignRules.OK and before == 3 and wrapped == DesignRules.OK and after == 1 and workshop.inventory.scrap == 0,
		"U on a level 3 module sets level 1, at no cost (level %d, answer \"%s\", level %d, scrap %d)" % [
			before, wrapped, after, workshop.inventory.scrap])
	workshop.free()
	_end_of_check()


## X does nothing in the hangar: no scrap, no module taken, no change.
func _check_scrap_does_nothing() -> void:
	var workshop := _workshop(true)
	workshop.select(&"vehicle_gun")
	_watch(workshop)
	var message := workshop.last_message
	var gained := workshop.scrap_selected()
	_expect(gained == 0 and workshop.inventory.scrap == 0 and workshop.inventory.is_empty() and _changes == 0
		and workshop.last_message == message and workshop.selected_entry()["type"] == &"vehicle_gun",
		"X does nothing: it gains %d scrap, the inventory is as it was and nothing changed" % gained)
	workshop.free()
	_end_of_check()


## design_changed fires once after each edit that worked and never after one
## that was refused, with the design that was edited.
func _check_design_changed() -> void:
	var workshop := _workshop(true)
	_watch(workshop)
	workshop.select(&"vehicle_gun")
	_hover_fitting_face(workshop)
	var cell := workshop.candidate["cell"] as Vector3i
	workshop.place_selected()
	var after_mount := _changes
	var mounted := _changed_with.duplicate()
	var face := [_face_cell, _face_normal]
	workshop.hover_face(cell, Vector3i(0, 1, 0))
	workshop.upgrade_hovered()
	var after_level := _changes
	workshop.remove_hovered()
	var after_removal := _changes
	_expect(after_mount == 1 and after_level == 2 and after_removal == 3 and mounted == [workshop.design],
		"design_changed fires once after a mount (%d), a level change (%d) and a removal (%d), with the design" % [
			after_mount, after_level, after_removal])

	workshop.hover_face(face[0], face[1])
	workshop.place_selected()
	var refused := _changes
	workshop.hover_face(_cell_of_type(workshop.design, &"wheel"), Vector3i(-1, 0, 0))
	var kept := workshop.remove_hovered()
	workshop.hover_face(face[0], face[1])
	workshop.place_selected()
	var overlap := workshop.last_message
	workshop.hover_face(THIN_AIR, Vector3i(0, 1, 0))
	workshop.place_selected()
	var thin := workshop.last_message
	workshop._point_at_nothing()
	var nothing := workshop.remove_hovered()
	workshop.upgrade_hovered()
	workshop.scrap_selected()
	_expect(_changes == refused and kept == BASE_REFUSAL and nothing != DesignRules.OK,
		"design_changed does not fire for a wheel kept on (%s), a module mounted where one already is (%s), one in thin air (%s), nothing to take off, nothing to level or X (%d more)" % [
			kept, overlap, thin, _changes - refused])
	workshop.free()
	_end_of_check()


## The first line of the panel in the hangar says where the player is.
func _check_the_panel_title() -> void:
	var workshop := _workshop(true)
	workshop._update_panel()
	var lines := workshop._panel.text.split("\n")
	_expect(lines[0] == SANDBOX_TITLE and not workshop._panel.text.contains("Enter starts it"),
		"the panel's first line in the hangar is \"%s\" (it is \"%s\")" % [SANDBOX_TITLE, lines[0]])
	_expect(not workshop._panel.text.contains("Scrap:") and not workshop._panel.text.contains(" x "),
		"the panel lists the catalogue with no scrap and no counts")
	var shown := PackedStringArray()
	for line in lines:
		if line.begins_with(">"):
			shown.append(line)
	_expect(shown.size() == 1 and lines.size() < 40, "the catalogue shows one selected row (%s) and the panel stays short (%d lines)" % [
		shown, lines.size()])
	workshop.free()
	_end_of_check()


## The stats block, in both modes: five lines, "now" alone when no module is
## shown and "now → with it" when a fitting one is, with the numbers of
## DesignStats for the design and for the design with the module.
func _check_the_stats_block() -> void:
	for sandbox in [true, false]:
		var held := Inventory.new()
		held.add(&"vehicle_gun")
		var workshop := _workshop(sandbox, held)
		var label := "in the hangar" if sandbox else "between waves"
		workshop.select(&"vehicle_gun")
		workshop._point_at_nothing()
		workshop._update_panel()
		var now := DesignStats.of(workshop.design)
		var lines := _stat_lines(workshop._panel.text)
		var plain := lines.size() == STAT_NAMES.size() and not workshop._panel.text.contains("→")
		_expect(plain and lines[0].contains("%.1f kg" % now["mass"]) and lines[1].contains("%.1f m/s" % now["top_speed"])
				and lines[3].contains("%.2f m" % now["com_height"]) and lines[4].contains("%.1f" % now["firepower"]),
			"%s, with nothing shown, the panel has the five stats lines with the design's numbers and no arrow: %s" % [label, lines])

		_expect(_hover_fitting_face(workshop), "%s, a face where the gun fits" % label)
		workshop._update_panel()
		var trial := _vehicle()
		trial.modules.append(workshop.candidate)
		var with := DesignStats.of(trial)
		lines = _stat_lines(workshop._panel.text)
		var arrows := lines.size() == STAT_NAMES.size() and lines.all(func(line: String) -> bool: return line.contains("→"))
		_expect(arrows and with["mass"] > now["mass"] and lines[0].contains("%.1f kg → %.1f kg" % [now["mass"], with["mass"]])
				and lines[1].contains("%.1f m/s → %.1f m/s" % [now["top_speed"], with["top_speed"]])
				and lines[2].contains("%.1f m/s² → %.1f m/s²" % [now["acceleration"], with["acceleration"]])
				and lines[3].contains("%.2f m → %.2f m" % [now["com_height"], with["com_height"]])
				and lines[4].contains("%.1f dmg/s → %.1f dmg/s" % [now["firepower"], with["firepower"]]),
			"%s, with a gun that fits shown, each stat reads \"now → with it\": %s" % [label, lines])
		_expect(workshop._panel.text.contains("→"), "%s, the panel text holds the arrow" % label)

		workshop.hover_face(THIN_AIR, Vector3i(0, 1, 0))
		workshop._update_panel()
		var refused := workshop.candidate_reason != DesignRules.OK and not workshop.candidate.is_empty()
		_expect(refused and not workshop._panel.text.contains("→"),
			"%s, a gun shown where it does not fit leaves the stats as \"now\" (%s)" % [label, workshop.candidate_reason])
		workshop.free()
	_end_of_check()


## The centre-of-mass marker is a sphere at the design's centre of mass, in
## the world through the workshop's place, and it follows an edit.
func _check_the_centre_marker() -> void:
	var workshop := _workshop(true)
	var marker := workshop.markers.get_node_or_null("CentreOfMass") as MeshInstance3D
	var com: Vector3 = DesignStats.of(workshop.design)["com"]
	_expect(marker != null and marker.mesh is SphereMesh and marker.global_position.is_equal_approx(PLACE * com),
		"the marker sphere sits at the centre of mass, %s through the place (at %s)" % [PLACE * com, marker.global_position if marker else null])
	_expect(marker.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and (marker.material_override as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
		"the marker is unshaded and casts no shadow")

	workshop.select(&"vehicle_ram", 2)
	_hover_fitting_face(workshop)
	workshop.place_selected()
	var moved: Vector3 = DesignStats.of(workshop.design)["com"]
	_expect(not moved.is_equal_approx(com) and marker.global_position.is_equal_approx(PLACE * moved),
		"after mounting a ram the marker sits at the new centre of mass %s (at %s)" % [PLACE * moved, marker.global_position])
	workshop.free()
	_end_of_check()


## Each weapon has a flat fan of its arc, from its muzzle, rebuilt when a
## weapon comes or goes. The vehicle's gun sits on its roof turret, a rotor
## that turns all the way round, so its fan is a full circle.
func _check_the_arc_markers() -> void:
	var workshop := _workshop(true)
	var guns := _weapons(workshop.design)
	var fans := _fans(workshop.markers)
	_expect(guns.size() == 1 and fans.size() == 1, "the vehicle has one gun and one fan (%d guns, %d fans)" % [guns.size(), fans.size()])
	var gun := guns[0]
	var vertices := _fan_vertices(fans[0])
	var apex: Vector3 = vertices[0]
	_expect(apex.is_equal_approx(PLACE * gun.muzzle_local()),
		"the fan starts at the gun's muzzle, %s through the place (at %s)" % [PLACE * gun.muzzle_local(), apex])
	var flat := vertices.all(func(vertex: Vector3) -> bool: return absf(vertex.y - apex.y) < TOLERANCE)
	var span := _fan_span(fans[0], PLACE)
	_expect(flat and gun.mount != null and gun.mount.type.id == &"vehicle_turret" and is_equal_approx(span, 360.0),
		"the fan is flat (%s) and, the gun on the roof turret (%s), a full circle: it fires all round (%.1f degrees)" % [
			flat, gun.mount.type.id if gun.mount else &"the hull", span])
	var fan := fans[0]
	var material := fan.material_override as StandardMaterial3D
	_expect(fan.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		and material.albedo_color.a < 1.0 and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"the fan is translucent, unshaded and casts no shadow")
	_expect(workshop.markers.get_child_count() == 1 + fans.size(),
		"the markers are a few meshes: the sphere and a fan for each weapon (%d children)" % workshop.markers.get_child_count())

	workshop.select(&"vehicle_gun")
	_hover_fitting_face(workshop)
	var gun_cell := workshop.candidate["cell"] as Vector3i
	workshop.place_selected()
	_expect(_fans(workshop.markers).size() == 2 and _weapons(workshop.design).size() == 2,
		"a second gun brings a second fan (%d)" % _fans(workshop.markers).size())
	workshop.hover_face(gun_cell, Vector3i(0, 1, 0))
	workshop.remove_hovered()
	_expect(_fans(workshop.markers).size() == 1 and _weapons(workshop.design).size() == 1,
		"and taking it off takes its fan away (%d)" % _fans(workshop.markers).size())
	workshop.free()
	_end_of_check()


## A weapon on the hull keeps its own arc: its fan spans it and lies inside
## it. On a rotor that turns 30 degrees each way the arc is 60 degrees wider;
## on a joint that turns about a level axis, a hinge, it is the weapon's own.
func _check_an_arc_on_a_joint() -> void:
	var gun_type := ModuleCatalog.get_type(&"vehicle_gun")
	var rotor := ModuleType.new()
	rotor.id = &"test_rotor_30"
	rotor.kind = ModuleType.Kind.JOINT
	rotor.yaw_limit_degrees = 30.0
	ModuleCatalog.register(rotor)
	var hinge := ModuleType.new()
	hinge.id = &"test_level_hinge"
	hinge.kind = ModuleType.Kind.JOINT
	hinge.joint_kind = ModuleType.JointKind.HINGE
	hinge.yaw_limit_degrees = 35.0
	hinge.joint_axis = Vector3i(1, 0, 0)
	ModuleCatalog.register(hinge)
	var forward := Vector3i(0, 0, -1)
	var designs := {
		"on the hull": [{"type": &"vehicle_gun", "cell": Vector3i(0, 0, 0), "facing": forward}],
		"on a 30 degree rotor": [{"type": &"test_rotor_30", "cell": Vector3i(0, 0, 0), "facing": forward},
			{"type": &"vehicle_gun", "cell": Vector3i(0, 1, 0), "facing": forward, "mount": Vector3i(0, 0, 0)}],
		"on a hinge": [{"type": &"test_level_hinge", "cell": Vector3i(0, 0, 0), "facing": forward},
			{"type": &"vehicle_gun", "cell": Vector3i(0, 1, 0), "facing": forward, "mount": Vector3i(0, 0, 0)}],
	}
	var expected := {"on the hull": gun_type.arc_degrees, "on a 30 degree rotor": gun_type.arc_degrees + 60.0,
		"on a hinge": gun_type.arc_degrees}
	for label: String in designs:
		var design := RobotDesign.new()
		for entry: Dictionary in designs[label]:
			design.modules.append(entry)
		var markers := EditorMarkers.new()
		root.add_child(markers)
		markers.show_for(design, PLACE)
		var fans := _fans(markers)
		var gun := _weapons(design)[0]
		var span := _fan_span(fans[0], PLACE) if fans.size() == 1 else 0.0
		_expect(fans.size() == 1 and is_equal_approx(span, expected[label]),
			"a turret gun %s has a fan of %.0f degrees (%.1f)" % [label, expected[label], span])
		if label == "on the hull":
			var vertices := _fan_vertices(fans[0])
			var apex: Vector3 = vertices[0]
			var rim := vertices.slice(1)
			var inside := true
			for i in rim.size() - 1:
				var middle: Vector3 = (rim[i] + rim[i + 1]) * 0.5 - apex
				inside = inside and WeaponArc.contains(gun, PLACE.basis.inverse() * middle)
			_expect(inside and gun.mount == null, "and its fan lies inside the gun's own arc")
		markers.free()
	_end_of_check()


## A weapon facing up covers every direction round it, so its fan is a full
## circle; a weapon that cannot aim level has no fan.
func _check_an_arc_all_round_and_none() -> void:
	var high := ModuleType.new()
	high.id = &"test_high_gun"
	high.display_name = "Test high gun"
	high.kind = ModuleType.Kind.WEAPON
	high.min_pitch_degrees = 20.0
	high.max_pitch_degrees = 70.0
	ModuleCatalog.register(high)
	var design := RobotDesign.new()
	design.modules.append({"type": &"vehicle_gun", "cell": Vector3i(0, 0, 0), "facing": Vector3i(0, 1, 0)})
	design.modules.append({"type": &"test_high_gun", "cell": Vector3i(8, 0, 0), "facing": Vector3i(0, 0, -1)})
	var markers := EditorMarkers.new()
	root.add_child(markers)
	markers.show_for(design, Transform3D.IDENTITY)
	var fans := _fans(markers)
	_expect(fans.size() == 1, "the weapon that cannot be aimed level has no fan, the one facing up has one (%d fans)" % fans.size())
	var rim := _fan_vertices(fans[0]).slice(1)
	var apex: Vector3 = _fan_vertices(fans[0])[0]
	var radii := rim.map(func(vertex: Vector3) -> float: return Vector2(vertex.x - apex.x, vertex.z - apex.z).length())
	_expect(rim[0].is_equal_approx(rim[rim.size() - 1]) and radii.all(func(radius: float) -> bool: return is_equal_approx(radius, radii[0]) and radius > 1.0),
		"the fan of a weapon facing up is a full circle round its muzzle (%d rim points)" % rim.size())
	markers.free()
	_end_of_check()


## Between waves the workshop is as it was: the inventory is used and scrap
## pays for upgrades, X turns a module into scrap, a wheel can come off, the
## panel is the workshop's, there are no markers, and design_changed fires too.
func _check_the_workshop_between_waves() -> void:
	var held := Inventory.new()
	held.add(&"vehicle_gun")
	held.scrap = 30
	var workshop := _workshop(false, held)
	_watch(workshop)
	_expect(workshop.markers == null and workshop.find_children("*", "EditorMarkers", true, false).is_empty(),
		"a workshop between waves has no markers")
	workshop._update_panel()
	_expect(workshop._panel.text.begins_with("WORKSHOP: wave 2 comes next. Enter starts it.") and not workshop._panel.text.contains("DEBUG HANGAR")
		and workshop._panel.text.contains("Scrap: 30"),
		"its panel is the workshop's (%s)" % workshop._panel.text.split("\n")[0])
	_expect(not workshop.select(&"vehicle_gun", 2) and workshop.select(&"vehicle_gun"),
		"it offers what the inventory holds and no more")

	var found := _hover_fitting_face(workshop)
	var cell := workshop.candidate.get("cell", Vector3i.ZERO) as Vector3i
	var mounted := found and workshop.place_selected() == DesignRules.OK
	_expect(mounted and workshop.inventory.count(&"vehicle_gun") == 0 and _changes == 1,
		"mounting takes the gun out of the inventory (%d left) and design_changed fires once (%d)" % [
			workshop.inventory.count(&"vehicle_gun"), _changes])
	_expect(workshop.place_selected() != DesignRules.OK and _changes == 1,
		"with the inventory empty there is nothing more to mount (%s)" % workshop.last_message)

	workshop.hover_face(cell, Vector3i(0, 1, 0))
	var upgraded := workshop.upgrade_hovered()
	_expect(upgraded == DesignRules.OK and workshop.inventory.scrap == 18 and workshop.preview.find_module_at(cell).level == 2 and _changes == 2,
		"an upgrade pays %d scrap (%d left) and takes the gun to level 2" % [DesignRules.upgrade_cost(1), workshop.inventory.scrap])

	workshop.hover_face(_cell_of_type(workshop.design, &"wheel"), Vector3i(-1, 0, 0))
	var wheels := workshop.inventory.count(&"wheel")
	var taken := workshop.remove_hovered()
	_expect(taken == DesignRules.OK and workshop.inventory.count(&"wheel") == wheels + 1 and _changes == 3,
		"a wheel comes off into the inventory, the base is not locked (answer \"%s\")" % taken)

	workshop.select(&"wheel")
	var gained := workshop.scrap_selected()
	_expect(gained > 0 and workshop.inventory.scrap == 18 + gained and workshop.inventory.count(&"wheel") == wheels,
		"X turns the selected module into %d scrap" % gained)
	workshop.free()
	_end_of_check()


## A workshop on a copy of the vehicle, added to the tree, in sandbox mode or
## not.
func _workshop(sandbox: bool, held := Inventory.new()) -> Workshop:
	var workshop := Workshop.new(_vehicle(), held, PLACE)
	workshop.sandbox = sandbox
	root.add_child(workshop)
	return workshop


## A copy of the vehicle design, which the checks may edit.
func _vehicle() -> RobotDesign:
	var source: RobotDesign = load(VEHICLE_DESIGN)
	var copy := RobotDesign.new()
	copy.display_name = source.display_name
	for entry in source.modules:
		copy.modules.append(entry.duplicate())
	return copy


## Counts design_changed from now on, and keeps what it came with.
func _watch(workshop: Workshop) -> void:
	_changes = 0
	_changed_with.clear()
	workshop.design_changed.connect(func(design: RobotDesign) -> void:
		_changes += 1
		_changed_with.append(design))


## Points the workshop at the first face where the selected module fits, the
## tops first, and answers whether there is one. The candidate is left there.
func _hover_fitting_face(workshop: Workshop) -> bool:
	var cells: Array[Vector3i] = []
	for module in DesignRules.modules_of(workshop.design.modules):
		if module:
			cells.append_array(module.footprint)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [-a.y, a.z, a.x] < [-b.y, b.z, b.x])
	for normal in NORMALS:
		for cell in cells:
			workshop.hover_face(cell, normal)
			if not workshop.candidate.is_empty() and workshop.candidate_reason == DesignRules.OK:
				_face_cell = cell
				_face_normal = normal
				return true
	return false


## A cell that a module of a type fills in a design.
func _cell_of_type(design: RobotDesign, type_id: StringName) -> Vector3i:
	for entry in design.modules:
		if entry["type"] == type_id:
			return RobotModule.new(ModuleCatalog.get_type(type_id), entry["cell"], entry["facing"]).footprint[0]
	return Vector3i(-1000, -1000, -1000)


## The weapon modules of a design.
func _weapons(design: RobotDesign) -> Array[RobotModule]:
	var weapons: Array[RobotModule] = []
	for module in DesignRules.modules_of(design.modules):
		if module and module.type.is_weapon():
			weapons.append(module)
	return weapons


## How many degrees a fan turns through round its apex, rim point to rim
## point, seen through a place.
func _fan_span(fan: MeshInstance3D, place: Transform3D) -> float:
	var vertices := _fan_vertices(fan)
	var apex: Vector3 = vertices[0]
	var span := 0.0
	for i in range(1, vertices.size() - 1):
		var a: Vector3 = place.basis.inverse() * (vertices[i] - apex)
		var b: Vector3 = place.basis.inverse() * (vertices[i + 1] - apex)
		span += absf(rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))))
	return span


## The fans among the markers, the mesh instances other than the sphere.
func _fans(markers: EditorMarkers) -> Array[MeshInstance3D]:
	var fans: Array[MeshInstance3D] = []
	for child in markers.get_children():
		if child is MeshInstance3D and child.name != &"CentreOfMass":
			fans.append(child)
	return fans


## The vertices of a fan's one surface, in the world, the apex first.
func _fan_vertices(fan: MeshInstance3D) -> Array[Vector3]:
	var arrays := (fan.mesh as ArrayMesh).surface_get_arrays(0)
	var vertices: Array[Vector3] = []
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		vertices.append(fan.global_transform * vertex)
	return vertices


## The lines of the panel that hold a stat, in order.
func _stat_lines(text: String) -> Array[String]:
	var found: Array[String] = []
	for name in STAT_NAMES:
		for line in text.split("\n"):
			if line.strip_edges().begins_with(name):
				found.append(line)
				break
	return found


func _end_of_check() -> void:
	_finished += 1


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
