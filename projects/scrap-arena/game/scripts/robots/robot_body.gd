class_name RobotBody
extends CharacterBody3D

## A robot built from a RobotDesign. Every cube of every module has its own
## collider and health. A hit damages the cube it strikes; the module's state
## follows its cubes left (see RobotModule). A destroyed module's remaining
## cubes fall as scrap, and every module no longer linked to the core comes off
## as Debris. Losing the core destroys the robot. Modules mounted on a rotating
## joint turn with it (see aim_joints_at). The locomotion modules set the top
## speed, the acceleration and how the robot steers. Subclasses decide how the
## robot drives and aims.

signal module_state_changed(module: RobotModule, state: RobotModule.State)
signal module_destroyed(module: RobotModule)
## Emitted once per group of modules that came off.
signal modules_detached(debris: Debris, modules: Array[RobotModule])
signal destroyed

## Colour a cube fades towards as it loses health.
const WORN := Color(0.12, 0.1, 0.09)
## Brightness of a damaged module's cubes.
const DAMAGED_BRIGHTNESS := 0.55
## How far a hit point is pushed along the shot to find the cube it entered.
const HIT_PROBE := 0.05
## Gap left on each side of a cube that faces another module, so modules read
## as separate pieces.
const MODULE_GAP := 0.04

@export var design: RobotDesign

## Where shots are added; set by the arena.
var projectiles: ProjectileSystem
var alive := true
## Projectiles fired so far.
var shots_fired := 0

var _modules: Array[RobotModule] = []
var _core: RobotModule
var _mobility := 0.0
# From the strongest locomotion module; kept when the last one is lost.
var _top_speed := 9.0
var _acceleration := 40.0
var _handling := ModuleType.Handling.FREE
var _hull_turn_rate_degrees := 60.0


## A robot must appear where nothing overlaps it: a loose body caught inside
## it is pushed up by its lower cubes while it steps out of that body, and the
## two climb together without end. Arena._has_room_for_dummy checks the room.
func _ready() -> void:
	if design:
		build(design)


func _physics_process(delta: float) -> void:
	for module in _modules:
		module.cooldown = maxf(module.cooldown - delta, 0.0)


## Creates the modules of a design. A module that overlaps another, or that
## does not link to the core, is left out with a warning: the design is faulty.
func build(robot_design: RobotDesign) -> void:
	design = robot_design
	var taken := {}
	var mounts := {}
	for entry: Dictionary in robot_design.modules:
		var type := ModuleCatalog.get_type(entry["type"])
		if type == null:
			continue
		var module := RobotModule.new(type, entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING))
		if module.footprint.any(func(cell: Vector3i) -> bool: return taken.has(cell)):
			push_warning("%s: module '%s' at %s overlaps another module" % [name, type.id, module.origin])
			continue
		for cell in module.footprint:
			taken[cell] = true
		if entry.has("mount"):
			mounts[module] = entry["mount"]
		_modules.append(module)
		if type.is_core() and _core == null:
			_core = module
	for module: RobotModule in mounts:
		var joint := find_module_at(mounts[module])
		if joint and joint.type.is_joint() and joint.mount == null and not module.type.is_joint():
			module.mount = joint
		else:
			push_warning("%s: module '%s' at %s has no joint at %s to mount on" % [name, module.type.id, module.origin, mounts[module]])
	for module in _modules:
		_create_nodes(module)
	if _core and _core.mount:
		push_warning("%s: the core of '%s' should sit on the hull, not on a joint" % [name, robot_design.display_name])
	if _core == null:
		push_error("%s: design '%s' has no core" % [name, robot_design.display_name])
	for group: Array[RobotModule] in _loose_groups():
		push_warning("%s: %d modules of '%s' are not linked to the core" % [name, group.size(), robot_design.display_name])
		for module in group:
			_modules.erase(module)
			for cube in module.cubes:
				_free_cube_nodes(cube)
	_update_mobility()


func get_modules() -> Array[RobotModule]:
	return _modules.duplicate()


func get_core() -> RobotModule:
	return _core


func get_weapons() -> Array[RobotModule]:
	var weapons: Array[RobotModule] = []
	for module in _modules:
		if module.type.is_weapon():
			weapons.append(module)
	return weapons


func get_joints() -> Array[RobotModule]:
	var joints: Array[RobotModule] = []
	for module in _modules:
		if module.type.is_joint():
			joints.append(module)
	return joints


## 0 to 1: available thrust against the mass it has to move.
func get_mobility() -> float:
	return _mobility


func get_top_speed() -> float:
	return _top_speed


func get_handling() -> ModuleType.Handling:
	return _handling


## Degrees per second tracks turn the hull at full mobility.
func get_hull_turn_rate_degrees() -> float:
	return _hull_turn_rate_degrees


## Robot-space box around the standing cubes, in the design pose.
func get_bounds() -> AABB:
	var box := AABB()
	var first := true
	for module in _modules:
		for cube in module.cubes:
			var cell_box := AABB(RobotModule.cell_center(cube.cell) - Vector3.ONE * RobotModule.CELL_SIZE * 0.5,
				Vector3.ONE * RobotModule.CELL_SIZE)
			box = cell_box if first else box.merge(cell_box)
			first = false
	return box


## The middle of the robot in world space.
func get_center_global() -> Vector3:
	return to_global(get_bounds().get_center())


## The centre of the core cube in world space, where an enemy aims; the middle
## of the robot when it has no core.
func get_core_global() -> Vector3:
	if _core == null or _core.cubes.is_empty():
		return get_center_global()
	return to_global(_core.pose() * RobotModule.cell_center(_core.cubes[0].cell))


## The module whose footprint holds the cell, standing cube or not.
func find_module_at(cell: Vector3i) -> RobotModule:
	for module in _modules:
		if module.footprint.has(cell):
			return module
	return null


## How many modules are in each state, as {State: count}.
func count_states() -> Dictionary:
	var counts := {}
	for module in _modules:
		counts[module.state()] = counts.get(module.state(), 0) + 1
	return counts


## Called by the projectile system. The cube is found from where the shot
## entered, which stays right even when a cube was removed earlier this tick.
func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
	var found := find_cube_at_point(to_local(hit_position + velocity.normalized() * HIT_PROBE))
	if not found.is_empty():
		damage_cube(found[0], found[1], damage)


## The standing cube at a robot-space point, as [module, cube], or an empty
## array. Cubes on a joint are looked up where the joint has turned them; when
## two could hold the point, the one whose centre is nearer wins.
func find_cube_at_point(local: Vector3) -> Array:
	var found := []
	var nearest := INF
	var parts: Array = [null]
	parts.append_array(get_joints())
	for joint: RobotModule in parts:
		var point := local if joint == null else joint.joint_transform().affine_inverse() * local
		var cell := Vector3i(floori(point.x / RobotModule.CELL_SIZE + 0.5), floori(point.y / RobotModule.CELL_SIZE),
			floori(point.z / RobotModule.CELL_SIZE + 0.5))
		var module := find_module_at(cell)
		if module == null or module.mount != joint:
			continue
		var cube := module.cube_at(cell)
		var distance := point.distance_to(RobotModule.cell_center(cell))
		if cube and distance < nearest:
			found = [module, cube]
			nearest = distance
	return found


func damage_cube(module: RobotModule, cube: RobotModule.Cube, amount: float) -> void:
	if not alive or not _modules.has(module) or not module.cubes.has(cube) or amount <= 0.0:
		return
	cube.health -= amount
	if cube.health > 0.0:
		_paint(module, cube)
		return
	var before := module.state()
	module.cubes.erase(cube)
	_free_cube_nodes(cube)
	var after := module.state()
	if after == before:
		_fit_cubes(module)
		return
	module_state_changed.emit(module, after)
	if after == RobotModule.State.DESTROYED:
		_destroy_module(module)
		return
	_fit_cubes(module)
	for remaining in module.cubes:
		_paint(module, remaining)
	_update_mobility()


## Destroys every cube of a module, as if each had been shot away.
func destroy_module(module: RobotModule) -> void:
	for cube in module.cubes.duplicate():
		damage_cube(module, cube, cube.health)


## Fires every weapon that is ready and has the point inside its arc, then
## waits its fire interval, or a given base interval, scaled by its state.
## Returns how many shots were fired.
func fire_weapons_at(point: Vector3, collision_mask: int, ignore_cooldown := false, base_interval := -1.0) -> int:
	if not alive or projectiles == null:
		return 0
	var fired := 0
	var to_local_basis := global_basis.inverse()
	for module in _modules:
		if not module.type.is_weapon() or (module.cooldown > 0.0 and not ignore_cooldown):
			continue
		var pose := module.pose()
		var muzzle := to_global(pose * module.muzzle_local())
		var direction := muzzle.direction_to(point)
		# The arc is checked in the weapon's design pose, so a joint turns it.
		if not WeaponArc.contains(module, pose.basis.inverse() * (to_local_basis * direction)):
			continue
		if projectiles.spawn(muzzle, direction * module.type.projectile_speed, collision_mask, module.type.damage):
			module.cooldown = module.fire_interval(base_interval)
			fired += 1
	shots_fired += fired
	return fired


## Turns every rotating joint a step towards a world point, at its turn rate
## (halved while damaged) and within its limits.
func aim_joints_at(point: Vector3, delta: float) -> void:
	if not alive:
		return
	for joint in get_joints():
		var to_point := global_basis.inverse() * (point - to_global(RobotModule.cell_center(joint.origin)))
		if Vector2(to_point.x, to_point.z).length_squared() < 0.01:
			continue
		var want := atan2(-to_point.x, -to_point.z)
		var step := deg_to_rad(joint.type.joint_turn_rate_degrees) * joint.function_factor() * delta
		var turned := joint.yaw
		if joint.type.yaw_limit_degrees >= 180.0:
			turned = wrapf(joint.yaw + clampf(angle_difference(joint.yaw, want), -step, step), -PI, PI)
		else:
			turned = move_toward(joint.yaw, _within_limit(joint, want), step)
		if turned != joint.yaw:
			joint.yaw = turned
			for module in _modules:
				if module.mount == joint:
					for cube in module.cubes:
						_place_cube(module, cube)


## The yaw a limited joint should head for. A point outside its limits sends it
## to the nearer limit, and it stays on its side unless the other is clearly
## nearer, so a point straight behind does not make it swing back and forth.
static func _within_limit(joint: RobotModule, want: float) -> float:
	var limit := deg_to_rad(joint.type.yaw_limit_degrees)
	if absf(want) <= limit:
		return want
	var side := signf(joint.yaw) if joint.yaw != 0.0 else signf(want)
	var other_side := -side
	if absf(angle_difference(want, other_side * limit)) + deg_to_rad(10.0) < absf(angle_difference(want, side * limit)):
		side = other_side
	return side * limit


## Moves towards a world-space direction, scaled by mobility. A destroyed robot
## has no cubes left to stand on, so it no longer moves at all.
func drive(wish: Vector3, delta: float) -> void:
	if not alive:
		return
	var target := wish * _top_speed * _mobility
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, _acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _create_nodes(module: RobotModule) -> void:
	for cube in module.cubes:
		cube.material = Graybox.make_material(Color.WHITE)
		cube.mesh = Graybox.box_mesh_instance(Vector3.ONE * RobotModule.CELL_SIZE, cube.material)
		cube.mesh.name = "%s_%d_%d_%d" % [module.type.id, cube.cell.x, cube.cell.y, cube.cell.z]
		add_child(cube.mesh)
		cube.collider = Graybox.box_collider(Vector3.ONE * RobotModule.CELL_SIZE)
		add_child(cube.collider)
		_paint(module, cube)
	_fit_cubes(module)
	var muzzle := module.cube_at(module.muzzle_cell()) if module.type.is_weapon() else null
	if muzzle:
		# A barrel tip along the facing, so the firing direction is visible.
		var along := Vector3(module.facing).abs()
		var tip := Graybox.box_mesh_instance(Vector3.ONE * 0.25 + along * 0.25, muzzle.material)
		tip.name = "BarrelTip"
		tip.position = Vector3(module.facing) * 0.7
		muzzle.mesh.add_child(tip)


## Sizes each cube's mesh so that cubes of one module touch and a small gap
## separates them from other modules and from lost cubes.
func _fit_cubes(module: RobotModule) -> void:
	for cube in module.cubes:
		var low := Vector3.ONE * (RobotModule.CELL_SIZE * 0.5 - MODULE_GAP)
		var high := low
		for axis in 3:
			var step := Vector3i.ZERO
			step[axis] = 1
			if module.cube_at(cube.cell + step):
				high[axis] = RobotModule.CELL_SIZE * 0.5
			if module.cube_at(cube.cell - step):
				low[axis] = RobotModule.CELL_SIZE * 0.5
		(cube.mesh.mesh as BoxMesh).size = low + high
		cube.mesh_offset = (high - low) * 0.5
		_place_cube(module, cube)


## Puts a cube's mesh and collider where its module's joint has turned it.
func _place_cube(module: RobotModule, cube: RobotModule.Cube) -> void:
	var pose := module.pose()
	var center := RobotModule.cell_center(cube.cell)
	cube.mesh.transform = pose * Transform3D(Basis.IDENTITY, center + cube.mesh_offset)
	cube.collider.transform = pose * Transform3D(Basis.IDENTITY, center)


## Colours a cube from its module's type and state and its own health.
func _paint(module: RobotModule, cube: RobotModule.Cube) -> void:
	var base := module.type.color * (design.tint if design else Color.WHITE)
	var color := base.lerp(WORN, (1.0 - clampf(cube.health / module.type.cube_health, 0.0, 1.0)) * 0.7)
	if module.state() == RobotModule.State.DAMAGED:
		color = color * DAMAGED_BRIGHTNESS
	color.a = 1.0
	cube.material.albedo_color = color


## Takes a cube's nodes out now, so a second shot in the same tick cannot hit it.
func _free_cube_nodes(cube: RobotModule.Cube) -> void:
	for node: Node3D in [cube.collider, cube.mesh]:
		if node and node.get_parent():
			node.get_parent().remove_child(node)
			node.queue_free()
	cube.collider = null
	cube.mesh = null


func _destroy_module(module: RobotModule) -> void:
	if not module.cubes.is_empty():
		_detach_cubes(module.cubes.duplicate(), [], module.cubes.size(), module.mass())
		module.cubes.clear()
	_modules.erase(module)
	module_destroyed.emit(module)
	if module == _core:
		_core = null
		_destroy()
		return
	for group: Array[RobotModule] in _loose_groups():
		_detach_modules(group)
	_update_mobility()


## The groups of modules with no link to the core.
func _loose_groups() -> Array[Array]:
	var core_index := _modules.find(_core)
	var loose: Array[Array] = []
	for group in RobotGraph.components(_modules):
		if core_index < 0 or not group.has(core_index):
			loose.append(_modules_at(group))
	return loose


func _modules_at(indices: PackedInt32Array) -> Array[RobotModule]:
	var result: Array[RobotModule] = []
	for i in indices:
		result.append(_modules[i])
	return result


func _detach_modules(group: Array[RobotModule]) -> void:
	var cubes: Array[RobotModule.Cube] = []
	var types: Array[ModuleType] = []
	var mass := 0.0
	for module in group:
		_modules.erase(module)
		types.append(module.type)
		cubes.append_array(module.cubes)
		mass += module.mass()
	var debris := _detach_cubes(cubes, types, 0, mass)
	modules_detached.emit(debris, group)


## Moves cubes from the robot to a new Debris body and pushes it away.
func _detach_cubes(cubes: Array[RobotModule.Cube], types: Array[ModuleType], scrap: int, mass: float) -> Debris:
	var debris := Debris.new()
	debris.name = "Debris"
	debris.collision_layer = Layers.PROPS
	debris.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	debris.module_types = types
	debris.scrap_cubes = scrap
	debris.mass = maxf(mass, 1.0)
	var center := Vector3.ZERO
	for cube in cubes:
		center += cube.collider.position
	get_parent().add_child(debris)
	debris.global_transform = global_transform
	for cube in cubes:
		cube.mesh.reparent(debris, true)
		cube.collider.reparent(debris, true)
	debris.reset_physics_interpolation()
	# Push the pieces away from the robot's middle, and a little up.
	if not cubes.is_empty():
		var outward := global_basis * (center / cubes.size() - Vector3(0.0, 1.0, 0.0))
		debris.linear_velocity = velocity + outward.normalized() * 2.0 + Vector3.UP * 2.0
	return debris


func _destroy() -> void:
	alive = false
	# Read every group before detaching: detaching changes the indices.
	var groups: Array[Array] = []
	for group in RobotGraph.components(_modules):
		groups.append(_modules_at(group))
	for group: Array[RobotModule] in groups:
		_detach_modules(group)
	_modules.clear()
	_mobility = 0.0
	collision_layer = 0
	velocity = Vector3.ZERO
	destroyed.emit()


func _update_mobility() -> void:
	var thrust := 0.0
	var mass := 0.0
	var strongest: RobotModule
	for module in _modules:
		mass += module.mass()
		if module.type.is_locomotion():
			thrust += module.type.thrust * module.function_factor()
			if strongest == null or module.type.thrust > strongest.type.thrust:
				strongest = module
	_mobility = clampf(thrust / mass, 0.0, 1.0) if mass > 0.0 else 0.0
	if strongest:
		_top_speed = strongest.type.top_speed
		_acceleration = strongest.type.acceleration
		_handling = strongest.type.handling
		_hull_turn_rate_degrees = strongest.type.turn_rate_degrees
