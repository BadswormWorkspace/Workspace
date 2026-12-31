extends "../opening-145/opening_bot.gd"
## The bot of playtest-142, which also measures how much the enemies press
## (issue #172). It only watches: it presses nothing the bot does not press.
## It takes the bot's arguments, waves= included. At the end it prints one
## METRIC line.

var attacks := 0
var armed_s := 0.0
var disarmed_s := 0.0
var pause := 0.0
var longest_pause := 0.0
var first_attack := -1.0
var first_hit := -1.0
var core_start := -1.0

func _physics_process(delta: float) -> bool:
	var done: bool = super(delta)
	if arena == null or not wired:
		return done
	var armed := false
	for e in arena.get_enemies():
		if not e.has_meta(&"watched"):
			e.set_meta(&"watched", true)
			e.attack_started.connect(_on_attack)
		if e.get_weapons().size() > 0:
			armed = true
	var player = arena.player
	if player and player.alive:
		if core_start < 0.0:
			core_start = player.core_health()
		elif first_hit < 0.0 and player.core_health() < core_start:
			first_hit = arena.run_seconds
	# Phase 0 is the fight; the others are a cleared wave and the workshop.
	if arena.phase == 0 and player and player.alive and not arena.get_enemies().is_empty():
		if armed:
			armed_s += delta
			pause += delta
			longest_pause = maxf(longest_pause, pause)
		else:
			disarmed_s += delta
			pause = 0.0
	else:
		pause = 0.0
	if done:
		var outcome := "timeout"
		if arena.is_over():
			outcome = "won" if arena.won else "lost"
		print("METRIC outcome=%s arena_s=%.1f waves=%d kills=%d attacks=%d armed_s=%.1f disarmed_s=%.1f longest_pause=%.1f first_attack=%.1f first_core_hit=%.1f core_left=%.0f" % [
			outcome, arena.run_seconds, arena.waves_cleared, arena.enemies_destroyed, attacks,
			armed_s, disarmed_s, longest_pause, first_attack, first_hit,
			player.core_health() if player else 0.0])
	return done

func _on_attack(_enemy) -> void:
	attacks += 1
	pause = 0.0
	if first_attack < 0.0:
		first_attack = arena.run_seconds
