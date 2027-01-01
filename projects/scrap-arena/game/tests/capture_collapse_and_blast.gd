extends SceneTree

## A native capture, with its sound, of what falls and what explodes, for the
## evidence of #100: shots through the annex's windows, the workshop brought
## down, the water tower brought down, and the barrel of scenes/blast_bench.tscn
## going off three times. Without the library's files (see ImpactSounds.FILES)
## most of it is silent. Run from the game folder with a window:
##   godot --path . --resolution 1280x720 --fixed-fps 60 --write-movie <file.avi> -s res://tests/capture_collapse_and_blast.gd -- --sound
## It prints when each part starts, in seconds of the movie. It is not part of
## the test suite.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const BLAST_SCENE := "res://scenes/blast_bench.tscn"
const VEHICLE := "res://data/robots/vehicle.tres"
const WINDOWS := [["WallFront0", 0.0], ["WallFront1", 0.5], ["WallFront0", 1.0], ["WallFront1", 1.5]]
const BLASTS := 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if AudioServer.is_bus_mute(0):
		printerr("this records sound, and the game starts muted: add -- --sound")
		quit(2)
		return
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	Arena.player_design_path = VEHICLE
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.camera_rig.force_aim = false
	await _shoot_the_windows(arena)
	await _bring_down(arena, "Workshop", 15.0, 7.0)
	await _bring_down(arena, "WaterTower", 13.0, 6.0)
	arena.queue_free()
	await process_frame
	_say("the barrel")
	var bench: BlastBench = load(BLAST_SCENE).instantiate()
	root.add_child(bench)
	current_scene = bench
	await _seconds(BlastBench.FIRST_AFTER + BLASTS * BlastBench.REPEAT_SECONDS - 0.2)
	quit()


func _shoot_the_windows(arena: Arena) -> void:
	var annex := arena.get_node("Annex") as Building
	var middle := _middle(annex)
	arena.teleport_player(Vector3(middle.x, 0.05, middle.z + 14.0), 0.0)
	_look_at(arena.camera_rig, middle)
	await _seconds(1.0)
	_say("glass")
	for shot: Array in WINDOWS:
		var wall := annex.find_piece(shot[0])
		if wall:
			var normal := wall.global_basis.z.normalized()
			var pane: AABB = ImpactEffects._glass_of(wall.view)[0]
			arena.effects.on_hit(wall, wall.view.global_transform * pane.get_center() + normal * pane.size.z * 0.5, normal, -normal * 70.0)
		await _seconds(0.7)
	for name: String in ["WallFront0", "WallFront1"]:
		annex.break_piece(annex.find_piece(name))
		await _seconds(1.5)


func _bring_down(arena: Arena, building_name: String, from: float, seconds: float) -> void:
	arena.effects.clear()
	var building := arena.get_node(building_name) as Building
	var middle := _middle(building)
	arena.teleport_player(Vector3(middle.x, 0.05, middle.z).move_toward(Vector3.ZERO, from), 0.0)
	_look_at(arena.camera_rig, middle)
	await _seconds(1.0)
	_say(building_name)
	Building.batch(func() -> void:
		for piece in building.ground_pieces():
			building.break_piece(piece))
	await _seconds(seconds)


static func _middle(building: Building) -> Vector3:
	var sum := Vector3.ZERO
	for piece in building.get_pieces():
		sum += piece.global_position
	return sum / building.get_pieces().size()


static func _look_at(rig: CameraRig, point: Vector3) -> void:
	var robot := rig.get_parent() as Arena
	var to_point := point - robot.player.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = 0.05


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


static func _say(part: String) -> void:
	print("part %.2f %s" % [Engine.get_process_frames() / 60.0, part])
