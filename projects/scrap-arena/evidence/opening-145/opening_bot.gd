extends "../playtest-142/bot.gd"
## The bot of playtest-142, on a run whose waves the command line sets (issue
## #145). It changes no game code. Its own argument, after "--":
## waves=1,2,3    how many siege tanks each wave brings, before the final wave,
##                which stays the game's


func _initialize() -> void:
	opt["waves"] = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("waves="):
			opt["waves"] = a.trim_prefix("waves=")
	if opt.waves != "":
		var district: GDScript = load("res://scripts/levels/district_level.gd")
		var waves := []
		for count in String(opt.waves).split(","):
			var wave: Array[String] = []
			wave.resize(int(count))
			wave.fill(district.SIEGE_TANK)
			waves.append(wave)
		waves.append(district.FINAL_WAVE)
		load("res://scripts/arena.gd").run_waves = waves
	super()
