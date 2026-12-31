extends SceneTree

## Cube structures 1c, tasks 2 and 3: the real radius, the stand-in and the
## field that makes stand-ins real. The real
## radius (StandInField.real_radius, D2) is the farthest a damaging thing can
## reach from the player, computed from the game's data at each call: the
## longest shot of the module types, the farthest an enemy type attacks from,
## and the margin for blast and fire. A stand-in (StandIn, D4) draws a
## building's pieces as an undamaged real building draws them, with no
## collider and no physics body. The field (StandInField, D3, D5 to D7) builds
## the real building of each stand-in near the player, hidden, over frames,
## and swaps the two in one: checked frame by frame in a small city of the
## scale bench's lots. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stand_ins.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran: a check stopped by a script error before its line
## fails the file.

const ENEMIES_DIR := "res://data/enemies"
## The id of the module type the test registers, and removes again.
const FAST_ID := &"stand_in_test_fast_gun"
## The instance uniforms of the surface shader that pin a piece's wear.
const REST_PARAMETERS: Array[StringName] = [&"rest_x", &"rest_y", &"rest_z", &"rest_origin"]
## How many check lines the file prints when every check runs to its end.
const EXPECTED_CHECKS := 38
## How long the check of the slowest piece holds up a frame's first piece, in
## microseconds: longer than nearly any piece takes, and short enough that
## others follow it in the frame's budget.
const SLOWED_US := 1500
## The small city: the scale bench's, of two lots along each side, with a
## real radius to its size.
const CITY_SIZE := 120.0
const CITY_RADIUS := 30.0
## The drive (D8): R03's 140 km/h, in steps of a 60 Hz frame, from this far on
## one side of the city's centre to as far on the other, along its middle
## street, whose centre is at z = -2. Far enough that at either end no
## lot is within the field's radius and lead.
const DRIVE_SPEED := 38.9
const DRIVE_STEP := 1.0 / 60.0
## The drive on a slow machine (#206): its frames, in seconds, and the least
## time a piece takes there, in microseconds, as much as REAL_BUDGET_MS.
const SLOW_STEP := 1.0 / 15.0
const SLOW_PIECE_US := 3000
const DRIVE_FROM := 118.0 + StandInField.LEAD
const DRIVE_Z := -2.0
## A place inside the city, nearest to a lot in the middle of the order the
## lots are built in, so nearest first is neither that order nor its reverse.
const NEAR_EAST := Vector3(15.0, 2.0, -8.0)
## Places outside the city, for a field with no radius and a lead of FAR_LEAD
## (_new_far_field): every lot is within the lead and none within half of it, so
## every frame has the plain budget (StandInField.budget_ms). From FAR_EAST the
## lots by distance are in neither the order they are built in nor its reverse;
## the nearest to FAR_TOWER is the tower, to FAR_WEST Lot_0_1.
const FAR_LEAD := 210.0
const FAR_EAST := Vector3(170.0, 2.0, -30.0)
const FAR_TOWER := Vector3(170.0, 2.0, 30.0)
const FAR_WEST := Vector3(-160.0, 2.0, 30.0)
## The most frames the test waits for the field to empty its queue: more than
## the city has pieces, as each frame adds one at least.
const MOST_FRAMES := 2000

var _failures := 0
var _checks_run := 0
## The city's lots: each building's placements, by its name.
var _lots := {}
## What build_from makes of them (_state_of), by the building's name.
var _built := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_the_radius()
	_check_the_radius_is_live()
	_check_the_budget()
	_check_the_stand_in()

	var bench := ScaleBench.new()
	bench.city_size = CITY_SIZE
	root.add_child(bench)
	bench.build()
	_take_the_lots(bench)
	# The physics lets the freed buildings go.
	await physics_frame
	await physics_frame
	await _check_made_real_over_frames()
	await _check_the_slowest_piece()
	await _check_the_radius_of_the_field()
	await _check_the_drive("west to east", -1.0)
	# The tower is the first it meets, with the lot across the street.
	await _check_the_drive("east to west", 1.0)
	await _check_the_drive_on_a_slow_machine()
	_check_none_is_left_within_the_radius()
	await _check_the_jump()
	bench.free()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("stand ins: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# D2: the sum of the longest shot, the farthest enemy attack and the margin,
# computed here from the same data, so a change of range in the data changes
# the radius with no code change.
func _check_the_radius() -> void:
	var speed := _fastest_shot()
	var reach := _farthest_attack()
	var expected := speed * ProjectileSystem.LIFETIME + reach + StandInField.BLAST_AND_FIRE_MARGIN
	var radius := StandInField.real_radius()
	_expect(is_equal_approx(radius, expected) and expected > 0.0,
		"the real radius is the fastest shot, %.1f m/s, for the projectiles' lifetime, %.1f s, plus the farthest enemy attack, %.1f m, plus the blast and fire margin, %.1f m: %.1f m (real_radius %.1f m)" % [
			speed, ProjectileSystem.LIFETIME, reach, StandInField.BLAST_AND_FIRE_MARGIN, expected, radius])
	var system := ProjectileSystem.new()
	_expect(system.lifetime == ProjectileSystem.LIFETIME,
		"a projectile system's lifetime is ProjectileSystem.LIFETIME by default (%.1f s, LIFETIME %.1f s)" % [system.lifetime, ProjectileSystem.LIFETIME])
	system.free()

	var fast := ModuleType.new()
	fast.id = FAST_ID
	fast.projectile_speed = speed + 25.0
	ModuleCatalog.register(fast)
	var raised := StandInField.real_radius()
	var raised_expected := fast.projectile_speed * ProjectileSystem.LIFETIME + reach + StandInField.BLAST_AND_FIRE_MARGIN
	# Leaves the catalog as the test found it.
	ModuleCatalog._types.erase(FAST_ID)
	_expect(is_equal_approx(raised, raised_expected) and raised > radius,
		"a type registered with a faster shot, %.1f m/s, raises the real radius to %.1f m (%.1f m)" % [fast.projectile_speed, raised_expected, raised])
	_expect(not ModuleCatalog.has_type(FAST_ID) and is_equal_approx(StandInField.real_radius(), radius),
		"with the type removed again, the real radius is back to %.1f m (%.1f m)" % [radius, StandInField.real_radius()])


# The field asks for the radius every frame: the enemy types stay loaded, as
# reading their files again costs as much as a frame's work, and their values
# are still read at each call.
func _check_the_radius_is_live() -> void:
	var radius := StandInField.real_radius()
	var files := Array(DirAccess.get_files_at(ENEMIES_DIR)).map(func(file: String) -> String: return file.trim_suffix(".remap"))
	files = files.filter(func(file: String) -> bool: return file.ends_with(".tres"))
	# The same resource is loaded before and after a call only if the field held
	# it all along: nothing else does.
	var ids := func() -> Array: return files.map(func(file: String) -> int: return load(ENEMIES_DIR.path_join(file)).get_instance_id())
	var before: Array = ids.call()
	StandInField.real_radius()
	var after: Array = ids.call()
	var dropped := files.filter(func(file: String) -> bool: return before[files.find(file)] != after[files.find(file)])
	_expect(not files.is_empty() and dropped.is_empty(), "the enemy types stay loaded between calls of real_radius (%s; dropped: %s)" % [
		", ".join(files), ", ".join(dropped)])
	var enemy := load(ENEMIES_DIR.path_join(files[0])) as EnemyType
	var own := enemy.max_attack_range
	enemy.max_attack_range = _farthest_attack() + 10.0
	var raised := StandInField.real_radius()
	enemy.max_attack_range = own
	_expect(is_equal_approx(raised, radius + 10.0) and is_equal_approx(StandInField.real_radius(), radius),
		"an enemy type that attacks from 10 m farther raises the real radius by 10 m at the next call (%.1f m, then %.1f m)" % [raised, StandInField.real_radius()])


func _fastest_shot() -> float:
	var speed := 0.0
	for type in ModuleCatalog.all_types():
		speed = maxf(speed, type.projectile_speed)
	return speed


# Read as ModuleCatalog reads its folder, ".remap" included.
func _farthest_attack() -> float:
	var reach := 0.0
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		var file_name := file.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			var enemy := load(ENEMIES_DIR.path_join(file_name)) as EnemyType
			if enemy:
				reach = maxf(reach, enemy.max_attack_range)
	return reach


# D4: a stand-in of the workshop's placements against a real building built
# from the same placements.
func _check_the_stand_in() -> void:
	var placements := DistrictBuildings.workshop()
	var building := Building.new()
	root.add_child(building)
	building.build_from(placements)
	var stand_in := StandIn.new(placements)
	root.add_child(stand_in)

	_expect(stand_in.placements == placements, "a stand-in keeps the placements it was made from (%d)" % stand_in.placements.size())
	var meshes := stand_in.find_children("*", "MeshInstance3D", true, false)
	_expect(meshes.size() == placements.size() and stand_in.get_child_count() == placements.size(),
		"a stand-in of the workshop has a MeshInstance3D for each of its %d placements, and nothing else (%d meshes, %d children)" % [
			placements.size(), meshes.size(), stand_in.get_child_count()])

	var wrong := PackedStringArray()
	for placement in placements:
		var piece_name: String = placement["name"]
		var piece := building.find_piece(piece_name)
		var view := stand_in.get_node_or_null(NodePath(piece_name)) as MeshInstance3D
		if piece == null or view == null:
			wrong.append("%s: missing" % piece_name)
			continue
		var type: PieceType = placement["type"]
		if view.mesh != PieceView.shared_mesh(type) or view.mesh != piece.view.mesh:
			wrong.append("%s: mesh" % piece_name)
		if view.global_transform != piece.view.global_transform:
			wrong.append("%s: transform %s, the real piece's %s" % [piece_name, view.global_transform, piece.view.global_transform])
		for parameter in REST_PARAMETERS:
			var own: Variant = view.get_instance_shader_parameter(parameter)
			var real: Variant = piece.view.get_instance_shader_parameter(parameter)
			if own == null or own != real:
				wrong.append("%s: %s %s, the real piece's %s" % [piece_name, parameter, own, real])
		# A real piece sets crack once it is hit (show_cubes); until then it is
		# drawn with its crack_amount, 0, which the stand-in sets.
		var crack: Variant = view.get_instance_shader_parameter(&"crack")
		var real_crack: Variant = piece.view.get_instance_shader_parameter(&"crack")
		if crack == null or not is_equal_approx(crack, piece.crack_amount()) or (real_crack != null and real_crack != crack):
			wrong.append("%s: crack %s, the real piece's %s (crack_amount %s)" % [piece_name, crack, real_crack, piece.crack_amount()])
	_expect(wrong.is_empty(),
		"each piece of the stand-in has its type's shared mesh, the real piece's transform, rest_x, rest_y, rest_z and rest_origin, and crack 0 (wrong: %s)" % "; ".join(wrong))

	var bodies := stand_in.find_children("*", "CollisionObject3D", true, false)
	var shapes := stand_in.find_children("*", "CollisionShape3D", true, false)
	var odd := meshes.filter(func(mesh: MeshInstance3D) -> bool: return mesh.get_script() != null or not mesh.get_groups().is_empty())
	_expect(bodies.is_empty() and shapes.is_empty() and odd.is_empty() and stand_in.get_groups().is_empty(),
		"a stand-in has no CollisionObject3D and no CollisionShape3D under it, and neither it nor its pieces have a script of their own or a group (%d bodies, %d shapes, %d odd pieces)" % [
			bodies.size(), shapes.size(), odd.size()])

	var box := stand_in.box()
	var real_box := ScaleBench.box_of(building)
	_expect(box == real_box, "a stand-in's box is the box of the real building built from the same placements (%s, the real one %s)" % [box, real_box])
	var moved := StandIn.new(placements)
	moved.position = Vector3(5.0, 0.0, -3.0)
	root.add_child(moved)
	var first := moved.get_node(NodePath(placements[0]["name"])) as MeshInstance3D
	var first_piece := building.find_piece(placements[0]["name"])
	_expect(moved.box() == real_box and first.global_transform.is_equal_approx(first_piece.view.global_transform),
		"placements are where pieces stand in the world: a stand-in moved off the origin draws them and boxes them in the same place (%s; %s, the real piece %s)" % [
			moved.box(), first.global_transform.origin, first_piece.view.global_transform.origin])

	moved.free()
	stand_in.free()
	building.free()


# The lots of the bench's city and what build_from made of each, read from its
# buildings, which then go: the field's buildings stand in the same places, on
# the same ground.
func _take_the_lots(bench: ScaleBench) -> void:
	for building in bench.buildings:
		var placements: Array[Dictionary] = []
		for piece in building.get_pieces():
			placements.append({"type": piece.type, "name": String(piece.name), "center": piece.global_position,
				"yaw_quarters": piece.yaw_quarters, "turn": piece.turn})
		_lots[String(building.name)] = placements
		_built[String(building.name)] = _state_of(building)
		building.free()
	bench.buildings.clear()
	bench.tower = null


# What two buildings built the same share: each piece in order, its name,
# type, centre, box, whether it stands on the ground and what it rests on.
func _state_of(building: Building) -> Array:
	var ground := building.ground_pieces()
	return building.get_pieces().map(func(piece: BuildingPiece) -> Array:
		return [String(piece.name), piece.type, piece.global_transform, piece.box(), piece in ground, building.rests_on(piece)])


# A field with a stand-in for each lot, in the tree.
func _new_field() -> StandInField:
	var field := StandInField.new()
	field.real_radius_override = CITY_RADIUS
	root.add_child(field)
	for lot: String in _lots:
		var stand_in := StandIn.new(_lots[lot])
		stand_in.name = lot
		field.add_stand_in(stand_in)
	return field


# One whose frames all have the plain budget with the player at a FAR_ place.
func _new_far_field() -> StandInField:
	var field := _new_field()
	field.real_radius_override = 0.0
	field.lead_override = FAR_LEAD
	return field


func _new_player(field: StandInField, at: Vector3) -> Node3D:
	var player := Node3D.new()
	root.add_child(player)
	player.global_position = at
	field.player = player
	return player


# How far a box is from a point in plan view, 0 over it.
func _plan_distance(box: AABB, point: Vector3) -> float:
	var x := maxf(maxf(box.position.x - point.x, point.x - box.end.x), 0.0)
	var z := maxf(maxf(box.position.z - point.z, point.z - box.end.z), 0.0)
	return Vector2(x, z).length()


# The lots whose stand-ins are left, by distance from a point.
func _left_by_distance(field: StandInField, point: Vector3) -> Array[String]:
	var left: Array[String] = []
	for stand_in in field.stand_ins:
		left.append(String(stand_in.name))
	left.sort_custom(func(a: String, b: String) -> bool: return _lot_distance(a, point) < _lot_distance(b, point))
	return left


func _lot_distance(lot: String, point: Vector3) -> float:
	return _plan_distance(_lot_box(lot), point)


func _lot_box(lot: String) -> AABB:
	var state: Array = _built[lot]
	var box: AABB = state[0][3]
	for piece: Array in state:
		box = box.merge(piece[3])
	return box


# The lot a building under the field is built on, by its first piece.
func _lot_of(building: Building) -> String:
	var pieces := building.get_pieces()
	for lot: String in _lots:
		if not pieces.is_empty() and pieces[0].global_position == _lots[lot][0]["center"]:
			return lot
	return ""


# What is wrong with what is drawn now: of each lot, exactly one of its
# stand-in and its building, the building whole, is visible in the tree.
func _drawn_wrong(field: StandInField) -> PackedStringArray:
	var drawn := {}
	var wrong := PackedStringArray()
	for child in field.get_children():
		if child is StandIn and (child as StandIn).is_visible_in_tree():
			drawn[String(child.name)] = drawn.get(String(child.name), 0) + 1
		var building := child as Building
		if building and building.is_visible_in_tree():
			var lot := _lot_of(building)
			drawn[lot] = drawn.get(lot, 0) + 1
			if building.get_pieces().size() != (_lots[lot] as Array).size() or building not in field.buildings:
				wrong.append("%s drawn unfinished" % lot)
	for lot: String in _lots:
		if drawn.get(lot, 0) != 1:
			wrong.append("%s drawn %d times" % [lot, drawn.get(lot, 0)])
	return wrong


func _piece_total(field: StandInField) -> int:
	var total := 0
	for child in field.get_children():
		if child is Building:
			total += (child as Building).get_pieces().size()
	return total


# The field notes the piece each frame took longest to add, which is not always
# its last: here the first piece of every frame is held up for SLOWED_US as it
# enters the tree, and those after it are not.
func _check_the_slowest_piece() -> void:
	var field := _new_far_field()
	var player := _new_player(field, FAR_EAST)
	# The pieces that entered this frame, as [their building, the piece].
	var entered := []
	field.child_entered_tree.connect(func(child: Node) -> void:
		if child is Building:
			child.child_entered_tree.connect(func(piece: Node) -> void:
				# Not OS.delay_usec, which waits whole milliseconds on Windows.
				var until := Time.get_ticks_usec() + SLOWED_US
				while entered.is_empty() and Time.get_ticks_usec() < until:
					pass
				entered.append([child, piece])))
	var seen := {"frames": 0, "first": 0}
	var wrong := PackedStringArray()
	var probe := Probe.new(func() -> void:
		seen.frames += 1
		var noted := "%d us, %s's %s" % [field.slowest_piece_us, field.slowest_piece_building, field.slowest_piece.get("name", "")]
		# A frame's pieces are of one building, or of two, one finished in it.
		var match_of := func(pair: Array) -> bool:
			return field.slowest_piece.get("type") == (pair[1] as BuildingPiece).type and field.slowest_piece["name"] == String((pair[1] as BuildingPiece).name) \
				and String(field.slowest_piece_building) == _lot_of(pair[0])
		var at := entered.find_custom(match_of)
		if at < 0 or field.slowest_piece_us < SLOWED_US or field.slowest_piece_us < field.last_piece_us or field.slowest_piece_us > field.last_frame_us:
			wrong.append("frame %d: %s" % [seen.frames, noted])
		elif at == 0 and entered.size() > 1 and field.last_piece_us < field.slowest_piece_us:
			seen.first += 1
		entered.clear())
	root.add_child(probe)
	while not field.stand_ins.is_empty() and seen.frames < MOST_FRAMES:
		await process_frame
	probe.free()
	_expect(seen.first > 0 and wrong.is_empty(),
		"the field notes the piece each frame took longest to add, its building, name and type, also when it is not the last (%d frames, the first of several in %d; wrong: %s)" % [
			seen.frames, seen.first, "; ".join(wrong)])
	await process_frame
	await process_frame
	_expect(field.last_frame_pieces == 0 and field.slowest_piece_us == 0, "a frame that adds no piece has no slowest one (%d pieces, %d us)" % [
		field.last_frame_pieces, field.slowest_piece_us])
	player.free()
	field.free()


# #206: a frame's budget follows the time the frame stands for, so the field
# has as much time for each metre driven at any frame rate, and grows as the
# building worked on nears the radius.
func _check_the_budget() -> void:
	var base := StandInField.REAL_BUDGET_MS
	var lead := StandInField.LEAD
	var step := StandInField.BUDGET_STEP
	_expect(StandInField.budget_ms(step, lead, lead) == base and StandInField.budget_ms(step / 4.0, lead, lead) == base,
		"at 60 frames a second or more a building far from the radius has REAL_BUDGET_MS, %.1f ms (%s and %s)" % [
			base, StandInField.budget_ms(step, lead, lead), StandInField.budget_ms(step / 4.0, lead, lead)])
	_expect(is_equal_approx(StandInField.budget_ms(3.0 * step, lead, lead), 3.0 * base) and is_equal_approx(StandInField.budget_ms(1.0, lead, lead), 4.0 * base),
		"a frame three times as long has three times as much (%s ms), and one of a second no more than one of %.3f s (%s ms)" % [
			StandInField.budget_ms(3.0 * step, lead, lead), StandInField.LONGEST_STEP, StandInField.budget_ms(1.0, lead, lead)])
	var near: Array[float] = []
	for margin: float in [lead / 2.0, lead / 4.0, 0.0, -10.0]:
		near.append(StandInField.budget_ms(step, margin, lead))
	_expect(near[0] == base and is_equal_approx(near[1], 2.0 * base) and near[2] == INF and near[3] == INF,
		"from half the lead the budget grows as the margin shrinks, without end at the radius and within it (%s ms)" % [near])


# D3, D5: every lot is queued at the first frame. Frame by frame, as each is
# about to be drawn (Probe), until all are real.
func _check_made_real_over_frames() -> void:
	var field := _new_far_field()
	var at := FAR_EAST
	var player := _new_player(field, at)
	var expected := _left_by_distance(field, at)
	var signalled: Array[String] = []
	var signalled_wrong := PackedStringArray()
	field.became_real.connect(func(building: Building) -> void:
		signalled.append(_lot_of(building))
		if building != field.buildings.back() or not building.visible or not _drawn_wrong(field).is_empty():
			signalled_wrong.append(_lot_of(building)))
	# When each piece entered the tree, in microseconds, this frame.
	var entered := PackedInt64Array()
	field.child_entered_tree.connect(func(child: Node) -> void:
		if child is Building:
			child.child_entered_tree.connect(func(_piece: Node) -> void: entered.append(Time.get_ticks_usec())))
	# Kept in a dictionary, as a lambda changes only its own copy of a number.
	var seen := {"frames": 0, "pieces": 0, "hidden": 0, "longest_us": 0, "budget_us": 0.0, "frame_us": 0}
	var drawn := PackedStringArray()
	var unfinished := PackedStringArray()
	var idle := PackedStringArray()
	var late := PackedStringArray()
	var early := PackedStringArray()
	var out_of_order := PackedStringArray()
	var probe := Probe.new(func() -> void:
		var frame: int = seen.frames
		var budget := field.last_budget_ms * 1000.0
		seen.budget_us = maxf(seen.budget_us, budget)
		seen.frames += 1
		for problem in _drawn_wrong(field):
			drawn.append("frame %d: %s" % [frame, problem])
		var left := _left_by_distance(field, at)
		for child in field.get_children():
			var building := child as Building
			if building == null or building in field.buildings:
				continue
			seen.hidden += 1
			var lot := _lot_of(building)
			var stand_in := field.get_node_or_null(NodePath(lot)) as StandIn
			if building.is_visible_in_tree() or stand_in == null or not stand_in.is_visible_in_tree() or stand_in not in field.stand_ins:
				unfinished.append("frame %d: %s" % [frame, lot])
			if left.is_empty() or lot != left[0]:
				out_of_order.append("frame %d: %s before %s" % [frame, lot, left[0] if not left.is_empty() else "none"])
		var total := _piece_total(field)
		var added: int = total - seen.pieces
		seen.pieces = total
		if added < 1 or added != field.last_frame_pieces or added != entered.size():
			idle.append("frame %d: %d, the field says %d, %d entered" % [frame, added, field.last_frame_pieces, entered.size()])
		if added > 1:
			# The last piece was begun after the one before it entered.
			var before := entered[added - 2] - entered[0]
			if field.last_piece_at_us >= budget or before >= budget:
				late.append("frame %d: the last of %d pieces begun at %d us, the one before it entered %d us after the first" % [
					frame, added, field.last_piece_at_us, before])
		if field.last_piece_at_us + field.last_piece_us > field.last_frame_us:
			late.append("frame %d: %d us does not hold its last piece" % [frame, field.last_frame_us])
		if not left.is_empty() and field.last_frame_us < budget:
			early.append("frame %d: %d us with %d stand-ins left" % [frame, field.last_frame_us, left.size()])
		seen.longest_us = maxi(seen.longest_us, field.last_piece_us)
		seen.frame_us = maxi(seen.frame_us, field.last_frame_us)
		entered.clear())
	root.add_child(probe)
	while not field.stand_ins.is_empty() and seen.frames < MOST_FRAMES:
		await process_frame
	probe.free()

	_expect(field.stand_ins.is_empty() and field.buildings.size() == _lots.size() and seen.frames > 1,
		"the field makes every stand-in within its radius and LEAD of the player real, over more than one frame (%d of %d real in %d frames)" % [
			field.buildings.size(), _lots.size(), seen.frames])
	_expect_the_same(field, "over frames")
	_expect(drawn.is_empty(), "in every frame each lot is drawn once, by its stand-in or by its whole building, never by both or neither (wrong: %s)" % "; ".join(drawn))
	_expect(seen.hidden > 0 and unfinished.is_empty(), "a building not finished is hidden, and its stand-in drawn (in %d frames; wrong: %s)" % [seen.hidden, "; ".join(unfinished)])
	_expect(idle.is_empty(), "every frame with a queue adds at least one piece, and last_frame_pieces counts them (wrong: %s)" % "; ".join(idle))
	_expect(late.is_empty(), "no piece but a frame's first is begun once the frame's work has reached its budget, at most %.1f ms (longest frame %d us, longest last piece %d us; wrong: %s)" % [
		seen.budget_us / 1000.0, seen.frame_us, seen.longest_us, "; ".join(late)])
	_expect(early.is_empty(), "a frame that leaves a queue has used its budget (wrong: %s)" % "; ".join(early))
	var order: Array[String] = []
	for building in field.buildings:
		order.append(_lot_of(building))
	var added: Array[String] = []
	added.assign(_lots.keys())
	var reverse := added.duplicate()
	reverse.reverse()
	_expect(order == expected and out_of_order.is_empty() and expected != added and expected != reverse, "the nearest stand-in is made real first (%s, by distance %s; wrong: %s)" % [
		", ".join(order), ", ".join(expected), "; ".join(out_of_order)])
	_expect(signalled == order and signalled_wrong.is_empty(), "became_real is emitted once for each building, shown, its stand-in gone (%s; wrong: %s)" % [
		", ".join(signalled), ", ".join(signalled_wrong)])
	field.free()
	player.free()


# The field's buildings against those build_from made.
func _expect_the_same(field: StandInField, how: String) -> void:
	var differ := PackedStringArray()
	for building in field.buildings:
		var lot := _lot_of(building)
		if lot.is_empty() or String(building.name) != lot or _state_of(building) != _built[lot]:
			differ.append("%s (%s)" % [building.name, lot])
	_expect(not field.buildings.is_empty() and differ.is_empty(),
		"a building made real %s is the one build_from makes: its name, its pieces in order, their transforms and boxes, what each rests on and which stand on the ground (%d buildings; different: %s)" % [
			how, field.buildings.size(), ", ".join(differ)])


# D2, D3: without an override the field queues within real_radius() + LEAD.
func _check_the_radius_of_the_field() -> void:
	var field := _new_field()
	field.real_radius_override = -1.0
	var west := INF
	for lot: String in _lots:
		west = minf(west, _lot_box(lot).position.x)
	var row := INF
	for lot: String in _lots:
		if _lot_box(lot).position.x == west:
			row = _lot_box(lot).get_center().z
	var reach := StandInField.real_radius() + StandInField.LEAD
	var player := _new_player(field, Vector3(west - reach - 1.0, 0.0, row))
	await _frames(3)
	var outside := _piece_total(field)
	player.global_position.x += 2.0
	await _frames(3)
	_expect(outside == 0 and _piece_total(field) > 0,
		"with no override the field starts on a stand-in when its box comes within real_radius() + LEAD, %.1f m, of the player (%d pieces 1 m outside, %d 1 m inside)" % [
			reach, outside, _piece_total(field)])
	field.free()
	player.free()


# D3, D6, D8: the player crosses the city by its middle street. side is the
# side it starts from, -1 the west.
func _check_the_drive(way: String, side: float) -> void:
	var field := _new_field()
	var player := _new_player(field, Vector3(side * DRIVE_FROM, 2.0, DRIVE_Z))
	var seen := {"frames": 0, "nearest": INF, "nearest_lot": "", "longest_us": 0, "at_start": field.stand_ins.size()}
	var broken := PackedStringArray()
	var drawn := PackedStringArray()
	var probe := Probe.new(func() -> void:
		seen.frames += 1
		seen.longest_us = maxi(seen.longest_us, field.last_piece_us)
		for stand_in in field.stand_ins:
			var distance := _plan_distance(stand_in.box(), player.global_position)
			if distance < seen.nearest:
				seen.nearest = distance
				seen.nearest_lot = String(stand_in.name)
			if distance <= CITY_RADIUS:
				broken.append("%s at %.1f m, the player at x %.1f" % [stand_in.name, distance, player.global_position.x])
		drawn.append_array(_drawn_wrong(field)))
	root.add_child(probe)
	var steps := ceili(2.0 * DRIVE_FROM / (DRIVE_SPEED * DRIVE_STEP))
	for step in steps:
		await process_frame
		player.global_position.x -= side * DRIVE_SPEED * DRIVE_STEP
	await _frames(3)
	probe.free()
	_expect(broken.is_empty() and seen.at_start == _lots.size() and seen.frames >= steps,
		"driving %s at %.1f m/s, no stand-in has its box within %.0f m of the player at any of %d frames (the nearest, %s, at %.1f m; longest last piece %d us; within: %s)" % [
			way, DRIVE_SPEED, CITY_RADIUS, seen.frames, seen.nearest_lot, seen.nearest, seen.longest_us, "; ".join(broken.slice(0, 5))])
	var near := field.buildings.filter(func(building: Building) -> bool:
		return _plan_distance(ScaleBench.box_of(building), player.global_position) <= CITY_RADIUS + StandInField.LEAD)
	var stand_ins := field.get_children().filter(func(child: Node) -> bool: return child is StandIn)
	_expect(field.buildings.size() == _lots.size() and stand_ins.is_empty() and near.is_empty() and drawn.is_empty(),
		"driving %s, every building made real stays real once the player is far from it (%d real, %d of them near, %d stand-ins; drawn wrong: %s)" % [
			way, field.buildings.size(), near.size(), stand_ins.size(), "; ".join(drawn.slice(0, 5))])
	field.free()
	player.free()


# #206: the same drive in frames of SLOW_STEP, every piece held up to
# SLOW_PIECE_US. The field's frames are called here, each with the step it
# stands for, so the outcome does not hang on the speed of this machine.
func _check_the_drive_on_a_slow_machine() -> void:
	var field := _new_field()
	var player := _new_player(field, Vector3(-DRIVE_FROM, 2.0, DRIVE_Z))
	field.set_process(false)
	field.child_entered_tree.connect(func(child: Node) -> void:
		if child is Building:
			child.child_entered_tree.connect(func(_piece: Node) -> void:
				var until := Time.get_ticks_usec() + SLOW_PIECE_US
				while Time.get_ticks_usec() < until:
					pass))
	var within := PackedStringArray()
	var nearest := INF
	var steps := ceili(2.0 * DRIVE_FROM / (DRIVE_SPEED * SLOW_STEP))
	for step in steps:
		player.global_position.x += DRIVE_SPEED * SLOW_STEP
		field._process(SLOW_STEP)
		for stand_in in field.stand_ins:
			var distance := _plan_distance(stand_in.box(), player.global_position)
			nearest = minf(nearest, distance)
			if distance <= CITY_RADIUS:
				within.append("%s at %.1f m in frame %d" % [stand_in.name, distance, step])
		await process_frame
	_expect(within.is_empty() and field.stand_ins.is_empty(),
		"driving at %.1f m/s in frames of %.3f s, each piece at least %d us, no stand-in has its box within %.0f m of the player (the nearest at %.1f m; within, in %d: %s)" % [
			DRIVE_SPEED, SLOW_STEP, SLOW_PIECE_US, CITY_RADIUS, nearest, within.size(), "; ".join(within.slice(0, 3))])
	field.free()
	player.free()


# #206: whatever a frame's budget, it leaves no stand-in within the radius.
func _check_none_is_left_within_the_radius() -> void:
	var field := _new_field()
	field.set_process(false)
	var player := _new_player(field, NEAR_EAST)
	var before := field.stand_ins.filter(func(stand_in: StandIn) -> bool: return _plan_distance(stand_in.box(), NEAR_EAST) <= CITY_RADIUS).size()
	field._process(DRIVE_STEP)
	var after := field.stand_ins.filter(func(stand_in: StandIn) -> bool: return _plan_distance(stand_in.box(), NEAR_EAST) <= CITY_RADIUS).size()
	_expect(before > 1 and after == 0, "one frame of the field leaves no stand-in within the radius (%d before, %d after, in %d us)" % [
		before, after, field.last_frame_us])
	field.free()
	player.free()


# D7: a jump makes real at once, a building begun over frames included: the
# tower, begun, then left for a stand-in the player came nearer to.
func _check_the_jump() -> void:
	var field := _new_far_field()
	var player := _new_player(field, FAR_TOWER)
	await _frames(2)
	var begun := _pieces_begun(field, "Tower")
	player.global_position = FAR_WEST
	var waited := 0
	while field.buildings.is_empty() and waited < MOST_FRAMES:
		waited += 1
		await process_frame
	field.player = null
	_expect(begun > 0 and not field.buildings.is_empty() and _lot_of(field.buildings[0]) == "Lot_0_1" and _pieces_begun(field, "Tower") == begun,
		"a stand-in the player comes nearer to goes before the one begun, which keeps its pieces (the tower's %d, then %d; real: %s)" % [
			begun, _pieces_begun(field, "Tower"), ", ".join(field.buildings.map(_lot_of))])

	var real := field.buildings.size()
	var by_distance := _left_by_distance(field, NEAR_EAST)
	# Between the second and the third by distance.
	var radius := (_lot_distance(by_distance[1], NEAR_EAST) + _lot_distance(by_distance[2], NEAR_EAST)) / 2.0
	field.make_real_within(NEAR_EAST, radius)
	var within := field.stand_ins.filter(func(stand_in: StandIn) -> bool: return _plan_distance(stand_in.box(), NEAR_EAST) <= radius)
	_expect(within.is_empty() and _left_by_distance(field, NEAR_EAST) == by_distance.slice(2) and _drawn_wrong(field).is_empty(),
		"make_real_within leaves no stand-in within its radius, %.1f m, in one call, and those outside as they were (left: %s; drawn wrong: %s)" % [
			radius, ", ".join(_left_by_distance(field, NEAR_EAST)), "; ".join(_drawn_wrong(field))])
	var made := field.buildings.slice(real).map(_lot_of)
	_expect(made == by_distance.slice(0, 2) and "Tower" in made, "it finishes a building begun over frames, nearest first (%s)" % ", ".join(made))
	_expect_the_same(field, "by a jump")
	field.make_real_within(NEAR_EAST, radius)
	_expect(field.buildings.size() == real + 2, "called again, it makes nothing more real (%d)" % field.buildings.size())
	field.free()
	player.free()


# How many pieces the hidden building begun on a lot has, 0 with none.
func _pieces_begun(field: StandInField, lot: String) -> int:
	for child in field.get_children():
		var building := child as Building
		if building and not building.visible and _lot_of(building) == lot:
			return building.get_pieces().size()
	return 0


func _frames(count: int) -> void:
	for i in count:
		await process_frame


# Runs a callable in each frame after the field's work, on what is about to
# be drawn.
class Probe:
	extends Node

	var _look: Callable

	func _init(look: Callable) -> void:
		_look = look
		process_priority = 1000

	func _process(_delta: float) -> void:
		_look.call()


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
