extends SceneTree

## How much damage the workshop's collapse deals (measurement 3 of
## docs/scrap-arena/landing-damage-design.md, issue #162): the damage_dealt of
## its falling parts, summed, and what a robot standing beside it loses. The
## ground storey goes in one batch, as --bench-collapse breaks it. Physics only,
## from the game folder:
##   godot --headless --path . -s res://tests/measure_collapse_damage.gd
## Compare two versions of the game by running it in each.

const SECONDS := 15.0
## The robot's distance from the building's wall, in metres.
const DISTANCES: Array[float] = [-3.0, 0.0, 1.5]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	for design: String in ["vehicle", "tank"]:
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			for distance in DISTANCES:
				await _collapse(design, side, distance)
	quit()


func _collapse(design: String, side: Vector3, distance: float) -> void:
	seed(93)
	Arena.player_design_path = "res://data/robots/%s.tres" % design
	var arena: Arena = load("res://scenes/district.tscn").instantiate()
	root.add_child(arena)
	await _frames(60)
	var building := arena.layout.largest_building
	var box := ScaleBench.box_of(building)
	var robot := arena.player
	var half := absf(side.dot(box.size)) * 0.5
	var at := box.get_center() + side * (half + distance + robot.get_bounds().size.x * 0.5)
	robot.controls = RobotControls.new()
	arena.teleport_player(Vector3(at.x, 0.05, at.z), 0.0 if side.x != 0.0 else PI * 0.5)
	await _frames(10)
	var before := _health(robot)
	# In an array, for the lambda to add to it.
	var parts: Array[FallingPiece] = []
	building.pieces_fell.connect(func(fell: Array[FallingPiece]) -> void: parts.append_array(fell))
	Building.batch(func() -> void:
		for piece in building.ground_pieces():
			building.break_piece(piece))
	var dealt := {}
	for i in int(SECONDS * Engine.physics_ticks_per_second):
		await physics_frame
		for part in parts:
			if is_instance_valid(part):
				dealt[part.get_instance_id()] = part.damage_dealt
	var total: float = dealt.values().reduce(func(sum: float, damage: float) -> float: return sum + damage, 0.0)
	print("%s %s of the workshop, %.1f m from it: the parts deal %.0f, it loses %.0f of %.0f%s" % [
		design, {Vector3.LEFT: "west", Vector3.RIGHT: "east", Vector3.FORWARD: "north", Vector3.BACK: "south"}[side], distance,
		total, before - _health(robot), before, "" if robot.alive else ", destroyed"])
	arena.free()
	paused = false
	await _frames(2)


func _health(robot: RobotBody) -> float:
	var health := 0.0
	for module in robot.get_modules():
		for cube in module.cubes:
			health += cube.health
	return health


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
