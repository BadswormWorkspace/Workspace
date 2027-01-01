class_name DriveSounds
extends Node3D

## The engine and the tracks of every tracked machine, the player's and the
## enemies' (#348). Each has three loops where it stands: the engine idling,
## the engine under load, and the tracks. How hard the engine works (load) goes
## from the idle's loop to the other and raises their pitch; how fast the
## tracks go (motion) is how loud and how high they are. A machine that turns
## where it stands moves its tracks too. A destroyed one falls silent.
##
## The loops come in versions (VERSIONS), for the owner to choose between while
## playing: B goes to the next, and a label says which is on, as for the gun's
## (ImpactSounds). The choice stays across a restart, not across a start.
##
## The files are not in the repository (projects/scrap-arena/audio/README.md,
## made by audio/build_engine.py): a loop whose file is not here is silent.

const VERSIONS := ImpactSounds.VERSIONS
## Where each version's loops are, %s being the loop.
const FILES: Array[String] = [
	"res://data/audio/tank/a/%s.wav",
	"res://data/audio/tank/b/%s.wav",
	"res://data/audio/library/tank_c_%s.wav",
]
const LOOPS: Array[StringName] = [&"idle", &"load", &"tracks"]
## The level of the engine and of the tracks in the mix, in dB: under the guns.
const ENGINE_DB := -9.0
const TRACKS_DB := -11.0
## Within this distance, in metres, a machine is at full level, and this is how
## far it is heard.
const UNIT_SIZE := 12.0
const MAX_DISTANCE := 120.0
## The pitch of the engine at no load and at full load, and of the tracks at
## their slowest and fastest.
const ENGINE_PITCH := Vector2(0.9, 1.25)
const TRACKS_PITCH := Vector2(0.6, 1.15)
## How far, per second, the load may rise and fall: an engine takes its revs up
## faster than it lets them go.
const LOAD_RISE := 2.5
const LOAD_FALL := 1.2
## The same for the tracks' motion, either way.
const MOTION_CHANGE := 5.0
## The share of full motion of a machine turning as fast as it can on the spot.
const TURN_MOTION := 0.6
## What speeding up adds to the load, at the machine's full acceleration.
const PULL := 0.4
## A loop quieter than this is not heard at all.
const SILENT_DB := -80.0

## Which of VERSIONS is on. Every start is on B, the real tank's, which the
## owner accepted whole (idle, load and tracks) in the audio review.
static var version := 1

## The loops of each version, by loop; none where its file is not here.
var loops: Array[Dictionary] = []

var _machines: Array[Machine] = []
var _label := VersionLabel.new(1)


## One machine followed, and its loops once it is known to run on tracks.
class Machine:
	var body: RobotBody
	var players := {}
	var load := 0.0
	var motion := 0.0
	var speed := 0.0
	var yaw := 0.0
	## Its own pitch, a little off, so that two machines do not beat as one.
	var tune := 1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for path in FILES:
		var found := {}
		for loop in LOOPS:
			var file := path % loop
			if ImpactSounds.is_here(file):
				found[loop] = load(file)
		loops.append(found)
	InputActions.ensure()
	add_child(_label)
	use_version(version)


func _unhandled_key_input(event: InputEvent) -> void:
	# A key held down repeats as echoes, which is_action_pressed leaves out.
	if event.is_action_pressed(InputActions.NEXT_ENGINE_SOUND):
		use_version(version + 1)
		get_viewport().set_input_as_handled()


## Puts on a version of the loops, counting round.
func use_version(number: int) -> void:
	version = wrapi(number, 0, VERSIONS.size())
	_label.show_text("Engine sound: %s  [B]" % VERSIONS[version])
	for machine in _machines:
		for loop: StringName in machine.players:
			_put_on(machine.players[loop], loop)


## Follows a machine from now on; it sounds if it runs on tracks.
func follow(body: RobotBody) -> void:
	var machine := Machine.new()
	machine.body = body
	machine.tune = randf_range(0.96, 1.04)
	_machines.append(machine)


## The players of a machine, by loop; empty if it makes no sound.
func players_of(body: RobotBody) -> Dictionary:
	for machine in _machines:
		if machine.body == body:
			return machine.players
	return {}


## How hard a machine's engine works, and how fast its tracks go, from 0 to 1.
func load_of(body: RobotBody) -> float:
	for machine in _machines:
		if machine.body == body:
			return machine.load
	return 0.0


func motion_of(body: RobotBody) -> float:
	for machine in _machines:
		if machine.body == body:
			return machine.motion
	return 0.0


func _physics_process(delta: float) -> void:
	for i in range(_machines.size() - 1, -1, -1):
		var machine := _machines[i]
		# Gone, or gone from the tree for good, or destroyed: silent for ever.
		if not is_instance_valid(machine.body) or machine.body.is_queued_for_deletion() or not machine.body.alive:
			for player: AudioStreamPlayer3D in machine.players.values():
				player.queue_free()
			_machines.remove_at(i)
		elif machine.body.is_inside_tree() and machine.body.get_handling() == ModuleType.Handling.TRACKS:
			_drive(machine, delta)


func _drive(machine: Machine, delta: float) -> void:
	var body := machine.body
	if machine.players.is_empty():
		_start(machine)
	var velocity := body.get_real_velocity()
	var speed := Vector2(velocity.x, velocity.z).length()
	var yaw := body.global_rotation.y
	var turned := absf(angle_difference(machine.yaw, yaw)) / delta
	var turn_rate := deg_to_rad(body.get_hull_turn_rate_degrees())
	var motion := clampf(maxf(speed / maxf(body.get_top_speed(), 0.1),
		TURN_MOTION * turned / maxf(turn_rate, 0.1)), 0.0, 1.0)
	var pull := clampf((speed - machine.speed) / delta / maxf(body.get_acceleration(), 0.1), 0.0, 1.0)
	var load := clampf(motion + PULL * pull, 0.0, 1.0)
	machine.speed = speed
	machine.yaw = yaw
	machine.motion = move_toward(machine.motion, motion, MOTION_CHANGE * delta)
	machine.load = move_toward(machine.load, load, (LOAD_RISE if load > machine.load else LOAD_FALL) * delta)
	var pitch := lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, machine.load) * machine.tune
	# At equal power: the two loops of the engine are never both full or both low.
	_set_player(machine.players[&"idle"], body, ENGINE_DB, cos(machine.load * PI / 2.0), pitch)
	_set_player(machine.players[&"load"], body, ENGINE_DB, sin(machine.load * PI / 2.0), pitch)
	_set_player(machine.players[&"tracks"], body, TRACKS_DB, clampf(machine.motion * 3.0, 0.0, 1.0),
		lerpf(TRACKS_PITCH.x, TRACKS_PITCH.y, machine.motion) * machine.tune)


func _set_player(player: AudioStreamPlayer3D, body: Node3D, db: float, gain: float, pitch: float) -> void:
	player.global_position = body.global_position
	player.pitch_scale = pitch
	player.volume_db = db + linear_to_db(gain) if gain > 0.001 else SILENT_DB


func _start(machine: Machine) -> void:
	machine.yaw = machine.body.global_rotation.y
	for loop in LOOPS:
		var player := AudioStreamPlayer3D.new()
		player.bus = ImpactSounds.BUS
		player.unit_size = UNIT_SIZE
		player.max_distance = MAX_DISTANCE
		player.volume_db = SILENT_DB
		add_child(player)
		machine.players[loop] = player
		_put_on(player, loop)


## Gives a player the loop of the version on, from a point of it chosen by chance.
func _put_on(player: AudioStreamPlayer3D, loop: StringName) -> void:
	player.stop()
	player.stream = loops[version].get(loop)
	if player.stream:
		player.play(randf() * player.stream.get_length())
