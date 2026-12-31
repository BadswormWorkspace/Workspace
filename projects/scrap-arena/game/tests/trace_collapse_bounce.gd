extends SceneTree

## Brings a building down and follows every part that falls, physics step by
## physics step, to find the parts that go up again and what sends them up
## (issue #93). Physics only, so it runs headless, from the game folder:
##   godot --headless --path . -s res://tests/trace_collapse_bounce.gd -- --of=workshop
##   --of=workshop|tower   the district's workshop, as --bench-collapse breaks
##                         it, or the scale bench's ten-storey tower
##   --seconds=<n>         how long to follow the fall (12)
##   --csv=<path>          every part's height, speeds and contacts, each step
##   --bounce=<n>          gives the falling parts a PhysicsMaterial with it
##   --forget=landing|falling
##                         takes the parts out of the physics space and puts
##                         them back, moving as they were, so the next step has
##                         no contact impulses of the step before to start from:
##                         after every step in which one lost speed at once
##                         (landing), or, to compare, after every other step
##                         (falling)
##   --holes=<share>       first takes that share of the cubes of every piece
##                         above the ground storey, picked at random with a
##                         fixed seed, so small parts fall and settle as
##                         debris (Layers.DEBRIS)
##   --cap-up=<speed>      after each step, takes from each falling part the
##                         upward speed over this, in m/s: a trial of a fix
##   --all-debris          every part that settles does so on Layers.DEBRIS,
##                         whatever its size
##   --dig-at=<tick>       at that step, destroys every other settled part, so
##                         what rested on them loses its support
##   --capture-dir=<path>  saves the view at the steps of --capture-at (a
##                         comma-separated list); not headless, and with
##                         --fixed-fps 60, so each frame is one step
## It prints each rebound, a step in which a part that was going down is sent
## up at REBOUND_SPEED or more, with how high it rose and what it touched, and
## then the totals.

## Upward speed of a part's centre of mass, in m/s, that counts as a rebound.
const REBOUND_SPEED := 0.3
## A rise in metres that can be seen.
const SEEN_RISE := 0.05

var _tracks := {}
var _rebounds: Array[Dictionary] = []
var _changes: Array[String] = []
var _csv: FileAccess
var _tick := 0
var _bounce := -1.0
var _forget := ""
var _holes := 0.0
var _dig_at := -1
var _all_debris := false
var _cap_up := INF
var _capture_dir := ""
var _capture_at: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(93)
	var of := "workshop"
	var seconds := 12.0
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--of": of = value
			"--seconds": seconds = value.to_float()
			"--csv": _csv = FileAccess.open(value, FileAccess.WRITE)
			"--bounce": _bounce = value.to_float()
			"--forget": _forget = value
			"--holes": _holes = value.to_float()
			"--cap-up": _cap_up = value.to_float()
			"--capture-dir": _capture_dir = value
			"--capture-at": _capture_at = Array(value.split(",")).map(func(tick: String) -> int: return tick.to_int())
			"--all-debris": _all_debris = true
			"--dig-at": _dig_at = value.to_int()
	if _csv:
		_csv.store_line("tick,part,y,vx,vy,vz,wx,wy,wz,mass,layer,settled,held,contacts")
	var building := await _build(of)
	if not _capture_dir.is_empty():
		_look_at(building, of)
		await _frames(30)
	building.pieces_fell.connect(func(parts: Array[FallingPiece]) -> void:
		for part in parts:
			_follow(part))
	_make_holes(building)
	await physics_frame
	var break_ground := func() -> void:
		for piece in building.ground_pieces():
			building.break_piece(piece)
	# As each bench does: --bench-collapse in one batch, the scale bench not.
	if of == "tower":
		break_ground.call()
	else:
		Building.batch(break_ground)
	while _tick < seconds * Engine.physics_ticks_per_second:
		await physics_frame
		_tick += 1
		var landed := false
		for id: int in _tracks:
			var before: float = _tracks[id]["vy"]
			_step(_tracks[id])
			landed = landed or float(_tracks[id]["vy"]) - before > 1.0
		if _forget == ("landing" if landed else "falling"):
			_forget_contacts()
		_cap_rises()
		if _tick == _dig_at:
			_dig_settled()
		if _capture_at.has(_tick) and not _capture_dir.is_empty():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_capture_dir.path_join("%s-%03d.png" % [of, _tick]))
	_report(of)
	quit()


func _build(of: String) -> Building:
	if of == "tower":
		var bench: ScaleBench = load("res://scenes/scale_bench.tscn").instantiate()
		bench.city_size = 64.0
		root.add_child(bench)
		if bench.tower == null:
			bench.build()
		await _frames(30)
		return bench.tower
	Arena.enemies_enabled = false
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	await _frames(60)
	return arena.layout.largest_building


func _follow(part: FallingPiece) -> void:
	if _bounce >= 0.0:
		part.physics_material_override = PhysicsMaterial.new()
		part.physics_material_override.bounce = _bounce
	if _all_debris:
		part.settled.connect(func(settled: FallingPiece) -> void: settled.collision_layer = Layers.DEBRIS)
	_tracks[part.get_instance_id()] = {"part": part, "name": String(part.name), "from": _tick, "vy": 0.0,
		"centre": PhysicsServer3D.body_get_direct_state(part.get_rid()).center_of_mass_local,
		"low": INF, "climb": 0.0, "fastest": 0.0, "end": 0.0, "stopped": 0, "woke_at": -1, "woke_up": 0.0, "open": -1, "layer": part.collision_layer, "settled": false, "touching": {}}


func _step(track: Dictionary) -> void:
	if not is_instance_valid(track["part"]):
		return
	var part: FallingPiece = track["part"]
	var state := PhysicsServer3D.body_get_direct_state(part.get_rid())
	if state == null:
		return
	var y := (state.transform.origin + state.center_of_mass).y
	# A part that breaks has its centre of mass elsewhere at once: that is no
	# climb.
	var centre := state.center_of_mass_local
	if centre != track["centre"]:
		var jump := (state.transform.basis * (centre - (track["centre"] as Vector3))).y
		track["low"] += jump
		if track["open"] >= 0:
			_rebounds[track["open"]]["from"] += jump
		track["centre"] = centre
	var velocity := state.linear_velocity
	if part.is_settled != track["settled"] or part.collision_layer != track["layer"]:
		_changes.append("t %d %s settled %s layer %d to %d" % [_tick, track["name"], part.is_settled, track["layer"], part.collision_layer])
		if track["settled"] and not part.is_settled:
			_changes[-1] += " WOKE"
			track["woke_at"] = _tick
		track["settled"] = part.is_settled
		track["layer"] = part.collision_layer
	var touching := {}
	for i in state.get_contact_count():
		var other := state.get_contact_collider_object(i)
		if other == null:
			continue
		var key := "%s:%s" % [_kind_of(other), other.name]
		var impulse := state.get_contact_impulse(i)
		touching[key] = (touching.get(key, Vector3.ZERO) as Vector3) + impulse
	if _csv:
		_csv.store_line("%d,%s,%.4f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.0f,%d,%d,%d,%s" % [_tick, track["name"], y,
			velocity.x, velocity.y, velocity.z, state.angular_velocity.x, state.angular_velocity.y, state.angular_velocity.z,
			part.mass, part.collision_layer, int(part.is_settled), int(part.is_held),
			"|".join(touching.keys().map(func(key: String) -> String: return "%s(%.0f)" % [key, (touching[key] as Vector3).y]))])
	var before: float = track["vy"]
	if not part.is_settled and velocity.y >= REBOUND_SPEED and before < REBOUND_SPEED and track["open"] < 0:
		_rebounds.append({"tick": _tick, "name": track["name"], "part": part, "before": before, "after": velocity.y, "from": y,
			"rise": 0.0, "spin": state.angular_velocity.length(), "spin_before": track["spin"] if track.has("spin") else 0.0,
			"mass": part.mass, "touching": touching, "age": _tick - int(track["from"])})
		track["open"] = _rebounds.size() - 1
	if track["open"] >= 0:
		var rebound: Dictionary = _rebounds[track["open"]]
		rebound["rise"] = maxf(rebound["rise"], y - float(rebound["from"]))
		if velocity.y <= 0.0 or part.is_settled:
			track["open"] = -1
	# Until a part first goes slower down than before, it falls freely.
	if track["low"] != INF or velocity.y > before:
		track["low"] = minf(track["low"], y)
		track["climb"] = maxf(track["climb"], y - float(track["low"]))
	track["fastest"] = maxf(track["fastest"], velocity.y)
	track["end"] = y
	if not part.is_settled:
		track["stopped"] = _tick
	if track["woke_at"] >= 0 and _tick - int(track["woke_at"]) < 4:
		track["woke_up"] = maxf(track["woke_up"], velocity.y)
	track["vy"] = velocity.y
	track["spin"] = state.angular_velocity.length()


## A camera of its own, level with the middle of the building, from the south.
func _look_at(building: Building, of: String) -> void:
	var box := ScaleBench.box_of(building)
	var camera := Camera3D.new()
	camera.fov = 50.0
	root.add_child(camera)
	camera.global_position = box.get_center() + Vector3(0.0, 0.0, 62.0 if of == "tower" else 20.0)
	camera.make_current()


func _make_holes(building: Building) -> void:
	if _holes <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 93
	var ground := building.ground_pieces()
	Building.batch(func() -> void:
		for piece in building.get_pieces():
			if piece.cubes == null or ground.has(piece):
				continue
			for cell in piece.cubes.standing_cells():
				if rng.randf() < _holes:
					piece.damage_cell(cell, INF))


func _dig_settled() -> void:
	var settled := _tracks.values().filter(func(track: Dictionary) -> bool:
		return is_instance_valid(track["part"]) and (track["part"] as FallingPiece).is_settled)
	Building.batch(func() -> void:
		for i in range(0, settled.size(), 2):
			var part: FallingPiece = settled[i]["part"]
			for cell in part.cubes.standing_cells():
				part.damage_cell(cell, INF))
	print("t %d dug %d of %d settled parts" % [_tick, ceili(settled.size() / 2.0), settled.size()])


func _cap_rises() -> void:
	if _cap_up == INF:
		return
	for track: Dictionary in _tracks.values():
		if not is_instance_valid(track["part"]):
			continue
		var part: FallingPiece = track["part"]
		if not part.is_settled and part.linear_velocity.y > _cap_up:
			part.linear_velocity.y = _cap_up


func _forget_contacts() -> void:
	var moving: Array[Array] = []
	for id: int in _tracks:
		if is_instance_valid(_tracks[id]["part"]) and not (_tracks[id]["part"] as FallingPiece).is_settled:
			var body := (_tracks[id]["part"] as FallingPiece).get_rid()
			moving.append([body, PhysicsServer3D.body_get_space(body), PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM),
				PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY),
				PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)])
	for entry in moving:
		PhysicsServer3D.body_set_space(entry[0], RID())
	for entry in moving:
		PhysicsServer3D.body_set_space(entry[0], entry[1])
		PhysicsServer3D.body_set_state(entry[0], PhysicsServer3D.BODY_STATE_TRANSFORM, entry[2])
		PhysicsServer3D.body_set_state(entry[0], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, entry[3])
		PhysicsServer3D.body_set_state(entry[0], PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, entry[4])


## What a part touched: the ground, a standing piece, a part still falling, or
## one settled on the WORLD or the DEBRIS layer.
static func _kind_of(other: Object) -> String:
	if other is FallingPiece:
		var part := other as FallingPiece
		if not part.is_settled:
			return "held" if part.is_held else "falling"
		return "settled-debris" if part.collision_layer == Layers.DEBRIS else "settled-world"
	return "standing" if other is BuildingPiece else "static" if other is StaticBody3D else other.get_class()


func _report(of: String) -> void:
	for change in _changes:
		print(change)
	_rebounds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rise"] > b["rise"])
	var by_kind := {}
	var seen := 0
	for rebound in _rebounds:
		var kinds := {}
		for key: String in rebound["touching"]:
			kinds[key.get_slice(":", 0)] = true
		var names := kinds.keys()
		names.sort()
		var group := "+".join(names) if not names.is_empty() else "nothing"
		if float(rebound["rise"]) >= SEEN_RISE:
			seen += 1
			var entry: Array = by_kind.get_or_add(group, [0, 0.0])
			entry[0] += 1
			entry[1] = maxf(entry[1], rebound["rise"])
	for rebound in _rebounds.slice(0, 40):
		print("rebound t %d %s %.0f kg: vy %.2f to %.2f, rose %.3f m, spin %.2f to %.2f, touching %s" % [rebound["tick"], rebound["name"],
			rebound["mass"], rebound["before"], rebound["after"], rebound["rise"], rebound["spin_before"], rebound["spin"], rebound["touching"]])
	print("%s: %d parts fell, %d rebounds, %d of them rose %.2f m or more: %s" % [of, _tracks.size(), _rebounds.size(), seen, SEEN_RISE, by_kind])
	var all := _tracks.values()
	var highest: Dictionary = all.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a["climb"] >= b["climb"] else b)
	var fastest: Dictionary = all.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a["fastest"] >= b["fastest"] else b)
	var woken := all.filter(func(track: Dictionary) -> bool: return track["woke_at"] >= 0)
	print("%s: climbs at most %.2f m from its lowest point (%s) | fastest up %.2f m/s (%s) | last part moving at %.1f s | mean height at the end %.2f m" % [
		of, highest["climb"], highest["name"], fastest["fastest"], fastest["name"],
		all.map(func(track: Dictionary) -> int: return track["stopped"]).max() / float(Engine.physics_ticks_per_second),
		all.reduce(func(sum: float, track: Dictionary) -> float: return sum + float(track["end"]), 0.0) / all.size()])
	print("%s: %d parts settled on DEBRIS | %d woke, the fastest up at %.2f m/s in the 4 steps from waking" % [
		of, _changes.filter(func(change: String) -> bool: return change.ends_with("to %d" % Layers.DEBRIS)).size(), woken.size(),
		woken.reduce(func(most: float, track: Dictionary) -> float: return maxf(most, track["woke_up"]), 0.0)])


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
