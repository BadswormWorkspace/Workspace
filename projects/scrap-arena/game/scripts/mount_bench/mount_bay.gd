class_name MountBay
extends Node3D

## One bay of the mount bench (see MountBench): a fixed base standing for the
## core, the game's core module; a mount on it; a support arm on the 0.5 m grid
## that the mount carries; and the M1 cannon on the arm, at its real mass. The
## cannon is a prototype module type, kept with the prototype machines as a
## test fixture (see res://tests/fixtures/prototypes/README.md).
## The bay is a RobotBody, so a mount that gives way drops its load as robots
## drop theirs, as Debris. The rigid plate and the rotor (vertical axis, a
## turret) carry the arm on top, reaching forward, and the cannon on top of the
## arm. The hinge (horizontal axis along x, end stops at +-35 degrees) carries
## the arm on its side and the cannon beside the arm, so its axis runs past the
## cannon as a gun's trunnions do. Either way the cannon's centre of mass is
## the payload distance, 0.5 m or 1.5 m, from the mount's axis, on the same
## arm: the carried mass stays the same and only its distance changes. With the
## brace on, a rigid link joins the base to the arm and bridges the mount: a
## column behind the base up to the back of the arm, or for the hinge a block
## beside the base under the back of the arm.
## Moving mounts turn by JointMotor. A hit on the cannon breaks the mount when
## its torque about the mount's axis passes the breaking threshold. The bay's
## origin is its robot's.

enum Mount { PLATE, ROTOR, HINGE }

## The bench's module types and the cannon it carries. They are not in the
## game's data folder, so play never meets them (see register_types).
const TYPES_DIR := "res://data/mount_bench"
const CANNON_TYPE := "res://tests/fixtures/prototypes/modules/cannon.tres"
const JOINT_TYPES := {Mount.PLATE: &"bench_plate", Mount.ROTOR: &"bench_rotor", Mount.HINGE: &"bench_hinge"}
const TITLES := {Mount.PLATE: "Rigid plate", Mount.ROTOR: "Rotor", Mount.HINGE: "Hinge"}
const VIEWS := {
	Mount.PLATE: "Fixed at 0°",
	Mount.ROTOR: "Vertical axis, a turret",
	Mount.HINGE: "Horizontal axis, stops at ±35°",
}
## From the mount's axis to the cannon's centre of mass, in metres.
const DISTANCES: Array[float] = [0.5, 1.5]
const FORWARD := Vector3i(0, 0, -1)
const BASE_CELL := Vector3i(-1, 0, -1)
const MOUNT_CELL := Vector3i(-1, 2, -1)
## Where the arm, the cannon and the brace go: on top for the plate and the
## rotor, at the side for the hinge. The cannon's z is set by the distance.
const TOP_LAYOUT := {"arm": Vector3i(-1, 3, 0), "cannon": Vector3i(-1, 5, 0),
	"brace": Vector3i(-1, 1, 1), "brace_type": &"bench_brace"}
const SIDE_LAYOUT := {"arm": Vector3i(1, 2, 0), "cannon": Vector3i(3, 2, 0),
	"brace": Vector3i(1, 0, 0), "brace_type": &"bench_side_brace"}
## How bright a mount is drawn once it has given way.
const BROKEN_BRIGHTNESS := 0.3
## A hit's load is rounded to this, in newton metres, before it is compared
## with the threshold, so a load equal to the threshold holds on every mount,
## whatever the rounding of its lever arm.
const LOAD_RESOLUTION := 0.01
## The line that shows the command: how long, and how far it sits beside the
## hinge, outside the cannon, so the cannon does not hide it.
const POINTER_LENGTH := 3.2
const HINGE_POINTER_SIDE := 2.75
const POINTER_COLOR := Color(0.96, 0.92, 0.84)
const STOP_COLOR := Color(0.12, 0.12, 0.13)

var mount: Mount = Mount.ROTOR
var distance := 0.5
var braced := false
## The command, in degrees: where the bench's slider points the mounts.
var command_degrees := 65.0
## The breaking threshold, in newton metres, set by the bench. Provisional.
var break_torque := 800.0
var robot: RobotBody
var joint: RobotModule
## The moment of inertia about the mount's axis of what it carries, in
## kilogram square metres.
var inertia := 0.0
## The largest load the last hit put on the mount, as torque about its axis,
## in newton metres; negative before any hit.
var peak_load := -1.0

var _locked := false
var _broken := false
var _hit_steps := 0
var _hit_impulse := 0.0
var _pointer: Node3D


static func create(bay_mount: Mount, payload_distance := 0.5, with_brace := false) -> MountBay:
	var bay := MountBay.new()
	bay.name = String(TITLES[bay_mount]).replace(" ", "")
	bay.mount = bay_mount
	bay.distance = payload_distance
	bay.braced = with_brace
	return bay


## Adds the bench's module types and the cannon to the catalog, for this run
## only.
static func register_types() -> void:
	ModuleCatalog.register_folder(TYPES_DIR)
	ModuleCatalog.register(load(CANNON_TYPE) as ModuleType)


## A bay as a robot design, on the 0.5 m grid with every module facing forward.
static func design_for(bay_mount: Mount, payload_distance: float, with_brace: bool) -> RobotDesign:
	var layout: Dictionary = SIDE_LAYOUT if bay_mount == Mount.HINGE else TOP_LAYOUT
	var cannon_cell: Vector3i = layout["cannon"]
	cannon_cell.z = -roundi(payload_distance / RobotModule.CELL_SIZE)
	var design := RobotDesign.new()
	design.display_name = TITLES[bay_mount]
	design.add_module(&"core", BASE_CELL)
	design.add_module(JOINT_TYPES[bay_mount], MOUNT_CELL)
	design.modules.append({"type": &"bench_arm", "cell": layout["arm"], "facing": FORWARD, "mount": MOUNT_CELL})
	design.modules.append({"type": &"cannon", "cell": cannon_cell, "facing": FORWARD, "mount": MOUNT_CELL})
	if with_brace:
		design.add_module(layout["brace_type"], layout["brace"])
	return design


func _ready() -> void:
	rebuild()


func _physics_process(delta: float) -> void:
	step(delta)


func _process(_delta: float) -> void:
	if _pointer and joint:
		_pointer.basis = Basis(joint.joint_axis(), deg_to_rad(command_degrees))


## Builds the bay again, whole, from its mount, distance and brace, and frees
## what came off before. With keep_motion the mount keeps its angle and speed,
## unless the brace locks it.
func rebuild(keep_motion := false) -> void:
	var angle := 0.0
	var speed := 0.0
	if keep_motion and joint and not _broken:
		angle = joint.yaw
		speed = joint.joint_speed
	for child in get_children():
		remove_child(child)
		child.queue_free()
	robot = RobotBody.new()
	robot.name = "Robot"
	robot.collision_layer = Layers.WORLD
	robot.collision_mask = 0
	robot.design = design_for(mount, distance, braced)
	add_child(robot)
	joint = null
	for module in robot.get_modules():
		if module.type.is_joint():
			joint = module
	inertia = JointMotor.load_inertia(joint, carried_modules())
	_locked = robot.is_joint_locked(joint)
	_broken = false
	_hit_steps = 0
	peak_load = -1.0
	if not _locked:
		joint.yaw = angle
		joint.joint_speed = speed
	_place()
	robot.reset_physics_interpolation()
	_add_pointer()


## Moves the mount one physics step: any hit under way, then its motor towards
## the command. A mount that has given way, or one that cannot move, stays.
func step(delta: float) -> void:
	if joint == null or _broken:
		return
	var external := 0.0
	if _hit_steps > 0:
		_hit_steps -= 1
		var hit := _hit()
		external = JointMotor.impact_torque(joint, hit[0], hit[1])
		peak_load = maxf(peak_load, snappedf(absf(external), LOAD_RESOLUTION))
		if peak_load > break_torque:
			_give_way(hit)
			return
	JointMotor.step(joint, deg_to_rad(command_degrees), inertia, delta, external, _locked)
	_place()


## Breaks the mount, as the bench's "Break mount" button does.
func break_mount() -> void:
	if joint and not _broken:
		_give_way()


## Hits the cannon with an impulse, in newton seconds, delivered over the next
## physics steps (JointMotor.IMPACT_SECONDS). Nothing happens once the mount
## has given way.
func impact(impulse: float) -> void:
	if joint == null or _broken:
		return
	_hit_impulse = impulse
	_hit_steps = maxi(1, roundi(JointMotor.IMPACT_SECONDS * Engine.physics_ticks_per_second))
	peak_load = 0.0


func is_broken() -> bool:
	return _broken


## True when the mount cannot move: a plate, or a mount the brace bridges.
func is_locked() -> bool:
	return _locked


## The modules the mount carries and still holds.
func carried_modules() -> Array[RobotModule]:
	var carried: Array[RobotModule] = []
	if robot and joint:
		for module in robot.get_modules():
			if module.mount == joint:
				carried.append(module)
	return carried


func cannon() -> RobotModule:
	for module in carried_modules():
		if module.type.is_weapon():
			return module
	return null


func angle_degrees() -> float:
	return rad_to_deg(joint.yaw)


## Where the mount heads for under the command, in degrees: the command, held
## within its stops.
func stop_degrees() -> float:
	var stop := rad_to_deg(JointMotor.limit(joint))
	return clampf(command_degrees, -stop, stop)


func status_text() -> String:
	if _broken:
		if carried_modules().is_empty():
			return "Support and cannon detached"
		return "Mount broken · held by the brace at %.1f°" % angle_degrees()
	var text := "Actual %.1f° · stop %.0f°" % [angle_degrees(), stop_degrees()]
	if braced:
		text += " · braced, locked" if mount != Mount.PLATE else " · braced"
	return text


func load_text() -> String:
	var hit := "no hit yet" if peak_load < 0.0 else "last hit %.0f N·m" % peak_load
	return "Load inertia %.1f kg·m² · %s · breaks over %.0f N·m (provisional)" % [inertia, hit, break_torque]


## The hit under way, as [point, impulse] in robot space: at the cannon's
## centre of mass, square to its lever arm, against the way the mount's angle
## grows: from the cannon's left for the plate and the rotor, from above for
## the hinge.
func _hit() -> Array:
	var point := _cannon_centre()
	return [point, -JointMotor.tangent(joint, point) * _hit_impulse]


## The mount gives way: it stays on the base, dimmed, and the robot drops what
## no longer has a path to the core. What falls keeps the turn it had and takes
## the rest of a hit.
func _give_way(hit := []) -> void:
	var speed := joint.joint_speed
	var world_axis := robot.global_basis * joint.joint_axis()
	var pivot := robot.to_global(joint.footprint_center())
	_broken = true
	_hit_steps = 0
	var fallen: Array[Debris] = []
	var collect := func(debris: Debris, _modules: Array[RobotModule]) -> void: fallen.append(debris)
	robot.modules_detached.connect(collect)
	robot.give_way(joint)
	robot.modules_detached.disconnect(collect)
	for debris in fallen:
		debris.angular_velocity += world_axis * speed
		debris.linear_velocity += world_axis.cross(debris.center_global() - pivot) * speed
		if not hit.is_empty():
			debris.apply_impulse(robot.global_basis * (hit[1] as Vector3), robot.to_global(hit[0]) - debris.global_position)
	for cube in joint.cubes:
		joint.view.set_color(cube, joint.type.color * BROKEN_BRIGHTNESS, false)
	joint.view.upload()


func _cannon_centre() -> Vector3:
	var module := cannon()
	var sum := Vector3.ZERO
	for cube in module.cubes:
		sum += RobotModule.cell_center(cube.cell)
	return module.pose() * (sum / module.cubes.size())


func _place() -> void:
	for module in carried_modules():
		module.view.place()


## A thin line from the mount's axis that points where the command does, past
## the stops; for the hinge, its stops as well.
func _add_pointer() -> void:
	var pivot := joint.footprint_center()
	if mount == Mount.HINGE:
		pivot.x += HINGE_POINTER_SIDE
	_pointer = Node3D.new()
	_pointer.name = "Command"
	_pointer.position = pivot
	_pointer.add_child(_line(POINTER_LENGTH, 0.06, POINTER_COLOR))
	add_child(_pointer)
	if mount == Mount.HINGE:
		for side in [-1.0, 1.0]:
			var stop := Node3D.new()
			stop.name = "Stop"
			stop.position = pivot
			stop.basis = Basis(joint.joint_axis(), deg_to_rad(side * joint.type.yaw_limit_degrees))
			stop.add_child(_line(POINTER_LENGTH, 0.1, STOP_COLOR, POINTER_LENGTH - 0.8))
			add_child(stop)
	_process(0.0)


## A thin unshaded bar along -z, from start to length metres from its node.
static func _line(length: float, width: float, color: Color, start := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bar := Graybox.box_mesh_instance(Vector3(width, width, length - start), material)
	bar.position = Vector3(0.0, 0.0, -(start + length) * 0.5)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bar
