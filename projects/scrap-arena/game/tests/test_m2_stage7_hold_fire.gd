extends SceneTree

## M2 stage 7 checks, for the owner's play test: with -- --hold-fire the
## district brings its waves as usual, but the enemies hold their fire, so
## the owner can destroy and ram in peace. They appear, face and follow the
## player, and never telegraph nor fire. Without the option the same district
## attacks within the same time, which shows the check can fail. Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_m2_stage7_hold_fire.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
## How long each district runs, in physics frames: 10 s, past the first
## attack of every enemy of wave 1 (EnemyRobot.FIRST_ATTACK_DELAY 2.5 s, then
## Arena.ENEMY_ATTACK_STAGGER 0.7 s for each place, and the telegraph).
const RUN_FRAMES := 600

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	InputActions.ensure()
	BonusRules.enabled = false
	_check_the_option_is_read_from_the_command_line()
	await _check_enemies_hold_fire()
	await _check_enemies_attack_without_the_option()
	Arena.enemies_hold_fire = false

	print("m2 stage 7 hold fire: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_the_option_is_read_from_the_command_line() -> void:
	_expect(DevRunOptions.hold_fire(["--hold-fire"]) and DevRunOptions.hold_fire(["--design=2", "--hold-fire"])
		and not DevRunOptions.hold_fire([]) and not DevRunOptions.hold_fire(["--design=1"]),
		"--hold-fire is read from the arguments after --, alone or with others, and is off without it")


func _check_enemies_hold_fire() -> void:
	Arena.enemies_hold_fire = true
	var result := await _run_district()
	_expect(result.enemies > 0 and result.all_held,
		"with hold fire, the district's wave appears (%d enemies) and each one has its attacks off" % result.enemies)
	_expect(result.attack_frames == 0 and result.attacks_made == 0,
		"and in %.0f s none telegraphs or fires (%d frames with an enemy attacking, %d attacks made)" % [
			RUN_FRAMES / 60.0, result.attack_frames, result.attacks_made])


func _check_enemies_attack_without_the_option() -> void:
	Arena.enemies_hold_fire = false
	var result := await _run_district()
	_expect(result.enemies > 0 and result.attack_frames > 0,
		"without hold fire, the same district's enemies attack in the same time (%d frames with an enemy attacking, %d attacks made)" % [
			result.attack_frames, result.attacks_made])


## Runs a new district with the vehicle for RUN_FRAMES, the player left
## standing, and reports how many enemies appeared, whether each had its
## attacks off, on how many frames one was telegraphing or firing, and how
## many attacks they made.
func _run_district() -> Dictionary:
	Arena.player_design_path = VEHICLE_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	var attack_frames := 0
	for i in RUN_FRAMES:
		await physics_frame
		for enemy in arena.get_enemies():
			if enemy.phase != EnemyRobot.Phase.WAITING:
				attack_frames += 1
				break
	var enemies := arena.get_enemies()
	var all_held := true
	var attacks_made := 0
	for enemy in enemies:
		all_held = all_held and not enemy.attacks_enabled
		attacks_made += enemy.attacks_made
	arena.free()
	await physics_frame
	await physics_frame
	return {enemies = enemies.size(), all_held = all_held, attack_frames = attack_frames, attacks_made = attacks_made}


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
