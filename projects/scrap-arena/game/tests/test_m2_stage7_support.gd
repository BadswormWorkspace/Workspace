extends SceneTree

## M2 stage 7 checks, for the defect the milestone review found: a falling
## piece freezes only where everything it rests on is static, that is the
## level, a standing piece or a piece already frozen. One that comes to rest
## on a robot is held, a body the physics engine moves and lets sleep, so it
## never hangs where the robot was and never pins it. The catwalk's deck, its
## legs broken over a siege tank staged beneath it as in the kit-catwalk
## capture, comes to rest on the tank; then the tank is moved away, or loses
## its core, or drives off, each in a district of its own. A deck dropped on
## the floor still freezes. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage7_support.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
## How far the tank is moved across the deck, which is 3 m wide, in metres.
const MOVE_AWAY := 12.0
## Once the tank goes or dies, the deck's centre must drop at least DROP
## metres within FALL_SECONDS. Resting on the tank, the deck's bottom is
## about 3.0 m over the floor; free, it reaches the floor in
## sqrt(2 x 3.0 / 9.81) = 0.78 s. Short of that drop, it must come to rest
## on static things only, unfrozen until the tank went (see
## _rests_on_static): on the legs' fragments piled at its ends, or wedged
## between the workshop's and the annex's front pillars, which stand 16 m
## apart, as long as the deck.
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
## How near the tank's top the deck's lowest point must lie for the deck to
## rest on the tank, in metres.
const ON_TOP := 0.15

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_the_deck_falls_when_the_tank_is_moved_away()
	await _check_the_deck_falls_when_the_tank_loses_its_core()
	await _check_the_deck_does_not_pin_a_driving_tank()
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


## The tank, given the player as its target, drives for DRIVE_SECONDS: with
## the legs standing, the deck high over it; then, in a new district, with
## the deck come to rest on it. With the deck it covers at least DRIVE_SHARE
## of the distance, and the deck comes off it rather than staying where the
## tank's top was: its lowest point ends at least DROP lower, or, unfrozen
## until the tank drove, it comes to rest on static things only. Carried off
## a little turned, it can wedge between the front pillars as it slides off,
## its lowest point about 2.6 m up. The legs' fragments are cleared
## from the floor before it drives, since they box the tank in between them
## whether the deck lies on it or not (measured before the fix: 0.3 m in 5 s
## with the deck on it, and 0.3 m with the deck and its railings removed), so
## only the catwalk's own pieces are about it.
func _check_the_deck_does_not_pin_a_driving_tank() -> void:
	var standing := await _staged_tank()
	if standing.is_empty():
		_expect(false, "a tank under the deck is not pinned (not staged)")
		return
	var free_run := await _drive(standing["arena"], standing["tank"])
	(standing["arena"] as Arena).free()
	await _physics_frames(2)
	var staged := await _deck_on_tank()
	if staged.is_empty():
		_expect(false, "a tank with the deck at rest on it is not pinned (not staged)")
		return
	var deck: FallingPiece = staged["deck"]
	var arena: Arena = staged["arena"]
	var rubble := arena.get_children().filter(func(node: Node) -> bool: return node is FallingPiece)
	for fragment: FallingPiece in rubble:
		fragment.free()
	await _physics_frames(2)
	var from := _lowest(deck)
	var frozen := deck.freeze
	var pinned_run := await _drive(arena, staged["tank"])
	var down := from - _lowest(deck)
	var below := PackedStringArray()
	var rests := _rests_on_static(deck, below)
	_expect(free_run > 0.0 and pinned_run >= free_run * DRIVE_SHARE and (down >= DROP or not frozen and rests),
		"the deck rests on the tank (%s), frozen %s, the legs' %d fragments are cleared, and the tank drives at the player for %.0f s: %.1f m, against %.1f m with the legs standing (at least %.0f%%); the deck's lowest point ends %.2f m lower (at least %.1f, or at rest on static things only: %s, on %s)" % [
			staged["rest"], frozen, rubble.size(), DRIVE_SECONDS, pinned_run, free_run, DRIVE_SHARE * 100.0, down, DROP, rests, ", ".join(below)])
	(staged["arena"] as Arena).free()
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
## turned along the catwalk's deck and standing under its middle, 30 physics
## frames on, as the kit-catwalk capture stages it. Empty when it has no tank.
func _staged_tank() -> Dictionary:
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
	tank.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(under.x, 0.05, under.z))
	tank.velocity = Vector3.ZERO
	tank.reset_physics_interpolation()
	await _physics_frames(30)
	return {"arena": arena, "tank": tank, "catwalk": catwalk}


## The staged tank with the catwalk's legs broken over it and every body of
## the catwalk at rest, the deck on the tank's top: the arena, the tank, the
## deck and a line on where the deck rests. Empty when it was not so staged.
func _deck_on_tank() -> Dictionary:
	var staged := await _staged_tank()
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
	var rest := "at rest %.2f s after the break, the deck's bottom at %.2f m, the tank's top at %.2f m" % [seconds, bottom, top]
	if deck == null or seconds > REST_LIMIT_SECONDS or absf(bottom - top) > ON_TOP or not tank.alive:
		print("     not staged: %s, the tank %s" % [rest, "alive" if tank.alive else "destroyed"])
		arena.free()
		await _physics_frames(2)
		return {}
	staged["deck"] = deck
	staged["rest"] = rest
	return staged


## Gives the tank the player, waiting at TARGET_SPOT, as its target, and
## returns how far across the floor it drives in DRIVE_SECONDS.
func _drive(arena: Arena, tank: EnemyRobot) -> float:
	arena.teleport_player(TARGET_SPOT, 0.0)
	var start := tank.global_position
	tank.target = arena.player
	await _physics_frames(int(DRIVE_SECONDS * Engine.physics_ticks_per_second))
	var moved := tank.global_position - start
	return Vector2(moved.x, moved.z).length()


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
