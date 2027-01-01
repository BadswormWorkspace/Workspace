extends SceneTree
## Scripted runs of the three encounter yards (issue #218), one per way to win
## and one that drives up and shoots head-on. It presses the game's own actions
## and aims by turning the camera, as the play test's bot of #142 does, and
## changes no game code. It does not dodge. Run from the game folder:
##   godot --headless --fixed-fps 60 --path . -s <this file> -- yard=overpass way=drop seed=1
## Args: yard=overpass|square|depot way=<a key of WAYS[yard]> seed=<n>
##       limit=<seconds> log=1 (a line every 2 s)
##       without=<corrections, comma separated, or all>: takes a correction of
##       the scripted player out, to see what it moved. window (stay at the
##       window), road (the depot's shorter road to the stack), wreck (a wreck
##       hides the enemy), giveup (leave a station not reached), alley (step back
##       while the tank warns).
## The seed moves the player's start 1 m: nothing else in a yard is random.
## The last line is RUN ... result=win|loss|timeout.

## Steps: ["drive", place], ["approach", metres], ["wait", place, radius,
## seconds], ["cut", building, support, what rests on it], ["open", building,
## piece, from, to, lowest height], ["thread", from, to] (drive along that
## line, through a gap), ["cannon", hidden place, open place (both optional)],
## ["circle"], ["peek", hidden place, open place]. A peek hides while an enemy
## warns. After its steps a run shoots the nearest enemy's
## core, moving to one of its stations while it has no line.
const WAYS := {
	"overpass": {
		"headon": {"steps": [["approach", 20.0]], "stations": [Vector3(0, 0, 16), Vector3(4, 0, 22), Vector3(-4, 0, 22)]},
		"drop": {"steps": [["drive", Vector3(0, 0, 26)], ["wait", Vector3(0, 0, 0), 5.0, 30.0],
			["cut", "Overpass", "PillarSW", "Deck"], ["cut", "Overpass", "PillarSE", "Deck"]], "stations": [Vector3(0, 0, 20), Vector3(0, 0, 26)]},
		"flank": {"steps": [["drive", Vector3(-13, 0, 27)], ["drive", Vector3(-14, 0, 18)], ["drive", Vector3(-14, 0, -14)],
			["drive", Vector3(-8, 0, -19)]], "stations": [Vector3(-6, 0, -18), Vector3(0, 0, -18)]},
		"duel": {"steps": [["drive", Vector3(-2, 0, 14)], ["cannon"]], "stations": [Vector3(3, 0, 14), Vector3(-3, 0, 14)]},
	},
	"square": {
		# Out to the alley's mouth to shoot, back while the tank warns, as designed.
		"headon": {"steps": [["drive", Vector3(9, 0, 25)], ["drive", Vector3(6, 0, 18)], ["drive", Vector3(0, 0, 16)], ["peek", Vector3(4, 0, 19), Vector3(0, 0, 14.5)]], "stations": [Vector3(0, 0, 15), Vector3(0, 0, 8)]},
		# No stations: once at the window it stays. Between the two middles there is
		# the sill, so the test below would always call it blind and drive it off.
		"window": {"steps": [["drive", Vector3(-14, 0, 24)], ["drive", Vector3(-14, 0, 2)], ["drive", Vector3(-14, 0, -12)]],
			"stations": []},
		"hole": {"steps": [["drive", Vector3(-14, 0, 24)], ["drive", Vector3(-14, 0, 2)], ["drive", Vector3(-17, 0, -8)],
			["open", "WestHouse", "WallRight1", Vector3(-9.5, 0, -8), Vector3(-9.5, 0, -8), 1.0]],
			"stations": [Vector3(-14, 0, -8), Vector3(-14, 0, -12)]},
		"breach": {"steps": [["drive", Vector3(18, 0, 24)], ["drive", Vector3(25, 0, -4)], ["drive", Vector3(21, 0, -12.5)],
			["open", "EastRun", "Panel0", Vector3(14, 0, -12.5), Vector3(6, 0, -12.5)], ["drive", Vector3(20, 0, -12.5)], ["thread", Vector3(20, 0, -12.5), Vector3(5, 0, -12.5)], ["circle"]], "stations": [Vector3(5, 0, -12.5)]},
	},
	"depot": {
		"headon": {"steps": [["approach", 20.0]], "stations": [Vector3(0, 0, 8), Vector3(9, 0, 0), Vector3(-9, 0, 0)]},
		"tower": {"steps": [["drive", Vector3(-6, 0, 22)], ["drive", Vector3(-12, 0, 16)], ["wait", Vector3(2, 0, 0), 6.0, 30.0],
			["drive", Vector3(-3, 0, 17)], ["cut", "Tower", "Leg0", "Tank"], ["cut", "Tower", "Leg2", "Tank"]],
			"stations": [Vector3(0, 0, 16), Vector3(10, 0, 16), Vector3(-10, 0, 16)]},
		"cover": {"steps": [["drive", Vector3(-6, 0, 21)], ["drive", Vector3(-11, 0, 15)], ["peek", Vector3(-12, 0, 16), Vector3(-2, 0, 15)]],
			"stations": [Vector3(0, 0, 15)]},
		"disarm": {"steps": [["drive", Vector3(-6, 0, 21)], ["drive", Vector3(-11, 0, 15)], ["cannon", Vector3(-12, 0, 16), Vector3(-2, 0, 15)]],
			"stations": [Vector3(0, 0, 15), Vector3(-10, 0, 15)]},
	},
}
## How near a place counts as there, in metres: the last place of a drive, and
## one on the way to another.
const ARRIVED := 2.5
const PASSED := 4.0
## The turning radius at a crawl: a place inside it is backed away from first.
const TURN_RADIUS := 5.5
## A step that has not ended after this long is given up and noted.
const STEP_SECONDS := 30.0
const CORRECTIONS: Array[String] = ["window", "road", "wreck", "giveup", "alley"]

var opt := {"yard": "overpass", "way": "headon", "seed": "1", "limit": "240", "log": "0", "without": ""}
var arena: Arena
var way: Dictionary
var t := 0.0
var step := 0
var step_started := 0.0
var done_at := PackedStringArray()
var notes := PackedStringArray()
var health_at_start := 0.0
var station := 0
var blind := 0.0
var reversing := 0.0
var stuck := 0.0
var last_pos := Vector3.ZERO
var wants_to_move := false
var ticks := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	seed(int(opt.seed))
	way = WAYS[opt.yard][opt.way].duplicate(true)
	_take_out()
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	arena = load("res://scenes/yards/%s.tscn" % opt.yard).instantiate()
	root.add_child(arena)
	current_scene = arena


func _without(correction: String) -> bool:
	var taken: PackedStringArray = opt.without.split(",", false)
	return correction in taken or "all" in taken


## The routes as they were before the corrections taken out.
func _take_out() -> void:
	for correction: String in opt.without.split(",", false):
		assert(correction == "all" or correction in CORRECTIONS, "no such correction: %s" % correction)
	if _without("window") and opt.yard == "square" and opt.way == "window":
		way["steps"][-1] = ["drive", Vector3(-14, 0, -9)]
		way["stations"] = [Vector3(-14, 0, -12), Vector3(-14, 0, -8)]
	if _without("road") and opt.yard == "depot" and opt.way in ["cover", "disarm"]:
		way["steps"][0] = ["drive", Vector3(-20, 0, 22)]
		way["steps"][1] = ["drive", Vector3(-12, 0, 16)]
	if _without("alley") and opt.yard == "square" and opt.way == "headon":
		way["steps"].pop_back()


func _physics_process(delta: float) -> bool:
	ticks += 1
	if ticks < 5:
		return false
	var player := arena.player
	if ticks == 5:
		arena.teleport_player(arena.layout.player_spawn + Vector3((int(opt.seed) - 2) * 1.0, 0.0, 0.0), 0.0)
		health_at_start = _health(player)
		last_pos = player.global_position
		return false
	arena.camera_rig.force_aim = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	t += delta
	if arena.phase == Arena.Phase.CLEARED:
		return _end("win")
	if arena.lost or player == null or not player.alive:
		return _end("loss")
	if t > float(opt.limit):
		return _end("timeout")
	var target := _nearest(player)
	wants_to_move = false
	var keys := {"move_forward": false, "move_back": false, "move_left": false, "move_right": false, "fire": false}
	if target:
		_act(player, target, keys, delta)
	_unstick(player, keys, delta)
	for action: String in keys:
		if keys[action]:
			Input.action_press(action)
		else:
			Input.action_release(action)
	if opt.log == "1" and ticks % 120 == 0:
		print("LOG %5.1f step=%d player=%s core=%.0f theirs=%.0f %s" % [t, step, player.global_position.snappedf(0.1), player.core_health(),
			arena.get_enemies().reduce(func(sum: float, e: EnemyRobot) -> float: return sum + _health(e), 0.0),
			arena.get_enemies().map(func(e: EnemyRobot) -> String:
				return "enemy %s core=%.0f w=%d" % [e.global_position.snappedf(0.1), e.core_health(), e.get_weapons().size()])])
	return false


func _act(player: PlayerRobot, target: EnemyRobot, keys: Dictionary, delta: float) -> void:
	var steps: Array = way["steps"]
	if step >= steps.size():
		_shoot_core(player, target, keys, delta)
		return
	var what: Array = steps[step]
	var ended := false
	match what[0]:
		"drive":
			var on_the_way: bool = step + 1 < steps.size() and steps[step + 1][0] == "drive"
			ended = _drive(player, what[1], keys, PASSED if on_the_way else ARRIVED)
		"approach":
			ended = _flat(player.global_position, target.global_position) <= what[1]
			if not ended:
				_drive(player, target.global_position, keys)
			_aim_and_fire(target.get_core_global(), keys, delta)
		"wait":
			_aim(target.get_center_global(), delta)
			ended = _flat(target.global_position, what[1]) <= what[2]
			if not ended and t - step_started > what[3]:
				ended = true
				notes.append("nobody-came")
		"cut":
			# A cut pillar leaves a stump with its name: done once the load is off it.
			var building := arena.get_node(what[1]) as Building
			var support := building.find_piece(what[2])
			var load_piece := building.find_piece(what[3])
			ended = support == null or load_piece == null or not building.rests_on(load_piece).has(what[2])
			if not ended:
				_aim_and_fire(support.global_position, keys, delta)
		"open":
			# A hole the vehicle fits through. Cut at its foot, a panel drops and
			# stands on as a body the vehicle cannot push: that is shot away too,
			# lowest cube first, until none is left in the way.
			var building := arena.get_node(what[1]) as Building
			var point: Variant = _in_the_way(building, what[2], what[3].z, what[5] if what.size() > 5 else 0.0)
			ended = point == null
			if not ended:
				_aim_and_fire(point, keys, delta)
		"thread":
			# Steering at a point a little ahead on the line, to stay on it.
			var line: Vector3 = what[2] - what[1]
			var along := clampf((player.global_position - what[1]).dot(line) / line.length_squared(), 0.0, 1.0)
			ended = along >= 0.95
			if not ended:
				_drive(player, what[1] + line * minf(along + 4.0 / line.length(), 1.0), keys)
			_aim_and_fire(target.get_core_global(), keys, delta)
		"cannon":
			ended = target.get_weapons().is_empty()
			if not ended:
				if what.size() > 1:
					_drive(player, what[1] if _warned() else what[2], keys)
					step_started = t
				_aim_and_fire(_weapon_point(target), keys, delta)
		"circle":
			# Only once inside the square: outside it is a fight like any other.
			if not (absf(player.global_position.x) < 9.0 and player.global_position.z < -1.0 and player.global_position.z > -19.0):
				_shoot_core(player, target, keys, delta)
				return
			wants_to_move = true
			keys["move_forward"] = true
			keys["move_left"] = true
			_aim_and_fire(target.get_core_global(), keys, delta)
		"peek":
			# Out to shoot, back behind the containers while an enemy warns.
			_drive(player, what[1] if _warned() else what[2], keys)
			_aim_and_fire(target.get_core_global(), keys, delta)
			step_started = t
	if not ended and what[0] != "circle" and t - step_started > (60.0 if what[0] == "open" else STEP_SECONDS):
		ended = true
		notes.append("gave-up-%s" % what[0])
	if ended:
		done_at.append("%s:%.1f:lost%.0f" % [what[0], t, health_at_start - _health(player)])
		step += 1
		step_started = t


func _warned() -> bool:
	return arena.get_enemies().any(func(e: EnemyRobot) -> bool: return e.is_telegraphing())


## Shoots the core; while nothing can be seen for 2 s, or the enemy is far,
## moves to the next station or towards it.
func _shoot_core(player: PlayerRobot, target: EnemyRobot, keys: Dictionary, delta: float) -> void:
	_aim_and_fire(target.get_core_global(), keys, delta)
	# A wreck between the two stops the shots as a wall does.
	var hides := Layers.WORLD if _without("wreck") else Layers.WORLD | Layers.PROPS
	var query := PhysicsRayQueryParameters3D.create(player.get_center_global(), target.get_center_global(), hides)
	var seen := player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	blind = 0.0 if seen else blind + delta
	var stations: Array = way["stations"]
	if stations.is_empty():
		return
	if blind > 8.0 and not _without("giveup"):
		# A station not reached in 6 s is behind something: try the next.
		station += 1
		blind = 2.01
	if blind > 2.0:
		if _drive(player, stations[station % stations.size()], keys):
			station += 1
			if _flat(player.global_position, target.global_position) > 26.0:
				_drive(player, target.global_position, keys)
	elif _flat(player.global_position, target.global_position) > 30.0:
		_drive(player, target.global_position, keys)


## Drives the car to a place; true once there and nearly still.
func _drive(player: PlayerRobot, to: Vector3, keys: Dictionary, near: float = ARRIVED) -> bool:
	var local := player.global_transform.affine_inverse() * Vector3(to.x, player.global_position.y, to.z)
	var distance := Vector2(local.x, local.z).length()
	if distance <= near:
		if near > ARRIVED:
			return true
		if player.car.forward_speed > 1.0:
			keys["move_back"] = true
		elif player.car.forward_speed < -1.0:
			keys["move_forward"] = true
		return absf(player.car.forward_speed) <= 1.0
	wants_to_move = true
	var off := atan2(local.x, -local.z)
	var inside := Vector2(absf(local.x) - TURN_RADIUS, local.z).length() < TURN_RADIUS - near
	var back := (absf(off) > deg_to_rad(110.0) and distance < 14.0) or inside
	# Braking before a near place, so it does not sail past.
	if distance < 8.0 and player.car.forward_speed > 6.0:
		keys["move_back"] = true
	else:
		keys["move_back" if back else "move_forward"] = true
	if absf(off) > 0.08:
		var right := off > 0.0
		if back:
			right = not right
		keys["move_right" if right else "move_left"] = true
	return false


## The lowest standing cube, of a panel or of what fell of it, within the lane
## along x at a z that the vehicle needs; null when the lane is clear.
func _in_the_way(building: Building, panel_name: String, lane_z: float, lowest: float) -> Variant:
	var bodies: Array[Node3D] = []
	var panel := building.find_piece(panel_name)
	if panel:
		bodies.append(panel)
	for child in building.get_children():
		if child is FallingPiece and child.cubes and child.name.begins_with(panel_name):
			bodies.append(child)
	var found: Variant = null
	var best := INF
	for body in bodies:
		var cubes: PieceView = body.cubes
		for cell in cubes.standing_cells():
			var at := body.global_transform * PieceType.cell_center(cell, cubes.type.size)
			var key := at.y * 10.0 + absf(at.z - lane_z)
			if absf(at.z - lane_z) <= 1.6 and at.y >= lowest and at.y <= 3.6 and key < best:
				best = key
				found = at
	return found


## Backs out, steering the other way, when it has pushed at something for a second.
func _unstick(player: PlayerRobot, keys: Dictionary, delta: float) -> void:
	if wants_to_move and reversing <= 0.0:
		stuck = stuck + delta if player.global_position.distance_to(last_pos) < 1.0 * delta else 0.0
		if stuck > 1.0:
			reversing = 1.3
			stuck = 0.0
	last_pos = player.global_position
	if reversing > 0.0:
		reversing -= delta
		var forward: bool = keys["move_back"]
		var left: bool = keys["move_left"]
		keys["move_forward"] = forward
		keys["move_back"] = not forward
		keys["move_left"] = not left
		keys["move_right"] = left


func _aim_and_fire(point: Vector3, keys: Dictionary, delta: float) -> void:
	_aim(point, delta)
	keys["fire"] = true


func _aim(point: Vector3, delta: float) -> void:
	var rig := arena.camera_rig
	var camera := rig.camera
	if camera.is_position_behind(point):
		rig.turn_by(Vector2(3.0 * delta / rig.mouse_sensitivity, 0))
		return
	var size := root.get_visible_rect().size
	var off: Vector2 = camera.unproject_position(point) - size * 0.5
	var focal := size.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	var angle := Vector2(atan(off.x / focal), atan(off.y / focal)).limit_length(4.0 * delta)
	rig.turn_by(angle / rig.mouse_sensitivity)


## The middle of a standing cube of the enemy's first weapon.
func _weapon_point(target: EnemyRobot) -> Vector3:
	var weapon := target.get_weapons()[0]
	var sum := Vector3.ZERO
	var count := 0
	for cube in weapon.cubes:
		if cube.health > 0.0:
			sum += (Vector3(cube.cell) + Vector3.ONE * 0.5) * RobotModule.CELL_SIZE
			count += 1
	return target.global_transform * (weapon.pose() * (sum / maxi(count, 1)))


func _nearest(player: PlayerRobot) -> EnemyRobot:
	var found: EnemyRobot
	var best := INF
	for enemy in arena.get_enemies():
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance < best:
			best = distance
			found = enemy
	return found


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _health(robot: Variant) -> float:
	if not is_instance_valid(robot) or not robot.alive:
		return 0.0
	var sum := 0.0
	for module: RobotModule in robot.get_modules():
		for cube in module.cubes:
			sum += cube.health
	return sum


func _end(result: String) -> bool:
	var player := arena.player
	print("RUN yard=%s way=%s seed=%s result=%s t=%.1f core=%.0f lost=%.0f enemies=%d steps=%s notes=%s" % [
		opt.yard, opt.way, opt.seed, result, t, player.core_health() if player else 0.0, health_at_start - _health(player),
		arena.get_enemies().size(), ",".join(done_at) if not done_at.is_empty() else "-",
		",".join(notes) if not notes.is_empty() else "-"])
	return true
