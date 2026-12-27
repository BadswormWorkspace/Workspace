extends SceneTree

## Debug hangar stats: what a design weighs, how fast it goes, where its centre
## of mass sits and how much damage it deals each second, worked out from the
## design alone (DesignStats.of), with the numbers a RobotBody built from it
## has. RobotBody.locomotion_of is the one place the speed numbers come from,
## and WheelMotion.center_of_mass_of the one the centre of mass comes from: the
## body and the stats share them. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_debug_hangar_stats.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const TANK_LEADER_DESIGN := "res://data/robots/tank_leader.tres"
## Prototype machines (test fixtures, see tests/fixtures/prototypes/README.md):
## the only designs here whose weapons are in a fire-control circuit, and one
## with armour that shields what it touches.
const STRIDER_DESIGN := "res://tests/fixtures/prototypes/robots/strider.tres"
const WARLORD_DESIGN := "res://tests/fixtures/prototypes/robots/warlord.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const TOLERANCE := 0.001
## The keys of DesignStats.of.
const STAT_KEYS: Array[String] = ["mass", "top_speed", "acceleration", "com", "com_height", "firepower"]
## The keys of RobotBody.locomotion_of.
const LOCOMOTION_KEYS: Array[String] = ["mobility", "top_speed", "acceleration", "handling", "turn_rate_degrees",
	"has_locomotion"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	M1Level.register_prototypes()
	_check_the_keys()
	_check_against_a_body()
	_check_shipped_numbers()
	_check_the_bonuses()
	_check_the_centre_of_mass()
	_check_adding_a_gun()
	_check_a_higher_module()
	_check_upgrade_levels()
	_check_a_design_without_modules()
	_check_overlapping_entries()
	_check_the_design_is_left_alone()
	_check_no_node_is_created()
	_check_locomotion()
	await _check_a_body_that_lost_its_wheels()
	print("debug hangar stats: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## DesignStats.of answers with the six stats, of the right types.
func _check_the_keys() -> void:
	var stats := DesignStats.of(_vehicle())
	var keys := PackedStringArray()
	for key in stats:
		keys.append(String(key))
	keys.sort()
	var expected := PackedStringArray(STAT_KEYS)
	expected.sort()
	_expect(keys == expected, "the stats are %s (found: %s)" % [expected, keys])
	_expect(stats["mass"] is float and stats["top_speed"] is float and stats["acceleration"] is float
			and stats["com"] is Vector3 and stats["com_height"] is float and stats["firepower"] is float,
		"mass, speeds, centre of mass, its height and firepower are floats and a Vector3")


## For each of the game's designs and the prototype machines, mass, speeds,
## centre of mass and firepower equal what a RobotBody built from it has: its
## modules' masses, its top speed and acceleration at its mobility, the centre
## of mass the game's wheels steer by (WheelMotion.center_of_mass), and the
## damage its weapons deal each second after the bonuses.
func _check_against_a_body() -> void:
	for path in [VEHICLE_DESIGN, TANK_DESIGN, TANK_LEADER_DESIGN, STRIDER_DESIGN, WARLORD_DESIGN, STARTER_DESIGN]:
		var design: RobotDesign = load(path)
		var stats := DesignStats.of(design)
		var body := RobotBody.new()
		body.design = design
		root.add_child(body)
		var modules := body.get_modules()
		var mass := 0.0
		var firepower := 0.0
		for module in modules:
			mass += module.mass()
			if module.type.is_weapon():
				firepower += module.damage() / module.fire_interval()
		var com := WheelMotion.center_of_mass(body)
		var name: String = design.display_name if design.display_name != "" else path.get_file().get_basename()
		_expect(absf(stats["mass"] - mass) < TOLERANCE,
			"%s: mass is the sum of its modules' masses (%.3f, body %.3f)" % [name, stats["mass"], mass])
		_expect(absf(stats["top_speed"] - body.get_top_speed() * body.get_mobility()) < TOLERANCE,
			"%s: top speed is the body's at its mobility (%.3f, body %.3f)" % [name, stats["top_speed"],
				body.get_top_speed() * body.get_mobility()])
		_expect(absf(stats["acceleration"] - body.get_acceleration() * body.get_mobility()) < TOLERANCE,
			"%s: acceleration is the body's at its mobility (%.3f, body %.3f)" % [name, stats["acceleration"],
				body.get_acceleration() * body.get_mobility()])
		_expect(stats["com"].distance_to(com) < TOLERANCE and absf(stats["com_height"] - com.y) < TOLERANCE,
			"%s: the centre of mass is the game's, cube by cube (%s, body %s), its height the y of it" % [
				name, stats["com"], com])
		_expect(absf(stats["firepower"] - firepower) < TOLERANCE,
			"%s: firepower is what its weapons deal each second after the bonuses (%.3f, body %.3f)" % [
				name, stats["firepower"], firepower])
		body.free()


## Firepower counts the bonuses the weapons hold: two guns that touch deal 1.2
## times the damage each, and weapons in a fire-control circuit wait 0.8 of
## their interval between shots (RobotModule.fire_interval has that in, so
## nothing is passed to it).
func _check_the_bonuses() -> void:
	var pair := _vehicle()
	var single := DesignStats.of(pair)["firepower"] as float
	var second := {"type": &"vehicle_gun", "cell": Vector3i(-1, 7, -5), "facing": Vector3i(0, 0, -1), "mount": Vector3i(0, 5, 0)}
	var placed := DesignRules.check_place(pair, second)
	pair.modules.append(second)
	var paired := DesignStats.of(pair)["firepower"] as float
	_expect(placed == DesignRules.OK and absf(paired - 2.0 * single * BonusRules.PAIRED_DAMAGE) < TOLERANCE,
		"a second gun on the first deals %.1f times its damage as a pair (%.3f, %.3f for one)" % [BonusRules.PAIRED_DAMAGE, paired, single])
	var strider: RobotDesign = load(STRIDER_DESIGN)
	var by_hand := 0.0
	for entry in strider.modules:
		var type := ModuleCatalog.get_type(entry["type"])
		if type.is_weapon():
			by_hand += type.damage * (1.0 + RobotModule.FUNCTION_PER_LEVEL * (entry.get("level", 1) - 1)) \
				/ (type.fire_interval * BonusRules.FIRE_CONTROL_INTERVAL)
	var circuit := DesignStats.of(strider)["firepower"] as float
	_expect(by_hand > 0.0 and absf(circuit - by_hand) < TOLERANCE,
		"the strider's cannons, in a fire-control circuit, fire every %.2f of their interval (%.3f damage per second, by hand %.3f)" % [
			BonusRules.FIRE_CONTROL_INTERVAL, circuit, by_hand])


## The centre of mass, worked out by hand cube by cube for a core with a ram
## beside it: the core's 8 cubes of 1.25 kg and the ram's 12 of 1.75 kg.
func _check_the_centre_of_mass() -> void:
	var design := _core_with_ram(Vector3i(2, 0, 0))
	var stats := DesignStats.of(design)
	# The core fills cells 0 and 1 of x, y and z, the ram cells 2 to 7 of x, 0
	# and 1 of y and 0 of z. A cell is 0.5 m and cell 0 starts at 0, so the
	# middle of a cell is its number and a half, times 0.5.
	var sum := Vector3.ZERO
	var mass := 0.0
	for x in range(0, 2):
		for y in range(0, 2):
			for z in range(0, 2):
				sum += (Vector3(x, y, z) + Vector3.ONE * 0.5) * 0.5 * 1.25
				mass += 1.25
	for x in range(2, 8):
		for y in range(0, 2):
			sum += (Vector3(x, y, 0) + Vector3.ONE * 0.5) * 0.5 * 1.75
			mass += 1.75
	var com := sum / mass
	_expect(absf(stats["mass"] - mass) < TOLERANCE and absf(mass - (8 * 1.25 + 12 * 1.75)) < TOLERANCE,
		"a core with a ram beside it weighs 8 x 1.25 + 12 x 1.75 kg (%.3f)" % stats["mass"])
	_expect(stats["com"].distance_to(com) < TOLERANCE,
		"its centre of mass is where its cubes weigh against each other (%s, by hand %s)" % [stats["com"], com])
	_expect(absf(stats["com_height"] - com.y) < TOLERANCE, "its centre of mass height is the y of that (%.3f)" % stats["com_height"])
	# With a cube gone, the centre of mass is among the cubes left, not in the
	# middle of the footprint the module was built with.
	var worn := RobotModule.new(ModuleCatalog.get_type(&"vehicle_ram"), Vector3i(2, 0, 0))
	worn.cubes.pop_back()
	var worn_cubes: Array[RobotModule] = [worn]
	var worn_sum := Vector3.ZERO
	for cube in worn.cubes:
		worn_sum += (Vector3(cube.cell) + Vector3.ONE * 0.5) * 0.5
	_expect(WheelMotion.center_of_mass_of(worn_cubes).distance_to(worn_sum / worn.cubes.size()) < TOLERANCE
			and WheelMotion.center_of_mass_of(worn_cubes).distance_to(worn.footprint_center()) > TOLERANCE,
		"a module with a cube gone has its centre of mass among the cubes left, not in the middle of its footprint")
	var none: Array[RobotModule] = []
	_expect(WheelMotion.center_of_mass_of(none) == Vector3.ZERO, "without modules the centre of mass is the zero vector")


## What the game's own designs come to, as plain numbers: the vehicle weighs
## 320 kg and reaches 14.0 m/s, the tank reaches 7.0 m/s.
func _check_shipped_numbers() -> void:
	var vehicle := DesignStats.of(load(VEHICLE_DESIGN))
	var tank := DesignStats.of(load(TANK_DESIGN))
	_expect(absf(vehicle["mass"] - 320.0) < TOLERANCE and absf(vehicle["top_speed"] - 14.0) < TOLERANCE,
		"the vehicle weighs 320 kg and reaches 14.0 m/s (%.3f kg, %.3f m/s)" % [vehicle["mass"], vehicle["top_speed"]])
	_expect(absf(tank["top_speed"] - 7.0) < TOLERANCE, "the tank reaches 7.0 m/s (%.3f m/s)" % tank["top_speed"])


## Adding the turret gun to a vehicle that has none raises the mass and the
## firepower, and the top speed goes down or stays: the vehicle's wheels have
## thrust to spare, so it stays. A tank on one track has none to spare, and
## goes slower with its cannon.
func _check_adding_a_gun() -> void:
	var bare := _vehicle()
	var gun_entry := _take(bare, &"vehicle_gun")
	var before := DesignStats.of(bare)
	var after := DesignStats.of(_vehicle())
	_expect(before["firepower"] == 0.0 and DesignRules.check_place(bare, gun_entry) == DesignRules.OK,
		"the vehicle without its gun deals no damage, and the gun mounts back on it (%.3f)" % before["firepower"])
	_expect(after["mass"] > before["mass"], "adding the gun raises the mass (%.3f to %.3f)" % [before["mass"], after["mass"]])
	_expect(after["firepower"] > before["firepower"],
		"adding the gun raises the firepower (%.3f to %.3f)" % [before["firepower"], after["firepower"]])
	_expect(after["top_speed"] <= before["top_speed"] + TOLERANCE,
		"adding the gun lowers the top speed or keeps it (%.3f to %.3f)" % [before["top_speed"], after["top_speed"]])
	_expect(after["com"] != before["com"] and absf(after["com_height"] - after["com"].y) < TOLERANCE,
		"adding the gun moves the centre of mass (%s to %s)" % [before["com"], after["com"]])
	var whole := _copy(TANK_DESIGN)
	_expect(DesignRules.check_remove(whole, _index_of(whole, &"track")) == DesignRules.OK,
		"a track comes off the tank, leaving every other module linked to the core")
	var tank := _one_track_tank()
	var unarmed := RobotDesign.new()
	unarmed.modules.assign(tank.modules.duplicate(true))
	var cannon_entry := _take(unarmed, &"heavy_cannon")
	var light := DesignStats.of(unarmed)
	var armed := DesignStats.of(tank)
	_expect(light["top_speed"] < 7.0 and DesignRules.check_place(unarmed, cannon_entry) == DesignRules.OK
			and armed["mass"] > light["mass"] and armed["firepower"] > light["firepower"] and armed["top_speed"] < light["top_speed"],
		"adding the cannon to a tank on one track makes it heavier, deadlier and slower (%.3f to %.3f kg, %.3f to %.3f damage per second, %.3f to %.3f m/s)" % [
			light["mass"], armed["mass"], light["firepower"], armed["firepower"], light["top_speed"], armed["top_speed"]])


## The same module placed higher raises the centre of mass height, by its share
## of the mass times the step.
func _check_a_higher_module() -> void:
	var low := _core_with_ram(Vector3i(2, 0, 0))
	var high := _core_with_ram(Vector3i(2, 1, 0))
	_expect(DesignRules.check_place(_core_only(), low.modules[1]) == DesignRules.OK
			and DesignRules.check_place(_core_only(), high.modules[1]) == DesignRules.OK,
		"the ram mounts against the core at both heights")
	var low_stats := DesignStats.of(low)
	var high_stats := DesignStats.of(high)
	var step: float = high_stats["com_height"] - low_stats["com_height"]
	var by_hand := 12 * 1.75 / (8 * 1.25 + 12 * 1.75) * RobotModule.CELL_SIZE
	_expect(absf(low_stats["mass"] - high_stats["mass"]) < TOLERANCE and step > 0.0 and absf(step - by_hand) < TOLERANCE,
		"the ram a cell higher raises the centre of mass height by %.3f m (found %.3f m)" % [by_hand, step])


## The upgrade level of a weapon counts: the vehicle's gun at level 3 deals
## damage x 1.4, a locomotion module's thrust rises with its level.
func _check_upgrade_levels() -> void:
	var base := DesignStats.of(_vehicle())
	var upgraded := _vehicle()
	upgraded.modules[_index_of(upgraded, &"vehicle_gun")]["level"] = RobotModule.MAX_LEVEL
	var raised := DesignStats.of(upgraded)
	var factor := 1.0 + RobotModule.FUNCTION_PER_LEVEL * (RobotModule.MAX_LEVEL - 1)
	_expect(base["firepower"] > 0.0 and absf(raised["firepower"] - base["firepower"] * factor) < TOLERANCE,
		"the gun at level %d deals %.1f times the damage each second (%.3f to %.3f)" % [RobotModule.MAX_LEVEL, factor,
			base["firepower"], raised["firepower"]])
	# A tank on one track is slowed by its mass: with the track at level 3 it is faster.
	var tank := _one_track_tank()
	var plain := DesignStats.of(tank)
	tank.modules[_index_of(tank, &"track")]["level"] = RobotModule.MAX_LEVEL
	var driven := DesignStats.of(tank)
	_expect(plain["top_speed"] < 7.0 and driven["top_speed"] > plain["top_speed"],
		"a tank's track at level %d makes it faster (%.3f to %.3f m/s)" % [RobotModule.MAX_LEVEL, plain["top_speed"], driven["top_speed"]])


## No module: nothing weighs, moves or shoots, and nothing divides by zero.
func _check_a_design_without_modules() -> void:
	var stats := DesignStats.of(RobotDesign.new())
	_expect(stats["mass"] == 0.0 and stats["top_speed"] == 0.0 and stats["acceleration"] == 0.0
			and stats["com"] == Vector3.ZERO and stats["com_height"] == 0.0 and stats["firepower"] == 0.0,
		"a design without modules has all stats at zero (%s)" % [stats])
	var core := DesignStats.of(_core_only())
	_expect(core["mass"] == 8 * 1.25 and core["top_speed"] == 0.0 and core["acceleration"] == 0.0 and core["firepower"] == 0.0,
		"a core alone weighs 8 x 1.25 kg and does not move or shoot (%s)" % [core])


## A second entry over a cell an earlier one fills counts for nothing, as the
## body builds it.
func _check_overlapping_entries() -> void:
	var once := _vehicle()
	var twice := _vehicle()
	twice.modules.append(twice.modules[0].duplicate())
	twice.modules.append(twice.modules[_index_of(twice, &"vehicle_gun")].duplicate())
	_expect(DesignStats.of(once) == DesignStats.of(twice),
		"a module entered over another one adds nothing to the stats")


## DesignStats.of reads the design and changes nothing in it.
func _check_the_design_is_left_alone() -> void:
	var design := _vehicle()
	var before := design.modules.duplicate(true)
	DesignStats.of(design)
	_expect(design.modules == before, "the design's entries are the same after the stats are worked out")
	var shared: RobotDesign = load(VEHICLE_DESIGN)
	var resource_before := shared.modules.duplicate(true)
	DesignStats.of(shared)
	_expect(shared.modules == resource_before, "the vehicle's resource is the same after the stats are worked out")


## The stats create no node, not even one to free again.
func _check_no_node_is_created() -> void:
	var design := _vehicle()
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var children := root.get_child_count()
	for i in 3:
		DesignStats.of(design)
	_expect(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == nodes
			and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans and root.get_child_count() == children,
		"the stats leave the node count as it was (%d nodes, %d orphans)" % [nodes, orphans])


## RobotBody.locomotion_of: what the strongest locomotion module sets, the
## mobility of the thrust against the mass, and the body's own values when no
## module drives.
func _check_locomotion() -> void:
	var keys := PackedStringArray()
	var core := RobotModule.new(ModuleCatalog.get_type(&"core"), Vector3i.ZERO)
	var alone: Array[RobotModule] = [core]
	var found := RobotBody.locomotion_of(alone)
	for key in found:
		keys.append(String(key))
	keys.sort()
	var expected := PackedStringArray(LOCOMOTION_KEYS)
	expected.sort()
	_expect(keys == expected, "locomotion_of answers with %s (found: %s)" % [expected, keys])
	_expect(found["mobility"] == 0.0 and not found["has_locomotion"]
			and found["top_speed"] == RobotBody.DEFAULT_TOP_SPEED and found["acceleration"] == RobotBody.DEFAULT_ACCELERATION
			and found["handling"] == RobotBody.DEFAULT_HANDLING and found["turn_rate_degrees"] == RobotBody.DEFAULT_TURN_RATE_DEGREES,
		"without a locomotion module it has no mobility and the body's starting values (%s)" % [found])
	var fresh := RobotBody.new()
	_expect(fresh.get_top_speed() == found["top_speed"] and fresh.get_acceleration() == found["acceleration"]
			and fresh.get_handling() == found["handling"] and fresh.get_hull_turn_rate_degrees() == found["turn_rate_degrees"],
		"those are what a body that has not been built holds")
	fresh.free()
	var wheel_type := ModuleCatalog.get_type(&"wheel")
	var track_type := ModuleCatalog.get_type(&"track")
	var wheel := RobotModule.new(wheel_type, Vector3i(2, 0, 0), Vector3i(0, 0, -1), RobotModule.MAX_LEVEL)
	var track := RobotModule.new(track_type, Vector3i(0, 4, 0))
	var wheeled: Array[RobotModule] = [core, wheel]
	var capped := RobotBody.locomotion_of(wheeled)
	_expect(capped["mobility"] == 1.0 and capped["top_speed"] == wheel_type.top_speed,
		"a level 3 wheel on a core is more thrust than mass: mobility is 1 at most (%.3f)" % capped["mobility"])
	# Rams only to weigh the robot down: where they sit does not matter here.
	var ram_type := ModuleCatalog.get_type(&"vehicle_ram")
	var heavy: Array[RobotModule] = [core, wheel, track]
	for i in 30:
		heavy.append(RobotModule.new(ram_type, Vector3i(i * 10, 0, 10)))
	var mass := 0.0
	for module in heavy:
		mass += module.mass()
	var thrust := wheel_type.thrust * wheel.level_factor() + track_type.thrust
	var mixed := RobotBody.locomotion_of(heavy)
	_expect(mixed["has_locomotion"] and mixed["top_speed"] == track_type.top_speed and mixed["acceleration"] == track_type.acceleration
			and mixed["handling"] == track_type.handling and mixed["turn_rate_degrees"] == track_type.turn_rate_degrees
			and mixed["mobility"] < 1.0 and absf(mixed["mobility"] - thrust / mass) < TOLERANCE,
		"the strongest locomotion module sets the speeds, the thrust of all of them over the mass sets the mobility (%.3f, by hand %.3f)" % [
			mixed["mobility"], thrust / mass])
	wheel.cubes.clear()
	var lost := RobotBody.locomotion_of(wheeled)
	_expect(lost["mobility"] == 0.0 and lost["has_locomotion"] and lost["top_speed"] == wheel_type.top_speed,
		"a locomotion module that gives no thrust gives no mobility, and still names the speeds")


## A body keeps the speeds of the last locomotion module it had when it loses
## them all: only its mobility drops to nothing.
func _check_a_body_that_lost_its_wheels() -> void:
	var body := RobotBody.new()
	body.design = load(VEHICLE_DESIGN)
	root.add_child(body)
	var top_speed := body.get_top_speed()
	var acceleration := body.get_acceleration()
	var handling := body.get_handling()
	var turn_rate := body.get_hull_turn_rate_degrees()
	var driven := body.get_mobility() > 0.0 and top_speed != RobotBody.DEFAULT_TOP_SPEED
	for module in body.get_modules():
		if module.type.id == &"wheel":
			body.destroy_module(module)
	_expect(driven and body.alive and body.get_mobility() == 0.0 and body.get_top_speed() == top_speed
			and body.get_acceleration() == acceleration and body.get_handling() == handling
			and body.get_hull_turn_rate_degrees() == turn_rate,
		"a vehicle that lost its wheels has no mobility and keeps their speeds (%.1f m/s, mobility %.2f)" % [
			body.get_top_speed(), body.get_mobility()])
	body.free()
	await process_frame


## A copy of the vehicle's design, so that a check can change it.
func _vehicle() -> RobotDesign:
	return _copy(VEHICLE_DESIGN)


func _copy(path: String) -> RobotDesign:
	var design := RobotDesign.new()
	design.modules.assign(load(path).modules.duplicate(true))
	return design


## The tank with one of its two tracks off: 300 of thrust for a mass it cannot
## quite carry at its full speed.
func _one_track_tank() -> RobotDesign:
	var design := _copy(TANK_DESIGN)
	design.modules.remove_at(_index_of(design, &"track"))
	return design


func _core_only() -> RobotDesign:
	var design := RobotDesign.new()
	design.modules.append({"type": &"core", "cell": Vector3i.ZERO, "facing": Vector3i(0, 0, -1)})
	return design


## The core with the vehicle's ram against its side, facing the way the robot does.
func _core_with_ram(ram_cell: Vector3i) -> RobotDesign:
	var design := _core_only()
	design.modules.append({"type": &"vehicle_ram", "cell": ram_cell, "facing": Vector3i(0, 0, -1)})
	return design


## Takes the first module of a type off a design and returns its entry.
func _take(design: RobotDesign, type_id: StringName) -> Dictionary:
	var index := _index_of(design, type_id)
	var entry: Dictionary = design.modules[index]
	design.modules.remove_at(index)
	return entry


func _index_of(design: RobotDesign, type_id: StringName) -> int:
	for i in design.modules.size():
		if design.modules[i]["type"] == type_id:
			return i
	return -1


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
