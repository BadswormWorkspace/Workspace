class_name AutoplayRun
extends AutoplayWaves

## A scripted run for stage 6, through the input actions a player uses: each
## wave with the salvage and the workshop after it, and the final wave against
## the leader, played as the waves session plays them, until the run is won or
## lost. It captures
## the end screen once the game has stopped, presses Enter, and the restarted
## arena checks that a new run has begun. With lose set, the robot stands still
## in the final wave without firing back, so the run is lost there. Started by
## DevRunOptions with --autoplay=<folder> --autoplay-session=run or run-loss.

## Seconds it fights the final wave before it gives up.
const FINAL_WAVE_SECONDS := 180.0

var lose := false


func _session() -> void:
	_log("start: %s | %s" % [arena.player.get_status_text(), _enemies_text()])
	await _ticks(30)
	for i in Arena.run_waves.size() - 1:
		if not await _fight_wave():
			break
		await _collect_salvage()
		await _use_workshop()
		if arena.phase != Arena.Phase.FIGHT:
			_log("the workshop did not end")
			_finish()
			return
		await _ticks(30)
	if arena.is_final_wave():
		_log("final wave: %s | %s" % [arena.player.get_status_text(), _enemies_text()])
		await _capture("final-wave")
		passive = lose
		wave_seconds = FINAL_WAVE_SECONDS
		if passive:
			_log("standing still without firing back")
		await _fight_wave()
	await _end_of_run()


## Waits for the game to stop, logs and captures the end screen, then presses
## Enter, as the player would.
func _end_of_run() -> void:
	if not arena.is_over():
		_log("the run did not end: %s | %s" % [arena.player.get_status_text(), _enemies_text()])
		_finish()
		return
	_log("the run is %s" % ("won" if arena.won else "lost"))
	await _ticks(roundi(Arena.END_PAUSE_SECONDS * 60.0) + 10)
	var screen := arena.end_screen
	_log("end screen: %s | %s | %s | game stopped: %s" % [screen.title.text, screen.reason.text,
		screen.summary.text.replace("\n", " | "), get_tree().paused])
	await _capture("victory" if arena.won else "defeat")
	await _pick_unlocks()
	_log("pressing Enter")
	_restart_requested = true
	var press := InputEventAction.new()
	press.action = InputActions.CONTINUE
	press.pressed = true
	Input.parse_input_event(press)


func _after_restart() -> void:
	await _ticks(30)
	var player_full := arena.player.get_modules().size() == arena.player.design.modules.size()
	_log("after Enter: wave %d, %s, end screen %s, game %s, player %s | %s" % [arena.wave,
		"over" if arena.is_over() else "running", "shown" if arena.end_screen.visible else "hidden",
		"stopped" if get_tree().paused else "running", "complete" if player_full else "NOT complete", _enemies_text()])
	await _capture("after-restart")
	_finish()
