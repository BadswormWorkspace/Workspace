extends SceneTree

## The numbers behind docs/scrap-arena/balance-matrix.md (issue #220), worked
## out by the game's own classes from the game's own data. It changes no game
## code and no data. Run it from the game folder, with the absolute path of this
## file; it prints Markdown:
##   godot --headless --fixed-fps 60 --path . -s <this file>
##
## Duels are a lower bound: a robot stands still and every shot goes to the same
## aim point from the same side. Each shot is a ray against the target's own
## colliders, then RobotBody.take_hit with the weapon's hit, then, for a shell,
## Reactor.blast_at, as ProjectileSystem does (#344). So the hole rule, the
## shields, the blast and the loss of modules are the game's.

const SHOT_DISTANCE := 30.0
const MAX_SHOTS := 3000
const SIDES := {"front": Vector3(0, 0, -1), "side": Vector3(-1, 0, 0), "rear": Vector3(0, 0, 1)}
const DESIGNS := {
	"vehicle": "res://data/robots/vehicle.tres",
	"tank": "res://data/robots/tank.tres",
	"leader": "res://data/robots/tank_leader.tres",
}

## name -> RobotDesign, the shipped designs and the loadouts built from them.
var _designs := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(220)
	for name: String in DESIGNS:
		_designs[name] = load(DESIGNS[name])
	_print_modules()
	_build_loadouts()
	_print_loadouts()
	_print_links()
	await _print_kills()
	await _print_disarm()
	await _print_salvage()
	_print_enemy_pressure()
	quit()


# Modules.

func _types() -> Array[ModuleType]:
	var types := ModuleCatalog.all_types()
	types.sort_custom(func(a: ModuleType, b: ModuleType) -> bool: return String(a.id) < String(b.id))
	return types


func _print_modules() -> void:
	print("## modules\n")
	print("| id | kind | base | cubes | cube HP | HP | mass | HP/mass | special |")
	print("|---|---|---|---|---|---|---|---|---|")
	for type in _types():
		var special := PackedStringArray()
		if type.ram:
			special.append("ram")
		if type.shields_neighbours:
			special.append("shields")
		if type.leads_fire_control:
			special.append("fire control")
		var cubes := type.cubes.size()
		print("| %s | %s | %s | %d | %s | %s | %s | %.1f | %s |" % [type.id, ModuleType.Kind.keys()[type.kind],
			"yes" if type.base_part else "", cubes, _n(type.cube_health), _n(cubes * type.cube_health),
			_n(cubes * type.cube_mass), type.cube_health / type.cube_mass, ", ".join(special)])
	print("\n## weapons\n")
	print("| id | level | damage | of it blast | blast m | interval s | DPS | DPS paired | arc deg | pitch deg | shot m/s |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for type in _types():
		if not type.is_weapon():
			continue
		for level in range(1, RobotModule.MAX_LEVEL + 1):
			var module := RobotModule.new(type, Vector3i.ZERO, RobotDesign.DEFAULT_FACING, level)
			var blast := module.blast()
			print("| %s | %d | %s | %s | %s | %s | %.1f | %.1f | %s | %s..%s | %s |" % [type.id, level, _n(module.damage()),
				_n(blast.blast_damage if blast else 0.0), _n(type.blast_radius if blast else 0.0),
				_n(module.fire_interval()), module.damage() / module.fire_interval(),
				module.damage() * BonusRules.PAIRED_DAMAGE / module.fire_interval(), _n(type.arc_degrees),
				_n(type.min_pitch_degrees), _n(type.max_pitch_degrees), _n(type.projectile_speed)])
	print("")


# Loadouts: a shipped design with salvaged modules mounted by DesignRules.

func _build_loadouts() -> void:
	_add_loadout("vehicle+cannon", "vehicle", [&"heavy_cannon"])
	_add_loadout("vehicle+2 cannons", "vehicle", [&"heavy_cannon", &"heavy_cannon"])
	_add_loadout("vehicle+glacis", "vehicle", [&"glacis"])
	_add_loadout("vehicle+track", "vehicle", [&"track"])
	_add_loadout("vehicle+hull", "vehicle", [&"hull"])
	_add_loadout("tank+cannon", "tank", [&"heavy_cannon"])
	_add_loadout("tank+2 cannons", "tank", [&"heavy_cannon", &"heavy_cannon"])
	_add_loadout("tank+glacis", "tank", [&"glacis"])
	for name: String in _designs.keys():
		if name == "leader":
			continue
		var upgraded: RobotDesign = _designs[name].duplicate(true)
		for entry: Dictionary in upgraded.modules:
			entry["level"] = RobotModule.MAX_LEVEL
		_designs[name + " L3"] = upgraded


func _add_loadout(name: String, base: String, extra: Array) -> void:
	var design: RobotDesign = _designs[base].duplicate(true)
	for type_id: StringName in extra:
		var entry := _best_place(design, type_id)
		if entry.is_empty():
			print("loadout %s: no place for %s" % [name, type_id])
			return
		design.modules.append(entry)
	_designs[name] = design


## The place DesignRules allows that does the module most good: on the joint
## first, then with the most bonuses, then the lowest. Forward facing only.
func _best_place(design: RobotDesign, type_id: StringName) -> Dictionary:
	var type := ModuleCatalog.get_type(type_id)
	var best := {}
	var best_score := -INF
	var modules := DesignRules.modules_of(design.modules)
	for i in modules.size():
		for cell in modules[i].footprint:
			for normal in RobotGraph.DIRECTIONS:
				var entry := {"type": type_id, "facing": RobotDesign.DEFAULT_FACING, "level": 1,
					"cell": DesignRules.origin_against(type, RobotDesign.DEFAULT_FACING, cell + normal, normal)}
				if modules[i].mount:
					entry["mount"] = modules[i].mount.footprint[0]
				elif modules[i].type.is_joint() and normal == Vector3i(0, 1, 0):
					entry["mount"] = cell
				if DesignRules.check_place(design, entry) != DesignRules.OK:
					continue
				var trial := design.modules.duplicate()
				trial.append(entry)
				var built := DesignRules.modules_of(trial)
				var lowest := 1000000
				for placed in built[-1].footprint:
					lowest = mini(lowest, placed.y)
				if lowest < 0:
					continue
				BonusRules.apply(built)
				var score := 1000.0 if entry.has("mount") and type.is_weapon() else 0.0
				for module in built:
					for bit: int in [RobotModule.SHIELDED, RobotModule.PAIRED]:
						score += 10.0 if module.has_bonus(bit) else 0.0
				score -= lowest * 0.1
				if score > best_score:
					best_score = score
					best = entry
	return best


func _print_loadouts() -> void:
	print("## loadouts\n")
	print("| loadout | modules | mass | thrust | thrust - mass | top m/s | accel m/s2 | handling | DPS | HP | core HP |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for name: String in _designs:
		var modules := _modules_of(name)
		var stats := DesignStats.of(_designs[name])
		var locomotion := RobotBody.locomotion_of(modules)
		var thrust := 0.0
		var hp := 0.0
		var core_hp := 0.0
		for module in modules:
			hp += module.max_cube_health() * module.cubes.size()
			if module.type.is_core():
				core_hp = module.max_cube_health() * module.cubes.size()
			if module.type.is_locomotion():
				thrust += module.type.thrust * module.level_factor()
		print("| %s | %d | %s | %s | %s | %.1f | %.1f | %s | %.1f | %s | %s |" % [name, modules.size(),
			_n(stats["mass"]), _n(thrust), _n(thrust - stats["mass"]), stats["top_speed"], stats["acceleration"],
			ModuleType.Handling.keys()[locomotion["handling"]], stats["firepower"], _n(hp), _n(core_hp)])
	print("")


func _modules_of(name: String) -> Array[RobotModule]:
	var modules := DesignRules.modules_of(_designs[name].modules)
	BonusRules.apply(modules)
	return modules


func _print_links() -> void:
	print("## links and bonuses\n")
	for name: String in _designs:
		if name.ends_with("L3"):
			continue
		var modules := _modules_of(name)
		var links := RobotGraph.adjacency(modules)
		var lines := PackedStringArray()
		for i in modules.size():
			var near := PackedStringArray()
			for j in links[i]:
				near.append(String(modules[j].type.id))
			var bonuses := BonusRules.names(modules[i])
			lines.append("%s%s%s -> %s" % [modules[i].type.id, " (on joint)" if modules[i].mount else "",
				" [%s]" % ", ".join(bonuses) if not bonuses.is_empty() else "", ", ".join(near)])
		print("- **%s**: %s" % [name, "; ".join(lines)])
	print("")


# Duels.

## A standing robot of a design, ready to be shot at.
func _spawn(name: String) -> Dictionary:
	var world := Node3D.new()
	root.add_child(world)
	var robot := RobotBody.new()
	robot.design = _designs[name].duplicate(true)
	robot.collision_layer = Layers.ENEMIES
	robot.collision_mask = 0
	world.add_child(robot)
	var reactor := Reactor.new()
	reactor.name = "Reactor"
	world.add_child(reactor)
	await physics_frame
	await physics_frame
	return {"world": world, "robot": robot}


## Shoots a standing target until done returns true. Returns the shots it took,
## or -1 when the shots stop finding the target or reach MAX_SHOTS.
func _shoot(target: RobotBody, side: Vector3, weapon: Dictionary, aim: Callable, done: Callable) -> int:
	var reactor: Reactor = target.get_parent().get_node("Reactor")
	var blast: Reaction = weapon["blast"]
	var missed := 0
	for shot in range(1, MAX_SHOTS + 1):
		var point: Vector3 = aim.call()
		var from := point + side * SHOT_DISTANCE
		var query := PhysicsRayQueryParameters3D.create(from, point - side * SHOT_DISTANCE, Layers.ENEMIES)
		query.hit_back_faces = false
		var hit := target.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			missed += 1
			if missed > 3:
				return -1
		else:
			missed = 0
			target.take_hit(weapon["damage"], hit["position"], -side * 80.0)
			if blast:
				reactor.blast_at(hit["position"], blast, target, -side)
		if done.call():
			return shot
		await physics_frame
	return -1


func _weapon(type_id: StringName, level: int, paired := false) -> Dictionary:
	var module := RobotModule.new(ModuleCatalog.get_type(type_id), Vector3i.ZERO, RobotDesign.DEFAULT_FACING, level)
	if paired:
		module.bonuses = RobotModule.PAIRED
	return {"damage": module.hit_damage(), "blast": module.blast(), "interval": module.fire_interval()}


func _attackers() -> Dictionary:
	return {
		"gun L1": _weapon(&"vehicle_gun", 1),
		"gun L3": _weapon(&"vehicle_gun", 3),
		"cannon L1": _weapon(&"heavy_cannon", 1),
		"cannon L3": _weapon(&"heavy_cannon", 3),
	}


func _print_kills() -> void:
	print("## shots to destroy the core, aimed at the core (seconds of steady fire)\n")
	var attackers := _attackers()
	print("| target | side | %s |" % " | ".join(PackedStringArray(attackers.keys())))
	print("|---|---|%s" % "---|".repeat(attackers.size()))
	for name: String in _designs:
		for side: String in SIDES:
			var cells := PackedStringArray()
			for attacker: String in attackers:
				var spawned: Dictionary = await _spawn(name)
				var robot: RobotBody = spawned["robot"]
				var shots := await _shoot(robot, SIDES[side], attackers[attacker],
					func() -> Vector3: return robot.get_core_global(),
					func() -> bool: return not robot.alive)
				cells.append(_shots_cell(shots, attackers[attacker]["interval"]))
				spawned["world"].free()
			print("| %s | %s | %s |" % [name, side, " | ".join(cells)])
	print("")


func _print_disarm() -> void:
	print("## shots to silence every weapon, or to stop the robot, aimed at a module\n")
	var attackers := _attackers()
	print("| target | aim | side | %s |" % " | ".join(PackedStringArray(attackers.keys())))
	print("|---|---|---|%s" % "---|".repeat(attackers.size()))
	for name: String in ["vehicle", "tank", "leader", "tank+2 cannons", "vehicle+cannon"]:
		for aim: String in ["weapons", "joint", "locomotion"]:
			for side: String in SIDES:
				var cells := PackedStringArray()
				for attacker: String in attackers:
					var spawned: Dictionary = await _spawn(name)
					var robot: RobotBody = spawned["robot"]
					var whole: Array[String] = []
					robot.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void:
						if robot.alive:
							for type in debris.module_types:
								whole.append(String(type.id)))
					var shots := await _shoot(robot, SIDES[side], attackers[attacker],
						_aim_at.bind(robot, aim, SIDES[side]), _silenced.bind(robot, aim))
					var cell := _shots_cell(shots, attackers[attacker]["interval"])
					if aim == "joint" and not whole.is_empty():
						cell += " whole: " + ", ".join(PackedStringArray(whole))
					if not robot.alive:
						cell += " (core)"
					cells.append(cell)
					spawned["world"].free()
				print("| %s | %s | %s | %s |" % [name, aim, side, " | ".join(cells)])
	print("")


## The standing cube of a weapon, a joint or a locomotion module, nearest the
## side the shots come from.
func _aim_at(robot: RobotBody, aim: String, side: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_along := -INF
	for module in robot.get_modules():
		var wanted := module.type.is_weapon() if aim == "weapons" else (module.type.is_joint() if aim == "joint" else module.type.is_locomotion())
		if not wanted:
			continue
		var middle := module.footprint_center()
		for cube in module.cubes:
			var at := RobotModule.cell_center(cube.cell)
			var along := at.dot(side) * 10.0 - at.distance_squared_to(middle)
			if along > best_along:
				best_along = along
				best = robot.to_global(module.pose() * at)
	return best


func _silenced(robot: RobotBody, aim: String) -> bool:
	if not robot.alive:
		return true
	if aim != "locomotion":
		return robot.get_weapons().is_empty()
	return robot.get_mobility() <= 0.0


func _shots_cell(shots: int, interval: float) -> String:
	if shots < 0:
		return "none"
	return "%d (%.1f s)" % [shots, (shots - 1) * interval]


# Salvage, by the rule of docs/scrap-arena/salvage-rule-design.md.

func _print_salvage() -> void:
	print("## salvage from a core kill (cannon L1 from the front)\n")
	print("| target | blocks still on it | scrap they leave | scrap from those destroyed |")
	print("|---|---|---|---|")
	var cannon := _weapon(&"heavy_cannon", 1)
	for name: String in ["tank", "leader"]:
		for side: String in SIDES:
			var spawned: Dictionary = await _spawn(name)
			var robot: RobotBody = spawned["robot"]
			var left: Array[RobotModule] = []
			var scrap: Array[int] = [0]
			robot.modules_detached.connect(func(_debris: Debris, modules: Array[RobotModule]) -> void:
				if not robot.alive:
					left.append_array(modules))
			robot.scrap_detached.connect(func(debris: Debris) -> void: scrap[0] += debris.scrap)
			await _shoot(robot, SIDES[side], cannon,
				func() -> Vector3: return robot.get_core_global(),
				func() -> bool: return not robot.alive)
			var names := PackedStringArray()
			var value := 0
			for module in left:
				names.append(String(module.type.id))
				# As Arena settles them: one that has stopped leaves nothing.
				if module.works():
					value += Inventory.field_scrap(module.type, module.cubes.size())
			print("| %s (%s) | %s | %d | %d |" % [name, side, ", ".join(names), value, scrap[0]])
			spawned["world"].free()
	print("\n| design | modules | scrap to take every module to L3 |")
	print("|---|---|---|")
	var each := DesignRules.upgrade_cost(1) + DesignRules.upgrade_cost(2)
	for name: String in ["vehicle", "tank"]:
		var count: int = _designs[name].modules.size()
		print("| %s | %d | %d |" % [name, count, count * each])
	print("")


# Enemy pressure.

func _print_enemy_pressure() -> void:
	print("## what one enemy deals while it attacks\n")
	print("| enemy | damage per shot | shots per attack | seconds per attack cycle | damage per second |")
	print("|---|---|---|---|---|")
	for path: String in ["res://data/enemies/siege_tank.tres", "res://data/enemies/tank_leader.tres"]:
		var enemy: EnemyType = load(path)
		var modules := DesignRules.modules_of(enemy.design.modules)
		BonusRules.apply(modules)
		var damage := 0.0
		for module in modules:
			if module.type.is_weapon():
				damage += module.damage()
		var shots := enemy.shots_per_weapon
		var cycle := enemy.telegraph_seconds + enemy.shot_spacing * (shots - 1) + enemy.attack_cooldown
		print("| %s | %s | %d | %s | %.1f |" % [enemy.id, _n(damage), shots, _n(cycle), damage * shots / cycle])


static func _n(value: float) -> String:
	var text := "%.2f" % value
	return text.rstrip("0").rstrip(".")
