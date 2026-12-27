extends SceneTree

## Mount bench checks: the owner's mount rules, on the same cannon carried by a
## rigid plate, a rotor and a hinge (scenes/mount_bench.tscn). The same mass
## farther from the axis turns more slowly; the hinge keeps within its stops
## and the plate never turns; a brace bridging a moving joint locks it; a joint
## that gives way drops what no longer has a path to the core, and keeps what
## a brace still holds; a hit breaks a joint when its torque about the joint
## passes the provisional threshold. The new rules are opt-in: no game module
## uses them. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_mount_bench.gd
## Prints one line per check and exits with code 0 only when all pass.

const BENCH_SCENE := "res://scenes/mount_bench.tscn"
const STEP := 1.0 / 60.0
## The step the response is measured on, as in the approved HTML bench.
const STEP_DEGREES := 65.0
## Long enough for the slowest bay to settle, in physics steps.
const SETTLE_STEPS := 600
## The threshold and the impulses the impact checks use, as the bench's
## defaults: provisional values, not settled ones.
const THRESHOLD := 800.0
const IMPULSE := 40.0
const MOUNTS: Array[MountBay.Mount] = [MountBay.Mount.PLATE, MountBay.Mount.ROTOR, MountBay.Mount.HINGE]

var _failures := 0
var _world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	MountBay.register_types()
	_build_world()
	await _physics_frames(2)

	_check_game_types_keep_todays_rules()
	_check_the_same_cannon_on_three_mounts()
	_check_the_cannon_sits_at_the_payload_distance()
	_check_inertia_grows_with_distance_at_equal_mass()
	_check_farther_out_responds_more_slowly()
	_check_the_hinge_stays_within_its_stops()
	_check_the_plate_stays_at_zero()
	_check_a_brace_locks_a_moving_joint()
	_check_breaking_an_unbraced_joint_detaches_support_and_cannon()
	await _check_the_detached_pieces_fall()
	_check_breaking_a_braced_joint_detaches_nothing()
	_check_the_graph_keeps_a_branch_with_an_alternate_path()
	_check_an_impact_breaks_only_over_the_threshold()
	_check_the_same_impulse_breaks_farther_out_first()
	await _check_the_bench_scene_has_its_controls()
	await _check_reverse_and_reset()
	_world.free()

	print("mount bench: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The game's designs keep today's rotor and graph rule because no module type
## of the game turns on them: every one is a rotor about the vertical with no
## motor, and none is a brace. The same holds for the prototype machines'
## types, test fixtures since M2 stage 4b, on which the M1 checks run.
func _check_game_types_keep_todays_rules() -> void:
	var odd: Array[StringName] = []
	for folder: String in ["res://data/modules", "res://tests/fixtures/prototypes/modules"]:
		for file in DirAccess.get_files_at(folder):
			if not file.trim_suffix(".remap").ends_with(".tres"):
				continue
			var type := load(folder.path_join(file.trim_suffix(".remap"))) as ModuleType
			if type.joint_kind != ModuleType.JointKind.ROTOR or type.joint_axis != Vector3i.ZERO \
					or type.motor_torque != 0.0 or type.braces:
				odd.append(type.id)
	_expect(odd.is_empty(),
		"every game module type is a rotor about the vertical with no motor and none is a brace, so the new rules are off in play (odd: %s)" % [odd])


func _check_the_same_cannon_on_three_mounts() -> void:
	var found := []
	var cannon := ModuleCatalog.get_type(&"cannon")
	for mount in MOUNTS:
		var bay := _bay(mount, 0.5)
		var cannons := bay.carried_modules().filter(func(m: RobotModule) -> bool: return m.type == cannon)
		found.append([MountBay.TITLES[mount], bay.joint.type.joint_kind, cannons.size(), cannons[0].mass() if cannons.size() == 1 else 0.0])
		bay.free()
	var same := found.all(func(entry: Array) -> bool: return entry[2] == 1 and is_equal_approx(entry[3], 10.0))
	var kinds := found.map(func(entry: Array) -> int: return entry[1])
	_expect(same and kinds == [ModuleType.JointKind.PLATE, ModuleType.JointKind.ROTOR, ModuleType.JointKind.HINGE],
		"each bay carries the game's cannon at its real mass on its own mount: a plate, a rotor and a hinge (%s)" % [found])


## The cannon's centre of mass is the payload distance from the mount's axis,
## on the 0.5 m grid, at both distances and on every mount.
func _check_the_cannon_sits_at_the_payload_distance() -> void:
	var measured := []
	var right := true
	for distance in MountBay.DISTANCES:
		for mount in MOUNTS:
			var bay := _bay(mount, distance)
			var cannon := bay.cannon()
			var offset := _mass_centre([cannon]) - bay.joint.footprint_center()
			var axis := bay.joint.joint_axis()
			var across := (offset - axis * offset.dot(axis)).length()
			measured.append(snappedf(across, 0.001))
			right = right and is_equal_approx(across, distance)
			bay.free()
	_expect(right, "the cannon's centre of mass is 0.5 m or 1.5 m from the mount's axis, plate, rotor and hinge (%s)" % [measured])


func _check_inertia_grows_with_distance_at_equal_mass() -> void:
	var rows := []
	var right := true
	for mount in [MountBay.Mount.ROTOR, MountBay.Mount.HINGE]:
		var near := _bay(mount, 0.5)
		var far := _bay(mount, 1.5)
		var near_mass := _mass(near.carried_modules())
		var far_mass := _mass(far.carried_modules())
		rows.append("%s %.2f and %.2f kg m^2, carried mass %.2f and %.2f kg" % [
			MountBay.TITLES[mount], near.inertia, far.inertia, near_mass, far_mass])
		right = right and is_equal_approx(near_mass, far_mass) and far.inertia > 2.0 * near.inertia
		near.free()
		far.free()
	_expect(right, "at equal carried mass, the cannon 1.5 m out gives the load more than twice the inertia it has at 0.5 m (%s)" % ", ".join(rows))


## The brief's measure: the time to reach 90% of a 65 degree step. The rotor
## takes the whole step; the hinge stops at 35 degrees, so its step is that.
func _check_farther_out_responds_more_slowly() -> void:
	var rows := []
	var slower := true
	for mount in [MountBay.Mount.ROTOR, MountBay.Mount.HINGE]:
		var near := _response(mount, 0.5)
		var far := _response(mount, 1.5)
		slower = slower and far["t90"] > near["t90"] and far["settle"] > near["settle"]
		rows.append("%s, a %.0f degree step: 90%% in %.3f s at 0.5 m and %.3f s at 1.5 m (ratio %.2f), overshoot %.1f and %.1f degrees, within 2%% after %.2f and %.2f s (ratio %.2f)" % [
			MountBay.TITLES[mount], near["goal"], near["t90"], far["t90"], far["t90"] / near["t90"],
			near["overshoot"], far["overshoot"], near["settle"], far["settle"], far["settle"] / near["settle"]])
	_expect(slower, "the same cannon responds more slowly at 1.5 m than at 0.5 m: %s" % "; ".join(rows))


func _check_the_hinge_stays_within_its_stops() -> void:
	var worst := 0.0
	var reached := 0.0
	for distance in MountBay.DISTANCES:
		var bay := _bay(MountBay.Mount.HINGE, distance)
		for command in [90.0, -90.0, 65.0, -65.0, 90.0]:
			bay.command_degrees = command
			for i in 180:
				bay.step(STEP)
				worst = maxf(worst, absf(bay.angle_degrees()))
		# A hit pushes it down while it rests on its upper stop, and up again.
		bay.break_torque = INF
		bay.command_degrees = -90.0
		for i in 120:
			bay.step(STEP)
		bay.impact(IMPULSE)
		for i in 120:
			bay.step(STEP)
			worst = maxf(worst, absf(bay.angle_degrees()))
		reached = maxf(reached, absf(bay.angle_degrees()))
		bay.free()
	_expect(worst <= 35.0 + 0.001 and reached > 34.9,
		"the hinge reaches its stops and never passes them, commanded to +-65 and +-90 degrees and hit, at both distances (worst %.3f degrees)" % worst)


func _check_the_plate_stays_at_zero() -> void:
	var worst := 0.0
	for distance in MountBay.DISTANCES:
		var bay := _bay(MountBay.Mount.PLATE, distance)
		bay.break_torque = INF
		for command in [65.0, -90.0, 90.0]:
			bay.command_degrees = command
			for i in 120:
				bay.step(STEP)
				worst = maxf(worst, absf(bay.angle_degrees()))
		bay.impact(IMPULSE)
		for i in 60:
			bay.step(STEP)
			worst = maxf(worst, absf(bay.angle_degrees()))
		bay.free()
	_expect(worst == 0.0, "the rigid plate stays at 0 degrees, commanded to 65, -90 and 90 degrees and hit (worst %.3f degrees)" % worst)


func _check_a_brace_locks_a_moving_joint() -> void:
	var rows := []
	var locked := true
	for mount in [MountBay.Mount.ROTOR, MountBay.Mount.HINGE]:
		var free_bay := _bay(mount, 1.5)
		var braced := _bay(mount, 1.5, true)
		var free_index := free_bay.robot.get_modules().find(free_bay.joint)
		var braced_index := braced.robot.get_modules().find(braced.joint)
		var bridged := RobotGraph.is_bridged(braced.robot.get_modules(), braced_index)
		var unbridged := not RobotGraph.is_bridged(free_bay.robot.get_modules(), free_index)
		var worst := 0.0
		for i in 180:
			free_bay.step(STEP)
			braced.step(STEP)
			worst = maxf(worst, absf(braced.angle_degrees()))
		locked = locked and bridged and unbridged and worst == 0.0 and free_bay.angle_degrees() > 30.0
		rows.append("%s braced %.1f degrees, unbraced %.1f" % [MountBay.TITLES[mount], worst, free_bay.angle_degrees()])
		free_bay.free()
		braced.free()
	_expect(locked, "a brace bridging a rotor or a hinge locks it: the graph finds it bridged, and it holds 0 degrees for 3 s of a 65 degree command (%s)" % ", ".join(rows))


func _check_breaking_an_unbraced_joint_detaches_support_and_cannon() -> void:
	var rows := []
	var right := true
	for mount in MOUNTS:
		var bay := _bay(mount, 0.5)
		var detached: Array = []
		bay.robot.modules_detached.connect(func(debris: Debris, modules: Array[RobotModule]) -> void:
			detached.append([debris, modules.map(func(m: RobotModule) -> StringName: return m.type.id)]))
		bay.break_mount()
		var left := bay.robot.get_modules().map(func(m: RobotModule) -> StringName: return m.type.id)
		var pieces: Array = detached[0][1] if detached.size() == 1 else []
		pieces.sort()
		right = right and detached.size() == 1 and pieces == [&"bench_arm", &"cannon"] \
			and left == [&"core", MountBay.JOINT_TYPES[mount]] and bay.is_broken() and bay.carried_modules().is_empty()
		rows.append("%s: off %s, left %s" % [MountBay.TITLES[mount], pieces, left])
		bay.free()
	_expect(right, "breaking an unbraced mount detaches its support and cannon as one piece, and leaves the base and the mount (%s)" % "; ".join(rows))


func _check_the_detached_pieces_fall() -> void:
	var bay := _bay(MountBay.Mount.ROTOR, 1.5)
	var detached: Array[Debris] = []
	bay.robot.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void: detached.append(debris))
	bay.break_mount()
	var start := detached[0].center_global().y if detached.size() == 1 else 0.0
	await _physics_frames(90)
	var fell := start - detached[0].center_global().y if detached.size() == 1 else 0.0
	var types: Array = detached[0].module_types.map(func(t: ModuleType) -> StringName: return t.id) if detached.size() == 1 else []
	_expect(detached.size() == 1 and fell > 1.0 and types.size() == 2,
		"the detached support and cannon fall as one rigid body, the game's Debris, keeping their types (fell %.2f m in 1.5 s, %s)" % [fell, types])
	bay.free()


func _check_breaking_a_braced_joint_detaches_nothing() -> void:
	var rows := []
	var right := true
	for mount in MOUNTS:
		var bay := _bay(mount, 1.5, true)
		var detached := [0]
		bay.robot.modules_detached.connect(func(_debris: Debris, _modules: Array[RobotModule]) -> void: detached[0] += 1)
		var before := bay.robot.get_modules().size()
		bay.break_mount()
		var held := bay.carried_modules().map(func(m: RobotModule) -> StringName: return m.type.id)
		held.sort()
		bay.command_degrees = 65.0
		for i in 60:
			bay.step(STEP)
		right = right and bay.is_broken() and detached[0] == 0 and bay.robot.get_modules().size() == before \
			and held == [&"bench_arm", &"cannon"] and bay.angle_degrees() == 0.0
		rows.append("%s: %d pieces off, held %s" % [MountBay.TITLES[mount], detached[0], held])
		bay.free()
	_expect(right, "breaking a braced mount detaches nothing: the support and cannon stay, held by the brace, at 0 degrees (%s)" % "; ".join(rows))


## On the graph alone: a rotor carries an arm and a cannon; a brace links the
## arm to a block on the hull, which links to the core. When the rotor gives
## way the branch keeps that other path. Without the block, the brace reaches
## only the arm, which is no path to the core, and the branch comes off.
func _check_the_graph_keeps_a_branch_with_an_alternate_path() -> void:
	var block := ModuleType.new()
	block.id = &"test_block"
	block.cubes = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0)] as Array[Vector3i]
	var core := RobotModule.new(ModuleCatalog.get_type(&"core"), Vector3i(-1, 0, -1))
	var rotor := RobotModule.new(ModuleCatalog.get_type(&"bench_rotor"), Vector3i(-1, 2, -1))
	var arm := RobotModule.new(ModuleCatalog.get_type(&"bench_arm"), Vector3i(-1, 3, 0))
	var cannon := RobotModule.new(ModuleCatalog.get_type(&"cannon"), Vector3i(-1, 5, -1))
	arm.mount = rotor
	cannon.mount = rotor
	# The brace hangs under the arm's front, clear of the core; the block joins
	# the brace to the core's front.
	var brace := RobotModule.new(ModuleCatalog.get_type(&"bench_side_brace"), Vector3i(-1, 1, -3))
	var link := RobotModule.new(block, Vector3i(-1, 0, -2))
	var with_path: Array[RobotModule] = [core, rotor, arm, cannon, brace, link]
	var without_path: Array[RobotModule] = [core, rotor, arm, cannon, brace]
	var given_way := PackedInt32Array([1])
	var whole := RobotGraph.components(with_path)
	var kept := RobotGraph.components(with_path, given_way)
	var dropped := RobotGraph.components(without_path, given_way)
	var plain_dropped := RobotGraph.components([core, rotor, arm, cannon] as Array[RobotModule], given_way)
	var describe := func(groups: Array[PackedInt32Array], modules: Array[RobotModule]) -> Array:
		return groups.map(func(group: PackedInt32Array) -> Array:
			return Array(group).map(func(i: int) -> StringName: return modules[i].type.id))
	_expect(whole.size() == 1 and kept.size() == 1 and dropped.size() == 2 and dropped[0].size() == 2
		and plain_dropped.size() == 2 and RobotGraph.is_bridged(with_path, 1) and not RobotGraph.is_bridged(without_path, 1),
		"the graph keeps a branch with another path to the core when its joint gives way (%s), drops it when the brace leads nowhere (%s), and drops an unbraced branch (%s)" % [
			describe.call(kept, with_path), describe.call(dropped, without_path),
			describe.call(plain_dropped, [core, rotor, arm, cannon] as Array[RobotModule])])


func _check_an_impact_breaks_only_over_the_threshold() -> void:
	var rows := []
	var right := true
	for mount in MOUNTS:
		var under := _hit(mount, 0.5, IMPULSE)
		var over := _hit(mount, 1.5, IMPULSE)
		# A load equal to the threshold does not pass it, on any mount.
		var equal := _hit(mount, 0.5, IMPULSE, under["peak"])
		right = right and not under["broken"] and over["broken"] and under["peak"] < THRESHOLD and over["peak"] > THRESHOLD \
			and not equal["broken"]
		rows.append("%s %.0f N m %s, %.0f N m %s, %.0f N m at a threshold of as much %s" % [MountBay.TITLES[mount],
			under["peak"], "broke" if under["broken"] else "held", over["peak"], "broke" if over["broken"] else "held",
			equal["peak"], "broke" if equal["broken"] else "held"])
	_expect(right, "a %.0f N s hit breaks a mount whose peak load passes the %.0f N m threshold, and not one it stays under or only reaches (%s)" % [
		IMPULSE, THRESHOLD, "; ".join(rows)])


## The smallest impulse that breaks each mount, to the nearest N s, found from
## real breaks.
func _check_the_same_impulse_breaks_farther_out_first() -> void:
	var rows := []
	var right := true
	for mount in MOUNTS:
		var near := _smallest_breaking_impulse(mount, 0.5)
		var far := _smallest_breaking_impulse(mount, 1.5)
		right = right and far < near and not _hit(mount, 0.5, far)["broken"] and _hit(mount, 1.5, far)["broken"]
		rows.append("%s %d N s at 1.5 m, %d at 0.5 m" % [MountBay.TITLES[mount], far, near])
	_expect(right, "the same impulse breaks a mount at 1.5 m before it does at 0.5 m: the smallest that breaks it at %.0f N m (%s)" % [
		THRESHOLD, "; ".join(rows)])


func _check_the_bench_scene_has_its_controls() -> void:
	var bench: MountBench = load(BENCH_SCENE).instantiate()
	_world.add_child(bench)
	await _physics_frames(2)
	var titles := bench.bays.map(func(bay: MountBay) -> String: return MountBay.TITLES[bay.mount])
	var slider := bench.target_slider
	var options := []
	for i in bench.distance_option.item_count:
		options.append(bench.distance_option.get_item_text(i))
	var per_bay := bench.break_buttons.size() == 3 and bench.brace_toggles.size() == 3 and bench.status_labels.size() == 3
	_expect(titles == ["Rigid plate", "Rotor", "Hinge"] and slider.min_value == -90.0 and slider.max_value == 90.0
		and slider.value == 65.0 and options == ["0.5 m", "1.5 m"] and bench.reverse_button and bench.reset_button
		and bench.impact_button and per_bay and bench.bays.all(func(bay: MountBay) -> bool: return bay.command_degrees == 65.0),
		"the bench has three bays (%s), a target slider from -90 to 90 at 65 degrees, payload 0.5 or 1.5 m (%s), Reverse, Reset and Impact, and per bay Break mount, Brace and a readout (%s)" % [
			titles, options, bench.status_labels.map(func(label: Label) -> String: return label.text)])
	bench.free()


func _check_reverse_and_reset() -> void:
	var bench: MountBench = load(BENCH_SCENE).instantiate()
	_world.add_child(bench)
	await _physics_frames(2)
	bench.reverse_button.pressed.emit()
	var reversed := bench.bays.map(func(bay: MountBay) -> float: return bay.command_degrees)
	bench.distance_option.select(1)
	bench.distance_option.item_selected.emit(1)
	bench.brace_toggles[1].button_pressed = true
	bench.break_buttons[0].pressed.emit()
	await _physics_frames(30)
	var broken_before: bool = bench.bays[0].is_broken() and bench.bays[1].braced
	var status_broken := bench.status_labels[0].text
	bench.reset_button.pressed.emit()
	await _physics_frames(1)
	var reset := bench.bays.all(func(bay: MountBay) -> bool:
		return bay.command_degrees == 65.0 and bay.distance == 0.5 and not bay.braced and not bay.is_broken())
	_expect(reversed == [-65.0, -65.0, -65.0] and broken_before and reset and bench.target_slider.value == 65.0
		and bench.distance_option.selected == 0 and not bench.brace_toggles[1].button_pressed,
		"Reverse target flips the command (%s); Reset bench brings back 65 degrees and 0.5 m, takes the braces off and mends a broken mount (it read \"%s\")" % [
			reversed, status_broken])
	bench.free()


func _bay(mount: MountBay.Mount, distance: float, braced := false) -> MountBay:
	var bay := MountBay.create(mount, distance, braced)
	_world.add_child(bay)
	bay.set_physics_process(false)
	bay.command_degrees = STEP_DEGREES
	bay.break_torque = THRESHOLD
	return bay


## A step from 0 to the 65 degree command, stepped as the bench steps it.
func _response(mount: MountBay.Mount, distance: float) -> Dictionary:
	var bay := _bay(mount, distance)
	var goal := bay.stop_degrees()
	var t90 := INF
	var peak := 0.0
	var settle := 0.0
	for i in SETTLE_STEPS:
		bay.step(STEP)
		var angle := bay.angle_degrees()
		peak = maxf(peak, angle)
		if is_inf(t90) and angle >= 0.9 * goal:
			t90 = (i + 1) * STEP
		if absf(angle - goal) > 0.02 * goal:
			settle = (i + 1) * STEP
	bay.free()
	return {"goal": goal, "t90": t90, "overshoot": peak - goal, "settle": settle}


## A hit of the given impulse on a bay settled on its command.
func _hit(mount: MountBay.Mount, distance: float, impulse: float, threshold := THRESHOLD) -> Dictionary:
	var bay := _bay(mount, distance)
	bay.break_torque = threshold
	for i in 240:
		bay.step(STEP)
	bay.impact(impulse)
	for i in 10:
		bay.step(STEP)
	var result := {"broken": bay.is_broken(), "peak": bay.peak_load}
	bay.free()
	return result


func _smallest_breaking_impulse(mount: MountBay.Mount, distance: float) -> int:
	var low := 0
	var high := 400
	while high - low > 1:
		var middle := (low + high) / 2
		if _hit(mount, distance, middle)["broken"]:
			high = middle
		else:
			low = middle
	return high


func _mass(modules: Array[RobotModule]) -> float:
	var total := 0.0
	for module in modules:
		total += module.mass()
	return total


func _mass_centre(modules: Array[RobotModule]) -> Vector3:
	var sum := Vector3.ZERO
	var mass := 0.0
	for module in modules:
		for cube in module.cubes:
			sum += RobotModule.cell_center(cube.cell) * module.type.cube_mass
			mass += module.type.cube_mass
	return sum / mass


func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "TestWorld"
	root.add_child(_world)
	_world.add_child(Graybox.static_box("Floor", Vector3(100, 1, 100), Vector3(0, -0.5, 0), Color.GRAY))


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
