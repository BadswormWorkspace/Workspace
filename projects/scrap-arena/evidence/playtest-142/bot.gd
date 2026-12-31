extends SceneTree
## Play-test bot (outside the repository). Loads the real district scene and
## presses the game's own actions; aims by turning the camera like a mouse.
## Args after "--": policy=idle|stand|circle|dodge design=vehicle|tank
## aim=center|core seed=<n> shots=<dir> limit=<seconds>

var opt := {"policy": "stand", "design": "vehicle", "aim": "center", "seed": "1", "shots": "", "limit": "300"}
var arena: Node
var t := 0.0
var frame := 0
var last := {}
var cleared_at := -1.0
var sent_enter := 0.0
var wave_start := 0.0
var shot_i := 0
var rng := RandomNumberGenerator.new()
var hits := {}
var wired := false
var next_offset := 0.0
var offset := Vector3.ZERO
var last_health := -1.0
var stuck_time := 0.0
var last_pos := Vector3.ZERO
var reversing := 0.0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	rng.seed = int(opt.seed)
	seed(int(opt.seed))
	var arena_script: GDScript = load("res://scripts/arena.gd")
	arena_script.player_design_path = "res://data/robots/%s.tres" % opt.design
	var scene: Node = load("res://scenes/district.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene

func _health() -> float:
	var sum := 0.0
	for e in arena.get_enemies():
		for m in e.get_modules():
			for c in m.cubes:
				sum += c.health
	return sum

func _log(msg: String) -> void:
	print("PROBE %6.1f %s" % [t, msg])

func _press(action: StringName, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _tap(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var u := InputEventAction.new()
	u.action = action
	u.pressed = false
	Input.parse_input_event(u)

func _physics_process(delta: float) -> bool:
	arena = current_scene
	if arena == null or arena.get("player") == null and arena.get("workshop") == null:
		return false
	t += delta
	if not wired and arena.get_enemies().size() > 0:
		wired = true
		last_health = _health()
		arena.projectiles.hit.connect(func(c, at, _n, _v):
			var k := "?"
			if c is EnemyRobot:
				var now := _health()
				k = "enemy_damaged" if now < last_health - 0.01 else "enemy_NO_DAMAGE"
				last_health = now
			elif c: k = str(c.get_class()) + ":" + str(c.name).left(24)
			hits[k] = hits.get(k, 0) + 1)
	frame += 1
	var rig = arena.camera_rig
	rig.force_aim = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player = arena.player
	_report(player)
	if opt.shots != "" and frame % 90 == 1:
		_shot("t%03d" % shot_i)
		shot_i += 1
	if arena.is_over():
		_log("END won=%s waves_cleared=%d kills=%d modules=%d arena_s=%.1f" % [arena.won, arena.waves_cleared, arena.enemies_destroyed, arena.modules_collected, arena.run_seconds])
		if opt.shots != "":
			_shot("end")
		return true
	if t > float(opt.limit):
		_log("TIMEOUT waves_cleared=%d kills=%d" % [arena.waves_cleared, arena.enemies_destroyed])
		return true
	# Cleared wave: wait 3 s, open the workshop, wait 2 s, start the next wave.
	if arena.phase == 1 or arena.phase == 2:
		Input.action_release("fire")
		if cleared_at < 0.0:
			cleared_at = t
			sent_enter = t
			_log("CLEARED after %.1f s of fight" % (t - wave_start))
			var loot := []
			for d in arena.salvage:
				if is_instance_valid(d):
					for m in d.module_types:
						loot.append(String(m.id))
			_log("LOOT on floor %d pieces, modules %s, held scrap=%d" % [arena.salvage.size(), loot, arena.inventory.scrap])
		if arena.phase == 1 and player and t - cleared_at < 40.0:
			var goal = null
			var near := INF
			for d in arena.salvage:
				if is_instance_valid(d):
					var p: Vector3 = d.nearest_cube_global(player.global_position)
					var dist := p.distance_to(player.global_position)
					if dist < near:
						near = dist
						goal = p
			if goal != null:
				var local: Vector3 = player.to_local(goal)
				var back := local.z > 3.0 and near < 8.0
				_press(&"move_forward", not back)
				_press(&"move_back", back)
				_press(&"move_left", local.x < -1.0 and not back)
				_press(&"move_right", local.x > 1.0 and not back)
				sent_enter = t
				return false
		if t - sent_enter > 3.0:
			sent_enter = t
			for a in ["move_forward", "move_back", "move_left", "move_right"]:
				Input.action_release(a)
			_log("ENTER in phase %d, inventory modules=%d scrap=%d" % [arena.phase, arena.inventory.module_count(), arena.inventory.scrap])
			if opt.shots != "":
				_shot("workshop%d" % arena.phase)
			_tap(&"continue")
		return false
	if cleared_at >= 0.0:
		cleared_at = -1.0
		wave_start = t
	if player == null or not player.alive:
		return false
	var target = null
	var best := INF
	for e in arena.get_enemies():
		var d: float = e.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			target = e
	var idle: bool = opt.policy == "idle"
	if target and not idle:
		var point: Vector3 = target.get_core_global() if opt.aim == "core" else target.get_center_global()
		if opt.aim == "sweep":
			if t >= next_offset:
				next_offset = t + 1.0
				var b: AABB = target.get_bounds()
				offset = Vector3(rng.randf_range(-0.4, 0.4) * b.size.x, rng.randf_range(-0.35, 0.35) * b.size.y, rng.randf_range(-0.4, 0.4) * b.size.z)
			point += target.global_basis * offset
		_aim(rig, point, delta)
	_press(&"fire", target != null and not idle)
	_move(player, arena.get_enemies(), delta)
	return false

func _aim(rig, point: Vector3, delta: float) -> void:
	var cam: Camera3D = rig.camera
	if cam.is_position_behind(point):
		rig.turn_by(Vector2(3.0 * delta / rig.mouse_sensitivity, 0))
		return
	var size := root.get_visible_rect().size
	var off: Vector2 = cam.unproject_position(point) - size * 0.5
	var focal := size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var ang := Vector2(atan(off.x / focal), atan(off.y / focal))
	var cap := 4.0 * delta
	ang = ang.limit_length(cap)
	rig.turn_by(ang / rig.mouse_sensitivity)

func _move(player, enemies: Array, delta: float) -> void:
	var fwd := false
	var back := false
	var left := false
	var right := false
	match opt.policy:
		"circle":
			fwd = true
			left = true
		"dodge":
			for e in enemies:
				if e.is_telegraphing():
					fwd = true
					right = true
	if fwd:
		if player.global_position.distance_to(last_pos) < 2.0 * delta:
			stuck_time += delta
		else:
			stuck_time = 0.0
		if stuck_time > 1.0:
			reversing = 1.2
			stuck_time = 0.0
	last_pos = player.global_position
	if reversing > 0.0:
		reversing -= delta
		fwd = false
		back = true
	_press(&"move_forward", fwd)
	_press(&"move_back", back)
	_press(&"move_left", left)
	_press(&"move_right", right)

func _report(player) -> void:
	var now := {}
	if player:
		now["core"] = snappedf(player.core_health(), 1.0)
		now["weapons"] = player.get_weapons().size()
		now["mob"] = snappedf(player.get_mobility(), 0.01)
		now["mods"] = player.get_modules().size()
	now["enemies"] = arena.get_enemies().size()
	var hp := []
	for e in arena.get_enemies():
		hp.append("%s core=%d w=%d d=%.0f" % [e.enemy_type.id, e.core_health(), e.get_weapons().size(), e.global_position.distance_to(player.global_position) if player else 0.0])
	now["wave"] = arena.wave
	if str(now) != str(last) or frame % 600 == 1:
		last = now
		_log("%s %s" % [now, hp])
		if frame % 600 == 1:
			var lines := []
			for e in arena.get_enemies():
				lines.append("clear=%s telegraphing=%s attacks=%d pos=(%.0f,%.0f)" % [e._clear_line(), e.is_telegraphing(), e.attacks_made, e.global_position.x, e.global_position.z])
			_log("health=%.0f " % _health() + "ENEMIES %s | player=%s | my hits so far %s shots=%d" % [lines, player.global_position.snapped(Vector3.ONE) if player else null, hits, player.shots_fired if player else -1])

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("%s/%s.png" % [opt.shots, name])
