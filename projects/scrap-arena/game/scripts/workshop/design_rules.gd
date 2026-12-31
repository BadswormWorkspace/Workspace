class_name DesignRules
extends RefCounted

## Rules for editing a robot design in the workshop, as pure functions over
## RobotDesign entries: where a module can be mounted, which can come off, and
## the design of a robot as it stands after a fight. Links follow RobotGraph:
## a module counts only when it links to the core.

## Scrap an upgrade to each level costs: index 2 is the cost of level 2.
const UPGRADE_COSTS: Array[int] = [0, 0, 12, 24]

## Scrap a lost wheel costs to buy back (docs/scrap-arena/buy-back-wheels-design.md):
## what an upgrade to level 2 does.
const WHEEL_PRICE := 12

## Why an edit is refused, or OK.
const OK := ""
## Why a module that is part of a base is refused, when the base is locked.
const BASE_REFUSAL := "it is part of the base"


## The design of a robot as it stands: its remaining modules, whole again.
static func design_of(robot: RobotBody) -> RobotDesign:
	var result := RobotDesign.new()
	result.display_name = robot.design.display_name if robot.design else ""
	result.tint = robot.design.tint if robot.design else Color(1, 1, 1)
	for module in robot.get_modules():
		result.modules.append(entry_of(module))
	return result


static func entry_of(module: RobotModule) -> Dictionary:
	var entry := {"type": module.type.id, "cell": module.origin, "facing": module.facing, "level": module.level}
	if module.mount:
		# A cell the joint fills: its origin may be empty, as the tank's turret
		# ring's is, and a mount is found by the cell.
		entry["mount"] = module.mount.footprint[0]
	return entry


## The modules of design entries, with their mounts resolved as RobotBody does.
## Entries that overlap an earlier one come back as null.
static func modules_of(entries: Array[Dictionary]) -> Array[RobotModule]:
	var modules: Array[RobotModule] = []
	var by_cell := {}
	for entry in entries:
		var module := RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"],
			entry.get("facing", RobotDesign.DEFAULT_FACING), entry.get("level", 1))
		if module.footprint.any(func(cell: Vector3i) -> bool: return by_cell.has(cell)):
			modules.append(null)
			continue
		for cell in module.footprint:
			by_cell[cell] = module
		modules.append(module)
	for i in entries.size():
		if modules[i] and entries[i].has("mount"):
			var joint: RobotModule = by_cell.get(entries[i]["mount"])
			if joint and joint.type.is_joint() and not modules[i].type.is_joint():
				modules[i].mount = joint
	return modules


## OK when the entry can join the design: it overlaps nothing and links to the
## core. Otherwise the reason. With lock_base, a module that is part of a base
## cannot join (see ModuleType.base_part).
static func check_place(design: RobotDesign, entry: Dictionary, lock_base := false) -> String:
	var type := ModuleCatalog.get_type(entry["type"])
	if type == null:
		return "unknown module"
	if lock_base and type.base_part:
		return BASE_REFUSAL
	if type.is_core():
		return "a robot has one core"
	if entry.has("mount") and type.is_joint():
		return "a joint cannot sit on a joint"
	var entries := design.modules.duplicate()
	entries.append(entry)
	var modules := modules_of(entries)
	if modules[-1] == null:
		return "it overlaps another module"
	if entry.has("mount") and modules[-1].mount == null:
		return "no joint to mount it on"
	if not _linked_to_core(modules).has(modules.size() - 1):
		return "it does not link to the core"
	return OK


## OK when the module at an index can come off and leave every other module
## linked to the core. Otherwise the reason. With lock_base, a module that is
## part of a base cannot come off (see ModuleType.base_part).
static func check_remove(design: RobotDesign, index: int, lock_base := false) -> String:
	var type := ModuleCatalog.get_type(design.modules[index]["type"])
	if type == null:
		return "unknown module"
	if lock_base and type.base_part:
		return BASE_REFUSAL
	if type.is_core():
		return "the core cannot come off"
	var entries := design.modules.duplicate()
	entries.remove_at(index)
	var modules := modules_of(entries)
	var linked := _linked_to_core(modules)
	var cut := modules.size() - linked.size()
	if cut > 0:
		return "it holds %d other module%s" % [cut, "" if cut == 1 else "s"]
	return OK


## The index of the entry whose module covers a cell, or -1.
static func index_at(design: RobotDesign, cell: Vector3i) -> int:
	var modules := modules_of(design.modules)
	for i in modules.size():
		if modules[i] and modules[i].footprint.has(cell):
			return i
	return -1


## Where a module goes when mounted against a face: the cell beside the face
## and the face's outward direction, both in robot space. Its footprint sits
## flush against the face, centred on that cell across it.
static func origin_against(type: ModuleType, facing: Vector3i, beside: Vector3i, normal: Vector3i) -> Vector3i:
	var probe := RobotModule.new(type, Vector3i.ZERO, facing)
	var low := probe.footprint[0]
	var high := low
	for cell in probe.footprint:
		low = Vector3i(mini(low.x, cell.x), mini(low.y, cell.y), mini(low.z, cell.z))
		high = Vector3i(maxi(high.x, cell.x), maxi(high.y, cell.y), maxi(high.z, cell.z))
	var origin := Vector3i.ZERO
	for axis in 3:
		if normal[axis] > 0:
			origin[axis] = beside[axis] - low[axis]
		elif normal[axis] < 0:
			origin[axis] = beside[axis] - high[axis]
		else:
			origin[axis] = beside[axis] - floori((low[axis] + high[axis]) / 2.0)
	return origin


## The wheels the workshop offers to a robot that began the run with a design,
## as entries at level 1: at the places of its wheels where one can be mounted
## now, no more of them than the wheels it began with less those mounted or
## held.
static func lost_wheels(design: RobotDesign, started_with: RobotDesign, held: Inventory) -> Array[Dictionary]:
	var places := started_with.modules.filter(_is_wheel)
	var missing := places.size() - design.modules.filter(_is_wheel).size() - _wheels_held(held)
	var offers: Array[Dictionary] = []
	for place: Dictionary in places:
		if offers.size() >= missing:
			break
		var entry := {"type": place["type"], "cell": place["cell"],
			"facing": place.get("facing", RobotDesign.DEFAULT_FACING), "level": 1}
		if check_place(design, entry) == OK:
			offers.append(entry)
	return offers


## What a lost wheel costs now: WHEEL_PRICE; or all the scrap there is, even
## none, for a robot with no wheel, mounted or held, whose scrap and held
## modules would not pay for one. It could not drive to any salvage either.
static func wheel_price(design: RobotDesign, held: Inventory) -> int:
	if has_wheel(design) or _wheels_held(held) > 0:
		return WHEEL_PRICE
	var worth := held.scrap
	for entry in held.entries():
		worth += Inventory.scrap_value(entry["type"]) * int(entry["count"])
	return held.scrap if worth < WHEEL_PRICE else WHEEL_PRICE


static func has_wheel(design: RobotDesign) -> bool:
	return design.modules.any(_is_wheel)


static func _is_wheel(entry: Dictionary) -> bool:
	return ModuleCatalog.get_type(entry["type"]).is_wheel()


static func _wheels_held(held: Inventory) -> int:
	var count := 0
	for entry in held.entries():
		if _is_wheel(entry):
			count += entry["count"]
	return count


static func upgrade_cost(level: int) -> int:
	return UPGRADE_COSTS[level + 1] if level < RobotModule.MAX_LEVEL else -1


## Indices of the modules linked to the core, the core included.
static func _linked_to_core(modules: Array[RobotModule]) -> PackedInt32Array:
	var present: Array[RobotModule] = []
	var index_of := PackedInt32Array()
	for i in modules.size():
		if modules[i]:
			present.append(modules[i])
			index_of.append(i)
	for group in RobotGraph.components(present):
		for j in group:
			if present[j].type.is_core():
				var linked := PackedInt32Array()
				for k in group:
					linked.append(index_of[k])
				return linked
	return PackedInt32Array()
