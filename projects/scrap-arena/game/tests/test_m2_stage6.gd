extends SceneTree

## M2 stage 6 checks: ramming, computed (see RamRule). At speed, the vehicle
## damages a robot or a building piece it drives into, and its own cubes where
## it touched take a share of the blow, a smaller one where they are its ram's;
## it knocks a light prop (a fence panel, a light pole, a barrier) over whole
## and drives on through it; below RamRule.MIN_RAM_SPEED nothing happens. Each
## thing struck is rammed once per RamRule.COOLDOWN. Only a robot on wheels
## rams. The checks stage the vehicle by teleport and set its speed, and none
## of them depends on how a collapse falls: they look at what was struck, what
## started to fall and the speeds, not where the pieces land. Run headless from
## the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage6.gd
## Prints one line per check and exits with code 0 only when all pass.

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const TANK_DESIGN := "res://data/robots/tank.tres"
const STARTER_DESIGN := "res://tests/fixtures/prototypes/robots/player_starter.tres"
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
	await _check_the_ram_takes_less()
	await _check_light_props()
	await _check_heavy_pieces()
	await _check_knock_over()
	await _check_only_wheels_ram()
	Arena.player_design_path = STARTER_DESIGN

	print("m2 stage 6: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


## The rule: no blow below MIN_RAM_SPEED, a blow that grows with the speed and
## the mass from there, a ram's share below the rest's, and the kit's light
## props marked light.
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
	arena.free()
	await _physics_frames(2)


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
		for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
			await physics_frame
			body = building.get_node_or_null(NodePath(String(prop[1]))) as FallingPiece
			if body:
				break
		var slowest := INF
		for i in int(KEEP_SECONDS * Engine.physics_ticks_per_second):
			slowest = minf(slowest, vehicle.car.forward_speed)
			await physics_frame
		Input.action_release(InputActions.MOVE_FORWARD)
		var away := Vector3.FORWARD.rotated(Vector3.UP, heading)
		var went := (body.global_position - standing).dot(away) if body else 0.0
		var still := others.all(func(other: BuildingPiece) -> bool: return building.get_pieces().has(other))
		_expect(body != null and not body.is_fragment and building.find_piece(prop[1]) == null and still and went > 0.0
			and slowest > top * 0.5,
			"rammed at full speed (%.1f m/s), the %s becomes a falling piece, whole (%s), and goes the way the vehicle drove (%.1f m in %.1f s) while the rest of its building stands (%s); the vehicle keeps at least %.1f m/s of its speed meanwhile" % [
				top, what, "yes" if body and not body.is_fragment else "no", went, KEEP_SECONDS,
				"yes" if still else "no", slowest])
		await _physics_frames(2)
	arena.free()
	await _physics_frames(2)


## Heavy pieces: a brick wall of the workshop driven into at full speed, W
## held, takes the blow and stands, and stops the vehicle.
func _check_heavy_pieces() -> void:
	var arena := await _district(VEHICLE_DESIGN)
	var vehicle := arena.player
	var rams := _record_rams(vehicle)
	var building := arena.get_node(WALL[0]) as Building
	var wall := building.find_piece(WALL[1])
	var before := wall.health
	var top := vehicle.get_top_speed() * vehicle.get_mobility()
	_stage(arena, WALL[2], WALL[3], top)
	Input.action_press(InputActions.MOVE_FORWARD)
	var ram := await _wait_for_ram(rams, wall)
	await _physics_frames(int(0.5 * Engine.physics_ticks_per_second))
	var speed := vehicle.car.forward_speed
	Input.action_release(InputActions.MOVE_FORWARD)
	var standing := building.find_piece(WALL[1]) == wall and building.get_node_or_null(NodePath(String(WALL[1]))) == wall
	var times := rams.filter(func(entry: Dictionary) -> bool: return entry["collider"] == wall).size()
	_expect(not ram.is_empty() and wall.health < before and wall.health > 0.0 and standing and absf(speed) < 1.0 and times == 1,
		"rammed at full speed (%.1f m/s), a brick wall takes the blow, once (%d), its health %.1f to %.1f, and stands, not knocked over (%s); the vehicle, W held, is stopped (%.2f m/s)" % [
			top, times, before, wall.health, "yes" if standing else "no", speed])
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
	catwalk.knock_over(leg, push)
	var body := catwalk.get_node_or_null("CatwalkLegWest") as FallingPiece
	var above := ["CatwalkDeck"]
	for side: String in ["North", "South"]:
		for i in 4:
			above.append("CatwalkRailing%s%d" % [side, i])
	var fallen := above.filter(func(piece_name: String) -> bool:
		return catwalk.find_piece(piece_name) == null and catwalk.get_node_or_null(piece_name) is FallingPiece)
	var east := catwalk.find_piece("CatwalkLegEast")
	_expect(body != null and not body.is_fragment and body.linear_velocity.is_equal_approx(push) and fell.has(body)
		and fallen.size() == above.size() and fell.size() == above.size() + 1 and east != null,
		"the catwalk's west leg knocked over falls whole at %s (%s), and the %d pieces that rested on it fall too (%d fell in all); the east leg stands (%s)" % [
			push, body.linear_velocity if body else "no falling body", fallen.size(), fell.size(), "yes" if east else "no"])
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
## empty dictionary.
func _wait_for_ram(rams: Array[Dictionary], collider: Object) -> Dictionary:
	for i in int(CONTACT_SECONDS * Engine.physics_ticks_per_second):
		for entry in rams:
			if entry["collider"] == collider:
				return entry
		await physics_frame
	return {}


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
