class_name ScaleBench
extends Node3D

## The scale bench: a square city of the proving city's size, its ground a
## GroundGrid of 0.5 m cubes and its buildings drawn from their cubes, and the
## things part 1 of the destructible world must afford in it, measured frame
## by frame on the cube rules: a drive along its streets, the collapse of a
## tower cut through its ground storey, a dig and bursts of many cubes from
## one piece. The buildings far from the camera are stand-ins, which a
## StandInField makes real as it nears them (plan 1c). Run as its scene
## (res://scenes/scale_bench.tscn), it builds the city, runs the phases and
## prints a report (ScaleBenchReport); a check builds a smaller city by
## lowering city_size and runs the phases itself.
##
## The city is centred on the origin, north at -Z. Streets STREET wide run
## along x and z on a grid of LOT + STREET, the first one along the ground's
## west and north edges, and every square between them is a lot LOT wide: the
## streets are asphalt, the lots concrete. Each lot holds one of the
## district's building layouts, the tower the lot nearest the origin. It is
## lit and drawn in the district's cel look.

## The side of the city, in metres.
const CITY_SIZE := 1000.0
## The side of a lot, and the width of a street, in metres.
const LOT := 40.0
const STREET := 12.0
## The seed of the layouts' choice and of the dig.
const SEED := 2812
## How many storeys the tower has.
const TOWER_STOREYS := 10
## How fast the drive moves, in metres per second: R03's 140 km/h, the highest
## game top speed (docs/scrap-arena/speeds-design.md), at which stand-ins come
## nearest before they are real (plan 1c, D8).
const DRIVE_SPEED := 38.9
## How many cubes the dig removes a second.
const DIG_PER_SECOND := 60
## How many frames the scene runs each phase for.
const PHASE_FRAMES := 1200
## The phases the scene runs, in order.
const PHASES: Array[StringName] = [&"drive", &"collapse", &"dig", &"burst"]
## How often the burst phase takes cubes from a piece, in seconds of the
## phase, from its first frame.
const BURST_INTERVAL := 0.5
## How many cubes a burst takes from one piece, in one batch: the hide burst
## of plan 1a's evidence, 20 cubes of a container.
const BURST_CUBES := 20
## How far the middle of the piece a burst takes cubes from may be from the
## burst's street crossing, in metres, in plan view (_flat_distance, height
## left out): not a distance in 3D from the camera, which stands EYE_HEIGHT
## above that crossing.
const BURST_RADIUS := 40.0
## The frames that -- --log-slow-frames logs are those over this, in
## milliseconds (SlowFrameLog).
const SLOW_FRAME_MS := SlowFrameLog.SLOW_FRAME_MS
## The name each phase's capture is saved under, followed by the phase.
const CAPTURE_PREFIX := "cubes-stage-2c-scale-"

## The height of the camera above the ground at street level, in metres.
const EYE_HEIGHT := 2.0
## How far ahead along the streets the drive looks, in metres.
const LOOK_AHEAD := 20.0
## How far the collapse's camera is from the tower, in metres.
const COLLAPSE_DISTANCE := 60.0
## How far from the dig's camera the dig removes cubes, in metres.
const DIG_RADIUS := 40.0
## How many places the dig tries for a cube before it gives up on one.
const DIG_TRIES := 16

## The side of the city built, in metres; a check may lower it.
var city_size := CITY_SIZE
## The folder run_phase saves a capture of each phase's middle frame to, as
## CAPTURE_PREFIX<phase>.png; empty, the default, for none. Run as its scene,
## the bench takes it from a user argument, -- --capture-dir=<folder>, and also
## captures a building becoming real, after the drive (SwitchPair).
var capture_dir := ""
## Whether run_phase logs its frames over SLOW_FRAME_MS (SlowFrameLog). Run as
## its scene, the bench takes it from a user argument, -- --log-slow-frames.
var log_slow_frames := false
## The field's radius and lead to use instead of its own, in metres, for a
## check's smaller city, given to the field by build(); below 0, none
## (StandInField.real_radius_override, lead_override).
var real_radius_override := -1.0
var lead_override := -1.0
## The city's ground, set by build().
var ground: GroundGrid
## The city's buildings: a stand-in for each lot, made real near the camera.
## Set by build().
var field: StandInField
## The real buildings of the city, in the order they became real: the field's
## own list.
var buildings: Array[Building] = []
## The tower on the lot nearest the origin, once it is real; null until then.
var tower: Building
## The camera the phases move, set by build().
var camera: Camera3D
## The time of build() and of each of its parts, in microseconds, set by
## build() (plan 1c, D10): build, the whole; look, the sky, the sun and the
## camera, and placements, every lot's placements and the types they use, set
## up before the parts; types, the piece types' meshes and cube
## arrays (load_types), as meshes and cube_arrays; ground; stand_ins, the
## field and a stand-in for each lot; buildings, the real buildings near the
## drive's first camera, built, with contacts beside it, the time of their
## contacts read (CubeContacts), as contacts_between, between pieces, and
## contacts_ground, on the ground (Building.timing_contacts). The look, the
## placements, the types, the ground, the stand-ins and the buildings follow
## each other and make the whole.
var load_us := {}

## How many lots each side of the city has.
var _lots_per_side := 0
## The cells of each type's cubes, by type, as PieceType.cube_cells gives them.
var _cells_by_type := {}
## The buildings that have let pieces fall, as a set: those whose falling
## pieces a frame counts.
var _fallen_in := {}
## The place of each lot's building in the order the lots are laid, by its
## name.
var _lot_order := {}
## The box round the tower, undamaged, real or not.
var _tower_box := AABB()


## Builds the city: the look and the camera, each lot's placements, then the
## piece types they use (load_types), its ground, a stand-in for the building
## on each lot, the tower among them, and, with the camera where the drive
## starts, the real buildings within the field's reach of it.
## Times each part of it in load_us (plan 1c, D10).
func build() -> void:
	var started := Time.get_ticks_usec()
	assert(size_problem(city_size) == "", size_problem(city_size))
	_lots_per_side = floori((city_size - STREET) / (LOT + STREET))
	_build_look()

	# The placements of each lot, by its name, in the order they are built.
	var looked := Time.get_ticks_usec()
	var layouts: Array = [DistrictBuildings.workshop(), DistrictBuildings.annex(), DistrictBuildings.catwalk(),
		DistrictBuildings.water_tower()]
	var tower_lot := _tower_lot()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var lots := {}
	for z in _lots_per_side:
		for x in _lots_per_side:
			var centre := Vector3(_lot_centre(x), 0.0, _lot_centre(z))
			if Vector2i(x, z) == tower_lot:
				lots["Tower"] = _centred(tower_placements(TOWER_STOREYS), centre)
			else:
				lots["Lot_%d_%d" % [x, z]] = _centred(layouts[rng.randi_range(0, layouts.size() - 1)], centre)
	var types := {}
	for placements: Array[Dictionary] in lots.values():
		for placement in placements:
			types[placement["type"]] = true

	var placed := Time.get_ticks_usec()
	var type_parts := load_types(types.keys())

	var typed := Time.get_ticks_usec()
	ground = GroundGrid.new()
	ground.name = "Ground"
	add_child(ground)
	ground.position = Vector3(-city_size / 2.0, 0.0, -city_size / 2.0)
	var columns := roundi(city_size / GroundGrid.CELL)
	ground.setup(Vector2i(columns, columns), _top_material)

	var grounded := Time.get_ticks_usec()
	field = StandInField.new()
	field.name = "Buildings"
	field.real_radius_override = real_radius_override
	field.lead_override = lead_override
	field.player = camera
	field.became_real.connect(_on_became_real)
	buildings = field.buildings
	add_child(field)
	for lot_name: String in lots:
		var stand_in := StandIn.new(lots[lot_name])
		stand_in.name = lot_name
		_lot_order[lot_name] = _lot_order.size()
		field.add_stand_in(stand_in)
		if lot_name == "Tower":
			_tower_box = stand_in.box()

	var stood := Time.get_ticks_usec()
	Building.timing_contacts = true
	Building.contacts_between_us = 0.0
	Building.contacts_ground_us = 0.0
	_place_camera(PHASES[0])
	field.make_real_within(camera.global_position, field.reach_in_use())
	Building.timing_contacts = false
	var ended := Time.get_ticks_usec()
	load_us = {"build": float(ended - started), "look": float(looked - started), "placements": float(placed - looked),
		"types": float(typed - placed),
		"meshes": type_parts.meshes, "cube_arrays": type_parts.cube_arrays, "ground": float(grounded - typed),
		"stand_ins": float(stood - grounded), "buildings": float(ended - stood),
		"contacts": Building.contacts_between_us + Building.contacts_ground_us,
		"contacts_between": Building.contacts_between_us, "contacts_ground": Building.contacts_ground_us}


## Follows a building made real: it may let pieces fall, and it may be the
## tower.
func _on_became_real(building: Building) -> void:
	if building.name == &"Tower":
		tower = building
	building.pieces_fell.connect(func(_bodies: Array[FallingPiece]) -> void: _fallen_in[building] = true)


## Makes, for each piece type, what its pieces would make when the first of
## them is built, and returns how long it took, in microseconds: meshes, its
## model's mesh or its cubes' meshes made from the cube model; cube_arrays, the
## cubes' arrays read back (PieceType.cube_arrays) and merged into the mesh
## and boxes every piece of the type shares (PieceView), and the cubes'
## health summed (PieceType.built_health). Every piece built after it finds
## them made, so the buildings' time is the pieces' own.
static func load_types(types: Array) -> Dictionary:
	var meshes := 0.0
	var cube_arrays := 0.0
	for type: PieceType in types:
		var started := Time.get_ticks_usec()
		var has_cubes := not type.cube_pieces().is_empty()
		if not has_cubes:
			type.model_mesh()
		var meshed := Time.get_ticks_usec()
		if has_cubes:
			PieceView.shared_mesh(type)
			type.built_health()
		meshes += meshed - started
		cube_arrays += Time.get_ticks_usec() - meshed
	return {"meshes": meshes, "cube_arrays": cube_arrays}


## The placements of the tower: the workshop's east bay (DistrictBuildings,
## its Bay1 pieces) stacked storeys high, where the workshop has it. Its
## ground storey is the bay's, each storey above is the bay's upper storey on
## the floor slab of the one below, and the bay's roof is on the top storey.
## A storey is as high as the kit's pillar and slab, Building.GROUND_STOREY;
## Building.UPPER_STOREY, the M1 house's, is lower than a kit pillar. Pieces
## are named after their storey, Storey0PillarBackLeft to Storey9WallBack1,
## the slabs Storey0Floor to Storey8Floor, and the roof RoofBeamLeft,
## RoofBack and so on.
static func tower_placements(storeys: int) -> Array[Dictionary]:
	assert(storeys >= 2, "a tower has a ground storey and an upper one at least")
	var pitch := DistrictBuildings.PILLAR.size.y + DistrictBuildings.SLAB.size.y
	var placements: Array[Dictionary] = []
	for placement in DistrictBuildings.workshop():
		var piece_name: String = placement["name"]
		if piece_name.begins_with("Bay1Ground"):
			placements.append(_raised(placement, "Storey0" + piece_name.trim_prefix("Bay1Ground"), 0.0))
		elif piece_name == "Bay1Floor":
			for storey in storeys - 1:
				placements.append(_raised(placement, "Storey%dFloor" % storey, storey * pitch))
		elif piece_name.begins_with("Bay1Upper"):
			for storey in range(1, storeys):
				placements.append(_raised(placement, "Storey%d%s" % [storey, piece_name.trim_prefix("Bay1Upper")], (storey - 1) * pitch))
		elif piece_name.begins_with("Bay1"):
			placements.append(_raised(placement, piece_name.trim_prefix("Bay1"), (storeys - 2) * pitch))
	return placements


## Runs a phase for a number of frames and returns what it measured:
## frame_ms, each frame's time in milliseconds; draw_calls, the draw calls of
## each frame; slowest_frame, the index of its slowest frame; falling_peak,
## the most pieces and parts falling at once at the end of a frame, over
## every building (Building.get_falling); loose_peak, the most of them and of
## fragments (CubeFragment) together; piece_rebuild_us and
## chunk_rebuild_us, the time of each piece rebuild (the dig's damage_cell on
## a piece, with what follows it on the rules: its redraw and colliders, its
## split and the support pass) and each chunk rebuild (GroundGrid.remove_cell)
## the phase made, in microseconds; slow_frames, with log_slow_frames, the
## lines of its frames over SLOW_FRAME_MS (SlowFrameLog), each with the field's
## work inside the frame's time. And by phase: for
## the collapse, cut_us, cut_cubes and cut_pieces, the time of its cut and the
## cubes and pieces it took; for the dig, dig_expected, the cubes
## DIG_PER_SECOND owes over the frames' time, and dig_piece_cubes and
## dig_ground_cells, the cubes of pieces and the cells of the ground it
## removed; for the burst, burst_us, the time of each burst's batch with what
## follows it, and bursts, a record of each (see _burst); for the dig and the
## burst, support_pass_us, the time of each support pass they ran
## (Building.support_pass_us). And of the stand-ins (plan 1c): jump_us, the
## time of the field's make_real_within, called with the camera where the phase
## starts, before its first frame and in none of its frames' times, and
## jump_made, the buildings it made real; made_real, those that became real in
## the phase's frames, some of them queued in the phase before, and real, those
## real at its end; field_us, the field's
## work in each frame, in microseconds; and for the drive field_radius, the
## field's radius, within_frames, the frames with a stand-in within it of the
## camera, and nearest_stand_in, the distance of the nearest one in any frame,
## in metres (breaks_of), found after the last frame. The phases:
##   - &"drive": the camera EYE_HEIGHT above the streets, moving round a loop
##     of them at DRIVE_SPEED, looking ahead along it;
##   - &"collapse": the camera COLLAPSE_DISTANCE south of the tower, level
##     with its middle; at the first frame every piece of its ground storey
##     loses the middle layer of its cubes (middle_layer) and every layer
##     below it, all in one Building.batch, so nothing of it stands on the
##     ground and what is above falls, as parts, into the tower's lot;
##   - &"dig": the camera EYE_HEIGHT above the street crossing nearest the
##     origin, looking north; DIG_PER_SECOND cubes go a second within
##     DIG_RADIUS of it, owed as the frames' time passes, picked by a random
##     number generator seeded with SEED, a cube of a piece (damage_cell(cell,
##     INF), so splits and the support pass run) and a cell of the ground in
##     turn. A cube the dig finds no place for in DIG_TRIES tries is owed no
##     more and is not counted as removed;
##   - &"burst": the camera EYE_HEIGHT above the first street crossing east
##     of the dig's whose BURST_RADIUS circle does not meet the dig's
##     (_burst_crossing), looking north, so the pieces round it are whole; at
##     the first frame and every BURST_INTERVAL of the frames' time after, a
##     standing piece whose middle is within BURST_RADIUS of it, with more
##     than BURST_CUBES cubes, picked by a random number generator seeded with
##     SEED, loses BURST_CUBES of them in one Building.batch (see _burst).
func run_phase(phase: StringName, frames: int) -> Dictionary:
	assert(phase in PHASES, "no phase %s" % phase)
	var frame_ms := PackedFloat32Array()
	var draw_calls := PackedInt32Array()
	var piece_rebuild_us := PackedFloat32Array()
	var chunk_rebuild_us := PackedFloat32Array()
	var result := {}
	var dig := Dig.new()
	dig.rng.seed = SEED
	var burst := Burst.new()
	burst.rng.seed = SEED
	var burst_us := PackedFloat32Array()
	var bursts := []
	var timing_support := phase in [&"dig", &"burst"]
	if timing_support:
		Building.support_pass_us = PackedFloat32Array()
		Building.timing_support = true
	var slow := SlowFrameLog.new(get_viewport()) if log_slow_frames else null
	_place_camera(phase)
	var real_before := buildings.size()
	var jumped := Time.get_ticks_usec()
	field.make_real_within(camera.global_position, field.reach_in_use())
	result["jump_us"] = float(Time.get_ticks_usec() - jumped)
	result["jump_made"] = buildings.size() - real_before
	var watch := Watch.new()
	for stand_in in field.stand_ins:
		watch.boxes[String(stand_in.name)] = stand_in.box()
	field.became_real.connect(watch.note_real)
	var field_us := PackedFloat32Array()
	# The first frame's time holds no work of the field's unless it runs again.
	field.last_frame_us = 0
	field.last_frame_pieces = 0
	var travelled := 0.0
	var phase_seconds := 0.0
	var falling_peak := 0
	var loose_peak := 0
	var slowest := 0
	var last := Time.get_ticks_usec()
	for frame in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		# What the bench itself does here counts in the next frame's time.
		var seconds := (now - last) / 1e6
		last = now
		frame_ms.append(seconds * 1000.0)
		phase_seconds += frame_ms[frame] / 1000.0
		if frame_ms[frame] > frame_ms[slowest]:
			slowest = frame
		# This frame's time was spent on the camera where it still is, and the
		# field's last work is part of it.
		field_us.append(field.last_frame_us)
		watch.points.append(camera.global_position)
		draw_calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if slow:
			slow.note(frame, phase_seconds, frame_ms[frame], ScaleBenchReport.field_work(field) if frame_ms[frame] > SLOW_FRAME_MS else "")
		match phase:
			&"drive":
				travelled += DRIVE_SPEED * seconds
				place_on_loop(travelled)
			&"collapse":
				if frame == 0:
					_start_collapse(result)
			&"dig":
				if frame == 0:
					_start_dig(dig)
				dig.owed += DIG_PER_SECOND * seconds
				dig.expected += DIG_PER_SECOND * seconds
				_dig(dig, piece_rebuild_us, chunk_rebuild_us)
			&"burst":
				if frame == 0:
					_start_burst(burst)
				if phase_seconds >= burst.next_at:
					burst.next_at += BURST_INTERVAL
					_burst(burst, bursts, burst_us)
		var falling := _falling_count()
		falling_peak = maxi(falling_peak, falling)
		loose_peak = maxi(loose_peak, falling + CubeFragment.count_alive())
		if not capture_dir.is_empty() and frame == frames / 2:
			await RenderingServer.frame_post_draw
			save_capture(frame_image(), CAPTURE_PREFIX + phase)
	field.became_real.disconnect(watch.note_real)
	if timing_support:
		Building.timing_support = false
		result["support_pass_us"] = Building.support_pass_us
		Building.support_pass_us = PackedFloat32Array()
	result.merge({"frame_ms": frame_ms, "draw_calls": draw_calls, "piece_rebuild_us": piece_rebuild_us,
		"chunk_rebuild_us": chunk_rebuild_us, "slowest_frame": slowest, "falling_peak": falling_peak, "loose_peak": loose_peak,
		"slow_frames": slow.lines if slow else PackedStringArray(),
		"real": buildings.size(), "made_real": watch.made.size(), "field_us": field_us})
	if phase == &"drive":
		var breaks := breaks_of(watch.points, watch.boxes, watch.made, field.radius_in_use())
		result["field_radius"] = field.radius_in_use()
		result["within_frames"] = breaks.frames
		result["nearest_stand_in"] = breaks.nearest
	if phase == &"dig":
		result["dig_expected"] = dig.expected
		result["dig_piece_cubes"] = dig.piece_cubes
		result["dig_ground_cells"] = dig.ground_cells
	if phase == &"burst":
		result["burst_us"] = burst_us
		result["bursts"] = bursts
	return result


## How a phase's frames kept D3's rule (plan 1c), that no stand-in's box is
## within a radius of the camera, in plan view: frames, how many broke it, and
## nearest, the distance of the nearest stand-in in any of them, INF without
## one. points is where the camera was in each frame, boxes the box of each
## stand-in at the first, by its name, and made the frame in which each that
## became real did so, by its name: from that frame on it is no stand-in. It
## is found from these after the phase, so it costs its frames nothing but the
## notes.
static func breaks_of(points: PackedVector3Array, boxes: Dictionary, made: Dictionary, radius: float) -> Dictionary:
	var broken := {}
	var nearest := INF
	for lot_name: String in boxes:
		for frame in mini(made.get(lot_name, points.size()), points.size()):
			var distance := StandInField.plan_distance(boxes[lot_name], points[frame])
			nearest = minf(nearest, distance)
			if distance <= radius:
				broken[frame] = true
	return {"frames": broken.size(), "nearest": nearest}


## The image of the last frame drawn: ask for it at
## RenderingServer.frame_post_draw. A headless run has none, null.
func frame_image() -> Image:
	return get_viewport().get_texture().get_image()


## Saves a capture to capture_dir under a name, as a PNG; an error if it
## cannot.
func save_capture(image: Image, capture_name: String) -> void:
	var path := capture_dir.path_join(capture_name + ".png")
	if image == null or image.is_empty():
		push_error("%s: no image to save, as in a headless run" % path)
		return
	var saved := image.save_png(path)
	if saved != OK:
		push_error("%s: not saved (%s)" % [path, error_string(saved)])


func _ready() -> void:
	if get_tree().current_scene == self:
		_run_as_scene.call_deferred()


## Builds the city, waits for its first frame to be drawn, runs every phase
## for PHASE_FRAMES and prints the report, then quits. The report gives the
## machine, the load time by its parts (ScaleBenchReport.load_line), the
## city's pieces, cubes and chunks, a line for
## each phase (ScaleBenchReport.line), an error where a phase's frames broke
## D3's rule (ScaleBenchReport.breaks_line), with -- --log-slow-frames the
## lines of its slow frames, and the memory in use after each. With
## -- --capture-dir=<folder> a building becoming real is captured after the
## drive, from its camera (SwitchPair), and what differs is printed.
func _run_as_scene() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="):
			capture_dir = argument.trim_prefix("--capture-dir=")
		elif argument == "--log-slow-frames":
			log_slow_frames = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var started := Time.get_ticks_usec()
	build()
	await RenderingServer.frame_post_draw
	var load_seconds := Time.get_ticks_usec() / 1e6
	print("scale bench: a city of %d m, %d lots of %d m, streets %d m, seed %d" % [
		int(city_size), _lots_per_side * _lots_per_side, int(LOT), int(STREET), SEED])
	print("cpu: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	print("renderer: %s | adapter: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	print("window: %s | vsync: disabled | physics ticks: %d/s" % [str(get_viewport().get_visible_rect().size), Engine.physics_ticks_per_second])
	if not capture_dir.is_empty():
		print("captures: the middle frame of each phase, and a building becoming real, after the drive, to %s (a capture run: its frame times are not the bench's)" % capture_dir)
	if log_slow_frames:
		print("slow frames: each frame over %.1f ms is logged after its phase's line" % SLOW_FRAME_MS)
	print(ScaleBenchReport.load_line(load_seconds, started / 1e6, load_us))
	print("city: %d pieces, %d cubes, %d chunks | real: %d buildings of %d, %d pieces, %d cubes" % [
		_piece_count() + _stand_in_piece_count(), _cube_count() + _stand_in_cube_count(), _chunk_count(),
		buildings.size(), _lots_per_side * _lots_per_side, _piece_count(), _cube_count()])
	for phase in PHASES:
		var result := await run_phase(phase, PHASE_FRAMES)
		print(ScaleBenchReport.line(phase, result))
		var breaks := ScaleBenchReport.breaks_line(phase, result)
		if not breaks.is_empty():
			push_error(breaks)
		for line: String in result.slow_frames:
			print("%s %s" % [phase, line])
		# The renderer counts its video memory a few frames on, not at the first.
		print("memory after the %s: %s" % [phase, ScaleBenchReport.memory()])
		if phase == &"drive" and not capture_dir.is_empty():
			var pair := await SwitchPair.capture(self)
			if not pair.is_empty():
				print(ScaleBenchReport.switch_line(pair))
	get_tree().quit(0)


## The sky, the haze, the sun and the camera with its outlines, as
## DistrictLevel.build_environment sets them for the district.
func _build_look() -> void:
	Look.set_cel_look(1.0)
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = Look.environment()
	add_child(world_environment)
	add_child(Look.sun())
	camera = Camera3D.new()
	camera.name = "Camera"
	# The phases move it every frame, not every physics tick.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.current = true
	Look.add_outlines(camera)


## The top material of a column of the ground: concrete on a lot, asphalt on
## a street.
func _top_material(x: int, z: int) -> StringName:
	return &"concrete" if _on_lot((x + 0.5) * GroundGrid.CELL) and _on_lot((z + 0.5) * GroundGrid.CELL) else &"asphalt"


## Whether a place along x or z, in metres from the ground's corner, is on a
## lot rather than a street.
func _on_lot(along: float) -> bool:
	var from_first := along - STREET
	if from_first < 0.0:
		return false
	var index := floori(from_first / (LOT + STREET))
	return index < _lots_per_side and from_first - index * (LOT + STREET) < LOT


## The centre of the lot at an index, along x or z, in the world.
func _lot_centre(index: int) -> float:
	return -city_size / 2.0 + STREET + index * (LOT + STREET) + LOT / 2.0


## The middle of the street at an index, along x or z, in the world: there
## is one more street than lots on each side.
func _street_centre(index: int) -> float:
	return -city_size / 2.0 + STREET / 2.0 + index * (LOT + STREET)


## The lot nearest the origin, the lowest index (by z, then x) on ties.
func _tower_lot() -> Vector2i:
	var best := Vector2i.ZERO
	var nearest := INF
	for z in _lots_per_side:
		for x in _lots_per_side:
			var distance := Vector2(_lot_centre(x), _lot_centre(z)).length()
			if distance < nearest - 1e-6:
				nearest = distance
				best = Vector2i(x, z)
	return best


## Placements moved, not turned, so the box round their pieces centres on a
## point of the floor.
static func _centred(placements: Array, centre: Vector3) -> Array[Dictionary]:
	var bounds := _bounds(placements)
	var offset := Vector3(centre.x - bounds.get_center().x, 0.0, centre.z - bounds.get_center().z)
	var moved: Array[Dictionary] = []
	for placement: Dictionary in placements:
		var copy := placement.duplicate()
		copy["center"] = placement["center"] + offset
		moved.append(copy)
	return moved


## The box round the pieces of placements, each its type's size turned by its
## quarter turns.
static func _bounds(placements: Array) -> AABB:
	var bounds := AABB()
	for i in placements.size():
		var placement: Dictionary = placements[i]
		var size: Vector3 = (placement["type"] as PieceType).size
		if int(placement.get("yaw_quarters", 0)) % 2 == 1:
			size = Vector3(size.z, size.y, size.x)
		var box := AABB(placement["center"] - size / 2.0, size)
		bounds = box if i == 0 else bounds.merge(box)
	return bounds


## A copy of a placement under another name, raised by a height.
static func _raised(placement: Dictionary, piece_name: String, height: float) -> Dictionary:
	var copy := placement.duplicate()
	copy["name"] = piece_name
	copy["center"] = placement["center"] + Vector3.UP * height
	return copy


## Puts the camera where a phase starts: the drive's at its loop's first
## corner; the collapse's COLLAPSE_DISTANCE south of the tower's middle, looking
## at it; the dig's and the burst's EYE_HEIGHT above their street crossing
## (_crossing, _burst_crossing), looking north.
func _place_camera(phase: StringName) -> void:
	match phase:
		&"drive":
			place_on_loop(0.0)
		&"collapse":
			var middle := _tower_box.get_center()
			camera.global_position = middle + Vector3.BACK * COLLAPSE_DISTANCE
			camera.look_at(middle)
		&"dig", &"burst":
			var crossing := _crossing() if phase == &"dig" else _burst_crossing()
			camera.global_position = crossing + Vector3.UP * EYE_HEIGHT
			camera.look_at(camera.global_position + Vector3.FORWARD)


## Puts the drive's camera a distance along its loop, looking LOOK_AHEAD
## further along it. The loop is the square of the streets nearest a quarter
## of the city from its centre, run west to east along its north side first.
func place_on_loop(distance: float) -> void:
	var corners := _loop_corners()
	var side := corners[0].distance_to(corners[1])
	camera.global_position = _on_square(corners, side, distance)
	camera.look_at(_on_square(corners, side, distance + LOOK_AHEAD))


## How long the drive's loop is, in metres.
func loop_length() -> float:
	var corners := _loop_corners()
	return corners[0].distance_to(corners[1]) * 4.0


## The corners of the drive's loop, in its order, at the camera's height.
func _loop_corners() -> Array[Vector3]:
	var low := clampi(roundi((-city_size / 4.0 - _street_centre(0)) / (LOT + STREET)), 0, _lots_per_side)
	var high := clampi(roundi((city_size / 4.0 - _street_centre(0)) / (LOT + STREET)), 0, _lots_per_side)
	if high == low:
		high = mini(low + 1, _lots_per_side)
		low = high - 1
	return [
		Vector3(_street_centre(low), EYE_HEIGHT, _street_centre(low)), Vector3(_street_centre(high), EYE_HEIGHT, _street_centre(low)),
		Vector3(_street_centre(high), EYE_HEIGHT, _street_centre(high)), Vector3(_street_centre(low), EYE_HEIGHT, _street_centre(high)),
	]


## The point a distance round a square of corners whose sides are side long.
static func _on_square(corners: Array[Vector3], side: float, distance: float) -> Vector3:
	var along := fposmod(distance, side * 4.0)
	var leg := mini(floori(along / side), 3)
	return corners[leg].lerp(corners[(leg + 1) % 4], (along - leg * side) / side)


## Takes the middle layer of the cubes of every piece of the tower that
## stands on the ground (middle_layer, of each piece's type) and every layer
## below it, by damage_cell, all in one Building.batch: a piece one layer high
## loses every cube. Notes in result the batch's time with what follows it,
## cut_us, and the cubes and pieces it took, cut_cubes and cut_pieces.
func _start_collapse(result: Dictionary) -> void:
	var pieces := tower.ground_pieces()
	var cut := [0]
	var started := Time.get_ticks_usec()
	Building.batch(func() -> void:
		for piece in pieces:
			var layer := middle_layer(piece.type)
			for cell in piece.cubes.standing_cells():
				if cell.y <= layer and piece.damage_cell(cell, INF) > 0.0:
					cut[0] += 1)
	result["cut_us"] = float(Time.get_ticks_usec() - started)
	result["cut_cubes"] = cut[0]
	result["cut_pieces"] = pieces.size()


## The middle layer of a type's cubes: the y of the cells halfway between its
## lowest and its highest, rounded down.
static func middle_layer(type: PieceType) -> int:
	var cells := type.cube_cells()
	return (cells[0].y + cells[cells.size() - 1].y) / 2


## Gathers the standing pieces whose middle is within DIG_RADIUS of the dig's
## street crossing (_crossing).
func _start_dig(dig: Dig) -> void:
	var crossing := _crossing()
	dig.centre = crossing
	dig.pieces = _pieces_within(crossing, DIG_RADIUS)


## The street crossing nearest the origin, the lowest index (by z, then x) on
## ties, on the ground.
func _crossing() -> Vector3:
	var crossing := Vector3.ZERO
	var nearest := INF
	for z in _lots_per_side + 1:
		for x in _lots_per_side + 1:
			var point := Vector3(_street_centre(x), 0.0, _street_centre(z))
			if point.length() < nearest - 1e-6:
				nearest = point.length()
				crossing = point
	return crossing


## The burst's street crossing, on the ground: the first east of the dig's
## (_crossing) along its street whose BURST_RADIUS circle does not meet the
## dig's DIG_RADIUS circle, so the pieces round it are whole, or the last
## crossing of that street in a city too small for one.
func _burst_crossing() -> Vector3:
	var dig := _crossing()
	var along := roundi((dig.x - _street_centre(0)) / (LOT + STREET))
	for x in range(along + 1, _lots_per_side + 1):
		if _street_centre(x) - dig.x >= DIG_RADIUS + BURST_RADIUS:
			return Vector3(_street_centre(x), 0.0, dig.z)
	return Vector3(_street_centre(_lots_per_side), 0.0, dig.z)


## The standing pieces with cubes whose middle is within a distance of a
## point, in plan view: by building, in the order of the lots, not in that
## they became real in, which a run's frame times decide; then in the order of
## get_pieces.
func _pieces_within(point: Vector3, reach: float) -> Array:
	var near := []
	var by_lot := buildings.duplicate()
	by_lot.sort_custom(func(a: Building, b: Building) -> bool: return _lot_order[String(a.name)] < _lot_order[String(b.name)])
	for building: Building in by_lot:
		for piece in building.get_pieces():
			if piece.cubes and _flat_distance(piece.global_position, point) <= reach:
				near.append(piece)
	return near


## Gathers the buildings with a standing piece whose middle is within
## BURST_RADIUS of the burst's street crossing (_burst_crossing): those whose
## pieces and parts each burst picks from.
func _start_burst(burst: Burst) -> void:
	var crossing := _burst_crossing()
	burst.centre = crossing
	burst.buildings = []
	for piece: BuildingPiece in _pieces_within(crossing, BURST_RADIUS):
		if not burst.buildings.has(piece.building):
			burst.buildings.append(piece.building)


## Takes BURST_CUBES cubes of one piece in one Building.batch, by
## damage_cell(cell, INF): of a piece or part standing now in a building
## gathered by _start_burst, its middle within BURST_RADIUS of the burst's
## centre, the street crossing, in plan view (not in 3D from the camera), and
## more than BURST_CUBES cubes standing, picked by the burst's
## random number generator (by building, then in the order of get_pieces),
## the BURST_CUBES standing cubes nearest one of its standing cubes picked by
## the same generator (nearest by their cells, then in cube_cells order), as a
## blast would. Appends the batch's time with what follows it, redraws,
## splits, the support pass and falls, to times, and to bursts a record: name,
## the piece's; piece; cells, those taken; middle, the piece's middle in the
## world; at, the world centre of the cube picked; standing_before; and the
## piece's PieceView.redraws before and after the batch, redraws_before and
## redraws_after. Does nothing when no piece is left to take from.
func _burst(burst: Burst, bursts: Array, times: PackedFloat32Array) -> void:
	var candidates: Array[BuildingPiece] = []
	for building: Building in burst.buildings:
		for held in building.get_pieces():
			if held.cubes and held.cubes.standing_count() > BURST_CUBES and not held.is_queued_for_deletion() \
					and _flat_distance(held.global_position, burst.centre) <= BURST_RADIUS:
				candidates.append(held)
	if candidates.is_empty():
		return
	var piece: BuildingPiece = candidates[burst.rng.randi_range(0, candidates.size() - 1)]
	var standing := piece.cubes.standing_cells()
	var picked: Vector3i = standing[burst.rng.randi_range(0, standing.size() - 1)]
	var order := range(standing.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var to_a := (standing[a] - picked).length_squared()
		var to_b := (standing[b] - picked).length_squared()
		return to_a < to_b or to_a == to_b and a < b)
	var cells: Array[Vector3i] = []
	for i: int in order.slice(0, BURST_CUBES):
		cells.append(standing[i])
	var record := {"name": String(piece.name), "piece": piece, "cells": cells, "middle": piece.global_position,
		"at": piece.global_transform * PieceType.cell_center(picked, piece.type.size), "standing_before": standing.size(),
		"redraws_before": piece.cubes.redraws}
	var view := piece.cubes
	var started := Time.get_ticks_usec()
	Building.batch(func() -> void:
		for cell in cells:
			piece.damage_cell(cell, INF))
	times.append(Time.get_ticks_usec() - started)
	record["redraws_after"] = view.redraws
	bursts.append(record)


## Removes the cubes the dig owes, one of a piece and one of the ground in
## turn, timing each piece rebuild and each chunk rebuild, and counts those it
## removed.
func _dig(dig: Dig, piece_times: PackedFloat32Array, chunk_times: PackedFloat32Array) -> void:
	while dig.owed >= 1.0:
		dig.owed -= 1.0
		var of_piece := dig.turns % 2 == 0
		dig.turns += 1
		if of_piece:
			if _dig_piece(dig, piece_times):
				dig.piece_cubes += 1
		elif _dig_ground(dig, chunk_times):
			dig.ground_cells += 1


## Destroys a standing cube within DIG_RADIUS of the dig's centre, of a piece
## picked at random that still stands, by damage_cell(cell, INF), so what
## follows on the rules runs: its redraw and colliders, a split, the support
## pass and what falls. Returns whether it found one in DIG_TRIES tries.
func _dig_piece(dig: Dig, times: PackedFloat32Array) -> bool:
	for attempt in DIG_TRIES:
		if dig.pieces.is_empty():
			return false
		var index := dig.rng.randi_range(0, dig.pieces.size() - 1)
		var held: Variant = dig.pieces[index]
		if not is_instance_valid(held) or (held as BuildingPiece).is_queued_for_deletion() \
				or (held as BuildingPiece).cubes.standing_count() == 0:
			dig.pieces.remove_at(index)
			continue
		var piece := held as BuildingPiece
		var cells := _cells_of(piece.type)
		var cell: Vector3i = cells[dig.rng.randi_range(0, cells.size() - 1)]
		var at := piece.global_transform * PieceType.cell_center(cell, piece.type.size)
		if not piece.cubes.is_standing(cell) or _flat_distance(at, dig.centre) > DIG_RADIUS:
			continue
		var started := Time.get_ticks_usec()
		piece.damage_cell(cell, INF)
		times.append(Time.get_ticks_usec() - started)
		return true
	return false


## Removes the top solid cell of a column of the ground within DIG_RADIUS of
## the dig's centre, picked at random. Returns whether it found one in
## DIG_TRIES tries.
func _dig_ground(dig: Dig, times: PackedFloat32Array) -> bool:
	for attempt in DIG_TRIES:
		var angle := dig.rng.randf() * TAU
		var reach := DIG_RADIUS * sqrt(dig.rng.randf())
		var column := ground.cell_at(dig.centre + Vector3(cos(angle), 0.0, sin(angle)) * reach + Vector3.DOWN * GroundGrid.CELL * 0.5)
		for y in range(-1, -GroundGrid.DEPTH - 1, -1):
			var cell := Vector3i(column.x, y, column.z)
			if ground.is_solid(cell):
				var started := Time.get_ticks_usec()
				ground.remove_cell(cell)
				times.append(Time.get_ticks_usec() - started)
				return true
	return false


## The cells of a type's cubes, read once per type.
func _cells_of(type: PieceType) -> Array[Vector3i]:
	if not _cells_by_type.has(type):
		_cells_by_type[type] = type.cube_cells()
	return _cells_by_type[type]


func _piece_count() -> int:
	var count := 0
	for building in buildings:
		count += building.get_pieces().size()
	return count


func _cube_count() -> int:
	var count := 0
	for building in buildings:
		for piece in building.get_pieces():
			if piece.cubes:
				count += piece.cubes.standing_count()
	return count


func _stand_in_piece_count() -> int:
	var count := 0
	for stand_in in field.stand_ins:
		count += stand_in.placements.size()
	return count


func _stand_in_cube_count() -> int:
	var count := 0
	for stand_in in field.stand_ins:
		for placement in stand_in.placements:
			count += (placement["type"] as PieceType).cube_pieces().size()
	return count


func _chunk_count() -> int:
	return ground.chunk_count()


## How many pieces and parts are falling now, over every building that has
## let some fall.
func _falling_count() -> int:
	var count := 0
	for building: Building in _fallen_in:
		if is_instance_valid(building):
			count += building.get_falling().size()
	return count


## What is wrong with a city's side, in metres, or "" when nothing is: the city
## needs a lot, so a street, a lot and the street after it at least, and the
## tower stands on a lot.
static func size_problem(side: float) -> String:
	if floori((side - STREET) / (LOT + STREET)) >= 1:
		return ""
	return "a city %.1f m wide has no lot: it needs %.1f m at least (a lot between two streets)" % [side, LOT + 2.0 * STREET]


## The box round every standing piece of a building.
static func box_of(building: Building) -> AABB:
	var pieces := building.get_pieces()
	var box := pieces[0].box()
	for piece in pieces:
		box = box.merge(piece.box())
	return box


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


## What a phase's frames note of the stand-ins, for breaks_of: the camera's
## place in each frame; the box of each stand-in at the first, by its name; and
## the frame each that became real did so in, by its name.
class Watch:
	var points := PackedVector3Array()
	var boxes := {}
	var made := {}

	## Notes a building made real in the frame now running, whose place is not
	## noted until it ends.
	func note_real(building: Building) -> void:
		made[String(building.name)] = points.size()


## What a dig keeps between frames: where it digs, the pieces it may dig
## into, its random numbers, the cubes it owes now and has owed in all, how
## many it has tried and how many of each kind it has removed.
class Dig:
	var centre := Vector3.ZERO
	## BuildingPiece, those that fell or broke dropped when next picked.
	var pieces := []
	var rng := RandomNumberGenerator.new()
	var owed := 0.0
	var expected := 0.0
	var turns := 0
	var piece_cubes := 0
	var ground_cells := 0


## What the burst phase keeps between frames: where it takes cubes round,
## the buildings whose pieces it may take them from, its random numbers, and
## when in the phase the next burst is due, in seconds.
class Burst:
	var centre := Vector3.ZERO
	var buildings: Array[Building] = []
	var rng := RandomNumberGenerator.new()
	var next_at := 0.0
