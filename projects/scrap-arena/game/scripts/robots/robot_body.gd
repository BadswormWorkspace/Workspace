class_name RobotBody
extends CharacterBody3D

## A robot built from a RobotDesign. Every cube of every module has its own
## health; each module is one mesh with a few box colliders (see ModuleView).
## A hit damages the cube it strikes; the module's state
## follows its cubes left (see RobotModule). A destroyed module's remaining
## cubes fall as scrap, and every module no longer linked to the core comes off
## as Debris. Losing the core destroys the robot. Modules mounted on a rotating
## joint turn with it (see aim_joints_at). A joint can also give way without
## being destroyed (see give_way), which only the mount bench does. The
## locomotion modules set the top speed, the acceleration and how the robot
## steers. Subclasses decide how the robot drives and aims.

signal module_state_changed(module: RobotModule, state: RobotModule.State)
signal module_destroyed(module: RobotModule)
## Emitted once per group of modules that came off.
signal modules_detached(debris: Debris, modules: Array[RobotModule])
## The cubes left of a destroyed module came off as scrap.
signal scrap_detached(debris: Debris)
signal destroyed
## One of its weapons fired: emitted once for each projectile that leaves, so
## a fan of shots emits it several times in a tick. The muzzle is in world
## space, and the direction, of length 1, is the projectile's. For what a shot
## shows and sounds like: every robot emits it, the player's as an enemy's.
signal weapon_fired(weapon: RobotModule, muzzle: Vector3, direction: Vector3)

## How fast a gun tilts, in degrees a second.
const ELEVATION_DEGREES_PER_SECOND := 90.0
## Colour a cube fades towards as it loses health.
const WORN := Color(0.12, 0.1, 0.09)
## Brightness of a stopped module's cubes.
const DAMAGED_BRIGHTNESS := 0.55
## How far a hit point is pushed along the shot to find the cube it entered:
## the hole rule's (HoleRule.PROBE), which digs robots and building pieces
## alike. Named here too for the robots' suites, which probe as take_hit does.
const HIT_PROBE := HoleRule.PROBE
## Speed at which a destroyed cube's fragment leaves along the shot.
const FRAGMENT_SPEED := 3.0
## How a robot moves before it has a locomotion module, and after it loses its
## last one: the speeds it keeps (see locomotion_of).
const DEFAULT_TOP_SPEED := 9.0
const DEFAULT_ACCELERATION := 40.0
const DEFAULT_HANDLING := ModuleType.Handling.FREE
const DEFAULT_TURN_RATE_DEGREES := 60.0

@export var design: RobotDesign

## Where shots are added; set by the arena.
var projectiles: ProjectileSystem
var alive := true
## Projectiles fired so far.
var shots_fired := 0

var _modules: Array[RobotModule] = []
var _module_at_cell := {}
var _core: RobotModule
var _mobility := 0.0
# From the strongest locomotion module; kept when the last one is lost.
var _top_speed := DEFAULT_TOP_SPEED
var _acceleration := DEFAULT_ACCELERATION
var _handling := DEFAULT_HANDLING
var _hull_turn_rate_degrees := DEFAULT_TURN_RATE_DEGREES
# The joints that have given way, in no order. None in play.
var _given_way: Array[RobotModule] = []


## A robot must appear where nothing overlaps it: a loose body caught inside
## it is pushed up by its lower cubes while it steps out of that body, and the
## two climb together without end. Arena._has_room_for_dummy checks the room.
##
## Only the world carries a robot that stands on it. A loose piece does not: a
## robot that drives over one drags it along, and carried by it would go faster
## at each step, up to many times its top speed (issue #168). A robot
## standing on another robot is not carried along by it: otherwise one that
## ends up on top of another rides it, and is flung with it when it is moved.
func _ready() -> void:
	platform_floor_layers = Layers.WORLD
	if design:
		build(design)


func _physics_process(delta: float) -> void:
	for module in _modules:
		module.cooldown = maxf(module.cooldown - delta, 0.0)


## True when it is as a new robot of its design would be: alive, every module
## of the design there with every cube at full health, and no joint given way.
func is_whole() -> bool:
	if not alive or not _given_way.is_empty() or design == null or _modules.size() != design.modules.size():
		return false
	for module in _modules:
		if module.state() != RobotModule.State.INTACT:
			return false
		for cube in module.cubes:
			if cube.health < module.max_cube_health():
				return false
	return true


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
		var module := RobotModule.new(type, entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING), entry.get("level", 1))
		if module.footprint.any(func(cell: Vector3i) -> bool: return taken.has(cell)):
			push_warning("%s: module '%s' at %s overlaps another module" % [name, type.id, module.origin])
			continue
		for cell in module.footprint:
			taken[cell] = true
		if entry.has("mount"):
			mounts[module] = entry["mount"]
		_modules.append(module)
		for cell in module.footprint:
			_module_at_cell[cell] = module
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
			_forget(module)
			module.view.free_nodes()
			module.view = null
	_update_function()


func get_modules() -> Array[RobotModule]:
	return _modules.duplicate()


## Health left in the core's cubes.
func core_health() -> float:
	var health := 0.0
	if _core:
		for cube in _core.cubes:
			health += cube.health
	return health


## Health the core's cubes hold when whole, at its level.
func core_max_health() -> float:
	return _core.max_cube_health() * _core.type.cubes.size() if _core else 0.0


func get_core() -> RobotModule:
	return _core


## The weapons that can fire: one that has stopped (RobotModule.works) is still
## on the robot, but is none of them.
func get_weapons() -> Array[RobotModule]:
	var weapons: Array[RobotModule] = []
	for module in _modules:
		if module.type.is_weapon() and module.works():
			weapons.append(module)
	return weapons


func get_joints() -> Array[RobotModule]:
	var joints: Array[RobotModule] = []
	for module in _modules:
		if module.type.is_joint():
			joints.append(module)
	return joints


## What its modules weigh together.
func get_mass() -> float:
	var mass := 0.0
	for module in _modules:
		mass += module.mass()
	return mass


## 0 to 1: available thrust against the mass it has to move.
func get_mobility() -> float:
	return _mobility


func get_top_speed() -> float:
	return _top_speed


## How fast its locomotion speeds it up, in metres per second each second.
func get_acceleration() -> float:
	return _acceleration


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


## Where an enemy aims, in world space: the centre of the standing core cube
## nearest the middle of the core, so the line of fire crosses cubes rather
## than the seams between them; the middle of the robot when it has no core.
func get_core_global() -> Vector3:
	if _core == null or _core.cubes.is_empty():
		return get_center_global()
	var middle := _core.footprint_center()
	var best := RobotModule.cell_center(_core.cubes[0].cell)
	for cube in _core.cubes:
		var center := RobotModule.cell_center(cube.cell)
		if center.distance_squared_to(middle) < best.distance_squared_to(middle) - 0.0001:
			best = center
	return to_global(_core.pose() * best)


## The module whose footprint holds the cell, standing cube or not.
func find_module_at(cell: Vector3i) -> RobotModule:
	return _module_at_cell.get(cell)


func _forget(module: RobotModule) -> void:
	_modules.erase(module)
	_given_way.erase(module)
	for cell in module.footprint:
		if _module_at_cell.get(cell) == module:
			_module_at_cell.erase(cell)


## How many modules are in each state, as {State: count}.
func count_states() -> Dictionary:
	var counts := {}
	for module in _modules:
		counts[module.state()] = counts.get(module.state(), 0) + 1
	return counts


## Called by the projectile system. The shot damages the cube it enters, found
## from where it entered, which stays right even when a cube was removed
## earlier this tick. Damage left over once that cube is destroyed goes on to
## the standing cubes nearest the hit, deeper along the shot sooner than to the
## sides, until it runs out: a strong shot digs a hole, a weak one a dent.
func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
	var direction := (global_basis.inverse() * velocity).normalized()
	var entry := to_local(hit_position) + direction * HoleRule.PROBE
	var left := damage
	var found := find_cube_at_point(entry)
	if not found.is_empty():
		left -= _deal(found[0], found[1], left, velocity)
	if left <= 0.0 or not alive:
		return
	for target: Array in _cubes_near(entry, direction):
		var module: RobotModule = target[1]
		var cube: RobotModule.Cube = target[2]
		if not alive or left <= 0.0:
			return
		if _modules.has(module) and module.cubes.has(cube):
			left -= _deal(module, cube, left, velocity)


## Takes this robot's own share of a blow it gave by ramming something at a
## point, met at closing speed on a face whose normal points back at it (see
## RamRule): less where its cubes there are a ram's.
func take_ram_share(blow: float, at: Vector3, normal: Vector3, closing: float) -> void:
	var struck := _module_struck(to_local(at), global_basis.inverse() * normal)
	var share := RamRule.RAM_SHARE if struck and struck.type.ram else RamRule.SELF_SHARE
	take_hit(blow * share, at, normal * closing)


## The module whose cube a blow at a robot-space point, coming in along
## inward, strikes first: the cube there, or the nearest, as take_hit finds it.
func _module_struck(local: Vector3, inward: Vector3) -> RobotModule:
	var entry := local + inward.normalized() * HIT_PROBE
	var found := find_cube_at_point(entry)
	if not found.is_empty():
		return found[0]
	var near := _cubes_near(entry, inward.normalized())
	return near[0][1] if not near.is_empty() else null


## Damages a cube and returns how much of the damage it used up. A shielded
## module takes only part of what reaches it, and uses up as much more.
func _deal(module: RobotModule, cube: RobotModule.Cube, amount: float, push: Vector3) -> float:
	var factor := module.damage_taken_factor()
	var taken := minf(amount * factor, cube.health)
	damage_cube(module, cube, amount * factor, push)
	return taken / factor


## The standing cubes within reach of a hit (HoleRule.REACH), nearest first
## by HoleRule.distance, as [distance, module, cube]: distance along the shot
## counted at HoleRule.DEPTH_WEIGHT and nothing behind the surface.
func _cubes_near(entry: Vector3, direction: Vector3) -> Array:
	var near := []
	for module in _modules:
		var pose := module.pose()
		for cube in module.cubes:
			var distance := HoleRule.distance(pose * RobotModule.cell_center(cube.cell) - entry, direction, RobotModule.CELL_SIZE)
			if distance <= HoleRule.REACH:
				near.append([distance, module, cube])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return near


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
		var cell := RobotModule.cell_at(point)
		var module := find_module_at(cell)
		if module == null or module.mount != joint or module.elevation != 0.0:
			continue
		var cube := module.cube_at(cell)
		var distance := point.distance_to(RobotModule.cell_center(cell))
		if cube and distance < nearest:
			found = [module, cube]
			nearest = distance
	# A tilted gun's cubes are looked up in its own pose.
	for module in _modules:
		if module.elevation == 0.0:
			continue
		var point := module.pose().affine_inverse() * local
		var cell := RobotModule.cell_at(point)
		var cube := module.cube_at(cell)
		var distance := point.distance_to(RobotModule.cell_center(cell))
		if cube and distance < nearest:
			found = [module, cube]
			nearest = distance
	return found


## Takes health from one cube. A cube left with none breaks off as a fragment,
## pushed along the given direction, such as a shot's velocity. A module that
## breaks by sections is destroyed at once when that leaves a section empty.
func damage_cube(module: RobotModule, cube: RobotModule.Cube, amount: float, push := Vector3.ZERO) -> void:
	if not alive or not _modules.has(module) or not module.cubes.has(cube) or amount <= 0.0:
		return
	cube.health -= amount
	if cube.health > 0.0:
		_paint(module, cube)
		return
	var before := module.state()
	module.cubes.erase(cube)
	_break_off(module, cube, push)
	module.view.rebuild_colliders(self)
	var after := RobotModule.State.DESTROYED if module.is_cut() else module.state()
	if after == before:
		return
	module_state_changed.emit(module, after)
	if after == RobotModule.State.DESTROYED:
		_destroy_module(module)
		return
	for remaining in module.cubes:
		_paint(module, remaining, false)
	module.view.upload()
	_update_function()


## Destroys every cube of a module, as if each had been shot away.
func destroy_module(module: RobotModule) -> void:
	for cube in module.cubes.duplicate():
		damage_cube(module, cube, cube.health)


## Fires every weapon that is ready and has the point inside its arc, then
## waits its fire interval, or a given base interval.
## Returns how many shots were fired.
func fire_weapons_at(point: Vector3, collision_mask: int, ignore_cooldown := false, base_interval := -1.0) -> int:
	if not alive or projectiles == null:
		return 0
	var fired := 0
	var to_local_basis := global_basis.inverse()
	for module in get_weapons():
		if module.cooldown > 0.0 and not ignore_cooldown:
			continue
		var muzzle := to_global(module.pose() * module.muzzle_local())
		var direction := muzzle.direction_to(point)
		# The arc is checked in the weapon's design pose, so a joint turns it
		# and tilting the gun does not move it.
		if not WeaponArc.contains(module, module.mount_pose().basis.inverse() * (to_local_basis * direction)):
			continue
		if projectiles.spawn(muzzle, direction * module.type.projectile_speed, collision_mask,
				module.hit_damage(), module.blast()):
			module.cooldown = module.fire_interval(base_interval)
			fired += 1
			weapon_fired.emit(module, muzzle, direction)
	shots_fired += fired
	return fired


## Turns every rotating joint a step towards a world point, at its turn rate
## and within its limits. Only rotors about the vertical aim; a hinge or a
## plate, and a joint that has stopped or given way, stay where they are.
## JointMotor drives the mount bench's joints instead.
func aim_joints_at(point: Vector3, delta: float) -> void:
	if not alive:
		return
	for joint in get_joints():
		if joint.type.joint_kind != ModuleType.JointKind.ROTOR or joint.type.joint_axis != Vector3i.ZERO \
				or _given_way.has(joint) or not joint.works():
			continue
		var to_point := global_basis.inverse() * (point - to_global(joint.footprint_center()))
		if Vector2(to_point.x, to_point.z).length_squared() < 0.01:
			continue
		var want := atan2(-to_point.x, -to_point.z)
		var step := deg_to_rad(joint.type.joint_turn_rate_degrees) * joint.level_factor() * delta
		var turned := joint.yaw
		if joint.type.yaw_limit_degrees >= 180.0:
			turned = wrapf(joint.yaw + clampf(angle_difference(joint.yaw, want), -step, step), -PI, PI)
		else:
			turned = move_toward(joint.yaw, _within_limit(joint, want), step)
		if turned != joint.yaw:
			joint.yaw = turned
			for module in _modules:
				if module.mount == joint:
					module.view.place()


## Tilts every working gun a step towards a world point, within what it
## shoots. Only the player's robot calls it.
func aim_weapons_at(point: Vector3, delta: float) -> void:
	if not alive:
		return
	var step := deg_to_rad(ELEVATION_DEGREES_PER_SECOND) * delta
	for weapon in get_weapons():
		var wanted := weapon.elevation_towards(weapon.mount_pose().affine_inverse() * to_local(point))
		var tilted := move_toward(weapon.elevation, wanted, step)
		if tilted != weapon.elevation:
			weapon.elevation = tilted
			weapon.view.place()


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
	var target := wish * _top_speed * _mobility
	move_with(Vector3(velocity.x, 0.0, velocity.z).move_toward(target, _acceleration * delta), delta)


## Moves with a world-space horizontal velocity, falling while off the floor.
## A destroyed robot no longer moves at all.
func move_with(horizontal: Vector3, delta: float) -> void:
	if not alive:
		return
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _create_nodes(module: RobotModule) -> void:
	module.view = ModuleView.new(module, self, model_pieces(module.type))
	for cube in module.cubes:
		_paint(module, cube, false)
	module.view.upload()


## The meshes of a type's model, by the module-space cell they belong to.
static var _pieces_by_type := {}


static func model_pieces(type: ModuleType) -> Dictionary:
	if type.model == null:
		return {}
	if _pieces_by_type.has(type.model):
		return _pieces_by_type[type.model]
	var pieces := {}
	var scene := type.model.instantiate()
	for node in scene.find_children("cell_*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("_")
		if parts.size() == 4:
			pieces[Vector3i(parts[1].to_int(), parts[2].to_int(), parts[3].to_int())] = (node as MeshInstance3D).mesh
	scene.free()
	_pieces_by_type[type.model] = pieces
	return pieces


## Colours a cube from its module's type and state and its own health. A box
## takes its module's colour; a piece of a model keeps its own and is darkened.
func _paint(module: RobotModule, cube: RobotModule.Cube, upload := true) -> void:
	var tint := design.tint if design else Color.WHITE
	var base := tint if module.view.has_piece(cube) else module.type.color * tint
	var color := base.lerp(WORN, (1.0 - clampf(cube.health / module.max_cube_health(), 0.0, 1.0)) * 0.7)
	if module.state() == RobotModule.State.DAMAGED:
		color = color * DAMAGED_BRIGHTNESS
	color.a = 1.0
	module.view.set_color(cube, color, upload)


## Hides a destroyed cube and sends a copy of it off as a fragment.
func _break_off(module: RobotModule, cube: RobotModule.Cube, push: Vector3) -> void:
	module.view.hide_cube(cube)
	var mesh := module.view.cube_mesh(cube)
	if get_parent() == null or mesh == null:
		return
	var push_velocity := push.normalized() * FRAGMENT_SPEED if not push.is_zero_approx() else Vector3.ZERO
	CubeFragment.break_off(self, module.view.cube_transform(cube), mesh, push_velocity,
		module.type.cube_mass)


func _destroy_module(module: RobotModule) -> void:
	if module.cubes.is_empty():
		module.view.free_nodes()
		module.view = null
	else:
		if module == _core:
			module.view.burn()
		var scrap := _detach([module], [], Inventory.field_scrap(module.type, module.cubes.size()))
		module.cubes.clear()
		scrap_detached.emit(scrap)
	_forget(module)
	module_destroyed.emit(module)
	if module == _core:
		_core = null
		_destroy()
		return
	for group: Array[RobotModule] in _loose_groups():
		_detach_modules(group)
	_update_function()


## Breaks a joint's hold on what it carries, as when a mount gives way: the
## joint stays on its carrier, and every module left with no path to the core
## comes off as Debris. A module that a brace links to the core keeps that
## path and stays. Returns false for a module that is not a joint of this
## robot, or one that has given way already.
func give_way(joint: RobotModule) -> bool:
	if not alive or not _modules.has(joint) or not joint.type.is_joint() or _given_way.has(joint):
		return false
	_given_way.append(joint)
	joint.joint_speed = 0.0
	for group: Array[RobotModule] in _loose_groups():
		_detach_modules(group)
	_update_function()
	return true


func has_given_way(joint: RobotModule) -> bool:
	return _given_way.has(joint)


## True when a joint cannot move: a rigid plate, or a joint whose load a brace
## links back to its own side (see RobotGraph.is_bridged).
func is_joint_locked(joint: RobotModule) -> bool:
	if joint.type.joint_kind == ModuleType.JointKind.PLATE:
		return true
	return RobotGraph.is_bridged(_modules, _modules.find(joint), _given_way_indices())


func _given_way_indices() -> PackedInt32Array:
	var indices := PackedInt32Array()
	for joint in _given_way:
		indices.append(_modules.find(joint))
	return indices


## The groups of modules with no link to the core.
func _loose_groups() -> Array[Array]:
	var core_index := _modules.find(_core)
	var loose: Array[Array] = []
	for group in RobotGraph.components(_modules, _given_way_indices()):
		if core_index < 0 or not group.has(core_index):
			loose.append(_modules_at(group))
	return loose


func _modules_at(indices: PackedInt32Array) -> Array[RobotModule]:
	var result: Array[RobotModule] = []
	for i in indices:
		result.append(_modules[i])
	return result


func _detach_modules(group: Array[RobotModule]) -> void:
	var types: Array[ModuleType] = []
	var levels: Array[int] = []
	for module in group:
		_forget(module)
		types.append(module.type)
		levels.append(module.level)
	var debris := _detach(group, types, 0)
	debris.module_levels = levels
	modules_detached.emit(debris, group)


## Moves modules' meshes and colliders from the robot to a new Debris body and
## pushes it away.
func _detach(group: Array[RobotModule], types: Array[ModuleType], scrap: int) -> Debris:
	var debris := Debris.new()
	debris.name = "Debris"
	debris.collision_layer = Layers.PROPS
	debris.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES | Layers.ON_ROBOTS
	debris.module_types = types
	debris.scrap = scrap
	var mass := 0.0
	var center := Vector3.ZERO
	var count := 0
	for module in group:
		mass += module.mass()
		for cube in module.cubes:
			center += module.pose() * RobotModule.cell_center(cube.cell)
			count += 1
	debris.mass = maxf(mass, 1.0)
	if count > 0:
		debris.local_center = center / count
		var reach := 0.0
		for module in group:
			for cube in module.cubes:
				var point := module.pose() * RobotModule.cell_center(cube.cell)
				debris.cube_points.append(point)
				reach = maxf(reach, debris.local_center.distance_to(point))
		debris.radius = reach + RobotModule.CELL_SIZE * 0.87
	get_parent().add_child(debris)
	debris.global_transform = global_transform
	for module in group:
		module.view.move_to(debris)
		module.view = null
	debris.reset_physics_interpolation()
	# Push the pieces away from the robot's middle, and a little up.
	if count > 0:
		var outward := global_basis * (center / count - Vector3(0.0, 1.0, 0.0))
		debris.linear_velocity = velocity + outward.normalized() * 2.0 + Vector3.UP * 2.0
	return debris


func _destroy() -> void:
	alive = false
	for module in _modules:
		module.view.burn()
	# Read every group before detaching: detaching changes the indices.
	var groups: Array[Array] = []
	for group in RobotGraph.components(_modules, _given_way_indices()):
		groups.append(_modules_at(group))
	for group: Array[RobotModule] in groups:
		_detach_modules(group)
	_modules.clear()
	_module_at_cell.clear()
	_given_way.clear()
	_mobility = 0.0
	collision_layer = 0
	velocity = Vector3.ZERO
	destroyed.emit()


## After the modules are built, or one changes state or leaves: the bonuses
## every module holds, and how the robot moves.
func _update_function() -> void:
	BonusRules.apply(_modules)
	_update_mobility()


## How a robot with these modules moves, as a dictionary: "mobility" (0 to 1,
## the thrust of its working locomotion modules against its mass), and
## "top_speed", "acceleration", "handling" and "turn_rate_degrees" of its strongest
## locomotion module (the first, among equals). "has_locomotion" is whether
## it has one; without, the speeds are the DEFAULT_ ones and the mobility is 0.
## The robot's own numbers and the debug hangar's stats both come from here.
static func locomotion_of(modules: Array[RobotModule]) -> Dictionary:
	var thrust := 0.0
	var mass := 0.0
	var strongest: RobotModule
	for module in modules:
		mass += module.mass()
		if module.type.is_locomotion():
			if module.works():
				thrust += module.type.thrust * module.level_factor()
			if strongest == null or module.type.thrust > strongest.type.thrust:
				strongest = module
	var result := {
		"mobility": clampf(thrust / mass, 0.0, 1.0) if mass > 0.0 else 0.0,
		"top_speed": DEFAULT_TOP_SPEED,
		"acceleration": DEFAULT_ACCELERATION,
		"handling": DEFAULT_HANDLING,
		"turn_rate_degrees": DEFAULT_TURN_RATE_DEGREES,
		"has_locomotion": strongest != null,
	}
	if strongest:
		result["top_speed"] = strongest.type.top_speed
		result["acceleration"] = strongest.type.acceleration
		result["handling"] = strongest.type.handling
		result["turn_rate_degrees"] = strongest.type.turn_rate_degrees
	return result


func _update_mobility() -> void:
	var locomotion := locomotion_of(_modules)
	_mobility = locomotion["mobility"]
	# The speeds of the last locomotion module stay when it is lost.
	if locomotion["has_locomotion"]:
		_top_speed = locomotion["top_speed"]
		_acceleration = locomotion["acceleration"]
		_handling = locomotion["handling"]
		_hull_turn_rate_degrees = locomotion["turn_rate_degrees"]
