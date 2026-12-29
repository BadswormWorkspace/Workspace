extends SceneTree

## M2 stage 5 checks: impact effects and camera shake. A shot's hit throws an
## effect chosen by what it hit: sparks on steel and robots, dust and chips on
## brick and concrete, shards on glass, dust on asphalt. A broken piece throws
## a dust cloud, and glass shards where it had glass. Each effect is a one-shot
## GPUParticles3D burst that ends on ImpactEffects' own timer, at most 24 alive
## per kind. A falling piece reports its strikes, and a heavy one near the
## camera shakes it; the shake moves the view but never the aim. A restart in
## the middle of a collapse leaves nothing of it behind. Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_m2_stage5.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const M1_SCENE := "res://scenes/arena.tscn"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const EFFECTS_DIR := "res://scenes/effects"
const CEL_LIGHT := "res://shaders/cel_light.gdshaderinc"
const KINDS: Array[StringName] = [&"sparks", &"dust", &"chips", &"shards", &"dust_cloud"]
const HIT_KINDS: Array[StringName] = [&"sparks", &"dust", &"chips", &"shards"]
## The brief's limits: bursts alive per kind, and how long a hit's burst and a
## dust cloud may last, in seconds.
const MAX_PER_KIND := 24
const MAX_HIT_SECONDS := 1.5
const MAX_CLOUD_SECONDS := 4.0
## A shot's speed as it hits, in metres per second (the vehicle gun's).
const SHOT_SPEED := 70.0
## How many hits the load check makes in a frame, how many dust clouds it
## bursts besides, and for how many frames.
const LOAD_HITS := 500
const LOAD_CLOUDS := 100
const LOAD_FRAMES := 10
## How long the workshop falls before the restart, in seconds.
const RESTART_AFTER := 0.5
## Physics ticks a timer may run past its end before a check looks.
const MARGIN_TICKS := 3

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The prototype machines are test fixtures: their module types join the
	# catalog for this run (see tests/fixtures/prototypes/README.md).
	M1Level.register_prototypes()
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	_check_the_effect_scenes()
	await _check_what_hits_throw()
	await _check_bursts_end_on_their_timers()
	await _check_breaks_throw_dust_clouds()
	await _check_the_shake_leaves_the_aim()
	await _check_heavy_strikes_shake_the_camera()
	await _check_the_caps_under_load()
	await _check_a_restart_mid_collapse()
	await _check_the_m1_arena()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 5: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## Each kind is a one-shot GPUParticles3D scene, idle until burst, whose
## particles live no longer than its burst may; sparks draw unshaded, the rest
## in the cel bands of the shared light.
func _check_the_effect_scenes() -> void:
	var wrong := PackedStringArray()
	var seen := PackedStringArray()
	for kind in KINDS:
		var path := "%s/%s.tscn" % [EFFECTS_DIR, kind]
		if not ResourceLoader.exists(path):
			wrong.append("%s missing" % kind)
			continue
		var node := (load(path) as PackedScene).instantiate()
		var particles := node as GPUParticles3D
		var limit := MAX_CLOUD_SECONDS if kind == &"dust_cloud" else MAX_HIT_SECONDS
		var shader := _draw_shader(particles)
		var problem := ""
		if particles == null:
			problem = "not a GPUParticles3D"
		elif not particles.one_shot or particles.emitting:
			problem = "not one-shot, or emitting from the start"
		elif particles.lifetime > limit:
			problem = "particles live %.2f s, over %.1f s" % [particles.lifetime, limit]
		elif not particles.process_material is ParticleProcessMaterial or shader == null:
			problem = "no process material, or a mesh not drawn by a shader"
		elif kind == &"sparks" and not shader.code.contains("unshaded"):
			problem = "not unshaded"
		elif kind != &"sparks" and not shader.code.contains(CEL_LIGHT):
			problem = "not lit by %s" % CEL_LIGHT.get_file()
		else:
			seen.append("%s %d for %.2f s" % [kind, particles.amount, particles.lifetime])
		if not problem.is_empty():
			wrong.append("%s: %s" % [kind, problem])
		node.free()
	_expect(wrong.is_empty(),
		"each kind is a one-shot GPUParticles3D scene in scenes/effects, idle until burst, its particles living no longer than its burst may (%.1f s for a hit, %.0f s for a dust cloud); sparks draw unshaded, the others in the cel bands of %s (%s; wrong: %s)" % [
			MAX_HIT_SECONDS, MAX_CLOUD_SECONDS, CEL_LIGHT.get_file(), ", ".join(seen), ", ".join(wrong) if not wrong.is_empty() else "none"])


## What each surface throws when a shot hits it, and the count back to 0 two
## seconds later.
func _check_what_hits_throw() -> void:
	Arena.player_design_path = VEHICLE_DESIGN
	var arena := await _arena(DISTRICT_SCENE)
	var effects := arena.effects
	var idle := effects.active_count()
	var cases := _surface_cases(arena)
	var wrong := PackedStringArray()
	var names := PackedStringArray()
	var steel_raised := false
	for case: Array in cases:
		names.append(case[0])
		var before := _counts(effects)
		var count_before := effects.active_count()
		effects.on_hit(case[1], case[2], case[3], -(case[3] as Vector3) * SHOT_SPEED)
		var raised := _raised(before, _counts(effects))
		if case[0] == "a container's side (steel)":
			steel_raised = effects.active_count() > count_before
		if not _same_kinds(raised, case[4]):
			wrong.append("%s gave %s" % [case[0], raised])
	_expect(effects != null and idle == 0 and steel_raised,
		"in the district a shot's hit on a container's side, of steel, raises the count of live effects from %d" % idle)
	_expect(wrong.is_empty(),
		"a hit throws what its surface gives: sparks from steel and from a robot, dust and chips from brick and concrete, shards from a window's glass and dust from the asphalt (%s; wrong: %s)" % [
			", ".join(names), ", ".join(wrong) if not wrong.is_empty() else "none"])
	var after_hits := effects.active_count()
	await _physics_frames(120)
	_expect(after_hits > 0 and effects.active_count() == 0,
		"the %d bursts of those hits are all over 2 s later (%d alive)" % [after_hits, effects.active_count()])
	arena.free()
	await _physics_frames(2)


## Each burst ends on its own timer: a hit's by 1.5 s, a dust cloud's later
## but by 4 s, after which nothing of them is drawn.
func _check_bursts_end_on_their_timers() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var effects := arena.effects
	for kind in KINDS:
		effects.burst(kind, Vector3(0.0, 1.0, 10.0), Vector3.UP)
	var started := effects.active_count()
	await _physics_frames(ceili(MAX_HIT_SECONDS * Engine.physics_ticks_per_second) + MARGIN_TICKS)
	var hits_left := 0
	for kind in HIT_KINDS:
		hits_left += effects.active_count_of(kind)
	var clouds_left := effects.active_count_of(&"dust_cloud")
	await _physics_frames(ceili((MAX_CLOUD_SECONDS - MAX_HIT_SECONDS) * Engine.physics_ticks_per_second))
	var shown := effects.find_children("*", "GPUParticles3D", false, false).filter(func(node: GPUParticles3D) -> bool:
		return node.visible or node.emitting).size()
	_expect(started == KINDS.size() and hits_left == 0 and clouds_left == 1 and effects.active_count() == 0 and shown == 0,
		"a burst of each kind: %d alive, the hits' over by %.1f s while the dust cloud lasts (%d and %d left), and all over by %.0f s, none of them still drawn (%d alive, %d drawn)" % [
			started, MAX_HIT_SECONDS, hits_left, clouds_left, MAX_CLOUD_SECONDS, effects.active_count(), shown])
	arena.free()
	await _physics_frames(2)


## A broken brick wall throws a dust cloud; a broken window wall shards too.
## The pieces that fall report their strikes to the effects. Since cube
## structures 1b, task 1, a broken wall goes as its cubes, which fly off as
## cube fragments that strike nothing (before, its fragments fell and
## reported their strikes). Each broken piece's cloud rises from the middle
## of its box as built and is as big as that box says, as before a piece's
## box() became its standing cubes' box (cube structures 1b, task 2, fix
## round 1: a broken piece has none, and every cloud was the smallest): a
## concrete pillar's and a brick wall's, both 4.5 m at the longest, 1.125;
## a floor slab's, 10 m across, larger.
func _check_breaks_throw_dust_clouds() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var effects := arena.effects
	var workshop := arena.get_node("Workshop") as Building
	var clouds := {}
	var claimed := {}
	var stood := {}
	for building: Building in [workshop, arena.get_node("Annex") as Building]:
		for piece in building.get_pieces():
			stood[String(piece.name)] = AABB(piece.global_position - piece.size * 0.5, piece.size)
		# Connected after the effects, so the newest cloud is the broken piece's,
		# before any cloud of what its break brings down.
		building.piece_broken.connect(func(piece: BuildingPiece) -> void:
			clouds[String(piece.name)] = _newest_cloud(effects, claimed))
	var thrown := [0]
	arena.child_entered_tree.connect(func(node: Node) -> void:
		if node is CubeFragment:
			thrown[0] += 1)
	var before := _counts(effects)
	workshop.break_piece(workshop.find_piece("Bay1GroundWallRight0"))
	var brick := _raised(before, _counts(effects))
	var unwatched := _unwatched(workshop, effects)
	var annex := arena.get_node("Annex") as Building
	before = _counts(effects)
	annex.break_piece(annex.find_piece("WallFront1"), Vector3(0.0, 0.0, 6.0))
	var window := _raised(before, _counts(effects))
	unwatched += _unwatched(annex, effects)
	_expect(brick.has(&"dust_cloud"), "breaking a brick wall of the workshop throws a dust cloud (%s)" % [brick])
	_expect(window.has(&"dust_cloud") and window.has(&"shards"),
		"breaking a window wall of the annex throws a dust cloud and its glass as shards (%s)" % [window])
	# Before cube structures 1b, task 5, this asked that no falling body be a
	# pre-cut fragment; a body without cubes is what one was.
	var without_cubes := (workshop.get_falling() + annex.get_falling()).filter(func(body: FallingPiece) -> bool:
		return body.cubes == null or body.cubes.standing_count() == 0)
	_expect(unwatched == 0 and thrown[0] > 0 and without_cubes.is_empty(),
		"the two walls go as %d cube fragments, whatever falls falls with its cubes (without: %d), and reports its strikes to the effects (%d of %d do not)" % [
			thrown[0], without_cubes.size(), unwatched, workshop.get_falling().size() + annex.get_falling().size()])
	# A physics frame before each break, so its cloud starts after every other.
	await _physics_frames(1)
	workshop.break_piece(workshop.find_piece("Bay0Floor"))
	await _physics_frames(1)
	annex.break_piece(annex.find_piece("PillarFrontLeft"))
	var wrong := PackedStringArray()
	for piece_name: String in ["Bay1GroundWallRight0", "WallFront1", "Bay0Floor", "PillarFrontLeft"]:
		var cloud: Array = clouds.get(piece_name, [0.0, Vector3.INF])
		var box: AABB = stood[piece_name]
		if not is_equal_approx(cloud[0], ImpactEffects._cloud_scale(box.size)) or not (cloud[1] as Vector3).is_equal_approx(box.get_center()):
			wrong.append("%s %.3f at %s" % [piece_name, cloud[0], cloud[1]])
	var pillar: float = clouds.get("PillarFrontLeft", [0.0])[0]
	var wall: float = clouds.get("Bay1GroundWallRight0", [0.0])[0]
	var slab: float = clouds.get("Bay0Floor", [0.0])[0]
	_expect(wrong.is_empty() and is_equal_approx(pillar, 1.125) and is_equal_approx(wall, pillar) and slab > pillar,
		"each broken piece's dust cloud rises from the middle of its box as built, as big as that box says (wrong: %s): the concrete pillar's %.3f (1.125 before the box of its cubes), the brick wall's %.3f, the window wall's %.3f, the floor slab's %.3f, larger" % [
			", ".join(wrong) if not wrong.is_empty() else "none", pillar, wall, clouds.get("WallFront1", [0.0])[0], slab])
	arena.free()
	await _physics_frames(2)


## The scale and the place of the dust cloud started last, of those not
## claimed (by their slot and start; clouds started in one physics frame start
## at the same time): its size over a cloud's of scale 1, and where it is. It
## is claimed.
static func _newest_cloud(effects: ImpactEffects, claimed: Dictionary) -> Array:
	var newest: ImpactEffects.Slot = null
	for slot: ImpactEffects.Slot in effects._slots[&"dust_cloud"]:
		if claimed.has([slot, slot.started]) or slot.started == -INF:
			continue
		if newest == null or slot.started >= newest.started:
			newest = slot
	if newest == null:
		return [0.0, Vector3.INF]
	claimed[[newest, newest.started]] = true
	var base := effects._base[&"dust_cloud"] as ParticleProcessMaterial
	return [(newest.node.process_material as ParticleProcessMaterial).scale_min / base.scale_min, newest.node.global_position]


## add_shake(1.0) shakes the camera at once and is over within a second; the
## view moves, the camera and its rig do not, and the aim stays where it was.
func _check_the_shake_leaves_the_aim() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var rig := arena.camera_rig
	var exclude: Array[RID] = [arena.player.get_rid()]
	# The rig stops following the robot, so only the shake could move the view.
	rig.target = null
	await _process_frames(2)
	await physics_frame
	var steady := rig.get_aim_point(exclude)
	var camera_place := rig.camera.global_transform
	var at_rest := rig.shake
	rig.add_shake(1.0)
	var at_once := rig.shake
	await _process_frames(2)
	await physics_frame
	var view_moved := rig.camera.get_camera_transform().origin.distance_to(rig.camera.global_position)
	var shaken := rig.get_aim_point(exclude)
	var camera_kept := rig.camera.global_transform.is_equal_approx(camera_place)
	await _physics_frames(Engine.physics_ticks_per_second)
	var after := rig.shake
	var view_after := rig.camera.get_camera_transform().origin.distance_to(rig.camera.global_position)
	_expect(is_zero_approx(at_rest) and at_once > 0.0 and after == 0.0 and is_zero_approx(view_after),
		"add_shake(1.0) sets the shake at once (%.2f) and it is 0 a second later (%.3f), the view back in place" % [at_once, after])
	_expect(view_moved > 0.01 and camera_kept and shaken.distance_to(steady) < 0.001,
		"while it shakes the view moves %.3f m but the camera node does not, and get_aim_point gives the same point as without shake (%.4f m apart)" % [
			view_moved, shaken.distance_to(steady)])
	arena.free()
	await _physics_frames(2)


## A strike shakes the camera only when it is heavy and near. In the workshop's
## collapse every falling body reports its strikes, the heaviest over the
## threshold, and the camera, a few metres off, shakes.
func _check_heavy_strikes_shake_the_camera() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var effects := arena.effects
	var rig := arena.camera_rig
	arena.teleport_player(Vector3(-13.0, 0.05, -20.0), 0.0)
	await _physics_frames(10)
	var camera := rig.camera.global_position
	var ahead := -rig.camera.global_basis.z
	var threshold := ImpactEffects.SHAKE_FROM_DAMAGE
	effects.on_struck(camera + ahead * 6.0, threshold * 0.5)
	var light := rig.shake
	effects.on_struck(camera + ahead * (ImpactEffects.SHAKE_FAR + 10.0), threshold * 10.0)
	var far := rig.shake
	effects.on_struck(camera + ahead * 6.0, threshold * 3.0)
	var heavy := rig.shake
	_expect(is_zero_approx(light) and is_zero_approx(far) and heavy > 0.0,
		"a strike under %.0f damage 6 m from the camera leaves it still (%.2f), so does one ten times as heavy %.0f m off (%.2f), and one of %.0f 6 m off shakes it (%.2f)" % [
			threshold, light, ImpactEffects.SHAKE_FAR + 10.0, far, threshold * 3.0, heavy])
	await _physics_frames(Engine.physics_ticks_per_second)
	var workshop := arena.layout.largest_building
	for piece in workshop.ground_pieces():
		workshop.break_piece(piece)
	var bodies := workshop.get_falling()
	var unwatched := _unwatched(workshop, effects)
	var nearest := INF
	# [strikes, the heaviest]
	var strikes := [0, 0.0]
	for body in bodies:
		nearest = minf(nearest, camera.distance_to(body.global_position))
		body.struck.connect(func(_at: Vector3, damage: float) -> void:
			strikes[0] += 1
			strikes[1] = maxf(strikes[1], damage))
	var most := 0.0
	var shaking := 0
	var ticks := 3 * Engine.physics_ticks_per_second
	for i in ticks:
		await physics_frame
		most = maxf(most, rig.shake)
		if rig.shake > 0.0:
			shaking += 1
	_expect(not bodies.is_empty() and unwatched == 0 and strikes[0] > 0 and strikes[1] >= threshold and most > 0.0,
		"in the workshop's collapse all %d falling bodies report their strikes (%d do not): %d in 3 s, the heaviest %.0f, and the camera, %.0f m from the nearest, shakes up to %.2f, for %.1f s of the 3" % [
			bodies.size(), unwatched, strikes[0], strikes[1], nearest, most, float(shaking) / Engine.physics_ticks_per_second])
	arena.free()
	await _physics_frames(2)


## Review Focus 3: 500 hits in one frame, and a hundred dust clouds, leave at
## most 24 bursts of each kind; frame after frame of them fills every kind to
## 24, the oldest reused, in never more than 24 nodes of a kind.
func _check_the_caps_under_load() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var effects := arena.effects
	var cases := _surface_cases(arena)
	var first_counts := {}
	var first_ms := 0.0
	var slowest_ms := 0.0
	var most_nodes := 0
	for frame in LOAD_FRAMES:
		var started := Time.get_ticks_usec()
		for i in LOAD_HITS:
			var case: Array = cases[(i + frame) % cases.size()]
			effects.on_hit(case[1], case[2], case[3], -(case[3] as Vector3) * SHOT_SPEED)
		for i in LOAD_CLOUDS:
			effects.burst(&"dust_cloud", Vector3(i % 10, 1.0, i / 10.0), Vector3.UP, 2.0)
		var milliseconds := (Time.get_ticks_usec() - started) / 1000.0
		if frame == 0:
			first_counts = _counts(effects)
			first_ms = milliseconds
		else:
			slowest_ms = maxf(slowest_ms, milliseconds)
		most_nodes = maxi(most_nodes, _most_nodes_of_a_kind(effects))
		await physics_frame
	var counts := _counts(effects)
	var within := first_counts.values().all(func(count: int) -> bool: return count <= MAX_PER_KIND)
	var full := counts.values().all(func(count: int) -> bool: return count == MAX_PER_KIND)
	_expect(within and first_counts.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) <= MAX_PER_KIND * KINDS.size(),
		"%d hits in one frame and %d dust clouds leave at most %d bursts of each kind alive (%s); the calls took %.1f ms" % [
			LOAD_HITS, LOAD_CLOUDS, MAX_PER_KIND, first_counts, first_ms])
	_expect(full and most_nodes <= MAX_PER_KIND and effects.active_count() == MAX_PER_KIND * KINDS.size(),
		"%d frames of them fill every kind to %d (%s, %d in all), reusing the oldest, in at most %d nodes of a kind; a frame's calls took at most %.1f ms" % [
			LOAD_FRAMES, MAX_PER_KIND, counts, effects.active_count(), most_nodes, slowest_ms])
	await _physics_frames(ceili(MAX_CLOUD_SECONDS * Engine.physics_ticks_per_second) + MARGIN_TICKS)
	_expect(effects.active_count() == 0, "all of them are over %.0f s later (%d alive)" % [MAX_CLOUD_SECONDS, effects.active_count()])
	arena.free()
	await _physics_frames(2)


## The most nodes any one kind of burst has.
static func _most_nodes_of_a_kind(effects: ImpactEffects) -> int:
	var most := 0
	for kind in KINDS:
		var prefix := String(kind).to_pascal_case()
		most = maxi(most, effects.get_children().filter(func(node: Node) -> bool:
			return node is GPUParticles3D and String(node.name).trim_prefix(prefix).is_valid_int()).size())
	return most


## Review Focus 4: the workshop falling, effects playing and cubes flying off
## the robot, R restarts the run 0.5 s in; the new arena has no effect alive,
## nothing falling and no cube fragment, and the old arena is gone. It counts
## what is there, not how the collapse fell.
func _check_a_restart_mid_collapse() -> void:
	Arena.player_design_path = VEHICLE_DESIGN
	var arena := await _arena(DISTRICT_SCENE)
	current_scene = arena
	_knock_a_cube_off(arena.player)
	var workshop := arena.layout.largest_building
	for piece in workshop.ground_pieces():
		workshop.break_piece(piece)
	await _physics_frames(roundi(RESTART_AFTER * Engine.physics_ticks_per_second))
	var falling := workshop.get_falling().size()
	var playing := arena.effects.active_count()
	var cubes := CubeFragment.count_alive()
	arena.restart()
	var fresh := await _scene_after(arena)
	await _physics_frames(5)
	var unsettled := root.find_children("*", "FallingPiece", true, false).filter(func(body: FallingPiece) -> bool:
		return not body.is_settled)
	_expect(falling > 0 and playing > 0 and cubes > 0,
		"0.5 s into the workshop's collapse %d bodies fall, %d effects play and %d cube fragments fly" % [falling, playing, cubes])
	_expect(fresh != null and not is_instance_valid(arena) and fresh.effects.active_count() == 0 and unsettled.is_empty()
		and CubeFragment.count_alive() == 0,
		"after a restart then, the new arena has %d effects alive, %d falling pieces unsettled and %d cube fragments, and the old one is gone" % [
			fresh.effects.active_count() if fresh else -1, unsettled.size(), CubeFragment.count_alive()])
	current_scene = null
	if is_instance_valid(fresh):
		fresh.free()
	await _physics_frames(2)


## The M1 arena, drawn as in M1 (cel_look 0), has its effects too: its graybox
## pieces and walls, which have no surface, throw dust, the dummy sparks, and a
## broken house pillar a dust cloud.
func _check_the_m1_arena() -> void:
	Arena.player_design_path = STARTER_DESIGN
	var arena := await _arena(M1_SCENE)
	var effects := arena.effects
	var house := arena.house
	var pillar := house.find_piece("Bay0GroundPillarFrontLeft")
	var cases := [
		["a house pillar", pillar, pillar.global_position + Vector3(0.0, 0.0, pillar.size.z * 0.5), Vector3.BACK, [&"dust"]],
		["the tall pillar", arena.pillar, arena.pillar.global_position + Vector3(0.0, 0.0, Arena.PILLAR_SIZE.z * 0.5), Vector3.BACK, [&"dust"]],
		["the dummy", arena.dummy, arena.dummy.get_center_global(), Vector3.UP, [&"sparks"]],
	]
	var wrong := PackedStringArray()
	for case: Array in cases:
		var before := _counts(effects)
		effects.on_hit(case[1], case[2], case[3], -(case[3] as Vector3) * SHOT_SPEED)
		var raised := _raised(before, _counts(effects))
		if not _same_kinds(raised, case[4]):
			wrong.append("%s gave %s" % [case[0], raised])
	var before := _counts(effects)
	house.break_piece(pillar)
	var broken := _raised(before, _counts(effects))
	_expect(effects != null and is_zero_approx(Look.cel_look()) and wrong.is_empty() and broken.has(&"dust_cloud"),
		"in the M1 arena (cel_look %.0f) a hit on a house pillar or the tall pillar throws dust, one on the dummy sparks, and the broken pillar a dust cloud (wrong: %s; the break: %s)" % [
			Look.cel_look(), ", ".join(wrong) if not wrong.is_empty() else "none", broken])
	arena.free()
	await _physics_frames(2)


## The district's surfaces, each as [what, collider, a point on its face, the
## face's normal, the kinds a shot there throws]: a point on the model of a
## piece is given in its own frame, the frame its model was built in.
func _surface_cases(arena: Arena) -> Array:
	var container := _piece_of(arena, "ContainerW0", "Container0")
	var brick := _piece_of(arena, "Workshop", "Bay1GroundWallRight0")
	var pillar := _piece_of(arena, "Annex", "PillarFrontLeft")
	var window := _piece_of(arena, "Annex", "WallFront1")
	var floor := arena.get_node("Floor") as StaticBody3D
	var floor_point := Vector3(6.0, 0.0, 12.0)
	return [
		_on_face("a container's side (steel)", container, Vector3(0.5, 0.0, 0.0), Vector3.RIGHT, [&"sparks"]),
		_on_face("a brick wall", brick, Vector3(0.0, 0.0, 0.5), Vector3.BACK, [&"dust", &"chips"]),
		_on_face("a concrete pillar", pillar, Vector3(0.0, 0.0, 0.5), Vector3.BACK, [&"dust", &"chips"]),
		_on_face("a window wall's brick", window, Vector3(-0.4, 0.1, 0.5), Vector3.BACK, [&"dust", &"chips"]),
		_on_face("a window wall's glass", window, Vector3(0.0, 0.1, 0.5), Vector3.BACK, [&"shards"]),
		["the asphalt", floor, floor_point, Vector3.UP, [&"dust"]],
		["the vehicle", arena.player, arena.player.get_center_global(), Vector3.UP, [&"sparks"]],
	]


## A case for a point on a piece's box, given as a share of its model's size
## from the middle, in the frame of its model (turned with the piece).
static func _on_face(what: String, piece: BuildingPiece, share: Vector3, normal: Vector3, kinds: Array) -> Array:
	var local := share * piece.type.size
	return [what, piece, piece.global_transform * local, piece.global_basis * normal, kinds]


## Live bursts by kind.
static func _counts(effects: ImpactEffects) -> Dictionary:
	var counts := {}
	for kind in KINDS:
		counts[kind] = effects.active_count_of(kind)
	return counts


## The kinds whose count went up, in the order of KINDS.
static func _raised(before: Dictionary, after: Dictionary) -> Array:
	return KINDS.filter(func(kind: StringName) -> bool: return after[kind] > before[kind])


## Whether two lists of kinds hold the same kinds.
static func _same_kinds(kinds: Array, expected: Array) -> bool:
	return kinds.size() == expected.size() and kinds.all(func(kind: StringName) -> bool: return expected.has(kind))


## How many of a building's falling bodies do not report their strikes to the effects.
static func _unwatched(building: Building, effects: ImpactEffects) -> int:
	return building.get_falling().filter(func(body: FallingPiece) -> bool:
		return not body.struck.is_connected(effects.on_struck)).size()


## Destroys one cube of a module of the robot other than its core, which
## flings it off as a cube fragment.
static func _knock_a_cube_off(robot: RobotBody) -> void:
	for module in robot.get_modules():
		if module != robot.get_core() and module.cubes.size() > 4:
			var cube: RobotModule.Cube = module.cubes[0]
			robot.damage_cube(module, cube, cube.health)
			return


## The shader that draws a particle scene's mesh, or null.
static func _draw_shader(particles: GPUParticles3D) -> Shader:
	if particles == null or particles.draw_pass_1 == null or particles.draw_pass_1.get_surface_count() == 0:
		return null
	var material := particles.draw_pass_1.surface_get_material(0) as ShaderMaterial
	return material.shader if material else null


static func _piece_of(arena: Arena, building_name: String, piece_name: String) -> BuildingPiece:
	var building := arena.get_node_or_null(building_name) as Building
	return building.find_piece(piece_name) if building else null


## The arena the tree switched to from old, once it has.
func _scene_after(old: Node) -> Arena:
	for i in 120:
		await physics_frame
		if current_scene != old and current_scene is Arena:
			return current_scene as Arena
	return null


## A new arena of a scene, after it has run a few physics frames.
func _arena(scene: String) -> Arena:
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _process_frames(count: int) -> void:
	for i in count:
		await process_frame
