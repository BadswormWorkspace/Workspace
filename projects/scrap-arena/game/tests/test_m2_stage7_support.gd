extends SceneTree

## M2 stage 7 checks, for the defect the milestone review found: a falling
## piece freezes only where everything it rests on is static, that is the
## level, a standing piece or a piece already frozen. One that comes to rest
## on a robot is held, a body the physics engine moves and lets sleep, so it
## never hangs where the robot was and never pins it. The catwalk's deck, its
## legs broken over a siege tank staged beneath it as in the kit-catwalk
## capture, comes to rest on the tank; then the tank is moved away, or loses
## its core, or drives off, each in a district of its own. A deck dropped on
## the floor still freezes. Since the fix's first review round: the tank also
## drives from two stagings where a piece sliding off it once stopped it; a
## shot and the aim stop on the deck lying on the tank; and nothing lying on
## a driving tank crushes it (a pre-cut fragment until cube structures 1b,
## task 5, a box of the M1 floor type knocked over whole since). Since issue
## #285: a load on the tank's own torn-off turret, lying on its hull, neither
## presses the tank into the floor nor is carried along. Run headless from the
## game folder:
##   godot --headless --path . -s res://tests/test_m2_stage7_support.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
## How far the tank is moved across the deck, which is 3 m wide, in metres.
const MOVE_AWAY := 12.0
## Where the tank stands under the deck: how far it is moved along the deck
## from its middle, in metres, and its yaw, in radians. This is the
## kit-catwalk capture's staging, the tank turned along the deck under its
## middle.
const CAPTURE_STAGING := Vector2(0.0, PI * 0.5)
## The stagings of the drive check: the capture's, the tank 2.5 m along the
## deck, and the tank turned across it. In the last two, before the review
## round, a piece that slid off the tank as it turned lay against it on the
## layer pieces fall on, and the tank stood against it: in probe runs it
## covered 4.8 to 10.2 m of 22.5 from the second and 6.5 or 11.0 m of 26.7
## from the third in some runs, and nearly all of it in others.
const DRIVE_STAGINGS: Array[Vector2] = [CAPTURE_STAGING, Vector2(2.5, PI * 0.5), Vector2(0.0, 0.0)]
## The box a driving tank carries on its top, in metres, and its mass, in
## kilograms: a piece of the M1 floor type, without cubes, knocked over whole
## (Building.knock_over), as big as the pre-cut fragment the check dropped
## before cube structures 1b, task 5; over FallingPiece.SMALL_DEBRIS, as that
## one was, so it meets robots. Before the review round, carried at the
## tank's top speed, the fragment struck the tank for
## min(200 x 5.6 x 0.1, 300) = 112 every FallingPiece.STRIKE_COOLDOWN.
const RIDER_SIZE := Vector3(1.2, 0.4, 1.2)
const RIDER_MASS := 200.0
const RIDER_TYPE := "res://data/structures/floor.tres"
## How long a body dropped on the tank's top may take to come to rest there,
## in seconds.
const RIDER_REST_SECONDS := 3.0
## The load dropped on the tank's own turret, in metres, and its mass, in
## kilograms: about the water tower's tank, which #285 was seen with.
const LOAD_SIZE := Vector3(3.0, 1.0, 3.0)
const LOAD_MASS := 490.0
## How deep in the floor the tank may be pressed, in metres: the physics engine
## lets bodies overlap by a little. #285 pressed it 0.2 m deep.
const SUNK := 0.05
## The load has come down off the tank when its lowest point is nearer the floor
## than this, in metres. On the turret it is about 2.5 m up.
const DOWN_UNDER := 0.5
## How far the tank must drive, in metres, for a load on the floor near it to
## count as left: a load that holds it back does not. With nothing on it, it
## covers about 22 m; in the runs of #413 that ended so, 19.2 to 22.3 m.
const NEAR_DRIVE := 15.0
## How far from the deck the shots and the aim start, in metres: level with
## its middle, on the open side, towards TARGET_SPOT, over the tank's top.
const SHOT_DISTANCE := 8.0
## Once the tank goes or dies, the deck's centre must drop at least DROP
## metres within FALL_SECONDS. Resting on the tank, the deck's bottom is
## about 3.0 m over the floor; free, it reaches the floor in
## sqrt(2 x 3.0 / 9.81) = 0.78 s. Short of that drop, it must come to rest
## on static things only, unfrozen until the tank went (see
## _rests_on_static): wedged between the workshop's and the annex's front
## pillars, which stand 16 m apart, as long as the deck. Until cube
## structures 1b, task 5, it could also rest on the legs' fragments piled at
## its ends; a broken leg's cubes now fly off as CubeFragments, which touch
## only the world.
const DROP := 1.0
const FALL_SECONDS := 3.0
## How long the tank drives at the player, and the share of the distance it
## covers with the legs standing that it must cover with the deck on it. At
## the tank's top speed of 5.6 m/s, 5 s are 28 m: with the legs standing it
## turns towards the player first and covers about 22 m.
const DRIVE_SECONDS := 5.0
const DRIVE_SHARE := 0.5
## Where the player waits as the tank's target, about 65 m from the catwalk.
const TARGET_SPOT := Vector3(0.0, 0.05, 30.0)
## The longest the catwalk may take to come to rest after its legs break.
const REST_LIMIT_SECONDS := 10.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_the_deck_falls_when_the_tank_is_moved_away()
	await _check_the_deck_falls_when_the_tank_loses_its_core()
	for staging in DRIVE_STAGINGS:
		await _check_the_deck_does_not_pin_a_driving_tank(staging)
	await _check_shots_and_the_aim_stop_on_the_deck_on_the_tank()
	await _check_a_falling_piece_riding_a_tank_does_not_crush_it()
	for loaded: bool in [false, true]:
		await _check_a_load_on_its_own_turret_does_not_hold_a_tank(loaded)
	await _check_a_deck_on_the_floor_still_freezes()
	Arena.enemies_enabled = true

	print("m2 stage 7 support: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The deck comes to rest on the tank and lies there past MAX_FALL_SECONDS,
## so the rule of the time limit has had its turn too. The tank is then moved
## MOVE_AWAY across the deck, as by a teleport: the deck falls.
func _check_the_deck_falls_when_the_tank_is_moved_away() -> void:
	var staged := await _deck_on_tank()
	if staged.is_empty():
		_expect(false, "the deck falls once the tank under it is moved away (not staged)")
		return
	var arena: Arena = staged["arena"]
	var tank: EnemyRobot = staged["tank"]
	var deck: FallingPiece = staged["deck"]
	while deck._age < FallingPiece.MAX_FALL_SECONDS + 0.5:
		await physics_frame
	var frozen := deck.freeze
	var moved_at := deck._age
	var from := deck.global_position.y
	tank.global_position += Vector3(0.0, 0.0, MOVE_AWAY)
	tank.reset_physics_interpolation()
	var drop := await _drop_within(deck, from, FALL_SECONDS)
	var below := PackedStringArray()
	var rests := _rests_on_static(deck, below)
	_expect(drop >= DROP or not frozen and rests,
		"the deck rests on the tank (%s), and %.1f s after the break, frozen %s, the tank is moved %.0f m away: its centre drops %.2f m within %.1f s (at least %.1f, or at rest on static things only: %s, on %s)" % [
			staged["rest"], moved_at, frozen, MOVE_AWAY, drop, FALL_SECONDS, DROP, rests, ", ".join(below)])
	arena.free()
	await _physics_frames(2)


## The deck comes to rest on the tank, and the tank's core is destroyed: the
## tank's modules come off as loose bodies, salvage, and the deck falls. It
## may come to rest on that salvage instead, a loose body too: then it must lie
## there held, not frozen, and fall once the salvage is collected.
func _check_the_deck_falls_when_the_tank_loses_its_core() -> void:
	var staged := await _deck_on_tank()
	if staged.is_empty():
		_expect(false, "the deck falls once the tank under it loses its core (not staged)")
		return
	var arena: Arena = staged["arena"]
	var tank: EnemyRobot = staged["tank"]
	var deck: FallingPiece = staged["deck"]
	var from := deck.global_position.y
	tank.destroy_module(tank.get_core())
	var drop := await _drop_within(deck, from, FALL_SECONDS)
	var how := "the deck's centre drops %.2f m within %.1f s (at least %.1f)" % [drop, FALL_SECONDS, DROP]
	var passed := drop >= DROP
	if not passed:
		var under := _bodies_under(deck)
		var on_salvage := under.any(func(body: Node) -> bool: return body is Debris and (body as Debris).salvage) \
			and under.all(func(body: Node) -> bool:
				return body is Debris and (body as Debris).salvage or body is StaticBody3D or body is RigidBody3D and (body as RigidBody3D).freeze)
		var held := not deck.freeze
		for debris in arena.salvage.duplicate():
			arena._collect(debris)
		var after := await _drop_within(deck, from, FALL_SECONDS)
		var below := PackedStringArray()
		var rests := _rests_on_static(deck, below)
		how += "; it lies on the tank's salvage %s, unfrozen %s, and once the salvage is collected its centre is %.2f m below where it rested on the tank within %.1f s (at least %.1f, or at rest on static things only: %s, on %s)" % [
			on_salvage, held, after, FALL_SECONDS, DROP, rests, ", ".join(below)]
		passed = on_salvage and held and (after >= DROP or rests)
	_expect(passed, "the deck rests on the tank (%s), and the tank loses its core: %s" % [staged["rest"], how])
	arena.free()
	await _physics_frames(2)


## The tank, staged at staging (see DRIVE_STAGINGS) and given the player as
## its target, drives for DRIVE_SECONDS: with the legs standing, the deck
## high over it; then, in a new district, with the deck come to rest on it.
## With the deck it covers at least DRIVE_SHARE of the distance, and the deck
## does not stay where the tank's top was: its lowest point ends at least
## DROP lower; or, unfrozen until the tank drove, it comes to rest on static
## things only; or it is carried, still held on the tank at the end and moved
## along with it at least DRIVE_SHARE of the tank's distance. Carried off a
## little turned, it can wedge between the front pillars as it slides off, its
## lowest point about 2.6 m up. The tank's own moves never meet the deck
## before it freezes, on it, sliding off it or lying against it (frozen, it
## is static debris, a wall to robots), and the deck deals the tank no damage
## while it is held on it, as the tank drives, turns under it or drives out
## from under it. The line also gives what the deck dealt
## the tank in all, falling off it included, what the tank lost in all, from
## anything, what the deck dealt in all, to anything, and in how many physics
## frames the tank's own moves met any piece still falling, such as a railing
## that slid off the deck before it was found on the tank.
## Any falling piece left on the arena's floor is cleared before it drives:
## until cube structures 1b, task 5, the legs' fragments lay there and boxed
## the tank in between them whether the deck lay on it or not (measured
## before the fix: 0.3 m in 5 s with the deck on it, and 0.3 m with the deck
## and its railings removed). A broken leg's cubes now fly off as
## CubeFragments, which touch only the world, so none is left to clear (the
## check's line counts them), and only the catwalk's own pieces are about it.
func _check_the_deck_does_not_pin_a_driving_tank(staging: Vector2) -> void:
	var where := "%.1f m along the deck, turned %.2f" % [staging.x, staging.y]
	var standing := await _staged_tank(staging)
	if standing.is_empty():
		_expect(false, "a tank under the deck, %s, is not pinned (not staged)" % where)
		return
	var free_run: Dictionary = await _drive(standing["arena"], standing["tank"], null)
	(standing["arena"] as Arena).free()
	await _physics_frames(2)
	var staged := await _deck_on_tank(staging)
	if staged.is_empty():
		_expect(false, "a tank with the deck at rest on it, %s, is not pinned (not staged)" % where)
		return
	var deck: FallingPiece = staged["deck"]
	var arena: Arena = staged["arena"]
	var rubble := arena.get_children().filter(func(node: Node) -> bool: return node is FallingPiece)
	for fragment: FallingPiece in rubble:
		fragment.free()
	await _physics_frames(2)
	var tank: EnemyRobot = staged["tank"]
	var from := _lowest(deck)
	var start := deck.global_position
	var frozen := deck.freeze
	var layer := deck.collision_layer
	var run: Dictionary = await _drive(arena, tank, deck)
	var down := from - _lowest(deck)
	var below := PackedStringArray()
	var rests := _rests_on_static(deck, below)
	var along := Vector2(deck.global_position.x - start.x, deck.global_position.z - start.z).length()
	var carried: bool = deck.is_held and not deck.freeze and is_instance_valid(tank) and _bodies_under(deck).has(tank) \
		and along >= run["metres"] * DRIVE_SHARE
	var share_met: bool = free_run["metres"] > 0.0 and run["metres"] >= free_run["metres"] * DRIVE_SHARE
	_expect(share_met and (down >= DROP or not frozen and rests or carried) and run["deck_met"] == 0 and run["held_frames"] > 0 \
			and run["to_tank_held"] == 0.0,
		"%s: the deck rests on the tank (%s), frozen %s, on layer %d, the legs' %d fragments are cleared, and the tank drives at the player for %.0f s: %.1f m, against %.1f m with the legs standing (at least %.0f%%); the deck's lowest point ends %.2f m lower (at least %.1f), or it is at rest on static things only (%s, on %s), or carried on the tank (%s, %.1f m along with it); the tank's moves meet the deck in %d frames (none); the deck deals the tank %.0f in the %d physics steps it is held on it (none) and %.0f in all; the tank loses %.0f health in all; the deck deals %.0f in all; and the tank's moves meet any piece still falling in %d frames" % [
			where, staged["rest"], frozen, layer, rubble.size(), DRIVE_SECONDS, run["metres"], free_run["metres"], DRIVE_SHARE * 100.0, down, DROP, rests,
			", ".join(below), carried, along, run["deck_met"], run["to_tank_held"], run["held_frames"], run["to_tank"], run["loss"], run["dealt"], run["blocked"]])
	(staged["arena"] as Arena).free()
	await _physics_frames(2)


## With the deck at rest on the tank, a shot of the player's and one of an
## enemy's, fired level at the deck's cube nearest its middle from SHOT_DISTANCE
## away, stop on it, and so does the aim's ray: the deck lying on a robot
## still stops shots, as a loose piece does (see Layers.ON_ROBOTS).
func _check_shots_and_the_aim_stop_on_the_deck_on_the_tank() -> void:
	var staged := await _deck_on_tank()
	if staged.is_empty():
		_expect(false, "shots and the aim stop on the deck at rest on the tank (not staged)")
		return
	var arena: Arena = staged["arena"]
	var deck: FallingPiece = staged["deck"]
	# A cube still in the deck, the nearest its middle: landing on the tank
	# cracks it there (D9b of docs/scrap-arena/landing-damage-design.md).
	var cubes := deck.cubes.standing_cells().map(func(cell: Vector3i) -> Vector3:
		return deck.global_transform * PieceType.cell_center(cell, deck.cubes.type.size))
	var middle: Vector3 = cubes.reduce(func(a: Vector3, b: Vector3) -> Vector3:
		return b if b.distance_to(deck.global_position) < a.distance_to(deck.global_position) else a)
	var from := middle + Vector3.BACK * SHOT_DISTANCE
	var ray := PhysicsRayQueryParameters3D.create(from, middle + Vector3.FORWARD * SHOT_DISTANCE, Layers.AIMABLE)
	var aimed: Dictionary = deck.get_world_3d().direct_space_state.intersect_ray(ray)
	var aim_on := String((aimed["collider"] as Node).name) if not aimed.is_empty() else "nothing"
	var hits := {}
	arena.projectiles.hit.connect(func(collider: Object, _at: Vector3, _normal: Vector3, _velocity: Vector3) -> void:
		hits[hits.size()] = String((collider as Node).name) if collider is Node else "?")
	for mask: int in [Layers.PLAYER_SHOTS, Layers.ENEMY_SHOTS]:
		arena.projectiles.spawn(from, Vector3.FORWARD * 70.0, mask, 0.0)
		await _physics_frames(int(Engine.physics_ticks_per_second * 0.5))
	var names := PackedStringArray()
	for key: int in hits:
		names.append(hits[key])
	var held_on_tank := deck.is_held and not deck.freeze
	_expect(held_on_tank and aim_on == String(deck.name) and names.size() == 2 and names[0] == String(deck.name) and names[1] == String(deck.name),
		"the deck rests on the tank (%s), held %s, on layer %d; fired level at its cube nearest the middle from %.0f m, the player's shot hits %s, the enemy's hits %s, and the aim meets %s (each the deck)" % [
			staged["rest"], held_on_tank, deck.collision_layer, SHOT_DISTANCE, names[0] if names.size() > 0 else "nothing",
			names[1] if names.size() > 1 else "nothing", aim_on])
	arena.free()
	await _physics_frames(2)


## A falling piece dropped on the top of the tank, staged under the standing
## catwalk, comes to rest there, held, and the tank drives at the player for
## DRIVE_SECONDS: the piece deals no damage and the tank loses no health,
## whether it stays on the tank or slides off (see
## FallingPiece.CRUSH_PER_MASS_SPEED). The piece is a RIDER_SIZE box of the
## M1 floor type, weighing RIDER_MASS, built alone in a building of its own
## over the tank and knocked over whole at once; until cube structures 1b,
## task 5, it was a pre-cut fragment of that size and mass, which fell on the
## fragments' layer.
func _check_a_falling_piece_riding_a_tank_does_not_crush_it() -> void:
	var staged := await _staged_tank()
	if staged.is_empty():
		_expect(false, "a falling piece riding a driving tank does not crush it (not staged)")
		return
	var arena: Arena = staged["arena"]
	var tank: EnemyRobot = staged["tank"]
	var top := tank.global_position.y + tank.get_bounds().end.y
	var type := (load(RIDER_TYPE) as PieceType).duplicate() as PieceType
	type.density = RIDER_MASS / (RIDER_SIZE.x * RIDER_SIZE.y * RIDER_SIZE.z)
	var holder := Building.new()
	holder.name = "RiderBuilding"
	arena.add_child(holder)
	var piece := holder.add_piece(type, "Rider", Vector3(tank.global_position.x, top + RIDER_SIZE.y, tank.global_position.z),
		RIDER_SIZE)
	holder.knock_over(piece, Vector3.ZERO)
	var rider := holder.get_node("Rider") as FallingPiece
	var ticks := 0
	while not rider.is_held and ticks < int(RIDER_REST_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		ticks += 1
	var held := rider.is_held
	var dealt := rider.damage_dealt
	var health := _total_health(tank)
	var run: Dictionary = await _drive(arena, tank, rider)
	var after := _total_health(tank) if is_instance_valid(tank) else 0.0
	_expect(is_equal_approx(rider.mass, RIDER_MASS) and held and is_equal_approx(rider.damage_dealt, dealt)
		and is_equal_approx(after, health) and run["metres"] > 0.0,
		"a falling piece of %.0f kg (RIDER_MASS %.0f) dropped on the tank's top is held there %s (%.2f s), and the tank drives at the player for %.0f s, %.1f m: the piece deals %.0f (none), the tank's health goes %.0f to %.0f (unchanged), and the piece ends %.2f m up, held %s, on layer %d" % [
			rider.mass, RIDER_MASS, held, float(ticks) / Engine.physics_ticks_per_second, DRIVE_SECONDS, run["metres"], rider.damage_dealt - dealt, health, after,
			_lowest(rider), rider.is_held, rider.collision_layer])
	arena.free()
	await _physics_frames(2)


## The turret ring of the tank, moved MOVE_AWAY from the catwalk into the open,
## is destroyed, so the turret and its cannon come off and lie on the hull; with
## a load, a LOAD_SIZE box weighing LOAD_MASS then falls on them. The tank is not
## pressed into the floor; and as it drives at the player for DRIVE_SECONDS it
## leaves the turret, and the load, behind. The load may also end on the floor
## within 5 m of the tank, even dragged along by it: that is off the tank too,
## as long as the tank still covers NEAR_DRIVE (#413). Once off the tank for
## Debris.LEFT_SECONDS, the turret is a loose prop again, which robots meet;
## under the load it may take longer than the drive to slide off. A turret that
## left just as the drive ended is given that time.
func _check_a_load_on_its_own_turret_does_not_hold_a_tank(loaded: bool) -> void:
	var staged := await _staged_tank()
	if staged.is_empty():
		_expect(false, "a load on its own torn-off turret does not hold a tank (not staged)")
		return
	var arena: Arena = staged["arena"]
	var tank: EnemyRobot = staged["tank"]
	tank.global_position += Vector3(0.0, 0.0, MOVE_AWAY)
	tank.reset_physics_interpolation()
	await _physics_frames(10)
	var torn: Array[Debris] = []
	tank.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void: torn.append(debris))
	for module in tank.get_modules():
		if module.type.id == &"turret_ring":
			tank.destroy_module(module)
			break
	# Where it comes to lie depends on how it is thrown: it is put on the hull.
	if torn.is_empty():
		_expect(false, "a load on its own torn-off turret does not hold a tank (no turret came off)")
		return
	var turret := torn[0]
	turret.linear_velocity = Vector3.ZERO
	turret.angular_velocity = Vector3.ZERO
	await _physics_frames(30)
	var weight: FallingPiece = null
	if loaded:
		var type := (load(RIDER_TYPE) as PieceType).duplicate() as PieceType
		type.density = LOAD_MASS / (LOAD_SIZE.x * LOAD_SIZE.y * LOAD_SIZE.z)
		var holder := Building.new()
		holder.name = "LoadBuilding"
		arena.add_child(holder)
		var over := turret.center_global()
		var piece := holder.add_piece(type, "Load", Vector3(over.x, over.y + LOAD_SIZE.y * 3.0, over.z), LOAD_SIZE)
		holder.knock_over(piece, Vector3.ZERO)
		weight = holder.get_node("Load") as FallingPiece
	var met := not loaded
	var deepest := tank.global_position.y
	for i in int(4.0 * Engine.physics_ticks_per_second):
		await physics_frame
		deepest = minf(deepest, tank.global_position.y)
		met = met or _bodies_touching(weight).has(turret)
	var run: Dictionary = await _drive(arena, tank, weight)
	var last: Vector3 = weight.global_position if loaded else turret.center_global()
	var apart := Vector2(last.x - tank.global_position.x, last.z - tank.global_position.z).length()
	var bottom := _lowest(weight) if loaded else 0.0
	var down: bool = loaded and bottom < DOWN_UNDER and run["metres"] >= NEAR_DRIVE
	var prop_again := false
	var still_on := false
	# Two frames over the time, for the step in which the layer changes.
	for i in int(Debris.LEFT_SECONDS * Engine.physics_ticks_per_second) + 2:
		prop_again = turret.collision_layer == Layers.PROPS
		still_on = not prop_again and turret.get_colliding_bodies().has(tank)
		if prop_again or loaded and still_on:
			break
		await physics_frame
	_expect(met and tank.alive and deepest > -SUNK and run["metres"] > 5.0 and (apart > 5.0 or down) and (prop_again or loaded and still_on),
		"with its own torn-off turret on it%s, the tank is pressed %.2f m into the floor (under %.2f), then drives %.1f m in %.0f s and leaves %s %.1f m behind (over 5 each%s); the turret is a loose prop again: %s, or still on the tank: %s" % [
			" and %.0f kg on the turret (it met it: %s)" % [weight.mass, met] if loaded else "", maxf(-deepest, 0.0), SUNK, run["metres"],
			DRIVE_SECONDS, "the load" if loaded else "the turret", apart,
			", or on the floor, its lowest point %.2f m up, under %.1f, and the tank driving at least %.0f m" % [bottom, DOWN_UNDER, NEAR_DRIVE] if loaded else "",
			prop_again, still_on])
	arena.free()
	await _physics_frames(2)


## With no tank under it, the deck falls to the floor and freezes there as
## static debris, as before the fix: by the rest rule, before
## MAX_FALL_SECONDS, on WORLD; so does everything else of the catwalk.
func _check_a_deck_on_the_floor_still_freezes() -> void:
	Arena.enemies_enabled = false
	var arena := await _arena()
	var catwalk := arena.get_node("Catwalk") as Building
	var ages := {}
	catwalk.piece_settled.connect(func(body: FallingPiece) -> void: ages[String(body.name)] = body._age)
	_break_legs(catwalk)
	var seconds := await _wait_for_rest(catwalk)
	var deck := catwalk.get_node_or_null("CatwalkDeck") as FallingPiece
	var bodies := catwalk.get_children().filter(func(node: Node) -> bool: return node is FallingPiece)
	bodies.append_array(arena.get_children().filter(func(node: Node) -> bool: return node is FallingPiece))
	var static_debris := bodies.all(func(body: FallingPiece) -> bool:
		return body.is_settled and body.freeze and body.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC)
	var slowest := 0.0
	for age: float in ages.values():
		slowest = maxf(slowest, age)
	var deck_static := deck != null and deck.is_settled and deck.freeze and deck.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC \
		and deck.collision_layer == Layers.WORLD
	_expect(deck_static and static_debris and bodies.size() == ages.size() and slowest < FallingPiece.MAX_FALL_SECONDS - 0.001,
		"with no tank under it the deck falls and freezes as static debris on WORLD %.2f s after the break, %.2f m up; all %d bodies of the catwalk froze, the last %.2f s after the break, before the %.0f s limit (all at rest %.2f s after the break)" % [
			float(ages.get("CatwalkDeck", -1.0)), deck.global_position.y if deck else -1.0, bodies.size(), slowest,
			FallingPiece.MAX_FALL_SECONDS, seconds])
	arena.free()
	await _physics_frames(2)


## A district with a siege tank alone, not attacking and with no target,
## standing under the catwalk's deck at staging (see DRIVE_STAGINGS), 30
## physics frames on; the first staging is the kit-catwalk capture's, the tank
## turned along the deck under its middle. Empty when it has no tank.
func _staged_tank(staging := CAPTURE_STAGING) -> Dictionary:
	Arena.enemies_enabled = true
	var arena := await _arena()
	var frames := 0
	while arena.get_enemies().size() < arena.wave_types().size() and frames < 600:
		await physics_frame
		frames += 1
	var tank := arena.keep_only_enemy(&"siege_tank")
	var catwalk := arena.get_node_or_null("Catwalk") as Building
	var deck := catwalk.find_piece("CatwalkDeck") if catwalk else null
	if tank == null or deck == null:
		arena.free()
		await _physics_frames(2)
		return {}
	tank.attacks_enabled = false
	tank.target = null
	var under := deck.box().get_center()
	tank.global_transform = Transform3D(Basis(Vector3.UP, staging.y), Vector3(under.x + staging.x, 0.05, under.z))
	tank.velocity = Vector3.ZERO
	tank.reset_physics_interpolation()
	await _physics_frames(30)
	return {"arena": arena, "tank": tank, "catwalk": catwalk}


## The tank staged at staging with the catwalk's legs broken over it and
## every body of the catwalk at rest, the deck resting on the tank, which is
## among the bodies under it (see _bodies_under), level on its top or tilted
## off it: the arena, the tank, the deck and a line on where the deck rests.
## Empty when it was not so staged.
func _deck_on_tank(staging := CAPTURE_STAGING) -> Dictionary:
	var staged := await _staged_tank(staging)
	if staged.is_empty():
		return {}
	var arena: Arena = staged["arena"]
	var tank: EnemyRobot = staged["tank"]
	var catwalk: Building = staged["catwalk"]
	_break_legs(catwalk)
	var seconds := await _wait_for_rest(catwalk)
	var deck := catwalk.get_node_or_null("CatwalkDeck") as FallingPiece
	var top := tank.global_position.y + tank.get_bounds().end.y
	var bottom := _lowest(deck) if deck else -1.0
	var on_tank := deck != null and _bodies_under(deck).has(tank)
	var rest := "at rest %.2f s after the break, the deck's bottom at %.2f m, the tank's top at %.2f m" % [seconds, bottom, top]
	if deck == null or seconds > REST_LIMIT_SECONDS or not on_tank or not tank.alive:
		print("     not staged: %s, the tank %s" % [rest, "alive" if tank.alive else "destroyed"])
		arena.free()
		await _physics_frames(2)
		return {}
	staged["deck"] = deck
	staged["rest"] = rest
	return staged


## Gives the tank the player, waiting at TARGET_SPOT, as its target, lets it
## drive for DRIVE_SECONDS, and returns how far across the floor it drove
## ("metres"); the health it lost in all, from anything ("loss"); the damage
## piece, if any, dealt the tank in all ("to_tank"), and in the physics steps
## that ran with piece held unfrozen on the tank ("to_tank_held",
## "held_frames"); what piece
## dealt in all, to anything ("dealt"); and in how many physics frames the
## tank's own moves met a falling piece not yet frozen ("blocked"), and piece
## itself not yet frozen ("deck_met"). A piece's damage is read from the
## strikes it is about to deal, which the physics step notes before each
## physics frame begins (see FallingPiece._integrate_forces).
func _drive(arena: Arena, tank: EnemyRobot, piece: FallingPiece) -> Dictionary:
	arena.teleport_player(TARGET_SPOT, 0.0)
	var start := tank.global_position
	var last := start
	var first_health := _total_health(tank)
	var health := first_health
	var dealt := piece.damage_dealt if piece else 0.0
	var result := {"metres": 0.0, "loss": 0.0, "to_tank": 0.0, "to_tank_held": 0.0, "held_frames": 0, "dealt": 0.0, "blocked": 0,
		"deck_met": 0}
	var key := tank.get_instance_id()
	tank.target = arena.player
	for i in int(DRIVE_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		# The strikes the physics step just noted, and whether piece was held on
		# the tank in that step: a piece is released, and notes what it is held
		# on, in its own physics frame, before the step.
		var held := piece != null and is_instance_valid(piece) and piece.is_held and not piece.freeze and piece._supports.has(key)
		if piece != null and is_instance_valid(piece):
			for hit: Array in piece._pending:
				if hit[0] == tank:
					result["to_tank"] += hit[1]
					if held:
						result["to_tank_held"] += hit[1]
		if held:
			result["held_frames"] += 1
		if not is_instance_valid(tank):
			health = 0.0
			break
		health = _total_health(tank)
		last = tank.global_position
		var met_falling := false
		var met_piece := false
		for c in tank.get_slide_collision_count():
			var body := tank.get_slide_collision(c).get_collider() as FallingPiece
			if body and not body.is_settled:
				met_falling = true
				met_piece = met_piece or body == piece
		result["blocked"] += int(met_falling)
		result["deck_met"] += int(met_piece)
	var moved := last - start
	result["metres"] = Vector2(moved.x, moved.z).length()
	result["loss"] = first_health - health
	if piece and is_instance_valid(piece):
		result["dealt"] = piece.damage_dealt - dealt
	return result


static func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


## How far a body's centre drops below from within seconds, at most.
func _drop_within(body: FallingPiece, from: float, seconds: float) -> float:
	var lowest := from
	for i in int(seconds * Engine.physics_ticks_per_second):
		await physics_frame
		if not is_instance_valid(body):
			break
		lowest = minf(lowest, body.global_position.y)
	return from - lowest


func _break_legs(catwalk: Building) -> void:
	for piece in catwalk.get_pieces():
		if piece.name.begins_with("CatwalkLeg"):
			catwalk.break_piece(piece)


## Waits until nothing of a building is falling, fragments included, at most
## twice REST_LIMIT_SECONDS, and returns how long that took, in seconds.
func _wait_for_rest(building: Building) -> float:
	var ticks := 0
	while ticks < int(REST_LIMIT_SECONDS * 2.0 * Engine.physics_ticks_per_second) and not building.get_falling().is_empty():
		await physics_frame
		ticks += 1
	return float(ticks) / Engine.physics_ticks_per_second


## The bodies a falling piece rests on: those its colliders meet moved 5 cm
## down, among those it collides with.
static func _bodies_under(body: FallingPiece) -> Array[Node]:
	var found: Array[Node] = []
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [body.get_rid()]
	query.collision_mask = body.collision_mask
	var space := body.get_world_3d().direct_space_state
	for child in body.get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled or collider.shape == null:
			continue
		query.shape = collider.shape
		query.transform = collider.global_transform.translated(Vector3.DOWN * 0.05)
		for hit: Dictionary in space.intersect_shape(query):
			var other := hit["collider"] as Node
			if other and not found.has(other):
				found.append(other)
	return found


## Whether a fallen piece is at rest on static things only: it is frozen, and
## the bodies it touches whose centre lies below its own are one at least,
## each a standing piece, the level's or debris frozen static. Their names go
## into names.
static func _rests_on_static(body: FallingPiece, names: PackedStringArray) -> bool:
	var below := _bodies_touching(body).filter(func(other: Node) -> bool:
		return other is Node3D and (other as Node3D).global_position.y < body.global_position.y)
	for other: Node in below:
		names.append(String(other.name))
	return body.freeze and not below.is_empty() and below.all(_is_fixed)


## The bodies a falling piece touches: those its colliders meet moved 5 cm
## down, or 5 cm along either way of the world's x or z, among those it
## collides with.
static func _bodies_touching(body: FallingPiece) -> Array[Node]:
	var found: Array[Node] = []
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [body.get_rid()]
	query.collision_mask = body.collision_mask
	var space := body.get_world_3d().direct_space_state
	for offset: Vector3 in [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		for child in body.get_children():
			var collider := child as CollisionShape3D
			if collider == null or collider.disabled or collider.shape == null:
				continue
			query.shape = collider.shape
			query.transform = collider.global_transform.translated(offset * 0.05)
			for hit: Dictionary in space.intersect_shape(query):
				var other := hit["collider"] as Node
				if other and not found.has(other):
					found.append(other)
	return found


## Whether a body never moves: a standing piece or the level's static bodies,
## or a rigid body, a fallen piece too, frozen static.
static func _is_fixed(body: Node) -> bool:
	if body is RigidBody3D:
		return (body as RigidBody3D).freeze and (body as RigidBody3D).freeze_mode == RigidBody3D.FREEZE_MODE_STATIC
	return body is StaticBody3D and not body is AnimatableBody3D


## The lowest point of a falling piece's mesh, in the world.
static func _lowest(body: FallingPiece) -> float:
	return (body.view.global_transform * body.view.get_aabb()).position.y


## A new district, after it has run a few physics frames.
func _arena() -> Arena:
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	return arena


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
