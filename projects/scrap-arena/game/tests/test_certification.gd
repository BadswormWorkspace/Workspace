extends SceneTree

## What the certification passports of the vehicle, the tank and the heavy
## cannon ask for and no other test checks on those very pieces (issue #415,
## docs/scrap-arena/certification-lab-review.md): where the cannon can be
## mounted, the tank's base lock, the parts that stop, the vehicle's own blocks
## and a cannon taken from an enemy that fires in the next wave. Run from the
## game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_certification.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran. A rule the game is known to break, with its issue, is
## printed as KNOWN FAIL and does not count; the day it holds, this test fails
## until the check becomes an ordinary one.

const DISTRICT := "res://scenes/district.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const TANK := "res://data/robots/tank.tres"
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const LEADER := "res://data/enemies/tank_leader.tres"
const PLAYER_AT := Vector3(0.0, 0.05, 18.0)
const ENEMY_AT := Vector3(0.0, 0.05, -4.0)
const THIN_AIR := Vector3i(20, 20, 20)
const STOPPED := RobotModule.State.DAMAGED
const NORMALS: Array[Vector3i] = [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i(0, 0, -1), Vector3i(0, 0, 1)]
const EXPECTED_CHECKS := 20

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	BonusRules.enabled = false
	_check_where_the_cannon_goes()
	_check_the_tanks_base_lock()
	await _check_a_stopped_roof_turret_does_not_turn()
	await _check_stopped_armour_shields_nothing("vehicle", &"vehicle_ram", [&"vehicle_chassis"])
	await _check_stopped_armour_shields_nothing("tank", &"glacis", [&"hull", &"track"])
	await _check_a_stopped_ram_is_no_ram()
	await _check_the_vehicles_own_blocks()
	await _check_a_collected_cannon_in_the_next_wave("vehicle")
	await _check_a_collected_cannon_in_the_next_wave("tank")
	Unlocks.forget()
	Arena.run_waves = []
	Arena.player_design_path = ""
	Arena.enemies_hold_fire = false
	BonusRules.enabled = true

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("certification: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Q02.1, on the tank with its heavy cannon in the inventory: every face of the
## tank is pointed at, with the cannon turned all four ways, and then a cell
## away from it.
func _check_where_the_cannon_goes() -> void:
	var workshop := _workshop(TANK)
	var cannon := _entry_of(workshop.design, &"heavy_cannon")
	workshop.hover_face(_cells_of(cannon)[0], Vector3i.UP)
	_expect(workshop.remove_hovered() == DesignRules.OK and workshop.inventory.count(&"heavy_cannon") == 1 and workshop.select(&"heavy_cannon"),
		"the tank's heavy cannon comes off, into the inventory")
	var filled := {}
	for entry in workshop.design.modules:
		for cell in _cells_of(entry):
			filled[cell] = true
	var size := workshop.design.modules.size()
	var overlaps := 0
	var unlinked := 0
	var free := 0
	var wrong := 0
	for turn in Workshop.FACINGS.size():
		for cell: Vector3i in filled:
			for normal in NORMALS:
				if filled.has(cell + normal):
					continue
				workshop.hover_face(cell, normal)
				var over := _cells_of(workshop.candidate).any(func(at: Vector3i) -> bool: return filled.has(at))
				if not over and workshop.candidate_reason == DesignRules.OK:
					free += 1
					continue
				var answer := workshop.place_selected()
				var due := "it overlaps another module" if over else "it does not link to the core"
				overlaps += int(over)
				unlinked += int(not over)
				if answer != due or workshop.design.modules.size() != size or workshop.inventory.count(&"heavy_cannon") != 1:
					wrong += 1
		workshop.turn()
	_expect(overlaps > 0 and wrong == 0, "it is refused wherever it would overlap a module, and stays in the inventory (%d places, %d wrong)" % [overlaps, wrong])
	_expect(unlinked > 0 and wrong == 0, "it is refused where it touches the tank only with a closed face (%d places)" % unlinked)
	workshop.hover_face(THIN_AIR, Vector3i.UP)
	var thin := workshop.place_selected()
	_expect(thin == "it does not link to the core" and workshop.design.modules.size() == size and workshop.inventory.count(&"heavy_cannon") == 1,
		"it is refused where it touches nothing (%s)" % thin)
	var back := _mount(workshop, &"heavy_cannon", &"turret", Vector3i(0, 0, -1), cannon["cell"])
	_expect(free > 0 and back == DesignRules.OK and workshop.inventory.count(&"heavy_cannon") == 0 and workshop.design.modules.size() == size + 1,
		"and it goes back on the turret's front, one of %d places that take it" % free)
	workshop.free()


## Q02.1, in the debug hangar, where the base is locked.
func _check_the_tanks_base_lock() -> void:
	var workshop := _workshop(TANK, true)
	var size := workshop.design.modules.size()
	var kept := PackedStringArray()
	var wrong := PackedStringArray()
	for entry: Dictionary in workshop.design.modules.duplicate():
		if not entry["type"] in [&"track", &"hull", &"engine_deck", &"core"]:
			continue
		workshop.hover_face(_cells_of(entry)[0], Vector3i.UP)
		if workshop.remove_hovered() == DesignRules.BASE_REFUSAL and workshop.design.modules.size() == size:
			kept.append(entry["type"])
		else:
			wrong.append(entry["type"])
	_expect(kept.size() == 5 and wrong.is_empty(), "with the base locked the tank's %s do not come off (%d did)" % [", ".join(kept), wrong.size()])
	workshop.hover_face(_cells_of(_entry_of(workshop.design, &"heavy_cannon"))[0], Vector3i.UP)
	_expect(workshop.remove_hovered() == DesignRules.OK, "and its heavy cannon, no part of the base, does")
	workshop.free()


## Q02.2, the vehicle's roof turret.
func _check_a_stopped_roof_turret_does_not_turn() -> void:
	var arena := await _arena("vehicle")
	var player := arena.player
	arena.set_physics_process(false)
	player.set_physics_process(false)
	var turret := _module(player, &"vehicle_turret")
	_wear(player, turret, RobotModule.State.WORKING)
	while turret.cubes.size() - 1 >= ceili(turret.footprint.size() * turret.type.working_threshold):
		player.damage_cube(turret, turret.cubes[-1], turret.cubes[-1].health)
	var standing := turret.cubes.size()
	var aside := player.global_position + player.global_basis.x * 20.0 + Vector3.UP * 2.0
	for i in 30:
		player.aim_joints_at(aside, 1.0 / 60.0)
	var turned := turret.yaw
	_expect(turret.works() and absf(turned) > 0.1, "the vehicle's roof turret with %d of %d cubes turns (%.0f deg in 0.5 s)" % [
		standing, turret.footprint.size(), rad_to_deg(turned)])
	_wear(player, turret, STOPPED)
	for i in 30:
		player.aim_joints_at(player.global_position - player.global_basis.z * 20.0, 1.0 / 60.0)
	_expect(turret.yaw == turned and player.get_modules().has(turret) and player.get_weapons().size() == 1,
		"with %d it stays where it was, on, and holds its gun" % turret.cubes.size())
	arena.free()


## Q02.2, the armour that shields its neighbours: a hit of 10 on each of them,
## with the armour working and with it stopped.
func _check_stopped_armour_shields_nothing(design: String, armour_id: StringName, neighbours: Array[StringName]) -> void:
	BonusRules.enabled = true
	var arena := await _arena(design)
	var player := arena.player
	arena.set_physics_process(false)
	player.set_physics_process(false)
	var armour := _module(player, armour_id)
	_wear(player, armour, RobotModule.State.WORKING)
	while armour.cubes.size() - 1 >= ceili(armour.footprint.size() * armour.type.working_threshold):
		player.damage_cube(armour, armour.cubes[-1], armour.cubes[-1].health)
	var standing := armour.cubes.size()
	var shielded: Array[float] = []
	for id in neighbours:
		shielded.append(_lost_to_a_hit(player, _module(player, id), 10.0))
	var worked := armour.works()
	_wear(player, armour, STOPPED)
	var bare: Array[float] = []
	for id in neighbours:
		bare.append(_lost_to_a_hit(player, _module(player, id), 10.0))
	_expect(worked and shielded.all(func(lost: float) -> bool: return is_equal_approx(lost, 7.5)),
		"the %s with %d of %d cubes shields %s: a hit of 10 takes %s" % [armour_id, standing, armour.footprint.size(), neighbours, shielded])
	_expect(armour.state() == STOPPED and player.get_modules().has(armour) and bare.all(func(lost: float) -> bool: return is_equal_approx(lost, 10.0)),
		"with %d it stays on and shields nothing: a hit of 10 takes %s" % [armour.cubes.size(), bare])
	arena.free()
	BonusRules.enabled = false


## Q02.2, the ram's other use: the vehicle takes a smaller share of a blow it
## gives with its ram.
func _check_a_stopped_ram_is_no_ram() -> void:
	var arena := await _arena("vehicle")
	var player := arena.player
	arena.set_physics_process(false)
	player.set_physics_process(false)
	var ram := _module(player, &"vehicle_ram")
	var working := _lost_to_a_ram(player, ram, 20.0)
	_wear(player, ram, STOPPED)
	var stopped := _lost_to_a_ram(player, ram, 20.0)
	_expect(is_equal_approx(working, 20.0 * RamRule.RAM_SHARE), "a working ram takes %.1f of a blow of 20 it gives" % working)
	_expect(ram.state() == STOPPED and player.get_modules().has(ram), "with %d of %d cubes it has stopped and stays on" % [ram.cubes.size(), ram.footprint.size()])
	_expect_known_fail(418, is_equal_approx(stopped, 20.0 * RamRule.SELF_SHARE),
		"a stopped ram takes the share of any other block, %.1f (took %.1f)" % [20.0 * RamRule.SELF_SHARE, stopped])
	arena.free()


## Q02.3: what the vehicle loses can be collected again as it is, even a gun
## that had stopped, and unlocks nothing.
func _check_the_vehicles_own_blocks() -> void:
	var arena := await _arena("vehicle")
	var player := arena.player
	arena.set_physics_process(false)
	_wear(player, _module(player, &"vehicle_gun"), STOPPED)
	player.destroy_module(_module(player, &"vehicle_turret"))
	var types: Array[StringName] = []
	for debris in arena.salvage:
		for type in debris.module_types:
			types.append(type.id)
	_expect(types == [&"vehicle_gun"] and Unlocks.all().is_empty(),
		"the vehicle's own gun, stopped, comes off with its turret, can be collected and unlocks nothing (%s, %s)" % [types, Unlocks.all()])
	arena.set_physics_process(true)
	await _pick_up_the_salvage(arena)
	_expect(arena.inventory.count(&"vehicle_gun") == 1, "picked up, it is in the inventory: %s" % arena.inventory.summary())
	arena.free()


## Q02.4: a siege tank loses its turret ring; the player, put on top of its
## cannon, picks it up. The cannon is mounted in the workshop and fired at the
## next wave's leader. It is the only weapon: the vehicle's gun comes off for
## it, and the tank has lost its own cannon.
func _check_a_collected_cannon_in_the_next_wave(design: String) -> void:
	var arena := await _arena(design)
	var enemy := arena.get_enemies()[0]
	_put(enemy, ENEMY_AT)
	if design == "tank":
		arena.player.destroy_module(_module(arena.player, &"heavy_cannon"))
	enemy.destroy_module(_module(enemy, &"turret_ring"))
	enemy.destroy_module(enemy.get_core())
	await _physics_frames(60)
	await _pick_up_the_salvage(arena)
	var held := arena.inventory.count(&"heavy_cannon")
	arena.open_workshop()
	await _physics_frames(2)
	while arena.unlock_pick:
		arena.unlock_pick.choose(0)
		await _physics_frames(1)
	var workshop := arena.workshop
	var mounted := "no workshop"
	if workshop:
		if design == "vehicle":
			workshop.hover_face(_cells_of(_entry_of(workshop.design, &"vehicle_gun"))[0], Vector3i.UP)
			workshop.remove_hovered()
			mounted = _mount(workshop, &"heavy_cannon", &"vehicle_turret", Vector3i.UP)
		else:
			mounted = _mount(workshop, &"heavy_cannon", &"turret", Vector3i(0, 0, -1), _entry_of(load(TANK), &"heavy_cannon")["cell"])
		workshop.finish()
	while arena.leader == null and arena.phase == Arena.Phase.FIGHT:
		await physics_frame
	var player := arena.player
	var leader := arena.leader
	if leader == null or player == null or player.get_weapons().is_empty():
		_expect(false, "the %s takes a collected heavy cannon into the next wave (collected %d, mounted: %s)" % [design, held, mounted])
		arena.free()
		return
	_put(leader, ENEMY_AT)
	arena.teleport_player(PLAYER_AT, 0.0)
	await _physics_frames(2)
	var gun := player.get_weapons()[0]
	var aim := leader.get_center_global()
	for i in 120:
		player.aim_joints_at(aim, 1.0 / 60.0)
	var before := _health(leader)
	var fired := player.fire_weapons_at(aim, Layers.PLAYER_SHOTS)
	await _physics_frames(60)
	_expect(held == 1 and mounted == DesignRules.OK and arena.wave == 2 and player.get_weapons().size() == 1 and gun.type.id == &"heavy_cannon"
		and fired == 1 and _health(leader) < before,
		"the %s picks up a siege tank's heavy cannon (%d), mounts it in the workshop and fires it in wave %d: the leader loses %.1f" % [
			design, held, arena.wave, before - _health(leader)])
	arena.free()


# --- Staging.

## The health a module's robot loses to a hit on its outermost cube to the
## right, coming from the right.
func _lost_to_a_hit(robot: RobotBody, module: RobotModule, damage: float) -> float:
	var outer := module.cubes[0]
	for cube in module.cubes:
		if cube.cell.x > outer.cell.x:
			outer = cube
	var at := RobotModule.cell_center(outer.cell) + Vector3(RobotModule.CELL_SIZE * 0.5, 0.0, 0.0)
	var before := _health(robot)
	robot.take_hit(damage, robot.to_global(at), robot.global_basis * Vector3(-10.0, 0.0, 0.0))
	return before - _health(robot)


## The health a robot loses to a blow it gives with the front of its ram.
func _lost_to_a_ram(robot: RobotBody, ram: RobotModule, blow: float) -> float:
	var at := RobotModule.cell_center(ram.cubes[0].cell) - Vector3(0.0, 0.0, RobotModule.CELL_SIZE * 0.5)
	var before := _health(robot)
	robot.take_ram_share(blow, robot.to_global(at), robot.global_basis.z, 10.0)
	return before - _health(robot)


func _health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


func _module(robot: RobotBody, id: StringName) -> RobotModule:
	for module in robot.get_modules():
		if module.type.id == id:
			return module
	return null


## Takes cubes off a module, the last first, until it is in a state.
func _wear(robot: RobotBody, module: RobotModule, state: RobotModule.State) -> void:
	while module.state() != state and robot.get_modules().has(module):
		robot.damage_cube(module, module.cubes[-1], module.cubes[-1].health)


func _put(enemy: EnemyRobot, at: Vector3) -> void:
	enemy.global_position = at
	enemy.rotation.y = PI
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


## Puts the player on each piece of salvage in turn.
func _pick_up_the_salvage(arena: Arena) -> void:
	for piece: Variant in arena.salvage.duplicate():
		if is_instance_valid(piece):
			var at: Vector3 = (piece as Debris).center_global()
			arena.teleport_player(Vector3(at.x, 0.05, at.z + 0.5), 0.0)
			await _physics_frames(3)
	await _physics_frames(2)


## Mounts the inventory's module against the faces of a type of module that look
## along normal, at the first place that takes it, or only at a cell.
func _mount(workshop: Workshop, id: StringName, onto: StringName, normal: Vector3i, only_at: Variant = null) -> String:
	if not workshop.select(id):
		return "no %s in the inventory" % id
	while Workshop.FACINGS[workshop.facing_index] != RobotDesign.DEFAULT_FACING:
		workshop.turn()
	for cell in _cells_of(_entry_of(workshop.design, onto)):
		workshop.hover_face(cell, normal)
		if workshop.candidate_reason == DesignRules.OK and (only_at == null or workshop.candidate["cell"] == only_at):
			return workshop.place_selected()
	return "no face of the %s takes it" % onto


func _entry_of(design: RobotDesign, id: StringName) -> Dictionary:
	for entry in design.modules:
		if entry["type"] == id:
			return entry
	return {}


func _cells_of(entry: Dictionary) -> Array[Vector3i]:
	return RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"], entry["facing"]).footprint


## A workshop, in the tree, on a copy of a design, with an empty inventory.
func _workshop(path: String, sandbox := false) -> Workshop:
	var source: RobotDesign = load(path)
	var design := RobotDesign.new()
	design.display_name = source.display_name
	for entry: Dictionary in source.modules:
		design.modules.append(entry.duplicate())
	var workshop := Workshop.new(design, Inventory.new(), Transform3D.IDENTITY)
	workshop.sandbox = sandbox
	root.add_child(workshop)
	return workshop


## The district with the player in a design, a siege tank in the first wave and
## the leader in the next, with nothing unlocked.
func _arena(design: String) -> Arena:
	Unlocks.forget()
	var first: Array[String] = [SIEGE_TANK]
	var last: Array[String] = [LEADER]
	Arena.run_waves = [first, last]
	Arena.player_design_path = VEHICLE if design == "vehicle" else TANK
	var arena: Arena = load(DISTRICT).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	while arena.get_enemies().is_empty():
		await physics_frame
	return arena


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	_checks_run += 1
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", message])


## A rule the game breaks, by the issue that will fix it. When it holds, that is
## a failure: the check has to become an ordinary one.
func _expect_known_fail(issue: int, ok: bool, message: String) -> void:
	_checks_run += 1
	if ok:
		_failures += 1
		print("FAIL  #%d holds now, make it an ordinary check: %s" % [issue, message])
	else:
		print("KNOWN FAIL (#%d)  %s" % [issue, message])
