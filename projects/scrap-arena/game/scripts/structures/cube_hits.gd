class_name CubeHits
extends RefCounted

## How a hit reaches a piece's cubes, by the robots' rule (HoleRule): it
## damages the cube it enters, and what is left goes on to the standing cubes
## nearest the entry point, until it runs out. Each cube destroyed flies off
## as a CubeFragment where it was. The holder is the node the cubes are drawn
## and collided under (a BuildingPiece, or the FallingPiece it fell as), its
## model space the cubes' space.

## Weighted distances (HoleRule.distance) closer than this are a tie, and the
## cube first in cube_cells order is the nearer: the same hit digs the same
## hole every time.
const TIE := 1e-4

## The physics frame the spawn budget counts for, and the fragments spawned in
## it, across every piece and holder (see budget_left).
static var _budget_frame := -1
static var _budget_spawned := 0


## Deals a hit of damage at hit_position, in the world, travelling at
## velocity, to the cubes of view under holder. The entry cube is the one that
## holds hit_position moved HoleRule.PROBE along the shot, in the holder's
## space; damage left once it is destroyed goes to the standing cubes nearest
## the entry point by HoleRule.distance, within HoleRule.REACH, one after the
## other. Returns the cells destroyed, in the order they went; each flies off
## (fly_off), pushed along the shot.
static func take_hit(holder: Node3D, view: PieceView, damage: float, hit_position: Vector3, velocity: Vector3) -> Array[Vector3i]:
	var destroyed: Array[Vector3i] = []
	if damage <= 0.0:
		return destroyed
	var size := view.type.size
	var direction := (holder.global_basis.inverse() * velocity).normalized()
	var entry := holder.to_local(hit_position) + direction * HoleRule.PROBE
	var left := damage
	var first := PieceType.cell_at(entry, size)
	if view.is_standing(first):
		left -= _deal(view, first, left, destroyed)
	if left > 0.0:
		for cell in _nearest(view, entry, direction):
			if left <= 0.0:
				break
			left -= _deal(view, cell, left, destroyed)
	fly_off(holder, view, destroyed, velocity)
	return destroyed


## Sends destroyed cubes of view under holder off as fragments, pushed by
## push: at once, or at the end of the batch when inside one (Building.batch),
## so a batch throws at most CubeFragment.MAX_ALIVE for a piece (D14) and
## shares the frame's budget among its pieces in its order (budget_left).
static func fly_off(holder: Node3D, view: PieceView, cells: Array[Vector3i], push: Vector3) -> void:
	if cells.is_empty():
		return
	if Building.is_batching():
		Building.hold_fragments(holder, view, cells, push)
		return
	var pushes: Array[Vector3] = []
	pushes.resize(cells.size())
	pushes.fill(push)
	throw(holder, view, cells, pushes)


## Throws a CubeFragment for each cube at cells, showing the cube's mesh
## where it was in holder, leaving along its push at RobotBody.FRAGMENT_SPEED,
## its wear pinned where the cube stood (BuildingPiece.pin_wear at
## rest_frame * cube_transform). Each weighs the holder's mass over its cubes
## as built. Which cubes fly: those of flying (D14: every k-th in cube_cells
## order over CubeFragment.MAX_ALIVE cubes), then no more than share, when
## given, and than the physics frame's budget left (budget_left), every k-th
## of them again; the others vanish without a fragment. Outside a batch the
## budget goes first come, first served.
static func throw(holder: Node3D, view: PieceView, cells: Array[Vector3i], pushes: Array[Vector3], share := -1) -> void:
	var parent := _parent_of(holder)
	if parent == null or not parent.is_inside_tree():
		return
	var allowed := budget_left() if share < 0 else mini(share, budget_left())
	var order := _every_kth(flying(cells), allowed)
	var per_cube := _mass_of(holder) / maxf(view.type.cube_pieces().size(), 1.0)
	var frame := holder.global_transform
	if holder is BuildingPiece:
		frame = (holder as BuildingPiece).rest_frame
	elif holder is FallingPiece:
		frame = (holder as FallingPiece).rest_frame
	for i: int in order:
		var mesh := view.cube_mesh(cells[i])
		if mesh == null:
			continue
		var local := view.cube_transform(cells[i])
		var velocity := pushes[i].normalized() * RobotBody.FRAGMENT_SPEED if not pushes[i].is_zero_approx() else Vector3.ZERO
		var fragment := CubeFragment.spawn(parent, holder.global_transform * local, mesh, velocity, per_cube, PieceType.CELL)
		BuildingPiece.pin_wear(fragment.view, frame * local)
		_budget_spawned += 1


## The indices of cells whose cubes may fly by D14, in the order they fly:
## all of them, as given, up to CubeFragment.MAX_ALIVE; over it, every k-th
## in cube_cells order, k the fewest that keeps them under the cap.
static func flying(cells: Array[Vector3i]) -> Array:
	var order := range(cells.size())
	if cells.size() <= CubeFragment.MAX_ALIVE:
		return order
	order.sort_custom(func(a: int, b: int) -> bool: return _before(cells[a], cells[b]))
	return _every_kth(order, CubeFragment.MAX_ALIVE)


## How many more fragments may be spawned in this physics frame: a budget of
## CubeFragment.MAX_ALIVE across every piece and holder, counted afresh each
## physics frame, so many pieces breaking at once spawn no more bodies than
## the scene keeps alive (an implementation choice under D14, which caps each
## piece).
static func budget_left() -> int:
	var frame := Engine.get_physics_frames()
	if frame != _budget_frame:
		_budget_frame = frame
		_budget_spawned = 0
	return maxi(CubeFragment.MAX_ALIVE - _budget_spawned, 0)


## The frame's budget left shared among pieces that want counts fragments, in
## the order given (a batch's): each its count when they fit, else its part
## of the budget in proportion to its count, rounded down, the fragments that
## rounding leaves given one each to the first pieces short of their count.
static func share_budget(counts: Array[int]) -> Array[int]:
	var budget := budget_left()
	var total := 0
	for count in counts:
		total += count
	var shares: Array[int] = counts.duplicate()
	if total <= budget:
		return shares
	var given := 0
	for i in counts.size():
		shares[i] = floori(float(budget) * counts[i] / total)
		given += shares[i]
	for i in counts.size():
		if given >= budget:
			break
		if shares[i] < counts[i]:
			shares[i] += 1
			given += 1
	return shares


## Every k-th of order, k the fewest that leaves at most cap; none for a cap
## of 0 or less.
static func _every_kth(order: Array, cap: int) -> Array:
	if cap <= 0:
		return []
	if order.size() <= cap:
		return order
	var step := ceili(float(order.size()) / cap)
	var picked := []
	for n in range(0, order.size(), step):
		picked.append(order[n])
	return picked


## Damages a cube and returns how much of the damage it used up, noting it
## among the destroyed when it goes.
static func _deal(view: PieceView, cell: Vector3i, amount: float, destroyed: Array[Vector3i]) -> float:
	var used := view.damage(cell, amount)
	if not view.is_standing(cell):
		destroyed.append(cell)
	return used


## The standing cubes within HoleRule.REACH of an entry point, nearest first
## (ties within TIE in cube_cells order).
static func _nearest(view: PieceView, entry: Vector3, direction: Vector3) -> Array[Vector3i]:
	var size := view.type.size
	var cells := view.standing_cells()
	var near := []
	for i in cells.size():
		var distance := HoleRule.distance(PieceType.cell_center(cells[i], size) - entry, direction, PieceType.CELL)
		if distance <= HoleRule.REACH:
			near.append([snappedf(distance, TIE), i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	var nearest: Array[Vector3i] = []
	for entry_near: Array in near:
		nearest.append(cells[entry_near[1]])
	return nearest


## Whether a cell comes before another in cube_cells order: by y, then z, then x.
static func _before(a: Vector3i, b: Vector3i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	if a.z != b.z:
		return a.z < b.z
	return a.x < b.x


## Where the fragments go: beside the holder's building, as rubble did, or
## beside the holder.
static func _parent_of(holder: Node3D) -> Node:
	var piece := holder as BuildingPiece
	if piece and piece.building:
		return piece.building.get_parent()
	var body := holder as FallingPiece
	if body and body.building:
		return body.building.get_parent()
	return holder.get_parent()


## The holder's mass as built: a piece's or part's whole piece's, standing or
## falling (its mass shrinks as its cubes go, D6), so each fragment weighs one
## cube's share.
static func _mass_of(holder: Node3D) -> float:
	if holder is BuildingPiece:
		return (holder as BuildingPiece).built_mass()
	if holder is FallingPiece:
		return (holder as FallingPiece).built_mass()
	if holder is RigidBody3D:
		return (holder as RigidBody3D).mass
	return 0.0
