class_name FiringSpotSearch
extends RefCounted

## Looks for the nearest place an enemy can drive to and fire at its target
## from. It spreads out from the enemy over a square grid, cell by cell where
## the hull has room, and ends at the first cell in range with a clear line.
## With no such cell it ends at the reached cell nearest to the target, so the
## enemy at least closes in. For an enemy with no weapon left, a place to fire
## from is one to charge from (EnemyRobot.can_fire_from). The world changes as it is shot, so nothing is kept
## between searches; advance() does a few cells a step, to spread the cost.

## Side of a cell, in metres.
const CELL := 2.0
## A search ends after this many cells: more than the district's floor has.
const MAX_CELLS := 2500
## Room kept at each side of the hull, in metres.
const MARGIN := 0.5
## Nearer than this to where it starts, the hull needs no margin, so that an
## enemy pressed against something finds a way out.
const WAY_OUT := 4.0
## How far above the ground it looks for obstacles, in metres.
const LIFT := 0.3
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

## The places to drive to in order, once done; empty when there is none.
var path: Array[Vector3] = []
## True when the path ends where it can fire.
var found := false
var cells_seen := 0

var _enemy: EnemyRobot
var _avoid: Dictionary
var _from := {}
var _queue: Array[Vector2i] = []
var _next := 0
var _start: Vector2i
var _nearest: Vector2i
var _nearest_distance := INF
var _room := PhysicsShapeQueryParameters3D.new()
var _tight := PhysicsShapeQueryParameters3D.new()


## avoid holds, as keys, cells the enemy could not get to before.
func _init(enemy: EnemyRobot, avoid: Dictionary) -> void:
	_enemy = enemy
	_avoid = avoid
	var bounds := enemy.get_bounds()
	var half_width := minf(bounds.size.x, bounds.size.z) * 0.5
	for query: PhysicsShapeQueryParameters3D in [_room, _tight]:
		var shape := CylinderShape3D.new()
		shape.radius = half_width + (MARGIN if query == _room else 0.0)
		shape.height = maxf(bounds.size.y - LIFT, 0.1)
		query.shape = shape
		query.collision_mask = enemy.collision_mask
		query.exclude = [enemy.get_rid()]
	_start = cell_of(enemy.global_position)
	_nearest = _start
	_from[_start] = _start
	_queue.append(_start)


static func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / CELL), roundi(at.z / CELL))


## Looks at that many more cells; true once the search is over.
func advance(cells: int) -> bool:
	for i in cells:
		if _next >= _queue.size() or cells_seen >= MAX_CELLS:
			_end_at(_nearest)
			return true
		var cell := _queue[_next]
		_next += 1
		cells_seen += 1
		var at := place_of(cell)
		if cell != _start and _enemy.can_fire_from(at):
			found = true
			_end_at(cell)
			return true
		var distance := at.distance_squared_to(_enemy.target.global_position)
		if distance < _nearest_distance:
			_nearest_distance = distance
			_nearest = cell
		for step in NEIGHBOURS:
			var next := cell + step
			if not _from.has(next) and not _avoid.has(next) and _has_room(next):
				_from[next] = cell
				_queue.append(next)
	return false


func place_of(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL, _enemy.global_position.y, cell.y * CELL)


func _has_room(cell: Vector2i) -> bool:
	var at := place_of(cell)
	var query := _tight if at.distance_to(_enemy.global_position) < WAY_OUT else _room
	query.transform.origin = at + Vector3.UP * (LIFT + (query.shape as CylinderShape3D).height * 0.5)
	return _enemy.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _end_at(cell: Vector2i) -> void:
	while cell != _start:
		path.push_front(place_of(cell))
		cell = _from[cell]
