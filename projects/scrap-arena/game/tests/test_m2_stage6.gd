extends SceneTree

## M2 stage 6 checks: ramming, computed (see RamRule). At speed, the vehicle
## damages a robot or a building piece it drives into, and its own cubes where
## it touched take a share of the blow, a smaller one where they are its ram's;
## it knocks a light prop (a fence panel, a light pole, a barrier) over whole
## and drives on through it, until the prop has settled clear of it, when they
## collide again; below RamRule.MIN_RAM_SPEED nothing happens. A robot driving
## towards the vehicle meets it faster, and takes a harder blow; a full-speed
## ram on a robot counts from wherever the vehicle starts. Each
## thing struck is rammed once per RamRule.COOLDOWN. Only a robot on wheels
## rams. The checks stage the vehicle by teleport and set its speed, and none
## of them depends on how a collapse falls: they look at what was struck, what
## started to fall and the speeds, not where the pieces land; the one that
## drives into a settled fence panel turns the vehicle towards wherever it
## came to rest. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage6.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const STRUCTURES := "res://data/structures/%s.tres"
## The kit's light props, and kit pieces that are not.
const LIGHT_TYPES: Array[String] = ["fence_panel", "light_pole", "barrier"]
const HEAVY_TYPES: Array[String] = ["brick_wall", "concrete_wall", "window_wall", "concrete_pillar", "container",
	"storage_tank"]
## The brief's slow speed, in metres per second.
const SLOW_SPEED := 2.0
## The vehicle's mass, the sum of its modules' (see the evidence).
const VEHICLE_MASS := 320.0
## Where the checks stage things in the district, and the vehicle's heading
## there in degrees (0 faces north, -Z; 90 faces west). The siege tank stands
## in the yard facing north, and the vehicle comes from behind it. The fence
## panel is the south end of the west fence line, the light pole the yard's
## south west one and the wall the east wall of the workshop's ground floor,
## each with open ground beyond it.
const TANK_SPOT := Vector3(0.0, 0.05, -4.0)
const FENCE := ["FenceW0", "Panel0", Vector3(-12.0, 0.05, -21.5), 90.0]
const POLE := ["LightPole2", "LightPole", Vector3(-6.0, 0.05, 26.0), 90.0]
const WALL := ["Workshop", "Bay1GroundWallRight0", Vector3(2.0, 0.05, -39.0), 90.0]
## The vehicle's start against the district's south wall, in x, for the ram
## head on and for its side.
const HEAD_ON_X := 0.0
const SIDE_X := 6.0
## How far from what it is to strike the vehicle starts in the checks that
## start against it, in metres.
const GAP := 0.05
## How long a check waits for a contact, and how long it watches the speed
## once a light prop went down, in seconds.
const CONTACT_SECONDS := 2.0
const KEEP_SECONDS := 0.5
## The second fence the checks knock panels of, the east one, and where the
## vehicle starts for them, heading east: at x, and at the z of the panel, by
## its number.
const EAST_FENCE := "FenceE0"
const EAST_FENCE_X := 12.0
const EAST_PANEL_Z := [-20.5, -17.5, -14.5]
## How far the vehicle may press into what it is driven against, in metres:
## deeper, it is inside it.
const OVERLAP_TOLERANCE := 0.02
## How long the vehicle is driven, W held, into a settled piece or out of one.
const DRIVE_SECONDS := 4.0
## The sweep of start gaps: the first, in metres, how far apart the next ones
## are, up to one tick's travel of the two towards each other, and how much of
## the speed the two meet at a ram may miss, as a share.
const SWEEP_GAP := 6.0
const SWEEP_STEP := 0.03
const SWEEP_SLACK := 0.03
## How many ticks the sweep's new robots are given to come to rest.
const SETTLE_FRAMES := 20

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
	_check_the_rule()
	await _check_robots()
	await _check_rams_from_any_gap()
	await _check_the_ram_takes_less()
	await _check_light_props()
	await _check_knocked_props_settle()
	await _check_heavy_pieces()
	await _check_knock_over()
	await _check_only_wheels_ram()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 6: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The rule: no blow below MIN_RAM_SPEED, a blow that grows with the speed and
## the mass from there, a ram's share below the rest's, a contact taken along
## its side, and the kit's light props marked light.
func _check_the_rule() -> void:
	var low := RamRule.damage(VEHICLE_MASS, RamRule.MIN_RAM_SPEED - 0.01)
	var slow := RamRule.damage(VEHICLE_MASS, SLOW_SPEED)
	var at_least := RamRule.damage(VEHICLE_MASS, RamRule.MIN_RAM_SPEED)
	var faster := RamRule.damage(VEHICLE_MASS, 8.0)
	var fastest := RamRule.damage(VEHICLE_MASS, 14.0)
	var heavier := RamRule.damage(VEHICLE_MASS * 2.0, 8.0)
	_expect(SLOW_SPEED < RamRule.MIN_RAM_SPEED and low == 0.0 and slow == 0.0 and at_least > 0.0
		and faster > at_least and fastest > faster and heavier > faster,
		"RamRule.damage is 0 below %.1f m/s (%.1f at %.2f m/s, %.1f at %.0f m/s) and grows with speed and mass from there: for %.0f kg %.1f at %.1f, %.1f at 8 and %.1f at 14 m/s; for twice the mass %.1f at 8" % [
			RamRule.MIN_RAM_SPEED, low, RamRule.MIN_RAM_SPEED - 0.01, slow, SLOW_SPEED, VEHICLE_MASS, at_least,
			RamRule.MIN_RAM_SPEED, faster, fastest, heavier])
	_expect(RamRule.RAM_SHARE > 0.0 and RamRule.RAM_SHARE < RamRule.SELF_SHARE and RamRule.SELF_SHARE <= 1.0
		and is_equal_approx(RamRule.COOLDOWN, 0.5),
		"the ram takes a smaller share of a blow than the rest of the vehicle (%.2f against %.2f), and a thing struck is rammed again after %.1f s" % [
			RamRule.RAM_SHARE, RamRule.SELF_SHARE, RamRule.COOLDOWN])
	var below := RamRule.side_of(Vector3.DOWN)
	var slanted := RamRule.side_of(Vector3(0.6, -0.8, 0.0))
	var steep := RamRule.side_of(Vector3(0.05, 1.0, 0.0))
	var level := RamRule.side_of(Vector3(0.0, 0.0, -2.0))
	_expect(below == Vector3.ZERO and slanted.is_equal_approx(Vector3.RIGHT) and steep == Vector3.ZERO
		and level.is_equal_approx(Vector3.FORWARD),
		"a contact is taken along its side: none for a face straight below (%s) or nearly above (%s), the level part, of length 1, of a slanted one (%s) and of a level one (%s)" % [
			below, steep, slanted, level])
	var wrong := PackedStringArray()
	for id in LIGHT_TYPES + HEAVY_TYPES:
		var type := load(STRUCTURES % id) as PieceType
		if type == null or type.light != LIGHT_TYPES.has(id):
			wrong.append(id)
	_expect(wrong.is_empty(), "the fence panel, the light pole and the barrier are light, the walls, pillars, containers and tanks are not (wrong: %s)" % [
		", ".join(wrong) if not wrong.is_empty() else "none"])


## Robots: the vehicle driven into a siege tank staged in the yard, from
## behind. Held at 2 m/s it touches the tank and nothing happens; at full speed
## the tank loses health, sparks fly and the camera shakes.
func _check_robots() -> void:
	Arena.enemies_enabled = true
	var arena := await _district(VEHICLE_DESIGN)
	var frames := 0
	while arena.get_enemies().size() < arena.wave_types().size() and frames < 600:
		await physics_frame
		frames += 1
	var enemy := arena.keep_only_enemy(&"siege_tank")
	Arena.enemies_enabled = false
	if enemy == null:
		_expect(false, "the vehicle rams a siege tank staged in the yard (no siege tank came)")
		arena.free()
		return
	enemy.attacks_enabled = false
	enemy.target = null
	enemy.global_transform = Transform3D(Basis.IDENTITY, TANK_SPOT)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()
	var vehicle := arena.player
	var rams := _record_rams(vehicle)
	var rear := TANK_SPOT.z + enemy.get_bounds().end.z
	var front := -vehicle.get_bounds().position.z
	await _physics_frames(10)

	var enemy_before := _total_health(enemy)
	var vehicle_before := _total_health(vehicle)
	_stage(arena, Vector3(TANK_SPOT.x, 0.05, rear + GAP + front), 0.0, SLOW_SPEED)
	Input.action_press(InputActions.MOVE_FORWARD)
	var touched := false
	var fastest := 0.0
	for i in 30:
		# Held at 2 m/s: each tick starts there, and W adds what one tick adds.
		vehicle.car.forward_speed = SLOW_SPEED
		await physics_frame
		touched = touched or _touched(vehicle, enemy)
		fastest = maxf(fastest, SLOW_SPEED + vehicle.get_acceleration() / Engine.physics_ticks_per_second)
	Input.action_release(InputActions.MOVE_FORWARD)
	await _physics_frames(2)
	_expect(touched and is_equal_approx(_total_health(enemy), enemy_before) and is_equal_approx(_total_health(vehicle), vehicle_before)
		and rams.is_empty() and arena.effects.active_count() == 0 and is_zero_approx(arena.camera_rig.shake),
		"driven into the siege tank at 2 m/s (%.2f at most, W held), the vehicle touches it (%s) and nothing happens: the tank's health %.1f to %.1f, the vehicle's %.1f to %.1f, %d rams, %d effects, shake %.2f" % [
			fastest, "yes" if touched else "no", enemy_before, _total_health(enemy), vehicle_before, _total_health(vehicle), rams.size(),
			arena.effects.active_count(), arena.camera_rig.shake])

	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	_stage(arena, Vector3(TANK_SPOT.x, 0.05, rear + 6.0 + front), 0.0, top)
	var sparks_before := arena.effects.active_count_of(&"sparks")
	Input.action_press(InputActions.MOVE_FORWARD)
	var ram := await _wait_for_ram(rams, enemy)
	var shake := arena.camera_rig.shake
	var sparks := arena.effects.active_count_of(&"sparks") - sparks_before
	await _physics_frames(10)
	Input.action_release(InputActions.MOVE_FORWARD)
	var enemy_after := _total_health(enemy)
	var vehicle_after := _total_health(vehicle)
	_expect(not ram.is_empty() and enemy_after < enemy_before and sparks > 0 and shake > 0.0,
		"driven into it at full speed (%.1f m/s, %.1f closing), the tank loses %.1f health of %.1f (a blow of %.1f), sparks fly (%d bursts) and the camera shakes (%.2f); the vehicle loses %.1f" % [
			top, ram.get("closing", 0.0), enemy_before - enemy_after, enemy_before, ram.get("blow", 0.0), sparks, shake,
			vehicle_before - vehicle_after])
	await _check_robot_coming(arena, enemy, rams, ram, enemy_before - enemy_after)
	arena.free()
	await _physics_frames(2)


## The same speed into the siege tank driving towards the vehicle, nose to
## nose: they close at both speeds together, so the blow is harder and the
## tank loses more than it did standing. A Driver moves the tank, its own
## processing off, at its full speed: added last, it moves the tank after the
## vehicle in each tick, as the tank's own processing would, since the arena
## adds the player before the enemies.
func _check_robot_coming(arena: Arena, enemy: EnemyRobot, rams: Array[Dictionary], standing: Dictionary,
		standing_loss: float) -> void:
	var vehicle := arena.player
	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	var coming := enemy.get_top_speed() * enemy.get_mobility() * enemy.enemy_type.speed_scale
	# Past the cooldown of the ram before.
	await _physics_frames(ceili(RamRule.COOLDOWN * Engine.physics_ticks_per_second) + 1)
	enemy.set_physics_process(false)
	enemy.global_transform = Transform3D(Basis.IDENTITY, TANK_SPOT)
	enemy.reset_physics_interpolation()
	var driver := Driver.new()
	driver.robot = enemy
	driver.horizontal = Vector3.FORWARD * coming
	enemy.velocity = driver.horizontal
	arena.add_child(driver)
	var nose := TANK_SPOT.z + enemy.get_bounds().position.z
	var front := -vehicle.get_bounds().position.z
	_stage(arena, Vector3(TANK_SPOT.x, 0.05, nose - 6.0 - front), 180.0, top)
	var before := _total_health(enemy)
	var count := rams.size()
	Input.action_press(InputActions.MOVE_FORWARD)
	var ram := await _wait_for_ram(rams, enemy, count)
	await _physics_frames(10)
	Input.action_release(InputActions.MOVE_FORWARD)
	driver.queue_free()
	var loss := before - _total_health(enemy)
	var closing: float = ram.get("closing", 0.0)
	var blow: float = ram.get("blow", 0.0)
	_expect(not standing.is_empty() and not ram.is_empty() and closing > float(standing["closing"]) + coming * 0.5
		and blow > float(standing["blow"]) and loss > standing_loss,
		"driven at the same speed (%.1f m/s) into the tank coming at %.1f m/s, the vehicle closes at %.1f m/s (%.1f into it standing), strikes a blow of %.1f (%.1f) and the tank loses %.1f health (%.1f)" % [
			top, coming, closing, standing.get("closing", 0.0), blow, standing.get("blow", 0.0), loss, standing_loss])


## A full-speed ram on a siege tank counts from wherever the vehicle starts.
## In the yard, the vehicle drives at the tank's nose from start gaps
## SWEEP_STEP apart over one tick's travel of the two towards each other, the
## tank standing, then driving at the vehicle: from every gap the tank is
## rammed at the speed the two meet at, whichever of their faces touch first.
## Each run has a new vehicle and a new tank, so no run's damage changes the
## next one's.
func _check_rams_from_any_gap() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var tank_type := load(SIEGE_TANK) as EnemyType
	for oncoming: bool in [false, true]:
		var closings := PackedStringArray()
		var short := 0
		var meet := 0.0
		var coming := 0.0
		var k := 0
		while true:
			var run := await _ram_from_gap(arena, tank_type, oncoming, k * SWEEP_STEP)
			if run.is_empty():
				break
			meet = run["meet"]
			coming = run["coming"]
			var closing: float = run["closing"]
			if closing < meet * (1.0 - SWEEP_SLACK):
				short += 1
			closings.append("%.2f: %s" % [run["gap"], "%.1f" % closing if closing > 0.0 else "none"])
			k += 1
		_expect(closings.size() > 1 and short == 0,
			"driven at full speed into a siege tank %s, nose to nose, from %d start gaps %.2f m apart over one tick's travel, the vehicle rams it from every one at the %.1f m/s they meet at (%d short): %s" % [
				"driving at it at %.1f m/s" % coming if oncoming else "standing", closings.size(), SWEEP_STEP, meet,
				short, ", ".join(closings)])
	arena.free()
	await _physics_frames(2)


## One run of the sweep in the yard: a new vehicle in place of the player and
## a new siege tank, at rest, nose to nose, the vehicle SWEEP_GAP plus offset
## away; then the vehicle at full speed, W held, and the tank standing, or
## driving at it at its full speed, moved by a Driver after the vehicle in
## each tick. The closing speed of the vehicle's first ram on the tank, 0 for
## none, with the gap, the speed the two meet at and the tank's; empty once
## the offset is past one tick's travel of the two. Whatever the run added to
## the arena but the vehicle is freed after it.
func _ram_from_gap(arena: Arena, tank_type: EnemyType, oncoming: bool, offset: float) -> Dictionary:
	arena.player.queue_free()
	await physics_frame
	var before := arena.get_children()
	var tank := EnemyRobot.new()
	tank.enemy_type = tank_type
	tank.attacks_enabled = false
	tank.position = TANK_SPOT
	var vehicle_design := load(VEHICLE_DESIGN) as RobotDesign
	arena._spawn_player(vehicle_design, Transform3D(Basis(Vector3.UP, PI), TANK_SPOT + Vector3.FORWARD * 20.0))
	var vehicle := arena.player
	arena.add_child(tank)
	tank.set_physics_process(false)
	var driver := Driver.new()
	driver.robot = tank
	arena.add_child(driver)
	await _physics_frames(SETTLE_FRAMES)
	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	var coming := tank.get_top_speed() * tank.get_mobility() * tank_type.speed_scale if oncoming else 0.0
	var run := {}
	if offset < (top + coming) / Engine.physics_ticks_per_second:
		var gap := SWEEP_GAP + offset
		var nose := tank.global_position.z + tank.get_bounds().position.z
		var front := -vehicle.get_bounds().position.z
		_stage(arena, Vector3(TANK_SPOT.x, vehicle.global_position.y, nose - gap - front), 180.0, top)
		driver.horizontal = Vector3.FORWARD * coming
		tank.velocity = driver.horizontal
		var rams := _record_rams(vehicle)
		Input.action_press(InputActions.MOVE_FORWARD)
		var closing := 0.0
		for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
			await physics_frame
			var on_tank := rams.filter(func(entry: Dictionary) -> bool: return entry["collider"] == tank)
			if not on_tank.is_empty():
				closing = on_tank[0]["closing"]
				break
		Input.action_release(InputActions.MOVE_FORWARD)
		run = {"closing": closing, "gap": gap, "meet": top + coming, "coming": coming}
	# What the run left, the tank, its driver and what came off either, goes.
	for child in arena.get_children():
		if not before.has(child) and child != arena.player:
			child.queue_free()
	await _physics_frames(2)
	return run


## The ram: head on into the district's south wall, then side on, each at full
## speed; the vehicle loses less with its ram. The wall is rammed again only
## after the cooldown, however hard it is driven into in between.
func _check_the_ram_takes_less() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var rams := _record_rams(vehicle)
	var wall := arena.get_node("WallSouth")
	var face := DistrictLevel.SIZE.y * 0.5
	var bounds := vehicle.get_bounds()
	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	var tick := 1.0 / Engine.physics_ticks_per_second

	var before := _total_health(vehicle)
	var cubes_before := _cube_count(vehicle)
	var types_before := _health_by_type(vehicle)
	# Head on: facing south, its ram the gap short of the wall.
	_stage(arena, Vector3(HEAD_ON_X, 0.05, face - GAP + bounds.position.z), 180.0, top)
	var head_on := await _wait_for_ram(rams, wall)
	await _physics_frames(5)
	var ram_lost := before - _total_health(vehicle)
	var ram_cubes := cubes_before - _cube_count(vehicle)
	var ram_losses := _losses(types_before, _health_by_type(vehicle))

	# Pressed against the wall and driven into it again at full speed, first
	# within the cooldown, then after it.
	var count_before := rams.size()
	vehicle.car.forward_speed = top
	await _physics_frames(int(RamRule.COOLDOWN * 0.5 * Engine.physics_ticks_per_second))
	var within := rams.size() - count_before
	await _physics_frames(int(RamRule.COOLDOWN * 0.5 * Engine.physics_ticks_per_second) + 6)
	vehicle.car.forward_speed = top
	await _physics_frames(3)
	var after_cooldown := rams.size() - count_before - within
	# Past the wall's cooldown again before the side on ram.
	await _physics_frames(int(RamRule.COOLDOWN * Engine.physics_ticks_per_second) + 6)

	before = _total_health(vehicle)
	cubes_before = _cube_count(vehicle)
	types_before = _health_by_type(vehicle)
	# Side on: facing east, its right side the gap short of the wall, sliding
	# towards it as fast as the head on ram struck, once its tyres have taken
	# a tick's grip off.
	_stage(arena, Vector3(SIDE_X, 0.05, face - GAP - bounds.end.x), -90.0, 0.0)
	vehicle.car.lateral_speed = top * exp(CarHandling.GRIP * tick)
	var side := await _wait_for_ram(rams, wall)
	await _physics_frames(5)
	var side_lost := before - _total_health(vehicle)
	var side_cubes := cubes_before - _cube_count(vehicle)
	var side_losses := _losses(types_before, _health_by_type(vehicle))
	_expect(not head_on.is_empty() and not side.is_empty() and absf(head_on["closing"] - side["closing"]) < 0.2
		and ram_lost > 0.0 and ram_lost < side_lost,
		"the vehicle loses less health ramming a wall with its ram at %.1f m/s (%.1f: %s; %d cubes) than with its side at %.1f m/s (%.1f: %s; %d cubes)" % [
			head_on.get("closing", 0.0), ram_lost, ram_losses, ram_cubes, side.get("closing", 0.0), side_lost, side_losses, side_cubes])
	_expect(within == 0 and after_cooldown == 1,
		"driven into the wall again at full speed within %.1f s of the ram, it is not rammed again (%d); after that it is (%d)" % [
			RamRule.COOLDOWN, within, after_cooldown])
	arena.free()
	await _physics_frames(2)


## Light props: a fence panel, then a light pole, driven into at full speed,
## W held. Each starts to fall whole, the way the vehicle drove, and the
## vehicle keeps more than half its speed through it.
func _check_light_props() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	for prop: Array in [FENCE, POLE]:
		var building := arena.get_node(prop[0]) as Building
		var piece := building.find_piece(prop[1])
		var standing := piece.global_position
		var what := piece.type.display_name.to_lower()
		var others := building.get_pieces().filter(func(other: BuildingPiece) -> bool: return other != piece)
		var top := vehicle.get_top_speed() * vehicle.get_mobility()
		var heading := deg_to_rad(prop[3])
		_stage(arena, prop[2], prop[3], top)
		Input.action_press(InputActions.MOVE_FORWARD)
		var body: FallingPiece
		var cubes := piece.type.cube_cells().size()
		# Whole: with every cube of the piece, as it starts to fall (before
		# cube structures 1b, task 5: not a pre-cut fragment).
		var whole := false
		for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
			await physics_frame
			body = building.get_node_or_null(NodePath(String(prop[1]))) as FallingPiece
			if body:
				whole = body.cubes != null and body.cubes.standing_count() == cubes
				break
		var slowest := INF
		for i in int(KEEP_SECONDS * Engine.physics_ticks_per_second):
			slowest = minf(slowest, vehicle.car.forward_speed)
			await physics_frame
		Input.action_release(InputActions.MOVE_FORWARD)
		var away := Vector3.FORWARD.rotated(Vector3.UP, heading)
		var went := (body.global_position - standing).dot(away) if body else 0.0
		var still := others.all(func(other: BuildingPiece) -> bool: return building.get_pieces().has(other))
		_expect(body != null and whole and building.find_piece(prop[1]) == null and still and went > 0.0
			and slowest > top * 0.5,
			"rammed at full speed (%.1f m/s), the %s becomes a falling piece, whole (%s, all its %d cubes), and goes the way the vehicle drove (%.1f m in %.1f s) while the rest of its building stands (%s); the vehicle keeps at least %.1f m/s of its speed meanwhile" % [
				top, what, "yes" if whole else "no", cubes, went, KEEP_SECONDS,
				"yes" if still else "no", slowest])
		await _physics_frames(2)
	arena.free()
	await _physics_frames(2)


## A light prop the vehicle knocked over lets it through only until it has
## settled clear of it. The west fence's panel, rammed and left to land where
## it falls, lets the vehicle through while it falls and collides with it
## again once at rest: driven into, W held, it meets the vehicle, which never
## goes into it. Staged to settle through the vehicle, a panel of the east
## fence lets the vehicle drive out of it, then collides once the vehicle is
## clear; staged to settle as small debris, on DEBRIS, which the vehicle never
## meets, another is let go at once.
func _check_knocked_props_settle() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var ticks := Engine.physics_ticks_per_second
	var body := await _knock(arena, FENCE[0], FENCE[1], FENCE[2], FENCE[3])
	var waited := 0
	var falling_through := body != null
	while body and not body.is_settled and waited < int((FallingPiece.MAX_FALL_SECONDS + 1.0) * ticks):
		falling_through = falling_through and _passes(vehicle, body)
		await physics_frame
		waited += 1
	await _physics_frames(2)
	var settled := body != null and body.is_settled
	var gap := _overlap_depth(vehicle, body) if body else 0.0
	var lifted := body != null and not _passes(vehicle, body)
	var met := {}
	if body:
		met = await _drive_into(arena, body, DRIVE_SECONDS)
	_expect(falling_through and settled and is_zero_approx(gap) and lifted and met.get("touched", false)
		and float(met.get("deepest", INF)) <= OVERLAP_TOLERANCE,
		"the fence panel knocked over lets the vehicle through while it falls (%s), settles (%s, %.1f s after the ram) clear of the vehicle (%.2f m inside it) and no longer lets it through (%s); driven into, W held, it meets the vehicle (%s), which goes %.3f m into it at most and ends at %.1f m/s" % [
			"yes" if falling_through else "no", "yes" if settled else "no", waited / float(ticks), gap, "yes" if lifted else "no",
			"yes" if met.get("touched", false) else "no", met.get("deepest", INF), met.get("speed", 0.0)])

	var over := await _knock(arena, EAST_FENCE, "Panel1", Vector3(EAST_FENCE_X, 0.05, EAST_PANEL_Z[1]), -90.0)
	var inside := 0.0
	var kept := false
	if over:
		_settle_through(vehicle, over)
		await _physics_frames(2)
		inside = _overlap_depth(vehicle, over)
		kept = _passes(vehicle, over)
	var start := vehicle.global_position
	var deepest_free := 0.0
	var cleared := -1
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in int(DRIVE_SECONDS * ticks):
		await physics_frame
		if over and not _passes(vehicle, over):
			cleared = i if cleared < 0 else cleared
			deepest_free = maxf(deepest_free, _overlap_depth(vehicle, over))
			if i > cleared + 5:
				break
	Input.action_release(InputActions.MOVE_FORWARD)
	var out := (vehicle.global_position - start).length()
	var back := {}
	if over:
		back = await _drive_into(arena, over, DRIVE_SECONDS)
	_expect(over != null and kept and inside > OVERLAP_TOLERANCE and cleared >= 0 and out > 2.0
		and deepest_free <= OVERLAP_TOLERANCE and back.get("touched", false)
		and float(back.get("deepest", INF)) <= OVERLAP_TOLERANCE,
		"a panel settled through the vehicle (%.2f m inside it) still lets it through (%s), and it drives out, W held (%.1f m), until clear after %.2f s, when they collide again: it never goes more than %.3f m into the panel then, and driven back into it, it meets it (%s), %.3f m in at most" % [
			inside, "yes" if kept else "no", out, cleared / float(ticks), deepest_free,
			"yes" if back.get("touched", false) else "no", back.get("deepest", INF)])

	var small := await _knock(arena, EAST_FENCE, "Panel2", Vector3(EAST_FENCE_X, 0.05, EAST_PANEL_Z[2]), -90.0)
	var small_inside := 0.0
	var small_lifted := false
	if small:
		small.extent = FallingPiece.SMALL_DEBRIS * 0.5
		_settle_through(vehicle, small)
		await _physics_frames(2)
		small_inside = _overlap_depth(vehicle, small)
		small_lifted = not _passes(vehicle, small)
	_expect(small != null and small.collision_layer == Layers.DEBRIS and small_inside > OVERLAP_TOLERANCE and small_lifted,
		"one settled through the vehicle as small debris (its extent set to %.1f m) rests on DEBRIS (%s), which the vehicle never meets, and is let go at once (%s) though the vehicle is %.2f m inside it" % [
			FallingPiece.SMALL_DEBRIS * 0.5, "yes" if small and small.collision_layer == Layers.DEBRIS else "no",
			"yes" if small_lifted else "no", small_inside])
	arena.free()
	await _physics_frames(2)


## Heavy pieces: a brick wall of the workshop driven into at full speed, W
## held, takes the blow and stands, and stops the vehicle. The blow is taken
## in its cubes at the contact (cube structures 1b, task 1; in its whole
## health before): their health left over their health as built falls.
func _check_heavy_pieces() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var rams := _record_rams(vehicle)
	var building := arena.get_node(WALL[0]) as Building
	var wall := building.find_piece(WALL[1])
	var before := wall.cubes.health_share()
	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	_stage(arena, WALL[2], WALL[3], top)
	Input.action_press(InputActions.MOVE_FORWARD)
	var ram := await _wait_for_ram(rams, wall)
	await _physics_frames(int(0.5 * Engine.physics_ticks_per_second))
	var speed := vehicle.car.forward_speed
	Input.action_release(InputActions.MOVE_FORWARD)
	var standing := building.find_piece(WALL[1]) == wall and building.get_node_or_null(NodePath(String(WALL[1]))) == wall
	var times := rams.filter(func(entry: Dictionary) -> bool: return entry["collider"] == wall).size()
	var after := wall.cubes.health_share()
	_expect(not ram.is_empty() and after < before and after > 0.0 and standing and absf(speed) < 1.0 and times == 1,
		"rammed at full speed (%.1f m/s), a brick wall takes the blow in its cubes, once (%d), their health share %.3f to %.3f, and stands, not knocked over (%s); the vehicle, W held, is stopped (%.2f m/s)" % [
			top, times, before, after, "yes" if standing else "no", speed])
	arena.free()
	await _physics_frames(2)


## Building.knock_over: the catwalk's west leg knocked over falls whole at the
## velocity given, and the deck and railings that rested on it fall too; the
## east leg, on the ground, stands.
func _check_knock_over() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var catwalk := arena.get_node("Catwalk") as Building
	var leg := catwalk.find_piece("CatwalkLegWest")
	var push := Vector3(3.0, 0.0, 1.0)
	var fell: Array[FallingPiece] = []
	catwalk.pieces_fell.connect(func(pieces: Array[FallingPiece]) -> void: fell.append_array(pieces))
	var cubes := leg.type.cube_cells().size()
	catwalk.knock_over(leg, push)
	var body := catwalk.get_node_or_null("CatwalkLegWest") as FallingPiece
	# Whole: with every cube of the leg (before cube structures 1b, task 5:
	# not a pre-cut fragment).
	var whole := body != null and body.cubes != null and body.cubes.standing_count() == cubes
	var above := ["CatwalkDeck"]
	for side: String in ["North", "South"]:
		for i in 4:
			above.append("CatwalkRailing%s%d" % [side, i])
	var fallen := above.filter(func(piece_name: String) -> bool:
		return catwalk.find_piece(piece_name) == null and catwalk.get_node_or_null(piece_name) is FallingPiece)
	var east := catwalk.find_piece("CatwalkLegEast")
	_expect(body != null and whole and body.linear_velocity.is_equal_approx(push) and fell.has(body)
		and fallen.size() == above.size() and fell.size() == above.size() + 1 and east != null,
		"the catwalk's west leg knocked over falls whole (%s, all its %d cubes) at %s (%s), and the %d pieces that rested on it fall too (%d fell in all); the east leg stands (%s)" % [
			"yes" if whole else "no", cubes, push, body.linear_velocity if body else "no falling body", fallen.size(), fell.size(),
			"yes" if east else "no"])
	arena.free()
	await _physics_frames(2)


## Only a robot on wheels rams: the tank, on tracks, driven at its full speed
## into the south wall, does not.
func _check_only_wheels_ram() -> void:
	var arena := await _district(TANK_DESIGN)
	var tank := arena.player
	var rams := _record_rams(tank)
	var face := DistrictLevel.SIZE.y * 0.5
	var top := tank.get_top_speed() * tank.get_mobility()
	_stage(arena, Vector3(0.0, 0.05, face - GAP + tank.get_bounds().position.z), 180.0, 0.0)
	tank.velocity = Vector3(0.0, 0.0, top)
	var before := _total_health(tank)
	Input.action_press(InputActions.MOVE_FORWARD)
	var touched := false
	for i in 30:
		await physics_frame
		touched = touched or _touched(tank, arena.get_node("WallSouth"))
	Input.action_release(InputActions.MOVE_FORWARD)
	_expect(tank.get_handling() == ModuleType.Handling.TRACKS and touched and rams.is_empty()
		and is_equal_approx(_total_health(tank), before),
		"the tank, on tracks, driven into the south wall at its full speed (%.1f m/s) touches it (%s) and does not ram it: %d rams, health %.1f to %.1f" % [
			top, "yes" if touched else "no", rams.size(), before, _total_health(tank)])
	arena.free()
	await _physics_frames(2)


## Puts the player at a spot facing a heading in degrees, its car speed set
## along that heading.
func _stage(arena: Arena, at: Vector3, heading_degrees: float, speed: float) -> void:
	arena.teleport_player(at, deg_to_rad(heading_degrees))
	arena.player.car.forward_speed = speed
	arena.player.car.lateral_speed = 0.0


## Every ram the robot makes, as a dictionary of the collider, the point, the
## closing speed, the blow and the physics tick.
func _record_rams(robot: PlayerRobot) -> Array[Dictionary]:
	var rams: Array[Dictionary] = []
	robot.rammed.connect(func(collider: Object, at: Vector3, normal: Vector3, velocity: Vector3, blow: float) -> void:
		rams.append({"collider": collider, "at": at, "closing": velocity.dot(-normal), "blow": blow,
			"tick": Engine.get_physics_frames(), "normal": normal}))
	return rams


## The first ram of a collider once it comes, within CONTACT_SECONDS, or an
## empty dictionary; only the rams from the index from on count.
func _wait_for_ram(rams: Array[Dictionary], collider: Object, from := 0) -> Dictionary:
	for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
		for entry in rams.slice(from):
			if entry["collider"] == collider:
				return entry
		await physics_frame
	return {}


## Rams a building's light prop at full speed from a spot, heading a number of
## degrees, and stops the vehicle once the prop is knocked over: the falling
## piece it became, or null.
func _knock(arena: Arena, building_name: String, piece_name: String, at: Vector3, heading_degrees: float) -> FallingPiece:
	var vehicle := arena.player
	var building := arena.get_node(building_name) as Building
	_stage(arena, at, heading_degrees, vehicle.get_top_speed() * vehicle.get_mobility())
	Input.action_press(InputActions.MOVE_FORWARD)
	var body: FallingPiece
	for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		body = building.get_node_or_null(NodePath(piece_name)) as FallingPiece
		if body:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	vehicle.car.forward_speed = 0.0
	vehicle.car.lateral_speed = 0.0
	return body


## Stands a falling fence panel through the vehicle, across its middle, and
## settles it there: its length, along its z, along the vehicle's x.
static func _settle_through(vehicle: PlayerRobot, body: FallingPiece) -> void:
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.global_transform = Transform3D(Basis(Vector3.UP, vehicle.rotation.y + PI * 0.5), vehicle.get_center_global())
	body.reset_physics_interpolation()
	body.settle()


## Turns the vehicle where it stands towards a body and drives it there, W
## held for that long: whether it touched the body, how deep it went into it
## at most while it did not pass through, and its speed at the end.
func _drive_into(arena: Arena, body: PhysicsBody3D, seconds: float) -> Dictionary:
	var vehicle := arena.player
	var aim := body.global_position - vehicle.global_position
	_stage(arena, Vector3(vehicle.global_position.x, 0.05, vehicle.global_position.z), rad_to_deg(atan2(-aim.x, -aim.z)), 0.0)
	Input.action_press(InputActions.MOVE_FORWARD)
	var touched := false
	var deepest := 0.0
	for i in int(seconds * Engine.physics_ticks_per_second):
		await physics_frame
		touched = touched or _touched(vehicle, body)
		if not _passes(vehicle, body):
			deepest = maxf(deepest, _overlap_depth(vehicle, body))
	Input.action_release(InputActions.MOVE_FORWARD)
	return {"touched": touched, "deepest": deepest, "speed": vehicle.car.forward_speed}


## Whether a body lets the robot through: a collision exception between them,
## either way.
static func _passes(robot: RobotBody, body: PhysicsBody3D) -> bool:
	return robot.get_collision_exceptions().has(body) or body.get_collision_exceptions().has(robot)


## How deep the robot is inside a body, in metres: the deepest contact of the
## body's colliders with the robot's, 0 when they do not meet.
static func _overlap_depth(robot: RobotBody, body: CollisionObject3D) -> float:
	var space := robot.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = robot.collision_layer
	var deepest := 0.0
	for child in body.get_children():
		var collider := child as CollisionShape3D
		if collider == null or collider.disabled:
			continue
		query.shape = collider.shape
		query.transform = collider.global_transform
		var points := space.collide_shape(query, 32)
		for i in range(0, points.size() - 1, 2):
			deepest = maxf(deepest, points[i].distance_to(points[i + 1]))
	return deepest


## Whether the robot's last move ran into a collider.
static func _touched(robot: RobotBody, collider: Object) -> bool:
	for i in robot.get_slide_collision_count():
		if robot.get_slide_collision(i).get_collider() == collider:
			return true
	return false


## The health each type of the robot's modules has left, by type id.
static func _health_by_type(robot: RobotBody) -> Dictionary:
	var health := {}
	for module in robot.get_modules():
		for cube in module.cubes:
			health[module.type.id] = health.get(module.type.id, 0.0) + cube.health
	return health


## The types that lost health from one count to another, with how much, as
## text, or "none".
static func _losses(before: Dictionary, after: Dictionary) -> String:
	var lost := PackedStringArray()
	for id: StringName in before:
		var left: float = after.get(id, 0.0)
		if left < before[id] - 0.01:
			lost.append("%s %.1f" % [id, before[id] - left])
	return ", ".join(lost) if not lost.is_empty() else "none"


static func _total_health(robot: RobotBody) -> float:
	var total := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			total += cube.health
	return total


static func _cube_count(robot: RobotBody) -> int:
	var count := 0
	for module in robot.get_modules():
		count += module.cubes.size()
	return count


## A new district arena with the player in a design, after a few physics frames.
func _district(path: String) -> Arena:
	Arena.player_design_path = path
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


## Moves a robot at a horizontal velocity each physics tick, in its own place
## in the tree: added last, it moves the robot after the others have moved.
class Driver extends Node:
	var robot: RobotBody
	var horizontal := Vector3.ZERO

	func _physics_process(delta: float) -> void:
		if is_instance_valid(robot):
			robot.move_with(horizontal, delta)
