extends SceneTree

## Buying back a lost wheel in the workshop (issue #179,
## docs/scrap-arena/buy-back-wheels-design.md). Run headless from the game
## folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_buy_wheel.gd
## Prints one line per check and exits with code 0 only when all pass and every
## check line ran.

const VEHICLE := "res://data/robots/vehicle.tres"
const PRICE := DesignRules.WHEEL_PRICE
const EXPECTED_CHECKS := 24

var _failures := 0
var _checks_run := 0


## Counts the errors Godot prints, its own as well as the scripts'.
class ErrorCounter extends Logger:
	var errors: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		errors.append(rationale if rationale else code)
		_lock.unlock()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	await _check_a_run_buys_one_back()
	await _check_pointing()
	_check_without_enough_scrap()
	_check_wheels_taken_off_are_not_sold()
	_check_a_place_taken()
	_check_no_wheels_and_nothing_to_pay()
	_check_the_hangar()
	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("buy wheel: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# From the arena, as a run goes: two wheels lost, one bought, the next wave.
func _check_a_run_buys_one_back() -> void:
	Arena.player_design_path = VEHICLE
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	await _frames(5)
	arena.keep_only_enemy(&"none")
	var wheels := WheelMotion.wheels_of(arena.player)
	var lost: Array[Vector3i] = [wheels[0].origin, wheels[3].origin]
	arena.player.destroy_module(wheels[0])
	arena.player.destroy_module(wheels[3])
	await _frames(5)
	arena.phase = Arena.Phase.CLEARED
	arena.inventory.scrap = PRICE + 3
	arena.open_workshop()
	await _frames(2)
	var workshop := arena.workshop
	var places := workshop.offers.map(func(offer: Dictionary) -> Vector3i: return offer["cell"])
	_expect(places == lost and _shown(workshop) == 2, "a vehicle that lost two wheels is offered them where they were: %s" % [places])
	_expect(_panel(workshop).contains("Wheel lost") == false, "the panel says nothing of them until one is pointed at")
	workshop.hover_offer(0)
	workshop._update_panel()
	_expect(_panel(workshop).contains("Wheel lost | U buy back: %d scrap" % PRICE), "then it gives the price")
	var answer := workshop.upgrade_hovered()
	_expect(answer == DesignRules.OK and arena.inventory.scrap == 3 and _shown(workshop) == 1 and workshop.offers[0]["cell"] == lost[1],
		"U takes %d scrap, leaves 3 (%d) and the other offer (%d)" % [PRICE, arena.inventory.scrap, _shown(workshop)])
	var bought: Dictionary = workshop.design.modules[-1]
	_expect(bought["type"] == &"wheel" and bought["cell"] == lost[0] and bought["level"] == 1, "the wheel is mounted there, at level 1")
	_expect(absf(DesignStats.of(workshop.design)["top_speed"] - 12.0) < 0.05, "and the vehicle goes at %.0f m/s" % DesignStats.of(workshop.design)["top_speed"])
	workshop.finish()
	await _frames(2)
	_expect(WheelMotion.wheels_of(arena.player).size() == 3, "it starts the next wave with three wheels")
	arena.free()
	paused = false
	await _frames(2)


func _check_pointing() -> void:
	var workshop := _workshop([1])
	await _frames(3)
	var offer: Dictionary = workshop.offers[0]
	var hub := RobotModule.new(ModuleCatalog.get_type(&"wheel"), offer["cell"], offer["facing"]).footprint_center()
	workshop.camera.global_position = workshop.place * (hub + Vector3(signf(hub.x) * 6.0, 0.5, 0.0))
	workshop.camera.look_at(workshop.place * hub)
	workshop.inventory.add(&"heavy_cannon")
	workshop.hover_screen(workshop.camera.unproject_position(workshop.place * hub))
	_expect(workshop.offered == 0 and workshop.hovered == -1, "the mouse on the see-through wheel points at it")
	_expect(not workshop.candidate.is_empty(), "and a module can still be mounted through it, on the robot behind")
	# The robot and nothing at all, as the mouse finds them (issue #208).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	workshop.camera.global_position = workshop.place * Vector3(0.0, 8.0, 0.1)
	workshop.camera.look_at(workshop.place.origin)
	workshop.hover_screen(workshop.camera.unproject_position(workshop.place.origin))
	var on_robot := workshop.hovered >= 0 and workshop.offered == -1
	workshop.camera.look_at(workshop.camera.global_position + Vector3.UP, Vector3.RIGHT)
	workshop.hover_screen(workshop.camera.unproject_position(workshop.camera.global_position + Vector3.UP * 5.0))
	var on_nothing := workshop.hovered == -1 and workshop.offered == -1
	OS.remove_logger(counter)
	_expect(on_robot and on_nothing, "the mouse on the robot points at a module, and off it at nothing (%s, %s)" % [on_robot, on_nothing])
	_expect(counter.errors.is_empty(), "and neither prints an error: %s" % [counter.errors])
	workshop.hover_face(Vector3i(0, 1, 5), Vector3i(0, 0, 1))
	_expect(workshop.offered == -1, "pointing at the robot is not pointing at the wheel")
	workshop.free()


func _check_without_enough_scrap() -> void:
	var workshop := _workshop([0])
	workshop.inventory.scrap = PRICE - 1
	workshop.hover_offer(0)
	var wheels := _wheels(workshop)
	var answer := workshop.upgrade_hovered()
	_expect(answer == "A wheel needs %d scrap, you have %d" % [PRICE, PRICE - 1] and workshop.last_message == answer
		and workshop.inventory.scrap == PRICE - 1 and _wheels(workshop) == wheels and _shown(workshop) == 1,
		"with %d scrap nothing is bought: \"%s\"" % [PRICE - 1, answer])
	workshop.free()


func _check_wheels_taken_off_are_not_sold() -> void:
	var workshop := _workshop([])
	workshop.hovered = _index_of_wheel(workshop.design)
	workshop.remove_hovered()
	_expect(_wheels(workshop) == 3 and _shown(workshop) == 0, "a wheel kept in the inventory adds no offer")
	# Mounted elsewhere: on the side of the chassis, between the wheels.
	var elsewhere := {"type": &"wheel", "cell": Vector3i(3, 0, 1), "facing": Vector3i(0, 0, 1), "level": 1}
	var fits := DesignRules.check_place(workshop.design, elsewhere)
	workshop.inventory.take(&"wheel")
	workshop.design.modules.append(elsewhere)
	workshop._rebuild()
	_expect(fits == DesignRules.OK and _wheels(workshop) == 4 and _shown(workshop) == 0, "nor does one mounted elsewhere (%s)" % fits)
	workshop.free()
	workshop = _workshop([])
	workshop.hovered = _index_of_wheel(workshop.design)
	workshop.remove_hovered()
	workshop.select(&"wheel")
	workshop.scrap_selected()
	_expect(_shown(workshop) == 1 and workshop.inventory.scrap < PRICE, "one turned into scrap is lost: it is offered, for more than the %d it gave" % workshop.inventory.scrap)
	workshop.free()


func _check_a_place_taken() -> void:
	var workshop := _workshop([0])
	var lost: Dictionary = workshop.offers[0]
	var other := _fits_over(workshop.design, lost)
	workshop.design.modules.append(other)
	workshop._rebuild()
	_expect(not other.is_empty() and _shown(workshop) == 0, "nor does a place where something else stands (%s)" % other.get("type", "nothing fits"))
	workshop.free()


## A module, no wheel, that can be mounted over a part of a lost wheel's place.
func _fits_over(design: RobotDesign, lost: Dictionary) -> Dictionary:
	var taken := RobotModule.new(ModuleCatalog.get_type(lost["type"]), lost["cell"], lost["facing"]).footprint
	for type in ModuleCatalog.all_types():
		if type.is_wheel() or type.is_core():
			continue
		for facing in Workshop.FACINGS:
			for cell in taken:
				for cube in type.cubes:
					var origin := cell - (RobotModule.new(type, Vector3i.ZERO, facing).footprint[type.cubes.find(cube)])
					var entry := {"type": type.id, "cell": origin, "facing": facing, "level": 1}
					if DesignRules.check_place(design, entry) == DesignRules.OK:
						return entry
	return {}


func _check_no_wheels_and_nothing_to_pay() -> void:
	var one := _workshop([0, 1, 2])
	one._update_panel()
	_expect(_shown(one) == 3 and not _panel(one).contains(Workshop.NO_WHEELS), "with one wheel left the panel does not call for one")
	one.free()
	var workshop := _workshop([0, 1, 2, 3])
	workshop.inventory.scrap = 4
	workshop._update_panel()
	_expect(_panel(workshop).contains(Workshop.NO_WHEELS), "with no wheels it does, before the player points at anything")
	workshop.hover_offer(0)
	workshop._update_panel()
	var said := _panel(workshop).contains("Wheel lost | U buy back: the 4 scrap you have")
	var answer := workshop.upgrade_hovered()
	_expect(said and answer == DesignRules.OK and workshop.inventory.scrap == 0 and _wheels(workshop) == 1 and _shown(workshop) == 3,
		"with no wheels and 4 scrap it gives one for all the scrap (%d left, %d wheels)" % [workshop.inventory.scrap, _wheels(workshop)])
	workshop._update_panel()
	_expect(not _panel(workshop).contains(Workshop.NO_WHEELS), "once it is mounted the panel stops calling for one")
	workshop.hover_offer(0)
	_expect(workshop.upgrade_hovered() != DesignRules.OK and _wheels(workshop) == 1, "and no second one")
	workshop.free()
	var rich := _workshop([0, 1, 2, 3])
	rich.inventory.add(&"track")
	rich.hover_offer(0)
	_expect(rich.upgrade_hovered() != DesignRules.OK and _wheels(rich) == 0, "not with a track to scrap in the inventory")
	rich.free()


func _check_the_hangar() -> void:
	var workshop := _workshop([0, 1], true)
	_expect(_shown(workshop) == 0, "the hangar's editor offers none")
	workshop.free()


## A workshop on the vehicle without some of its wheels, by their order in it.
func _workshop(lost: Array, sandbox := false) -> Workshop:
	var source: RobotDesign = load(VEHICLE)
	var design := RobotDesign.new()
	var wheel := 0
	for entry in source.modules:
		if entry["type"] == &"wheel":
			wheel += 1
			if lost.has(wheel - 1):
				continue
		design.modules.append(entry.duplicate())
	var workshop := Workshop.new(design, Inventory.new(), Transform3D(Basis(Vector3.UP, 0.4), Vector3(3.0, 0.0, 2.0)))
	workshop.started_with = source
	workshop.sandbox = sandbox
	root.add_child(workshop)
	return workshop


## The offers, each with its see-through wheel in the scene.
func _shown(workshop: Workshop) -> int:
	var standing := workshop.get_children().filter(func(node: Node) -> bool: return node is StaticBody3D and not node.is_queued_for_deletion())
	return workshop.offers.size() if standing.size() == workshop.offers.size() else -1


func _wheels(workshop: Workshop) -> int:
	return workshop.design.modules.filter(func(entry: Dictionary) -> bool: return entry["type"] == &"wheel").size()


func _index_of_wheel(design: RobotDesign) -> int:
	return design.modules.find_custom(func(entry: Dictionary) -> bool: return entry["type"] == &"wheel")


func _panel(workshop: Workshop) -> String:
	return workshop._panel.text


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
