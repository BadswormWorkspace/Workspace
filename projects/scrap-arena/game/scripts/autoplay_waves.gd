class_name AutoplayWaves
extends AutoplayEnemies

## A scripted session for stage 5, through the same input actions a player
## uses. The starter fights wave 1 as in the stage 4 session, aiming at the
## nearest enemy that can still fire and driving towards it while it holds
## back beyond CLOSE_IN_DISTANCE, then drives over
## the salvage to collect it, presses Enter for the workshop and mounts a
## collected module with the mouse where the ghost shows green, upgrades it if
## there is scrap enough, presses Enter for wave 2 and fights it, logging
## whether the collected module fires. Started by DevRunOptions with
## --autoplay=<folder> --autoplay-session=waves.

## Seconds it fights a wave before it gives up.
const WAVE_SECONDS := 90.0
## Beyond this distance it drives towards the enemy it fights, so one that
## holds back behind cover is still reached.
const CLOSE_IN_DISTANCE := 14.0
## Seconds it spends driving to one piece of salvage before it gives up on it.
const PIECE_SECONDS := 8.0
## Seconds it spends collecting in all.
const COLLECT_SECONDS := 45.0

## Seconds the next fight lasts at most, and whether the robot only stands
## there: no fire, no dodging, no closing in.
var wave_seconds := WAVE_SECONDS
var passive := false

## The cell where the collected module went, and whether it has fired since.
var _mounted_cell := Vector3i.ZERO
var _mounted := false


func _session() -> void:
	_log("start: %s | %s" % [arena.player.get_status_text(), _enemies_text()])
	await _ticks(30)
	if not await _fight_wave():
		_finish()
		return
	await _capture("wave-1-cleared")
	await _collect_salvage()
	await _capture("salvage-collected")
	await _use_workshop()
	if arena.phase != Arena.Phase.FIGHT:
		_log("the workshop did not end")
		_finish()
		return
	await _ticks(30)
	await _capture("wave-2-start")
	await _fight_wave()
	_finish()


## Fights the wave until it is cleared, the robot is lost or the time runs out.
## True when cleared.
func _fight_wave() -> bool:
	var wave := arena.wave
	var seen: Array[EnemyRobot] = []
	if arena._pending_enemies > 0:
		_log("wave %d starts with %d enemies waiting for a free spot" % [wave, arena._pending_enemies])
	var player := arena.player
	player.module_state_changed.connect(func(module: RobotModule, state: RobotModule.State) -> void:
		_log("player %s at %s is now %s" % [module.type.id, module.origin, _state_name(state)]))
	var mounted: RobotModule = player.find_module_at(_mounted_cell) if _mounted else null
	var mounted_fired := false
	if not passive:
		Input.action_press(InputActions.FIRE)
	var ticks := 0
	while player.alive and arena.phase == Arena.Phase.FIGHT and ticks < wave_seconds * 60.0:
		for enemy in arena.get_enemies():
			if not seen.has(enemy):
				seen.append(enemy)
				_watch_enemy(enemy)
				if ticks > 0:
					_log("a %s came in late, at %s, %.0f m away" % [enemy.enemy_type.display_name,
						_flat_text(enemy.global_position), enemy.global_position.distance_to(player.global_position)])
		var target := _target_enemy()
		if target and not passive:
			_aim_at(target.get_core_global())
		if target and not passive and target.global_position.distance_to(player.global_position) > CLOSE_IN_DISTANCE:
			Input.action_press(InputActions.MOVE_FORWARD)
		else:
			Input.action_release(InputActions.MOVE_FORWARD)
		if not passive:
			_dodge()
		if mounted and not mounted_fired and mounted.cooldown > 0.0:
			mounted_fired = true
			_log("the %s collected in wave %d fired in wave %d" % [mounted.type.id, wave - 1, wave])
		await _ticks(1)
		ticks += 1
	Input.action_release(InputActions.FIRE)
	Input.action_release(InputActions.MOVE_FORWARD)
	Input.action_release(InputActions.MOVE_LEFT)
	Input.action_release(InputActions.MOVE_RIGHT)
	var cleared := arena.phase == Arena.Phase.CLEARED
	var outcome := "cleared" if cleared else ("lost" if not player.alive else ("won" if arena.won else "not cleared"))
	_log("wave %d %s after %.0f s: %s | %s" % [wave, outcome, ticks / 60.0, player.get_status_text(), _enemies_text()])
	if mounted:
		_log("the collected %s %s in wave %d (%s)" % [mounted.type.id, "fired" if mounted_fired else "did NOT fire", wave,
			_state_name(mounted.state())])
	for id: StringName in _attacks_by_type:
		_log("%s so far: %d attacks, %d shots" % [id, _attacks_by_type[id], _shots_by_type.get(id, 0)])
	return cleared


## The nearest enemy that can still fire, as a player would pick it, or the
## nearest one once none can.
func _target_enemy() -> EnemyRobot:
	var best: EnemyRobot
	var best_distance := INF
	for enemy in arena.get_enemies():
		if enemy.get_weapons().is_empty():
			continue
		var distance := enemy.global_position.distance_to(arena.player.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best if best else _nearest_enemy()


## Drives over each piece of salvage, nearest first, aiming the camera at it
## and holding forward.
func _collect_salvage() -> void:
	_log("salvage on the floor: %d pieces | %s" % [arena.salvage.size(), arena.inventory.summary()])
	var given_up: Array[Debris] = []
	var ticks := 0
	while ticks < COLLECT_SECONDS * 60.0:
		var piece := _nearest_salvage(given_up)
		if piece == null:
			break
		var piece_ticks := 0
		Input.action_press(InputActions.MOVE_FORWARD)
		while is_instance_valid(piece) and arena.salvage.has(piece) and piece_ticks < PIECE_SECONDS * 60.0:
			_aim_at(piece.center_global())
			await _ticks(1)
			piece_ticks += 1
		Input.action_release(InputActions.MOVE_FORWARD)
		ticks += piece_ticks
		if is_instance_valid(piece) and arena.salvage.has(piece):
			given_up.append(piece)
			_log("could not reach a piece at %s" % _flat_text(piece.center_global()))
	_log("collected in %.0f s: %s, %d pieces left" % [ticks / 60.0, arena.inventory.summary(), arena.salvage.size()])


func _nearest_salvage(skip: Array[Debris]) -> Debris:
	var best: Debris
	var best_distance := INF
	for piece in arena.salvage:
		if is_instance_valid(piece) and not skip.has(piece):
			var distance := piece.center_global().distance_to(arena.player.global_position)
			if distance < best_distance:
				best = piece
				best_distance = distance
	return best


## Chooses the first block each time the game asks which one to unlock.
func _pick_unlocks() -> void:
	if arena.unlock_pick:
		await _capture("unlock-pick")
	while arena.unlock_pick:
		_log("asked which to unlock: %s" % ", ".join(arena.unlock_pick.choices))
		_press_action(InputActions.CHOOSE_DESIGN[0])
		await _ticks(5)


## Presses Enter for the workshop, mounts a collected module where the ghost
## shows green, upgrades it if it can, and presses Enter for the next wave.
func _use_workshop() -> void:
	_press_action(InputActions.CONTINUE)
	await _ticks(20)
	if arena.workshop == null and not arena.salvage.is_empty():
		_log("Enter asks again: %d pieces are still on the floor" % arena.salvage.size())
		_press_action(InputActions.CONTINUE)
		await _ticks(20)
	var workshop := arena.workshop
	if workshop == null:
		_log("Enter did not open the workshop")
		return
	await _pick_unlocks()
	_log("workshop: %d modules on the robot | %s" % [workshop.design.modules.size(), arena.inventory.summary()])
	if not workshop.select(&"cannon") and not workshop.select(&"heavy_cannon"):
		workshop.choose(0)
	var entry := workshop.selected_entry()
	if entry.is_empty():
		_log("nothing to mount")
	else:
		await _show_refused(workshop)
		var face := await _find_visible_face(workshop, true)
		if face.is_empty():
			_log("no visible face fits a %s" % entry["type"])
		else:
			_move_mouse(face["screen"])
			await _ticks(20)
			await _capture("workshop-ghost")
			_click(face["screen"], MOUSE_BUTTON_LEFT)
			await _ticks(10)
			_log("left click: %s" % workshop.last_message)
			_mounted_cell = face["cell"]
			_mounted = workshop.preview.find_module_at(_mounted_cell) != null
			if _mounted and arena.inventory.scrap >= DesignRules.upgrade_cost(1):
				_move_mouse(_screen_of(workshop, _mounted_cell, Vector3i(0, 1, 0)))
				await _ticks(5)
				_press_action(InputActions.UPGRADE)
				await _ticks(5)
				_log("U: %s" % workshop.last_message)
			# Off the robot, so no ghost hides what was mounted.
			_move_mouse(Vector2(arena.get_viewport().get_visible_rect().size.x - 40.0, 40.0))
			await _ticks(5)
			await _capture("workshop-mounted")
	_press_action(InputActions.CONTINUE)
	await _ticks(5)
	_log("Enter: wave %d, %s" % [arena.wave, arena.player.get_status_text() if arena.player else "no robot"])


## Points the mouse where the selected module does not fit, for a capture of
## the red ghost.
func _show_refused(workshop: Workshop) -> void:
	var face := await _find_visible_face(workshop, false)
	if face.is_empty():
		return
	_move_mouse(face["screen"])
	await _ticks(20)
	_log("pointing where it does not fit: %s" % workshop.candidate_reason)
	await _capture("workshop-refused")


## A face of the robot the camera sees, where the selected module fits (or,
## with fits false, does not fit), with its screen position and the cell the
## module would start at. Upward faces first.
func _find_visible_face(workshop: Workshop, fits: bool) -> Dictionary:
	var normals: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	for normal in normals:
		for entry: Dictionary in workshop.design.modules:
			var module := RobotModule.new(ModuleCatalog.get_type(entry["type"]), entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING))
			for cell in module.footprint:
				if module.footprint.has(cell + normal):
					continue
				var screen := _screen_of(workshop, cell, normal)
				workshop.hover_screen(screen)
				if workshop.candidate.is_empty() or workshop.hovered < 0:
					continue
				var on_face: bool = workshop.candidate["cell"] == DesignRules.origin_against(
					ModuleCatalog.get_type(workshop.candidate["type"]), workshop.candidate["facing"], cell + normal, normal)
				if on_face and (workshop.candidate_reason == DesignRules.OK) == fits:
					return {"screen": screen, "cell": workshop.candidate["cell"]}
				await _ticks(0)
	return {}


static func _screen_of(workshop: Workshop, cell: Vector3i, normal: Vector3i) -> Vector2:
	var local := RobotModule.cell_center(cell) + Vector3(normal) * (RobotModule.CELL_SIZE * 0.5)
	return workshop.camera.unproject_position(workshop.preview.transform * local)


func _move_mouse(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	arena.get_viewport().push_input(motion, true)


func _click(at: Vector2, button: MouseButton) -> void:
	var press := InputEventMouseButton.new()
	press.position = at
	press.button_index = button
	press.pressed = true
	arena.get_viewport().push_input(press, true)


func _press_action(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	arena.get_viewport().push_input(press, true)


func _finish() -> void:
	_log("autoplay finished")
	get_tree().quit(0)
