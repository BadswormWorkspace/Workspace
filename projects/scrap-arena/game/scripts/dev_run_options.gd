class_name DevRunOptions
extends Node

## Optional command-line modes that produce evidence. Pass them after "--":
##
##   --bench=<projectiles> [--bench-frames=<n>] [--bench-drive]
##       Keep that many projectiles in flight, then print frame-time statistics
##       for n rendered frames (default 600), and the most impact effects alive
##       at once, and quit. The player's robot is taken off its layer, so the
##       dummy's shots pass through it and a loss cannot stop the bench.
##       With --bench-drive the fight has driving and ramming in it: the
##       enemies come as with --enemies, and BenchDriver drives the player's
##       vehicle at the nearest enemy at full throttle, steering at it and
##       backing out when stuck, its cubes made too tough to lose, so it rams
##       the enemies and whatever stands in its way; off its layer, it still
##       meets them, since it moves by its mask. The report adds the rams, by
##       what was rammed. It needs a design on wheels: the district's first,
##       or --design=4 in the M1 arena.
##   --bench-collapse [--log-slow-frames]
##       Break every ground piece of the level's largest building after the
##       warm-up, so the whole building falls: the house in the M1 arena, the
##       workshop in the district, whose pieces go as their cubes and bring
##       the rest down. Then print frame-time statistics for the rendered
##       frames from the break until the last falling piece is at rest (at most
##       COLLAPSE_LIMIT_SECONDS), the most falling at once, when the last one
##       settled and the most impact effects alive at once, and quit. With
##       --log-slow-frames it also prints a line for each of those frames over
##       SlowFrameLog.SLOW_FRAME_MS, with what the engine counted for it, as
##       the scale bench does (SlowFrameLog).
##   --capture=<absolute path.png> [--scenario=overview|aerial|pillar|dummy|joint|house|collapse] [--capture-frames=<n>]
##       Set up a scenario, wait n physics frames (default 90), save a native
##       capture of the game viewport and quit. In the collapse scenario the
##       two front pillars of the house's left bay break first. In the aerial
##       scenario the camera hangs high over the south edge and looks north
##       across the whole level, with the robot where it starts.
##   --capture=<absolute path.png> --scenario=enemy-gunner|enemy-gunner-one-cannon|enemy-walker|enemy-tank|enemy-warlord|enemy-leader|threat-behind
##       One enemy alone, the others removed and the dummy silent: in front of
##       the robot at its range, or behind it for threat-behind. The capture is
##       taken as soon as the enemy's telegraph locks its aim. For the warlord
##       and the leader the arena first jumps to the final wave; the leader is
##       whichever that wave brings (the Warlord in the M1 arena, the leader
##       tank in the district). enemy-gunner-one-cannon is enemy-gunner with
##       one of the gunner's cannons shot off first, to compare the two.
##   --capture=<absolute path.png> --scenario=wave
##       Every enemy of the current wave in a row in front of the robot, at its
##       range, not attacking, the dummy silent.
##   --capture=<absolute path.png> --scenario=victory|defeat
##       The end screen: victory in the final wave once the warlord's core is
##       destroyed, defeat in wave 1 once the robot's core is.
##   --capture=<absolute path.png> --scenario=salvage|workshop|workshop-refused
##       salvage: the gunner alone in front of the robot loses a cannon, then
##       its core, and its pieces lie marked on the floor. workshop: every
##       enemy destroyed, a cannon and an armour plate in the inventory, the
##       workshop open and pointing at the top of the armour, where a cannon
##       fits; workshop-refused points behind the core, where it does not.
##   --capture=<absolute path.png> --scenario=vehicle-standing|vehicle-cornering|vehicle-drive
##       The vehicle in the district (its first design; in the M1 arena add
##       --design=4), the dummy silent and the turret left as it is.
##       vehicle-standing: standing in the yard, seen from its front left.
##       vehicle-cornering: driving in from the spawn, then caught part
##       way through a left turn as it rolls on, seen from its front left by a
##       camera that keeps to its heading, so the steered front wheel shows.
##       vehicle-drive, for a clip with --write-movie: a short drive that turns
##       left, then right, then brakes, followed from its rear left by a camera
##       that turns after it slowly, so the turns show.
##   --capture=<absolute path.png> --scenario=vehicle-wheel-off
##       The vehicle standing in the yard, seen from its front left as in
##       vehicle-standing, a moment after its front left wheel lost the cube at
##       its hub: the whole wheel has come off, and the vehicle has picked it up
##       as scrap.
##   --capture=<absolute path.png> --scenario=enemy-track-cut
##       The siege tank alone, not attacking. Four lost cubes cut one slice of
##       its left track: the track has come off as scrap, and the tank drives on
##       with the other, leaving it behind, seen from its left.
##   --capture=<absolute path.png> --scenario=look
##       The vehicle in the district in front of the workshop, the dummy silent
##       behind it, seen from low down at its front right, about as the
##       reference render of the cel-shaded look sees its vehicle.
##   --capture=<absolute path.png> --scenario=kit-standing|kit-fragments|kit-cracked|kit-catwalk
##       The district's buildings of kit pieces, seen by a camera that stands
##       free of the robot. kit-standing: the workshop, the catwalk and the
##       annex standing, from the yard, the vehicle in front of them.
##       kit-fragments: a window wall of the annex's front broken, its cubes
##       flying off (since cube structures 1b, task 1; its fragments at rest
##       before it until then). kit-cracked: the annex's front left pillar and
##       the window wall beside it, every cube worn down to KIT_WORN_TO of its
##       health, the wall beside them untouched. kit-catwalk: a siege tank, not
##       attacking, staged under the catwalk, whose legs break; the capture is
##       taken --capture-frames physics frames after the break.
##   --capture=<absolute path.png> --scenario=effects-wall|effects-glass|effects-pillar|effects-sparks|effects-telegraph-dust
##       The impact effects in the district (see ImpactEffects). effects-wall,
##       effects-glass, effects-pillar and effects-sparks: the camera kept on a
##       brick wall of the workshop's side, on the glass of a window wall of
##       the annex's front, on the annex's front left pillar, or on a siege
##       tank alone that does not attack, the robot fires at it every
##       EFFECT_SHOT_FRAMES physics frames until the capture, --capture-frames
##       later; with enough frames the shots dig a hole in the piece's cubes,
##       and with more the piece breaks. effects-telegraph-dust: the siege tank alone
##       attacks, as in enemy-tank, and dust clouds rise between it and the
##       robot as its telegraph starts; the capture is taken as its aim locks.
##   --capture=<absolute path.png> --scenario=closed-tank|closed-water-tower|closed-container [--capture-frames=<n>]
##       As effects-wall, a hole dug where the kit's cubes meet, to look for a
##       slit or a speck of sky along a cube's edge (cube structures 1b, task
##       5): the robot fires at the west storage tank's side towards the yard,
##       at the water tower's tank from the south, or at the yard side of the
##       west row's middle container.
##   --capture=<absolute path.png> --scenario=cut-pillar-split|cut-pillar-settled
##       The workshop's front left pillar cut through by focused fire (cube
##       structures 1b, task 2), seen as CUT_PILLAR_VIEW says by a camera that
##       stands free of the robot: the robot fires at the middle of its face
##       towards the yard every EFFECT_SHOT_FRAMES physics frames, kept on the
##       standing cube of that layer nearest the middle as the cubes go, until
##       the pillar splits (at most CUT_PILLAR_FRAMES). cut-pillar-split: the
##       capture is of the frame it splits; cut-pillar-settled: of the frame
##       CUT_PILLAR_DUST_FRAMES after everything that fell has settled, once
##       the dust of the cut has cleared.
##   --capture=<absolute path.png> --scenario=workshop-down-cut|workshop-down-falling|workshop-down-settled
##       The workshop's bay 0, open on the ground floor, brought down by
##       cutting its ground pillars with the vehicle gun (cube structures 1b,
##       task 4), at its own rate of fire, seen as WORKSHOP_DOWN_VIEW says by
##       a camera that stands free of the robot. The robot, standing in the
##       yard south of the bay, turns to each pillar of WORKSHOP_DOWN_PILLARS
##       in turn and fires at the standing cube of the pillar's middle layer
##       nearest its face towards the yard, until it splits, and stops once the
##       bay's floor falls (at most CUT_PILLAR_FRAMES a pillar). The capture is
##       of the frame the floor falls (cut), WORKSHOP_DOWN_FALL_FRAMES later
##       (falling), or CUT_PILLAR_DUST_FRAMES after everything that fell has
##       settled (settled).
##   --capture=<absolute path.png> --scenario=ram|ram-pole|ram-wall [--capture-frames=<n>]
##       The vehicle in the district rams (see RamRule): from standing, W held
##       for n physics frames, followed by a camera from its rear left, more
##       from its left in ram-wall; each ram is printed with the physics frame it
##       came. ram: through a panel of the west fence, and on into a siege tank,
##       not attacking, standing side on beyond it. ram-pole: into the yard's
##       south west light pole. ram-wall: into a window wall of the annex's
##       front, which stops it, its ram against the wall.
##   --enemies
##       Bring the enemies into a mode that runs without them: the benches, the
##       other captures and the autoplay sessions of the earlier stages. In a
##       bench the player's robot is taken off its layer, so enemy shots pass
##       through it and the bench is not cut short by a loss; the enemies still
##       attack, and the bench projectiles still hit them.
##   --design=<1|2|3|4>
##       Start with the design that key N chooses in the arena, as pressing it
##       does: on the M1 bench 1 starter, 2 strider, 3 tank, 4 vehicle; in the
##       district 1 vehicle, 2 tank. A number the arena has no key for is
##       ignored, and without one the arena's first design starts.
##   --hold-fire
##       Play as usual, but every enemy of the waves holds its fire: it appears,
##       faces and follows the player and never telegraphs nor fires, so the
##       owner can destroy and ram in peace. Normal play otherwise: the mouse
##       is captured and the waves come, as without options.
##   --autoplay=<absolute folder> [--autoplay-session=modules|vehicles|enemies|waves|run|run-loss]
##       Play a scripted session through the input actions (see Autoplay,
##       AutoplayVehicles, AutoplayEnemies, AutoplayWaves and AutoplayRun),
##       printing a log and saving captures in the folder, then quit. run plays
##       a whole run; run-loss stops fighting back in the final wave. The
##       sessions play the arena's first design, unless --design names another.
##   --debug-hangar
##       Start in the debug hangar (scenes/debug_hangar.tscn, see DebugHangar),
##       a development tool nothing in normal play leads to, in place of the
##       scene the game starts with. Only the first arena of the run goes
##       there: leaving the hangar with Enter starts the district.
##
## The pillar, dummy, joint, house and collapse scenarios need the M1 arena's
## house or pillar; the modules and vehicles autoplay sessions need its dummy;
## the scenarios that stage a gunner, a walker or the Warlord (enemy-gunner,
## enemy-gunner-one-cannon, enemy-walker, enemy-warlord, threat-behind,
## salvage, victory) need those enemies; and the workshop scenarios need the
## cannon and the armour plate. Those are prototype machines and modules, test
## fixtures that only the M1 bench, scenes/arena.tscn, brings (see M1Level).
## In the district, which has no house, pillar, dummy or prototype, they print
## an error and quit with code 2, so name the M1 bench for them:
##   godot --path . --resolution 1600x900 res://scenes/arena.tscn -- --capture=<path> --scenario=collapse
## The kit, effects and ram scenarios need the district's kit buildings; the
## M1 arena has none.
##
## The mouse is not captured in these modes.

const WARMUP_FRAMES := 120
const DEBUG_HANGAR_SCENE := "res://scenes/debug_hangar.tscn"
const BENCH_SPEED := 40.0
## The collapse bench stops this long after the break if pieces are still falling.
const COLLAPSE_LIMIT_SECONDS := 20.0
## The scenarios that need the M1 arena's house or pillar.
const M1_SCENARIOS: Array[String] = ["pillar", "dummy", "joint", "house", "collapse"]
## The autoplay sessions that bring the enemies; the others need the dummy.
const ENEMY_SESSIONS: Array[String] = ["enemies", "waves", "run", "run-loss"]
## The enemy type each scenario that stages one needs the level's waves to bring.
const SCENARIO_ENEMIES := {
	"enemy-gunner": &"gunner", "enemy-gunner-one-cannon": &"gunner", "threat-behind": &"gunner", "salvage": &"gunner",
	"enemy-walker": &"walker", "enemy-warlord": &"warlord", "victory": &"warlord",
}
## The module types each scenario that puts some in the inventory needs the
## catalog to have: prototypes, which only the M1 bench adds.
const SCENARIO_MODULES := {
	"workshop": [&"cannon", &"armor"], "workshop-refused": [&"cannon", &"armor"],
}
## How far apart the enemies of the wave scenario stand, in metres.
const WAVE_SPACING := 9.0
## The keys held in the vehicle scenarios, each for a number of physics frames.
const CORNERING_KEYS := [[[InputActions.MOVE_FORWARD], 50], [[InputActions.MOVE_LEFT], 55]]
const DRIVE_KEYS := [[[InputActions.MOVE_FORWARD], 60], [[InputActions.MOVE_FORWARD, InputActions.MOVE_LEFT], 75],
	[[InputActions.MOVE_FORWARD, InputActions.MOVE_RIGHT], 100], [[InputActions.MOVE_BACK], 45], [[], 45]]
## How fast the camera turns after the vehicle in those scenarios, per second,
## and from where it looks, as a turn from the vehicle's heading.
const CORNERING_VIEW := [6.0, deg_to_rad(-125.0)]
const DRIVE_VIEW := [1.5, deg_to_rad(-40.0)]
## How long after the wheel breaks the wheel-off scenario is captured, in
## physics frames.
const WHEEL_OFF_FRAMES := 14
## How long after the cut the track-cut scenario is captured, in physics frames.
const TRACK_CUT_FRAMES := 100
## Where the vehicle stands in the look scenario, and where the camera looks:
## north-north-west, with the sun behind it.
const LOOK_SPOT := Vector3(-4.0, 0.05, -23.0)
const LOOK_VIEW_DEGREES := 25.0
## The kit scenarios: what the camera looks at in each, from which heading
## and pitch in degrees, and from how far, in metres.
const KIT_VIEWS := {
	"kit-standing": [Vector3(-8.0, 4.0, -27.0), 10.0, -7.0, 24.0],
	"kit-fragments": [Vector3(14.0, 1.0, -31.0), -25.0, -16.0, 13.0],
	"kit-cracked": [Vector3(11.0, 2.4, -32.5), 8.0, -5.0, 9.5],
	"kit-catwalk": [Vector3(0.0, 2.5, -31.0), 24.0, -4.0, 10.0],
}
## How much of its health the kit-cracked scenario leaves each cube of its
## pieces.
const KIT_WORN_TO := 0.2
## The effects scenarios, which need the district.
const EFFECT_SCENARIOS: Array[String] = ["effects-wall", "effects-glass", "effects-pillar", "effects-sparks", "effects-telegraph-dust",
	"cut-pillar-split", "cut-pillar-settled", "workshop-down-cut", "workshop-down-falling", "workshop-down-settled",
	"closed-tank", "closed-water-tower", "closed-container"]
## What the robot shoots at in the effects scenarios that shoot a piece: where
## it stands, its heading in degrees, the building and the piece, and the
## point shot at, as a share of the piece's size from its middle, in the
## piece's own frame. The wall is lit by the sun; the glass is that of the
## window, whose pane is towards the yard; the pillar is shot on its face
## towards the yard. The closed-* scenarios shoot the storage tank's shell,
## the water tower's tank below its middle and the container's side, each on
## the side towards the robot.
const EFFECT_TARGETS := {
	"effects-wall": [Vector3(-1.0, 0.05, -39.0), 90.0, "Workshop", "Bay1GroundWallRight0", Vector3(0.0, -0.1, 0.5)],
	"effects-glass": [Vector3(13.5, 0.05, -27.0), 0.0, "Annex", "WallFront1", Vector3(0.0, 0.1, 0.5)],
	"effects-pillar": [Vector3(7.0, 0.05, -27.0), 0.0, "Annex", "PillarFrontLeft", Vector3(0.0, 0.1, 0.5)],
	"cut-pillar-split": [Vector3(-29.0, 0.05, -26.0), 0.0, "Workshop", "Bay0GroundPillarFrontLeft", Vector3(0.0, 0.0, 0.5)],
	"cut-pillar-settled": [Vector3(-29.0, 0.05, -26.0), 0.0, "Workshop", "Bay0GroundPillarFrontLeft", Vector3(0.0, 0.0, 0.5)],
	"closed-tank": [Vector3(-34.0, 0.05, 0.0), 0.0, "TankW0", "Tank", Vector3(0.0, -0.1, 0.5)],
	"closed-water-tower": [Vector3(38.0, 0.05, -20.0), 180.0, "WaterTower", "Tank", Vector3(0.0, -0.2, 0.5)],
	"closed-container": [Vector3(-37.0, 0.05, 0.0), 90.0, "ContainerW3", "Container0", Vector3(0.5, 0.3, 0.0)],
}
## The most physics frames the cut-pillar scenarios fire for, and wait for
## what fell to settle.
const CUT_PILLAR_FRAMES := 1800
## What the camera of the cut-pillar scenarios looks at, as KIT_VIEWS says:
## the workshop's front left pillar and the bay it holds, from the yard's
## south-east, the robot to its left.
const CUT_PILLAR_VIEW: Array = [Vector3(-27.0, 3.5, -33.0), 35.0, -8.0, 15.0]
## The workshop-down scenarios: where the robot stands and its heading in
## degrees, the pillars it cuts, in order, and the piece whose fall ends the
## firing; what the camera looks at, as KIT_VIEWS says, the whole bay from the
## yard's south-east, from a point in front of it; and how long after the
## floor falls the falling capture
## is taken, in physics frames.
const WORKSHOP_DOWN_SPOT: Array = [Vector3(-23.0, 0.05, -24.0), 0.0]
const WORKSHOP_DOWN_PILLARS: Array[String] = ["Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight",
	"Bay0GroundPillarBackLeft", "Bay0GroundPillarBackRight"]
const WORKSHOP_DOWN_FLOOR := "Bay0Floor"
const WORKSHOP_DOWN_VIEW: Array = [Vector3(-21.0, 3.0, -31.0), 30.0, -12.0, 22.0]
const WORKSHOP_DOWN_FALL_FRAMES := 30
## How long cut-pillar-settled waits after everything has settled, for the
## dust of the cut to clear, in physics frames.
const CUT_PILLAR_DUST_FRAMES := 180
## Physics frames between the shots of the effects scenarios, and how long the
## camera aims before the first.
const EFFECT_SHOT_FRAMES := 6
const EFFECT_AIM_FRAMES := 30
## Where the dust clouds of effects-telegraph-dust rise, as shares of the way
## from the robot to the tank, and how big they are.
const TELEGRAPH_DUST_AT: Array[float] = [0.4, 0.65]
const TELEGRAPH_DUST_SCALE := 1.5
## The ram scenarios, which need the district: where the vehicle starts, its
## heading, the camera's turn from its heading and the camera's pitch, in
## degrees, and where a siege tank stands side on in its way, if one does.
## The camera looks down steeply enough to see over the vehicle what it rams.
const RAM_DRIVES := {
	"ram": [Vector3(-4.0, 0.05, -17.5), 90.0, -50.0, -30.0, Vector3(-37.0, 0.05, -17.5)],
	"ram-pole": [Vector3(-6.0, 0.05, 26.0), 90.0, -50.0, -30.0, null],
	"ram-wall": [Vector3(11.0, 0.05, -14.0), 0.0, -75.0, -15.0, null],
}
## How fast the camera turns after the vehicle in the ram scenarios, per second.
const RAM_VIEW_FOLLOW := 3.0

var arena: Arena
var bench_count := 0
var bench_frames := 600
var bench_collapse := false
## Whether the collapse bench logs its slow frames (SlowFrameLog).
var log_slow_frames := false
## Whether BenchDriver drives the player's vehicle in the fight bench.
var bench_drive := false
var capture_path := ""
var capture_frames := 90
var scenario := "overview"
var autoplay_dir := ""
var autoplay_session := "modules"
var enemies_flag := false

var _frame_times_ms := PackedFloat64Array()
var _projectile_tick_ms := PackedFloat64Array()
var _frames_seen := 0
var _last_ticks_usec := 0
var _collapse_started_usec := 0
## For each recorded frame of the collapse bench, when it ended after the break.
var _frame_seconds := PackedFloat64Array()
var _most_falling := 0
var _most_effects := 0
var _all_settled_ms := -1.0
var _driver: BenchDriver
## The collapse bench's log of its slow frames, from the break on, with
## --log-slow-frames.
var _slow_frames: SlowFrameLog
## Whether the bench has printed its report: it does so once, though frames
## still come until the quit takes effect.
var _reported := false


## Whether --debug-hangar has sent the game to the hangar yet in this run.
static var _debug_hangar_opened := false


## With --debug-hangar, the first time an arena asks: changes the scene to the
## debug hangar and answers true, so that arena stops building. Otherwise
## answers false.
static func open_debug_hangar(tree: SceneTree) -> bool:
	if _debug_hangar_opened or not "--debug-hangar" in OS.get_cmdline_user_args():
		return false
	_debug_hangar_opened = true
	tree.change_scene_to_file.call_deferred(DEBUG_HANGAR_SCENE)
	return true


## The design index given with --design (1 to 4), or 0 when there is none.
static func chosen_design() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--design="):
			return clampi(argument.trim_prefix("--design=").to_int(), 0, M1Level.PLAYER_DESIGNS.size())
	return 0


## Whether --hold-fire is among the arguments, by default those after "--".
static func hold_fire(arguments: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	return arguments.has("--hold-fire")


## Returns the options found on the command line, or null when there are none.
static func from_command_line() -> DevRunOptions:
	var options := DevRunOptions.new()
	options.name = "DevRunOptions"
	var found := false
	for argument: String in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		var key := parts[0]
		var value := parts[1] if parts.size() > 1 else ""
		match key:
			"bench":
				options.bench_count = value.to_int()
				found = true
			"bench-frames":
				options.bench_frames = value.to_int()
			"bench-collapse":
				options.bench_collapse = true
				found = true
			"log-slow-frames":
				options.log_slow_frames = true
			"bench-drive":
				options.bench_drive = true
				found = true
			"capture":
				options.capture_path = value
				found = true
			"capture-frames":
				options.capture_frames = value.to_int()
			"scenario":
				options.scenario = value
			"autoplay":
				options.autoplay_dir = value
				found = true
			"autoplay-session":
				options.autoplay_session = value
			"enemies":
				options.enemies_flag = true
	if not found:
		options.free()
		return null
	return options


## Whether this run measures frame times: it fights the level's bench wave.
func is_bench() -> bool:
	return bench_count > 0 or bench_collapse


## Whether the arena brings its enemies: only for the modes about them, so the
## earlier modes measure and show what they always did.
func wants_enemies() -> bool:
	return enemies_flag or bench_drive or autoplay_session in ENEMY_SESSIONS or (not capture_path.is_empty()
		and (scenario.begins_with("enemy-") or scenario in ["wave", "threat-behind", "salvage", "workshop", "workshop-refused", "victory", "defeat",
			"kit-catwalk", "effects-sparks", "effects-telegraph-dust", "ram"]))


func _ready() -> void:
	arena.camera_rig.force_aim = true
	var unmet := _unmet_need()
	if not unmet.is_empty():
		printerr(unmet)
		set_process(false)
		set_physics_process(false)
		get_tree().quit(2)
		return
	if bench_count > 0 or bench_collapse:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		if bench_collapse:
			print("bench: %s collapse, from the break after %d warm-up frames until every piece is at rest" % [
				_collapsing().name.to_lower(), WARMUP_FRAMES])
		else:
			print("bench: %d projectiles, %d frames after %d warm-up frames" % [bench_count, bench_frames, WARMUP_FRAMES])
		# The player's robot is off its layer, so shots pass through it: a loss
		# would stop the game and the bench would never end.
		if bench_count > 0 or arena.enemies_on:
			arena.player.collision_layer = 0
			print("bench: the player's robot off its layer%s" % (", with the enemies" if arena.enemies_on else ""))
		if bench_drive:
			_driver = BenchDriver.new()
			_driver.name = "BenchDriver"
			_driver.arena = arena
			add_child(_driver)
			print("bench: the player's vehicle driven at the nearest enemy, ramming")
	elif not capture_path.is_empty():
		_run_capture()
	elif not autoplay_dir.is_empty():
		var autoplay: Autoplay
		match autoplay_session:
			"vehicles":
				autoplay = AutoplayVehicles.new()
			"enemies":
				autoplay = AutoplayEnemies.new()
			"waves":
				autoplay = AutoplayWaves.new()
			"run", "run-loss":
				var run := AutoplayRun.new()
				run.lose = autoplay_session == "run-loss"
				autoplay = run
			_:
				autoplay = Autoplay.new()
		autoplay.name = "Autoplay"
		autoplay.arena = arena
		autoplay.capture_dir = autoplay_dir
		add_child(autoplay)


## What the mode asked for needs that the arena's level lacks, as a sentence
## that names the scene to run it in, or an empty string.
func _unmet_need() -> String:
	const IN_M1 := "; run it in res://scenes/arena.tscn"
	var capturing := not capture_path.is_empty()
	if bench_collapse and arena.layout.largest_building == null:
		return "--bench-collapse needs a level with a building" + IN_M1
	if bench_drive and bench_count <= 0:
		return "--bench-drive drives the fight bench: give --bench=<projectiles> too"
	if log_slow_frames and not bench_collapse:
		return "--log-slow-frames logs the collapse bench's frames: give --bench-collapse too (the scale bench takes it on its own)"
	if bench_drive and arena.player.get_handling() != ModuleType.Handling.CAR:
		return "--bench-drive needs a design on wheels: the district's first, or --design=4 in res://scenes/arena.tscn"
	if arena.house == null and capturing and scenario in M1_SCENARIOS:
		return "--scenario=%s needs the M1 arena's house and pillar" % scenario + IN_M1
	if capturing and (KIT_VIEWS.has(scenario) or scenario in EFFECT_SCENARIOS or RAM_DRIVES.has(scenario)) \
			and arena.get_node_or_null("Annex") == null:
		return "--scenario=%s needs the district's kit buildings; run it in res://scenes/district.tscn" % scenario
	if arena.dummy == null and not autoplay_dir.is_empty() and autoplay_session not in ENEMY_SESSIONS:
		return "--autoplay-session=%s needs the M1 arena's dummy" % autoplay_session + IN_M1
	if capturing and SCENARIO_ENEMIES.has(scenario) and not _level_brings(SCENARIO_ENEMIES[scenario]):
		return "--scenario=%s needs the %s, which the arena's waves do not bring" % [scenario, SCENARIO_ENEMIES[scenario]] + IN_M1
	if capturing and SCENARIO_MODULES.has(scenario) and not (SCENARIO_MODULES[scenario] as Array).all(
			func(id: StringName) -> bool: return ModuleCatalog.has_type(id)):
		return "--scenario=%s needs the prototype modules %s, which only the M1 bench has" % [scenario, SCENARIO_MODULES[scenario]] + IN_M1
	return ""


## Whether a wave of the arena's level brings an enemy of the type.
func _level_brings(id: StringName) -> bool:
	for wave: Array in arena.layout.waves:
		for path: String in wave:
			if (load(path) as EnemyType).id == id:
				return true
	return false


func _physics_process(_delta: float) -> void:
	if bench_collapse:
		_track_collapse()
	if bench_count <= 0:
		return
	# This node runs after the projectile system, so this is the current tick.
	if _frames_seen > WARMUP_FRAMES:
		_projectile_tick_ms.append(arena.projectiles.last_physics_usec / 1000.0)
	var low := arena.layout.bounds.position + Vector3(1.0, 0.0, 1.0)
	var high := arena.layout.bounds.end - Vector3(1.0, 0.0, 1.0)
	while arena.projectiles.count() < bench_count:
		var from := Vector3(randf_range(low.x, high.x), randf_range(0.5, 3.0), randf_range(low.z, high.z))
		var direction := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		if not arena.projectiles.spawn(from, direction * BENCH_SPEED, Layers.PLAYER_SHOTS):
			break


func _process(_delta: float) -> void:
	if bench_count <= 0 and not bench_collapse:
		return
	var now := Time.get_ticks_usec()
	_frames_seen += 1
	if _frames_seen > WARMUP_FRAMES and _last_ticks_usec > 0:
		_frame_times_ms.append((now - _last_ticks_usec) / 1000.0)
		_most_effects = maxi(_most_effects, arena.effects.active_count())
		if bench_collapse:
			_frame_seconds.append((now - _collapse_started_usec) / 1e6 if _collapse_started_usec > 0 else 0.0)
			if _slow_frames:
				_slow_frames.note(_frame_times_ms.size() - 1, _frame_seconds[_frame_seconds.size() - 1], _frame_times_ms[_frame_times_ms.size() - 1])
	_last_ticks_usec = now
	var done := _frame_times_ms.size() >= bench_frames
	if bench_collapse:
		done = _all_settled_ms >= 0.0 or (_collapse_started_usec > 0 and now - _collapse_started_usec > COLLAPSE_LIMIT_SECONDS * 1e6)
	if done and not _reported:
		_reported = true
		_report_bench()
		get_tree().quit(0)


func _report_bench() -> void:
	print("cpu: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	print("renderer: %s | adapter: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	print("window: %s | vsync: disabled | physics ticks: %d/s" % [str(get_viewport().get_visible_rect().size), Engine.physics_ticks_per_second])
	print("projectiles alive at end: %d" % arena.projectiles.count())
	print("frame time ms (%d frames): %s" % [_frame_times_ms.size(), _stats(_frame_times_ms)])
	print("impact effects alive at once, at most: %d of %d" % [_most_effects, ImpactEffects.MAX_PER_KIND * ImpactEffects.KINDS.size()])
	if bench_collapse:
		print("%s: %d pieces standing at end | most falling at once: %d | %s" % [
			_collapsing().name.to_lower(), _collapsing().get_pieces().size(), _most_falling,
			"all settled %.2f s after the pillars broke" % (_all_settled_ms / 1000.0) if _all_settled_ms >= 0.0 else "still falling at end"])
		print("slowest frames: %s" % _slowest_frames(5))
		if _slow_frames:
			print("slow frames: each recorded frame over %.1f ms, its index among the recorded frames and its end after the break" % SlowFrameLog.SLOW_FRAME_MS)
			for line in _slow_frames.lines:
				print(line)
	else:
		print("projectile update per physics tick ms (%d ticks): %s" % [_projectile_tick_ms.size(), _stats(_projectile_tick_ms)])
	if _driver:
		print("driven: rams %s | the player's vehicle %s at the end" % [_driver.report(), "alive" if arena.player.alive else "destroyed"])
	if arena.enemies_on:
		var attacks := 0
		var shots := 0
		for enemy in arena.enemies:
			if enemy and is_instance_valid(enemy):
				attacks += enemy.attacks_made
				shots += enemy.shots_fired
		print("enemies: %d alive at end, the current ones made %d attacks and fired %d shots, over %.1f s measured" % [
			arena.get_enemies().size(), attacks, shots, _mean(_frame_times_ms) * _frame_times_ms.size() / 1000.0])


## The building the collapse bench brings down.
func _collapsing() -> Building:
	return arena.layout.largest_building


## Breaks the ground floor once the warm-up is over, in one batch of hits
## (Building.batch), then follows the fall.
func _track_collapse() -> void:
	if _collapse_started_usec == 0:
		if _frames_seen < WARMUP_FRAMES:
			return
		_collapse_started_usec = Time.get_ticks_usec()
		if log_slow_frames:
			_slow_frames = SlowFrameLog.new(get_viewport())
		var building := _collapsing()
		Building.batch(func() -> void:
			for piece in building.ground_pieces():
				building.break_piece(piece))
		return
	var falling := _collapsing().get_falling().size()
	_most_falling = maxi(_most_falling, falling)
	if falling == 0 and _all_settled_ms < 0.0:
		_all_settled_ms = (Time.get_ticks_usec() - _collapse_started_usec) / 1000.0


## The slowest recorded frames of the collapse bench, with when they ended.
func _slowest_frames(count: int) -> String:
	var order := range(_frame_times_ms.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _frame_times_ms[a] > _frame_times_ms[b])
	var parts := PackedStringArray()
	for i: int in order.slice(0, count):
		parts.append("%.1f ms at %.2f s" % [_frame_times_ms[i], _frame_seconds[i]])
	return ", ".join(parts)


static func _stats(values: PackedFloat64Array) -> String:
	if values.is_empty():
		return "no samples"
	var sorted := values.duplicate()
	sorted.sort()
	return "mean %.3f | p50 %.3f | p95 %.3f | max %.3f" % [
		_mean(values), sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[sorted.size() - 1]]


func _run_capture() -> void:
	match scenario:
		"aerial":
			_run_aerial_scenario()
		"pillar":
			# Robot just in front of the pillar, camera looking away from it, so
			# the spring arm has to pull the camera in.
			arena.teleport_player(arena.get_spot_in_front_of_pillar(), 0.0)
		"dummy":
			await _run_dummy_scenario()
		"joint":
			await _run_joint_scenario()
		"house", "collapse":
			await _run_house_scenario(scenario == "collapse")
		"enemy-gunner", "enemy-gunner-one-cannon", "enemy-walker", "enemy-tank", "enemy-warlord", "enemy-leader", "threat-behind", \
				"effects-telegraph-dust":
			await _run_enemy_scenario()
			capture_frames = 0
		"wave":
			_run_wave_scenario()
		"victory", "defeat":
			await _run_end_scenario(scenario == "victory")
		"salvage":
			await _run_salvage_scenario()
		"workshop", "workshop-refused":
			await _run_workshop_scenario(scenario == "workshop-refused")
		"vehicle-standing":
			_run_vehicle_standing_scenario()
		"vehicle-wheel-off":
			await _run_wheel_off_scenario()
		"enemy-track-cut":
			await _run_track_cut_scenario()
			capture_frames = 0
		"look":
			_run_look_scenario()
		"kit-standing", "kit-fragments", "kit-cracked", "kit-catwalk":
			await _run_kit_scenario()
		"effects-wall", "effects-glass", "effects-pillar", "effects-sparks", "closed-tank", "closed-water-tower", "closed-container":
			await _run_effects_scenario()
			capture_frames = 0
		"cut-pillar-split", "cut-pillar-settled":
			await _run_cut_pillar_scenario(scenario == "cut-pillar-settled")
			capture_frames = 0
		"workshop-down-cut", "workshop-down-falling", "workshop-down-settled":
			await _run_workshop_down_scenario()
			capture_frames = 0
		"ram", "ram-pole", "ram-wall":
			await _run_ram_scenario()
			capture_frames = 0
		"vehicle-cornering", "vehicle-drive":
			if scenario == "vehicle-cornering":
				await _run_vehicle_drive_scenario(CORNERING_KEYS, CORNERING_VIEW)
			else:
				await _run_vehicle_drive_scenario(DRIVE_KEYS, DRIVE_VIEW)
			capture_frames = 0
		_:
			arena.teleport_player(arena.layout.player_spawn, deg_to_rad(20.0))
			arena.camera_rig.pitch = deg_to_rad(-12.0)
	for i in capture_frames:
		await get_tree().physics_frame
	if scenario == "overview":
		for shot in 10:
			arena.player.fire_once()
			for i in 4:
				await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(capture_path)
	print("capture %s: %s (%dx%d), spring arm hit length %.2f of %.2f" % [
		scenario, "saved " + capture_path if error == OK else "failed with error %d" % error,
		image.get_width(), image.get_height(),
		arena.camera_rig.spring_arm.get_hit_length(), arena.camera_rig.spring_length])
	get_tree().quit(0 if error == OK else 1)


## The camera follows a point in the middle of the floor, from high up and far
## back, so the whole level is in view.
func _run_aerial_scenario() -> void:
	_silence_dummy()
	var middle := Node3D.new()
	middle.name = "AerialTarget"
	middle.position = arena.layout.bounds.get_center() * Vector3(1.0, 0.0, 1.0)
	arena.add_child(middle)
	var rig := arena.camera_rig
	rig.target = middle
	rig.pivot_height = 0.0
	rig.yaw = 0.0
	rig.pitch = deg_to_rad(-40.0)
	rig.spring_arm.spring_length = maxf(arena.layout.bounds.size.x, arena.layout.bounds.size.z) * 0.75


## The robot faces the dummy from its front-right while the dummy fires. The
## rail holding the dummy's left cannon is destroyed directly, not by a shot,
## so the capture shows the cannon lying on the floor as debris, next to a
## working armour plate and a damaged front cannon.
func _run_dummy_scenario() -> void:
	var spot := Arena.DUMMY_SPAWN + Vector3(3.0, 0.0, 6.5)
	var to_dummy := Arena.DUMMY_SPAWN - spot
	# Turned a little left of the dummy, so the robot does not hide it.
	arena.teleport_player(spot, atan2(-to_dummy.x, -to_dummy.z) + 0.3)
	arena.camera_rig.pitch = deg_to_rad(-12.0)
	for i in 30:
		await get_tree().physics_frame
	var link := arena.dummy.find_module_at(Vector3i(-2, 2, 0))
	arena.dummy.destroy_module(link)
	# The top front quarter off the armour plate (working) and the barrel's
	# front half off the front cannon (damaged). Few shots, so the core
	# survives them.
	var armor := arena.dummy.find_module_at(Vector3i(0, 4, 0))
	_shoot_off(armor, func(cell: Vector3i) -> bool: return cell.y >= 6 and cell.z <= -2)
	var front := arena.dummy.find_module_at(Vector3i(0, 2, -2))
	_shoot_off(front, func(cell: Vector3i) -> bool: return cell.z <= -4)
	for shot in 3:
		arena.player.fire_once()
		for i in 5:
			await get_tree().physics_frame


## One enemy alone, placed at its range in front of the robot, a little to the
## right, with the camera following it, or straight behind the robot and the
## camera for threat-behind (the gunner); returns once its telegraph has
## locked, with a glow caught in a bright flash. The warlord and the leader are
## the final wave's leader.
func _run_enemy_scenario() -> void:
	_silence_dummy()
	var leader_scenario := scenario in ["enemy-warlord", "enemy-leader"]
	var wanted: StringName = {"enemy-walker": &"walker", "enemy-tank": &"siege_tank", "effects-telegraph-dust": &"siege_tank"}.get(
		scenario, &"gunner")
	if leader_scenario:
		arena.jump_to_wave(Arena.run_waves.size())
		# The wave before leaves its enemies in the way for a moment, so the
		# new ones may wait for a free spot; keep_only_enemy needs them all.
		while arena.get_enemies().size() < arena.wave_types().size():
			await get_tree().physics_frame
		wanted = arena.leader.enemy_type.id
	var chosen := arena.keep_only_enemy(wanted)
	var behind := scenario == "threat-behind"
	arena.stage_enemy(chosen, behind)
	if scenario == "enemy-gunner-one-cannon":
		chosen.destroy_module(chosen.get_weapons()[0])
	arena.camera_rig.pitch = deg_to_rad(-6.0)
	var dusty := scenario == "effects-telegraph-dust"
	for i in 600:
		if dusty and chosen.phase == EnemyRobot.Phase.TELEGRAPH:
			dusty = false
			for share in TELEGRAPH_DUST_AT:
				var at := arena.player.global_position.lerp(chosen.global_position, share) * Vector3(1.0, 0.0, 1.0)
				arena.effects.burst(&"dust_cloud", at, Vector3.UP, TELEGRAPH_DUST_SCALE)
		if not behind:
			# Keep the enemy on the crosshair, right of the robot.
			var to_enemy := chosen.get_center_global() - arena.camera_rig.camera.global_position
			# The leader's lines are seen from a little to the side, so the
			# robot does not hide the one coming straight at it.
			arena.camera_rig.yaw = atan2(-to_enemy.x, -to_enemy.z) + (0.45 if leader_scenario else 0.0)
		await get_tree().physics_frame
		# The leader's capture waits for an attack with every weapon.
		var all_weapons := not leader_scenario or chosen.attack_weapons().size() == chosen.get_weapons().size()
		if chosen.is_locked() and chosen.phase == EnemyRobot.Phase.TELEGRAPH and all_weapons:
			var glow := chosen.enemy_type.telegraph == EnemyType.Telegraph.GLOW
			if not glow or int(chosen.telegraph_time / TelegraphView.FLASH_SECONDS) % 2 == 0:
				break


## Every enemy of the wave in a row in front of the robot, each at its range,
## facing it and not attacking, with the camera on the middle of the row.
func _run_wave_scenario() -> void:
	_silence_dummy()
	var spot := arena.layout.enemy_view_spot
	arena.teleport_player(spot, 0.0)
	arena.camera_rig.pitch = deg_to_rad(-14.0)
	arena.camera_rig.spring_arm.spring_length = 10.0
	var wave := arena.get_enemies()
	for i in wave.size():
		var enemy := wave[i]
		enemy.attacks_enabled = false
		var place := spot + Vector3((i - (wave.size() - 1) * 0.5) * WAVE_SPACING, 0.0, -enemy.enemy_type.preferred_range)
		enemy.global_position = place
		enemy.rotation.y = atan2(-(spot.x - place.x), -(spot.z - place.z))
		enemy.velocity = Vector3.ZERO
		enemy.reset_physics_interpolation()


## The gunner alone, in front of the robot; it loses its left cannon cube by
## cube, which leaves scrap, then its core, which leaves the rest of its
## modules as scrap. The camera looks at the marked pieces once they lie still.
func _run_salvage_scenario() -> void:
	_silence_dummy()
	var gunner := arena.keep_only_enemy(&"gunner")
	gunner.attacks_enabled = false
	arena.stage_enemy(gunner, false)
	for i in 30:
		await get_tree().physics_frame
	var cannon := gunner.get_weapons()[0]
	while cannon.state() != RobotModule.State.DESTROYED:
		gunner.damage_cube(cannon, cannon.cubes[0], cannon.cubes[0].health)
	gunner.destroy_module(gunner.get_core())
	for i in 120:
		await get_tree().physics_frame
	# Stand back from the pieces, a little to their right, and look at them.
	var middle := Vector3.ZERO
	for piece in arena.salvage:
		middle += piece.center_global() / arena.salvage.size()
	var from_player := Vector3(middle.x, 0.0, middle.z) - Vector3(arena.player.global_position.x, 0.0, arena.player.global_position.z)
	var spot := Vector3(middle.x, 0.05, middle.z) - from_player.normalized() * 4.0 + from_player.normalized().cross(Vector3.UP) * 3.5
	var to_middle := middle - spot
	arena.teleport_player(spot, atan2(-to_middle.x, -to_middle.z))
	arena.camera_rig.yaw = atan2(-to_middle.x, -to_middle.z) - 0.6
	arena.camera_rig.pitch = deg_to_rad(-22.0)
	# Long enough for the "Wave 1" message to fade.
	capture_frames = 40


## Every enemy destroyed, so the wave is cleared, a cannon and an armour plate
## in the inventory and the workshop open, pointing with the cannon at the top
## of the armour, or behind the core.
func _run_workshop_scenario(refused: bool) -> void:
	_silence_dummy()
	for enemy in arena.get_enemies():
		enemy.destroy_module(enemy.get_core())
	for piece in arena.salvage:
		piece.queue_free()
	arena.salvage.clear()
	arena.inventory.add(&"cannon")
	arena.inventory.add(&"armor")
	arena.inventory.scrap = 14
	arena.open_workshop()
	var workshop := arena.workshop
	workshop.select(&"cannon")
	var core := workshop.preview.get_core()
	var back := core.footprint[0]
	for cell in core.footprint:
		if cell.z > back.z:
			back = cell
	if refused:
		workshop.hover_face(back, Vector3i(0, 0, 1))
	else:
		workshop.hover_face(Vector3i(-1, 5, -1), Vector3i(0, 1, 0))
	# A real mouse moving over the window would point elsewhere; the capture
	# keeps the face set here.
	workshop.set_process_unhandled_input(false)
	capture_frames = 20


## The end of a run, won or lost, with the robot and the enemies where they
## stand: the warlord's core destroyed in front of the robot in the final wave,
## or the robot's own core in wave 1. The capture comes once the game stops.
func _run_end_scenario(victory: bool) -> void:
	_silence_dummy()
	if victory:
		arena.jump_to_wave(Arena.run_waves.size())
		var warlord := arena.keep_only_enemy(&"warlord")
		warlord.attacks_enabled = false
		arena.stage_enemy(warlord, false)
		arena.camera_rig.pitch = deg_to_rad(-4.0)
		for i in 30:
			await get_tree().physics_frame
		warlord.destroy_module(warlord.get_core())
	else:
		for i in 30:
			await get_tree().physics_frame
		arena.player.destroy_module(arena.player.get_core())
	capture_frames = roundi(Arena.END_PAUSE_SECONDS * Engine.physics_ticks_per_second) + 10


## The robot stands in front of the house, right of the tall pillar, and the
## camera looks at the dummy under the house's left bay. For the collapse, the
## two front pillars of that bay break; the capture comes capture_frames later.
func _run_house_scenario(collapse: bool) -> void:
	_silence_dummy()
	var spot := Vector3(18.0, 0.05, -2.0)
	var to_dummy := Arena.DUMMY_SPAWN - spot
	arena.teleport_player(spot, atan2(-to_dummy.x, -to_dummy.z))
	arena.camera_rig.pitch = deg_to_rad(-4.0)
	for i in 30:
		await get_tree().physics_frame
	if collapse:
		for piece_name in ["Bay0GroundPillarFrontLeft", "Bay0GroundPillarFrontRight"]:
			arena.house.break_piece(arena.house.find_piece(piece_name))


## The robot faces ahead while the camera looks at the dummy off to its right,
## so a rotating joint has turned towards the crosshair. A design without a
## joint turns its whole body instead.
func _run_joint_scenario() -> void:
	var spot := Arena.DUMMY_SPAWN + Vector3(-9.0, 0.0, 4.0)
	var to_dummy := Arena.DUMMY_SPAWN - spot
	arena.teleport_player(spot, 0.0)
	arena.camera_rig.yaw = atan2(-to_dummy.x, -to_dummy.z) + 0.25
	arena.camera_rig.pitch = deg_to_rad(-14.0)
	for i in 80:
		await get_tree().physics_frame
	for shot in 2:
		arena.player.fire_once()
		for i in 6:
			await get_tree().physics_frame


static func _mean(values: PackedFloat64Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for value in values:
		total += value
	return total / values.size()


## The robot standing in the yard, turned a little left, and the camera at its
## front left looking back at it.
func _run_vehicle_standing_scenario() -> void:
	_silence_dummy()
	arena.camera_rig.force_aim = false
	var facing := deg_to_rad(25.0)
	arena.teleport_player(Vector3(4.0, 0.05, 6.0), facing)
	arena.camera_rig.yaw = facing - deg_to_rad(140.0)
	arena.camera_rig.pitch = deg_to_rad(-16.0)
	arena.camera_rig.spring_arm.spring_length = 9.5


## The vehicle standing as in vehicle-standing loses the cube at the hub of its
## front left wheel, which takes the whole wheel off as scrap. The capture comes
## WHEEL_OFF_FRAMES later: the arch is empty, and the vehicle has picked its own
## scrap up, as it does in play.
func _run_wheel_off_scenario() -> void:
	_run_vehicle_standing_scenario()
	for i in 30:
		await get_tree().physics_frame
	var vehicle := arena.player
	var front_left: RobotModule
	for module in vehicle.get_modules():
		var hub := module.footprint_center()
		if module.type.id == &"wheel" and hub.z < 0.0 and hub.x < 0.0:
			front_left = module
	for cube in front_left.cubes.duplicate():
		if cube.offset == Vector3i(0, 1, 1):
			vehicle.damage_cube(front_left, cube, cube.health)
	capture_frames = WHEEL_OFF_FRAMES


## The siege tank alone, staged as in enemy-tank but not attacking, loses the
## four cubes of one slice of its left track, which takes the whole track off as
## scrap. The robot, hidden, goes far ahead of it, so the tank drives on with its
## other track and leaves the scrap behind. The capture comes TRACK_CUT_FRAMES
## after the cut, from the tank's left, looking at the scrap and the tank.
func _run_track_cut_scenario() -> void:
	_silence_dummy()
	var tank := arena.keep_only_enemy(&"siege_tank")
	tank.attacks_enabled = false
	arena.stage_enemy(tank)
	for i in 30:
		await get_tree().physics_frame
	var left: RobotModule
	for module in tank.get_modules():
		if module.type.id == &"track" and (left == null or module.footprint_center().x < left.footprint_center().x):
			left = module
	for cube in left.cubes.duplicate():
		if cube.offset.z == 6:
			tank.damage_cube(left, cube, cube.health)
	var far := tank.global_position - tank.global_basis.z * 45.0
	var bounds := arena.layout.bounds
	far.x = clampf(far.x, bounds.position.x + 3.0, bounds.end.x - 3.0)
	far.z = clampf(far.z, bounds.position.z + 3.0, bounds.end.z - 3.0)
	arena.teleport_player(Vector3(far.x, 0.05, far.z), 0.0)
	arena.player.visible = false
	# The camera stands on the tank's left, where the track was, looking across
	# at the scrap and at the tank driving away along it.
	var scrap: Debris = arena.salvage[0]
	var side := -tank.global_basis.x
	var middle := Node3D.new()
	middle.name = "TrackCutTarget"
	arena.add_child(middle)
	arena.camera_rig.target = middle
	arena.camera_rig.pivot_height = 0.8
	arena.camera_rig.pitch = deg_to_rad(-18.0)
	arena.camera_rig.spring_arm.spring_length = 11.0
	arena.camera_rig.yaw = atan2(side.x, side.z)
	for i in TRACK_CUT_FRAMES:
		await get_tree().physics_frame
		middle.global_position = (tank.global_position + scrap.center_global()) * 0.5


## The vehicle in front of the workshop, its front turned to the camera's
## right, and the camera low down, as the look's reference render has it.
func _run_look_scenario() -> void:
	_silence_dummy()
	arena.camera_rig.force_aim = false
	var view := deg_to_rad(LOOK_VIEW_DEGREES)
	arena.teleport_player(LOOK_SPOT, view - deg_to_rad(140.0))
	arena.camera_rig.yaw = view
	arena.camera_rig.pitch = deg_to_rad(-4.0)
	arena.camera_rig.pivot_height = 1.6
	arena.camera_rig.spring_arm.spring_length = 7.5


## Frames the kit buildings as KIT_VIEWS says, and breaks or wears down
## what the scenario shows.
func _run_kit_scenario() -> void:
	_silence_dummy()
	var view: Array = KIT_VIEWS[scenario]
	# The vehicle stands in front of the workshop, to give the scale; elsewhere
	# it stays out of the way at the spawn. Placing it turns the camera after
	# it, so it comes first.
	if scenario == "kit-standing":
		arena.teleport_player(Vector3(-6.0, 0.05, -24.0), deg_to_rad(150.0))
	var middle := Node3D.new()
	middle.name = "KitTarget"
	middle.position = view[0]
	arena.add_child(middle)
	var rig := arena.camera_rig
	rig.force_aim = false
	rig.target = middle
	rig.pivot_height = 0.0
	rig.yaw = deg_to_rad(view[1])
	rig.pitch = deg_to_rad(view[2])
	rig.spring_arm.spring_length = view[3]
	var annex := arena.get_node("Annex") as Building
	match scenario:
		"kit-fragments":
			for i in 30:
				await get_tree().physics_frame
			# Broken by a shot from the yard, so its cubes fly off towards it.
			annex.break_piece(annex.find_piece("WallFront1"), Vector3(0.0, 0.0, 6.0))
			for i in 600:
				if annex.get_falling().is_empty():
					break
				await get_tree().physics_frame
			capture_frames = 0
		"kit-cracked":
			Building.batch(func() -> void:
				for piece_name in ["PillarFrontLeft", "WallFront0"]:
					var piece := annex.find_piece(piece_name)
					for cell in piece.cubes.standing_cells():
						piece.damage_cell(cell, piece.type.cube_max_health(cell) * (1.0 - KIT_WORN_TO)))
		"kit-catwalk":
			while arena.get_enemies().size() < arena.wave_types().size():
				await get_tree().physics_frame
			var tank := arena.keep_only_enemy(&"siege_tank")
			tank.attacks_enabled = false
			tank.target = null
			var catwalk := arena.get_node("Catwalk") as Building
			var under := catwalk.find_piece("CatwalkDeck").box().get_center()
			# Turned along the deck, so it is seen from the side.
			tank.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(under.x, 0.05, under.z))
			tank.reset_physics_interpolation()
			for i in 30:
				await get_tree().physics_frame
			for piece in catwalk.get_pieces():
				if piece.name.begins_with("CatwalkLeg"):
					catwalk.break_piece(piece)


## The robot fires at a piece, or at the siege tank alone, every
## EFFECT_SHOT_FRAMES physics frames for capture_frames frames, the camera
## turned each frame so the crosshair stays on it.
func _run_effects_scenario() -> void:
	_silence_dummy()
	var aim: Callable
	if scenario == "effects-sparks":
		while arena.get_enemies().size() < arena.wave_types().size():
			await get_tree().physics_frame
		var tank := arena.keep_only_enemy(&"siege_tank")
		arena.stage_enemy(tank)
		tank.attacks_enabled = false
		tank.target = null
		aim = func() -> Vector3: return tank.get_center_global() if is_instance_valid(tank) else Vector3.ZERO
	else:
		var setup: Array = EFFECT_TARGETS[scenario]
		arena.teleport_player(setup[0], deg_to_rad(setup[1]))
		var piece := (arena.get_node(setup[2]) as Building).find_piece(setup[3])
		var at: Vector3 = piece.global_transform * ((setup[4] as Vector3) * piece.type.size)
		aim = func() -> Vector3: return at
	for i in EFFECT_AIM_FRAMES + capture_frames:
		_turn_camera_to(aim.call())
		if i >= EFFECT_AIM_FRAMES and (i - EFFECT_AIM_FRAMES) % EFFECT_SHOT_FRAMES == 0:
			arena.player.fire_once()
		await get_tree().physics_frame


## The robot fires at the middle of a pillar's face, as EFFECT_TARGETS says,
## every EFFECT_SHOT_FRAMES physics frames, kept on the standing cube of the
## layer shot at nearest the middle, the camera standing free as
## CUT_PILLAR_VIEW says, until the pillar splits
## (Building.piece_split); then, when settled is set, until everything of its
## building that fell has settled, and CUT_PILLAR_DUST_FRAMES more.
func _run_cut_pillar_scenario(settled: bool) -> void:
	_silence_dummy()
	var setup: Array = EFFECT_TARGETS[scenario]
	arena.teleport_player(setup[0], deg_to_rad(setup[1]))
	var middle_of_view := Node3D.new()
	middle_of_view.name = "CutPillarTarget"
	middle_of_view.position = CUT_PILLAR_VIEW[0]
	arena.add_child(middle_of_view)
	var rig := arena.camera_rig
	rig.force_aim = false
	rig.target = middle_of_view
	rig.pivot_height = 0.0
	rig.yaw = deg_to_rad(CUT_PILLAR_VIEW[1])
	rig.pitch = deg_to_rad(CUT_PILLAR_VIEW[2])
	rig.spring_arm.spring_length = CUT_PILLAR_VIEW[3]
	var building := arena.get_node(setup[2]) as Building
	var piece := building.find_piece(setup[3])
	var middle: Vector3 = (setup[4] as Vector3) * piece.type.size
	var layer := PieceType.cell_at(middle - Vector3(0.0, 0.0, PieceType.CELL * 0.5), piece.type.size).y
	var split := [false]
	building.piece_split.connect(func(cut: BuildingPiece, parts: Array[BuildingPiece]) -> void:
		split[0] = true
		print("cut-pillar: %s split, parts %s" % [cut.name, ", ".join(parts.map(func(part: BuildingPiece) -> String: return String(part.name)))]))
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
		print("cut-pillar: fell %s" % ", ".join(bodies.map(func(body: FallingPiece) -> String: return String(body.name)))))
	var aim := func() -> Vector3:
		var best := INF
		var at := middle
		for cell in piece.cubes.standing_cells():
			var centre := PieceType.cell_center(cell, piece.type.size)
			var away := Vector2(centre.x - middle.x, centre.z - middle.z).length()
			if cell.y == layer and away < best - 1e-4:
				best = away
				at = Vector3(centre.x, centre.y, middle.z)
		return piece.global_transform * at
	var i := 0
	while not split[0] and i < EFFECT_AIM_FRAMES + CUT_PILLAR_FRAMES:
		# The robot aims and fires as its own physics frame does when the
		# player aims, at the scenario's point rather than the camera's.
		var point: Vector3 = aim.call()
		arena.player.aim_joints_at(point, get_physics_process_delta_time())
		if i >= EFFECT_AIM_FRAMES and (i - EFFECT_AIM_FRAMES) % EFFECT_SHOT_FRAMES == 0:
			arena.player.fire_weapons_at(point, Layers.PLAYER_SHOTS, true)
		await get_tree().physics_frame
		i += 1
	print("cut-pillar: %s after %d physics frames of fire" % ["split" if split[0] else "no split", i - EFFECT_AIM_FRAMES])
	if not settled:
		return
	var waited := 0
	while not building.get_falling().is_empty() and waited < CUT_PILLAR_FRAMES:
		await get_tree().physics_frame
		waited += 1
	print("cut-pillar: settled %d physics frames after the split" % waited)
	for j in CUT_PILLAR_DUST_FRAMES:
		await get_tree().physics_frame


## The robot cuts the workshop's bay 0 down, as the workshop-down scenarios
## say: it fires at each pillar of WORKSHOP_DOWN_PILLARS still standing in
## turn, at the standing cube of the layer at the middle of its height
## nearest the middle of its face towards the yard, each weapon at its own rate
## of fire, until the bay's floor falls; then it waits as the scenario says.
func _run_workshop_down_scenario() -> void:
	_silence_dummy()
	arena.teleport_player(WORKSHOP_DOWN_SPOT[0], deg_to_rad(WORKSHOP_DOWN_SPOT[1]))
	var middle_of_view := Node3D.new()
	middle_of_view.name = "WorkshopDownTarget"
	middle_of_view.position = WORKSHOP_DOWN_VIEW[0]
	arena.add_child(middle_of_view)
	var rig := arena.camera_rig
	rig.force_aim = false
	rig.target = middle_of_view
	rig.pivot_height = 0.0
	rig.yaw = deg_to_rad(WORKSHOP_DOWN_VIEW[1])
	rig.pitch = deg_to_rad(WORKSHOP_DOWN_VIEW[2])
	rig.spring_length = WORKSHOP_DOWN_VIEW[3]
	rig.spring_arm.spring_length = WORKSHOP_DOWN_VIEW[3]
	var building := arena.get_node("Workshop") as Building
	var floor_as_built := building.find_piece(WORKSHOP_DOWN_FLOOR).global_transform
	var down := [false]
	var start := Engine.get_physics_frames()
	building.piece_split.connect(func(cut: BuildingPiece, _parts: Array[BuildingPiece]) -> void:
		print("workshop-down: %s split %d physics frames in" % [cut.name, Engine.get_physics_frames() - start]))
	building.pieces_fell.connect(func(bodies: Array[FallingPiece]) -> void:
		var names := bodies.map(func(body: FallingPiece) -> String: return String(body.name))
		print("workshop-down: fell %d physics frames in: %s" % [Engine.get_physics_frames() - start, ", ".join(names)])
		if names.has(WORKSHOP_DOWN_FLOOR):
			down[0] = true)
	for pillar_name in WORKSHOP_DOWN_PILLARS:
		var piece := building.find_piece(pillar_name)
		if down[0] or piece == null:
			continue
		var middle := Vector3(0.0, 0.0, 0.5) * piece.type.size
		var layer := PieceType.cell_at(middle - Vector3(0.0, 0.0, PieceType.CELL * 0.5), piece.type.size).y
		# The robot turns where it stands to face the pillar, so it is in the
		# gun's arc.
		var to_pillar := piece.global_position - arena.player.global_position
		arena.teleport_player(arena.player.global_position, atan2(-to_pillar.x, -to_pillar.z))
		rig.yaw = deg_to_rad(WORKSHOP_DOWN_VIEW[1])
		var cut := [false]
		var on_split := func(split: BuildingPiece, _parts: Array[BuildingPiece]) -> void:
			if split == piece:
				cut[0] = true
		building.piece_split.connect(on_split)
		var i := 0
		while not cut[0] and not down[0] and i < EFFECT_AIM_FRAMES + CUT_PILLAR_FRAMES:
			var point := piece.global_transform * _nearest_in_layer(piece, middle, layer)
			arena.player.aim_joints_at(point, get_physics_process_delta_time())
			if i >= EFFECT_AIM_FRAMES:
				arena.player.fire_weapons_at(point, Layers.PLAYER_SHOTS)
			await get_tree().physics_frame
			i += 1
		building.piece_split.disconnect(on_split)
	print("workshop-down: %s %d physics frames in" % ["the floor fell" if down[0] else "the floor stands",
		Engine.get_physics_frames() - start])
	if scenario == "workshop-down-falling":
		for i in WORKSHOP_DOWN_FALL_FRAMES:
			await get_tree().physics_frame
	elif scenario == "workshop-down-settled":
		var waited := 0
		while not building.get_falling().is_empty() and waited < CUT_PILLAR_FRAMES:
			await get_tree().physics_frame
			waited += 1
		print("workshop-down: settled %d physics frames after the floor fell" % waited)
		for i in CUT_PILLAR_DUST_FRAMES:
			await get_tree().physics_frame
	var fallen := building.get_node_or_null(NodePath(WORKSHOP_DOWN_FLOOR)) as FallingPiece
	if fallen:
		var now := fallen.global_transform
		print("workshop-down: the floor's middle %.2f m lower than built, tilted %.1f degrees, settled %s" % [
			floor_as_built.origin.y - now.origin.y,
			rad_to_deg(floor_as_built.basis.y.angle_to(now.basis.y)), fallen.is_settled])


## The point a weapon aims at on a pillar, in its own frame: the centre of
## the standing cube of the layer nearest the middle of the face given, as a
## shot from aside meets the cubes in front of it first; the middle itself
## with none.
static func _nearest_in_layer(piece: BuildingPiece, middle: Vector3, layer: int) -> Vector3:
	var best := INF
	var at := middle
	for cell in piece.cubes.standing_cells():
		var centre := PieceType.cell_center(cell, piece.type.size)
		var away := Vector2(centre.x - middle.x, centre.z - middle.z).length()
		if cell.y == layer and away < best - 1e-4:
			best = away
			at = centre
	return at


## Turns the camera so its view ray passes through a point.
func _turn_camera_to(point: Vector3) -> void:
	var rig := arena.camera_rig
	var to_point := point - rig.camera.global_position
	rig.yaw = atan2(-to_point.x, -to_point.z)
	rig.pitch = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


## The vehicle drives from where RAM_DRIVES says, W held for capture_frames
## physics frames, into what is ahead of it; each ram is printed with the
## physics frame it came after the start. In ram, a siege tank, not attacking,
## stands side on beyond the fence.
func _run_ram_scenario() -> void:
	var drive: Array = RAM_DRIVES[scenario]
	if drive[4] != null:
		while arena.get_enemies().size() < arena.wave_types().size():
			await get_tree().physics_frame
		var tank := arena.keep_only_enemy(&"siege_tank")
		tank.attacks_enabled = false
		tank.target = null
		tank.global_transform = Transform3D(Basis.IDENTITY, drive[4])
		tank.velocity = Vector3.ZERO
		tank.reset_physics_interpolation()
	var start := Engine.get_physics_frames()
	arena.player.rammed.connect(func(collider: Object, _at: Vector3, normal: Vector3, velocity: Vector3, blow: float) -> void:
		print("ram %d frames in: %s at %.1f m/s, a blow of %.1f" % [
			Engine.get_physics_frames() - start, (collider as Node).name, velocity.dot(-normal), blow]))
	await _run_vehicle_drive_scenario([[[InputActions.MOVE_FORWARD], capture_frames]],
		[RAM_VIEW_FOLLOW, deg_to_rad(drive[2]), deg_to_rad(drive[3])], drive[0], deg_to_rad(drive[1]))


## Drives the robot from the spawn, or from a spot at a heading, with the keys
## held in turn, the camera turning after its heading as the view says: how
## fast, from where, and looking down how steeply, -15 degrees when it does not
## say. The last keys are still held when it returns.
func _run_vehicle_drive_scenario(keys: Array, view: Array, at := Vector3.INF, heading := 0.0) -> void:
	_silence_dummy()
	arena.camera_rig.force_aim = false
	arena.teleport_player(arena.layout.player_spawn if not at.is_finite() else at, heading)
	arena.camera_rig.yaw = heading + float(view[1])
	arena.camera_rig.pitch = float(view[2]) if view.size() > 2 else deg_to_rad(-15.0)
	arena.camera_rig.spring_arm.spring_length = 10.5
	var held: Array = []
	for step: Array in keys:
		for action: StringName in held:
			Input.action_release(action)
		held = step[0]
		for action: StringName in held:
			Input.action_press(action)
		for i: int in step[1]:
			await get_tree().physics_frame
			var follow := 1.0 - exp(-float(view[0]) * get_physics_process_delta_time())
			arena.camera_rig.yaw = lerp_angle(arena.camera_rig.yaw, arena.player.rotation.y + float(view[1]), follow)


## Keeps the dummy, if the level has one, from firing.
func _silence_dummy() -> void:
	if arena.dummy:
		arena.dummy.fire_enabled = false


## Destroys the cubes of a dummy's module whose cells match.
func _shoot_off(module: RobotModule, matches: Callable) -> void:
	for cube in module.cubes.duplicate():
		if matches.call(cube.cell):
			arena.dummy.damage_cube(module, cube, cube.health)
