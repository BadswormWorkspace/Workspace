class_name StandInField
extends Node3D

## The buildings of a level that stand in for real ones while they are far from
## the player (StandIn), and the radius inside which every building must be
## real (cube structures plan 1c, D2 and D3). In this plan only the scale
## bench uses it (D1).
##
## A stand-in is queued when its box comes within the radius and LEAD of the
## player, in plan view, and stays queued. Each frame the field works on the
## nearest one queued, piece after piece, for budget_ms (D5): it builds
## the real building from the stand-in's placements, hidden, while the
## stand-in is still drawn, and in the frame the last piece is added it shows
## the building and frees the stand-in. LEAD is what gives it the time: no
## stand-in may be within the radius itself at any frame. A building made real
## never goes back to a stand-in (D6). A level that moves the player at once,
## rather than driving them, calls make_real_within first (D7).

## A building became real: shown, its stand-in gone, the last of buildings.
signal became_real(building: Building)

## What a blast or a fire reaches beyond the farthest shot, in metres: the
## largest blast radius in the chains plan's first values, the storage tank's
## 8 m, plus the largest spread radius there, rubber's 2.5 m
## (docs/scrap-arena/chains-plan.md). The only blast in the game yet, the
## cannon shell's, reaches 2 m; the chains plan on cubes replaces this with the
## largest radius in its reaction data.
const BLAST_AND_FIRE_MARGIN := 10.5
## The enemy types, read as ModuleCatalog reads its folder.
const ENEMIES_DIR := "res://data/enemies"
## How far beyond the radius a stand-in is queued, in metres, so it is real by
## the time the radius reaches it: two lots and two streets of the scale bench.
## It grows by 52 m, one of each, whenever a run finds a stand-in within the
## radius (D3), and has once: at 52 m, the first value, a drive over the whole
## 1000 m city at 38.9 m/s in steps of 1/60 s found one as near as 280.0 m, the
## radius 325.5 m; at 104 m the nearest was at 384.5 m
## (projects/scrap-arena/evidence/cubes-stage-2.md).
const LEAD := 104.0
## The work of a frame after which the field begins no other piece, in
## milliseconds, for a frame of BUDGET_STEP or less and a building far from the
## radius (budget_ms). A first value (D5), part of what the scale bench's
## slowest p95 leaves under 16.7 ms.
const REAL_BUDGET_MS := 3.0
## The longest frame that has only REAL_BUDGET_MS, in seconds: the step LEAD was
## chosen with. A longer one has as many times more as it is longer. With the
## same budget for every frame a slower machine had less time for each metre
## driven, and a stand-in came within the radius (issue #206).
const BUDGET_STEP := 1.0 / 60.0
## The frame, in seconds, from which the budget grows no more: 15 frames a
## second. Without it one long frame, as on a hitch, would make the next long.
const LONGEST_STEP := 4.0 * BUDGET_STEP

## The enemy types of ENEMIES_DIR, kept so the radius, computed every frame,
## does not read their files again: the files do not change while the game
## runs. Their values are read at each call.
static var _enemies: Array[EnemyType] = []

## Whom the buildings are made real for: the vehicle, or a bench's camera.
## Without one the field queues and builds nothing.
var player: Node3D
## The radius to use instead of real_radius(), in metres, as for a test's
## smaller city; below 0, none.
var real_radius_override := -1.0
## The lead to use instead of LEAD, in metres, as for a test's smaller city;
## below 0, none.
var lead_override := -1.0
## The real buildings, in the order they became real.
var buildings: Array[Building] = []
## The stand-ins left, the one being made real among them.
var stand_ins: Array[StandIn] = []
## The time of the field's work in the last frame, in microseconds: the
## radius, the queue, the pieces added and the swaps.
var last_frame_us := 0
## The budget the last frame ended on, in milliseconds (budget_ms): that of the
## last building it worked on.
var last_budget_ms := 0.0
## How many pieces the last frame added, how far into its work it began the
## last of them and how long that one took, in microseconds; 0 with none.
var last_frame_pieces := 0
var last_piece_at_us := 0
var last_piece_us := 0
## The piece the last frame took longest to add, not always its last: how long
## it took, in microseconds, 0 with none; the name of its building; and its
## placement, with its name and type (StandIn.placements), which stays the last
## one's in a frame that adds none.
var slowest_piece_us := 0
var slowest_piece_building := &""
var slowest_piece := {}

## The stand-ins queued, as a set.
var _queued := {}
## The buildings begun, by their stand-in: each hidden, with the first of its
## stand-in's pieces. More than one when a nearer stand-in is queued before
## one is finished.
var _begun := {}


## Adds a stand-in to the field, as its child.
func add_stand_in(stand_in: StandIn) -> void:
	assert(not stand_in.placements.is_empty(), "%s: a stand-in without pieces" % stand_in.name)
	stand_ins.append(stand_in)
	add_child(stand_in)


## Makes every stand-in whose box is within radius of point, in plan view,
## real and shown before it returns, however long that takes: for a player
## moved at once (D7), or for anything that is about to damage beyond the
## radius. Nearest first; one begun over frames is finished. The field must be
## in the tree, on ground already there (Building.add_piece). Its time is not
## in last_frame_us.
func make_real_within(point: Vector3, radius: float) -> void:
	var stand_in := _nearest(stand_ins, point)
	while stand_in and plan_distance(stand_in.box(), point) <= radius:
		while not _add_next_piece(stand_in):
			pass
		_swap(stand_in)
		stand_in = _nearest(stand_ins, point)


## The radius the field keeps free of stand-ins: real_radius(), or
## real_radius_override.
func radius_in_use() -> float:
	return real_radius_override if real_radius_override >= 0.0 else real_radius()


## How near the player a stand-in is queued: the radius (radius_in_use) and
## LEAD, or lead_override. A level that moves the player at once makes real
## within it (D7).
func reach_in_use() -> float:
	return radius_in_use() + (lead_override if lead_override >= 0.0 else LEAD)


func _process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	last_frame_pieces = 0
	last_piece_at_us = 0
	last_piece_us = 0
	slowest_piece_us = 0
	if is_instance_valid(player):
		_work(started, player.global_position, delta)
	last_frame_us = Time.get_ticks_usec() - started


## A frame's work, begun at started: queues what came near point, then adds
## pieces to the nearest building queued, and to the next, until the work has
## taken budget_ms. The first piece is added whatever the time, so the queue
## always moves.
func _work(started: int, point: Vector3, delta: float) -> void:
	var radius := radius_in_use()
	var reach := reach_in_use()
	for stand_in in stand_ins:
		if not _queued.has(stand_in) and plan_distance(stand_in.box(), point) <= reach:
			_queued[stand_in] = true
	while not _queued.is_empty():
		var head := _nearest(_queued.keys(), point)
		last_budget_ms = budget_ms(delta, plan_distance(head.box(), point) - radius, reach - radius)
		var whole := false
		while not whole:
			var at := Time.get_ticks_usec() - started
			if last_frame_pieces > 0 and at >= last_budget_ms * 1000.0:
				return
			whole = _add_next_piece(head)
			last_frame_pieces += 1
			last_piece_at_us = at
			last_piece_us = Time.get_ticks_usec() - started - at
			if last_piece_us > slowest_piece_us:
				slowest_piece_us = last_piece_us
				slowest_piece_building = head.name
				slowest_piece = head.placements[_begun[head][1] - 1]
		_swap(head)


## The budget of a frame delta seconds long that works on a building margin
## metres outside the radius, queued lead metres outside it, in milliseconds:
## REAL_BUDGET_MS, longer with the frame from BUDGET_STEP to LONGEST_STEP and,
## within half the lead, as many times longer as the margin is shorter than
## that. At the radius it has no end: a long frame is better than a stand-in
## that something can reach, however slow the machine.
static func budget_ms(delta: float, margin: float, lead: float) -> float:
	if margin <= 0.0:
		return INF
	return REAL_BUDGET_MS * clampf(delta, BUDGET_STEP, LONGEST_STEP) / BUDGET_STEP * maxf(lead / 2.0 / margin, 1.0)


## Adds the next piece of a stand-in's building, begun hidden if it is the
## first, and returns whether it was the last. The pieces are added as
## build_from adds them, one at a time: the building is the same.
func _add_next_piece(stand_in: StandIn) -> bool:
	if not _begun.has(stand_in):
		var begun := Building.new()
		begun.visible = false
		add_child(begun)
		_begun[stand_in] = [begun, 0]
	var progress: Array = _begun[stand_in]
	var building: Building = progress[0]
	var next: int = progress[1]
	building.build_from(stand_in.placements.slice(next, next + 1))
	progress[1] = next + 1
	return next + 1 == stand_in.placements.size()


## Shows a stand-in's building, whole, and frees the stand-in, whose name the
## building takes. Freed here, not queued: the frame that shows the building
## has no stand-in in the tree, and the time it takes counts as the field's.
func _swap(stand_in: StandIn) -> void:
	var building: Building = _begun[stand_in][0]
	var building_name := stand_in.name
	_begun.erase(stand_in)
	_queued.erase(stand_in)
	stand_ins.erase(stand_in)
	stand_in.free()
	building.name = building_name
	building.visible = true
	buildings.append(building)
	became_real.emit(building)


## The nearest of some stand-ins to a point, in plan view, the first of those
## as near; null with none.
static func _nearest(among: Array, point: Vector3) -> StandIn:
	var nearest: StandIn = null
	var least := INF
	for stand_in: StandIn in among:
		var distance := plan_distance(stand_in.box(), point)
		if distance < least:
			least = distance
			nearest = stand_in
	return nearest


## How far a box is from a point in plan view, in metres: 0 over the box.
static func plan_distance(box: AABB, point: Vector3) -> float:
	var end := box.end
	return Vector2(maxf(maxf(box.position.x - point.x, point.x - end.x), 0.0),
		maxf(maxf(box.position.z - point.z, point.z - end.z), 0.0)).length()


## The farthest a damaging thing can reach from the player, in metres,
## computed from the data at each call (D2): the fastest shot of every module
## type in ModuleCatalog for the projectiles' lifetime (ProjectileSystem.LIFETIME),
## plus the farthest an enemy type attacks from (an enemy's shot starts up to
## there from the player and flies toward and past them), plus
## BLAST_AND_FIRE_MARGIN.
static func real_radius() -> float:
	var speed := 0.0
	for type in ModuleCatalog.all_types():
		speed = maxf(speed, type.projectile_speed)
	return speed * ProjectileSystem.LIFETIME + _farthest_attack() + BLAST_AND_FIRE_MARGIN


## The highest max_attack_range of the enemy types in ENEMIES_DIR.
static func _farthest_attack() -> float:
	if _enemies.is_empty():
		_load_enemies()
	var reach := 0.0
	for enemy in _enemies:
		reach = maxf(reach, enemy.max_attack_range)
	return reach


## Loads the enemy types of ENEMIES_DIR. Exported builds list resources as
## "<name>.tres.remap".
static func _load_enemies() -> void:
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var enemy := load(ENEMIES_DIR.path_join(file_name)) as EnemyType
		if enemy == null:
			push_error("Not an EnemyType: %s" % file_name)
			continue
		_enemies.append(enemy)
