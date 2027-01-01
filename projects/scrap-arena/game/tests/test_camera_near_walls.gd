extends SceneTree

## Where the camera goes when the player's robot stands by a wall (issue #148):
## never through the wall, and never onto the robot; and by a deck just higher
## than the robot (issue #282): never into it. Run headless from the game folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_camera_near_walls.gd
## Prints one line per check and exits with code 0 only when all pass.

const DESIGNS := ["res://data/robots/vehicle.tres", "res://data/robots/tank.tres"]
## The yard's face of a stack of two containers, 5 m high, and its middle.
const FACE_X := -43.0
const FACE_Z := -14.0
## The nearest the camera may be to the box round the robot, in metres.
const CLEAR := 1.4
## Long enough for the camera to get where it is going.
const SETTLE := 30
## Half the side of the kit's floor slab, and its pillars' middles from its own,
## in metres. On its pillars its underside is 4.5 m up.
const DECK_HALF := 5.0
const PILLAR_AT := 4.5

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Eight times as fast, with the same steps: there are many places to try.
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second *= 8
	for path: String in DESIGNS:
		var arena := await _arena(path)
		await _check_beside_a_stack(arena, 0.0)
		await _check_beside_a_stack(arena, deg_to_rad(20.0))
		arena.free()
	var arena := await _arena(DESIGNS[0])
	await _check_in_the_open(arena)
	await _check_under_a_ceiling(arena)
	arena.free()
	# As many steps as drawn frames, as in the game: the camera moves on a frame
	# and is measured on a step, and #282 came of the two in turn.
	Engine.physics_ticks_per_second /= 8
	Engine.time_scale = 1.0
	arena = await _arena(DESIGNS[0])
	await _check_by_a_deck(arena)
	arena.free()
	print("camera near walls: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Beside the stack at three distances, turned four ways, looking all round.
func _check_beside_a_stack(arena: Arena, down: float) -> void:
	var rig := arena.camera_rig
	var player := arena.player
	var bounds := player.get_bounds()
	var through := PackedStringArray()
	var nearest := INF
	var nearest_at := ""
	for gap: float in [0.05, 0.3, 0.8]:
		for heading in [0, 90, 180, 270]:
			var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(heading)), Vector3.ZERO) * bounds
			for view in range(0, 360, 20):
				_put(player, Vector3(FACE_X + gap - turned.position.x, 0.05, FACE_Z), deg_to_rad(heading))
				rig.yaw = deg_to_rad(view)
				rig.pitch = -down
				await _physics_frames(SETTLE)
				await process_frame
				var at := rig.camera.global_position
				var place := "gap %.2f, heading %d, view %d" % [gap, heading, view]
				if _wall_between(rig.global_position, at, player) or _in_a_wall(at):
					through.append(place)
				var local := player.to_local(at)
				var distance := local.distance_to(local.clamp(bounds.position, bounds.end))
				if distance < nearest:
					nearest = distance
					nearest_at = place
	var name := "%s, looking down %d degrees" % [player.design.display_name, roundi(rad_to_deg(down))]
	_expect(through.is_empty(), "%s: the camera stays on the robot's side of walls (%d views through one, first: %s)" % [
		name, through.size(), through[0] if not through.is_empty() else "none"])
	_expect(nearest >= CLEAR, "%s: the camera stays %.2f m or more from the robot (%s)" % [name, nearest, nearest_at])


func _check_in_the_open(arena: Arena) -> void:
	var rig := arena.camera_rig
	_put(arena.player, Vector3(0.0, 0.05, 24.0), 0.0)
	rig.yaw = 0.0
	rig.pitch = deg_to_rad(-15.0)
	await _physics_frames(SETTLE)
	await process_frame
	var expected := rig.global_transform * (Basis(Vector3.RIGHT, rig.pitch) * Vector3(0.0, 0.0, rig.spring_length))
	_expect(rig.camera.global_position.distance_to(expected) < 0.01, "in the open it stands at its full length, in the middle (%.3f m off)" %
		rig.camera.global_position.distance_to(expected))


## With a wall behind and a ceiling over the robot it rises no further than the
## ceiling lets it.
func _check_under_a_ceiling(arena: Arena) -> void:
	var rig := arena.camera_rig
	var at := Vector3(0.0, 0.05, 24.0)
	var back := arena.player.get_bounds().end.z
	arena.add_child(_box(Vector3(20.0, 12.0, 1.0), at + Vector3(0.0, 6.0, back + 0.8)))
	arena.add_child(_box(Vector3(20.0, 1.0, 20.0), at + Vector3(0.0, 5.5, 0.0)))
	_put(arena.player, at, 0.0)
	rig.yaw = 0.0
	rig.pitch = deg_to_rad(-15.0)
	await _physics_frames(SETTLE)
	await process_frame
	var height := rig.camera.global_position.y
	_expect(height < 5.05 and not _in_a_wall(rig.camera.global_position) and height > rig.global_position.y,
		"under a ceiling at 5 m it stays below it (%.2f m)" % height)


## Stopped just past a deck, with the deck behind and over the camera, and
## driving back under it: the camera never enters the deck while the view
## moves, and a player who keeps the crosshair on a target ahead has it there.
func _check_by_a_deck(arena: Arena) -> void:
	var rig := arena.camera_rig
	var middle := Vector3(0.0, 0.05, 24.0)
	# The kit's own pieces: a ray from inside the slab meets its other cubes.
	var pillar := DistrictBuildings.PILLAR
	var slab := DistrictBuildings.SLAB
	var placements: Array[Dictionary] = [DistrictBuildings._placed(slab, "Deck",
		Vector3(middle.x, pillar.size.y + slab.size.y * 0.5, middle.z))]
	for x: float in [-PILLAR_AT, PILLAR_AT]:
		for z: float in [-PILLAR_AT, PILLAR_AT]:
			placements.append(DistrictBuildings._placed(pillar, "Pillar%d" % placements.size(),
				Vector3(middle.x + x, pillar.size.y * 0.5, middle.z + z)))
	DistrictLevel._building(arena, "Overpass", placements)
	var goal := _box(Vector3(4.0, 2.0, 1.0), middle)
	arena.add_child(goal)
	var inside := PackedStringArray()
	var blind := PackedStringArray()
	for past: float in [-2.0, 0.0, 1.0, 1.7, 2.5, 3.5]:
		var at := middle + Vector3(0.0, 0.0, -DECK_HALF - past)
		_put(arena.player, at, 0.0)
		rig.yaw = 0.0
		# A hand that moves the view up and down, by up to a degree a step.
		for step in 240:
			rig.pitch = deg_to_rad(-12.0 + 10.0 * sin(step * 0.1))
			await _physics_frames(1)
			if step >= SETTLE and _in_a_wall(rig.camera.global_position):
				inside.append("%.1f m past, looking down %d degrees" % [past, roundi(-rad_to_deg(rig.pitch))])
		# Then the crosshair is kept on a target ahead that goes away metre by
		# metre: whether #282 blocked the aim hung on where the view came from.
		for ahead in range(10, 32):
			goal.global_position = at + Vector3(0.0, 1.0, -ahead)
			for step in SETTLE * 2:
				var to_goal := goal.global_position - rig.camera.global_position
				rig.pitch = atan2(to_goal.y, -to_goal.z)
				await _physics_frames(1)
				if step >= SETTLE and rig.get_aim_hit([arena.player.get_rid()]).get("collider") != goal:
					blind.append("%.1f m past, at %d m" % [past, ahead])
					break
	_expect(inside.is_empty(), "by a deck the camera never enters it while the view moves (%d steps inside, first: %s)" % [
		inside.size(), inside[0] if not inside.is_empty() else "none"])
	_expect(blind.is_empty(), "by a deck the crosshair reaches a target ahead (not from: %s)" % (", ".join(blind) if not blind.is_empty() else "none"))
	inside.clear()
	for step in 120:
		_put(arena.player, middle + Vector3(0.0, 0.0, -DECK_HALF - 4.0 + step * 0.1), 0.0)
		rig.pitch = deg_to_rad(-15.0)
		await _physics_frames(1)
		if _in_a_wall(rig.camera.global_position):
			inside.append("%.1f m past" % (4.0 - step * 0.1))
	_expect(inside.is_empty(), "backing under a deck the camera never enters it (%d steps inside, first: %s)" % [
		inside.size(), inside[0] if not inside.is_empty() else "none"])
	# Just past a deck 1 m higher than the kit's, looking out along its edge, the
	# arm meets the edge from outside and the camera stands risen in front of it.
	# As the view comes up the edge gets in its way: it is to come down past it,
	# not to drop all the way in one step, which is 0.3 m.
	arena.get_node("Overpass").free()
	arena.add_child(_box(Vector3(DECK_HALF * 2.0, 0.5, DECK_HALF * 2.0), middle * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 5.75))
	_put(arena.player, middle + Vector3(0.0, 0.0, -DECK_HALF - 0.6), 0.0)
	rig.yaw = deg_to_rad(45.0)
	inside.clear()
	var drop := 0.0
	var highest := 0.0
	var last := INF
	for step in 240:
		rig.pitch = deg_to_rad(-25.0 - 20.0 * cos(step * 0.04))
		await _physics_frames(1)
		var at := rig.camera.global_position
		if step >= SETTLE:
			drop = maxf(drop, last - at.y)
			highest = maxf(highest, at.y)
			if _in_a_wall(at):
				inside.append("looking down %d degrees" % roundi(-rad_to_deg(rig.pitch)))
		last = at.y
	_expect(highest > 5.6 and drop < 0.15 and inside.is_empty(),
		"by a deck's edge the camera comes down from %.2f m without dropping at once (%.2f m in a step, %d steps inside)" % [
			highest, drop, inside.size()])


static func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	return body


func _put(player: PlayerRobot, at: Vector3, yaw: float) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = at
	player.rotation.y = yaw
	player.reset_physics_interpolation()


func _wall_between(from: Vector3, to: Vector3, player: PlayerRobot) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _in_a_wall(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = Layers.WORLD
	return not root.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _arena(path: String) -> Arena:
	Arena.player_design_path = path
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	for enemy in arena.get_enemies():
		enemy.queue_free()
	# It must stay where it is put, whatever stands there.
	arena.player.set_physics_process(false)
	await _physics_frames(5)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
