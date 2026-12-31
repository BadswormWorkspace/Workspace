class_name BuildingPiece
extends StaticBody3D

## One standing piece of a building: a box of some kind (pillar, floor, wall).
## Where its type has a cube model it is drawn and collided as its type's
## 0.5 m cubes (see PieceView), each with its own health: a hit damages the
## cubes it reaches (CubeHits), a destroyed cube flies off, cracks show the
## health it has lost, and once its last cube goes it breaks. Otherwise, as
## the M1 arena's boxes, it has one health for the whole piece and is drawn as
## its type's model or box: shots wear it down and darken it, or crack it
## where it is drawn with its type's surface material, and at zero it breaks
## into rubble. Either way its building then works out what no longer stands.
## A piece whose cubes come apart splits into parts (Building.piece_split):
## each a piece of the same type, in the same place, holding only its own
## cubes (setup_part).

## Colour a piece fades towards as it loses health.
const WORN := Color(0.16, 0.14, 0.12)
## Pieces collide this much narrower than their place, so the sides of
## neighbours never touch: a falling piece would stick by friction to a
## standing neighbour's face. Tops and bottoms stay full, so pieces rest on
## each other. Graybox pieces are drawn as narrow; pieces with a surface
## material are drawn to their full place, so the outline pass finds no gap
## between neighbours to draw.
const JOINT := 0.05
## A piece shows cracks from this share of its health down, more as it loses
## the rest.
const CRACK_FROM := 0.6

var type: PieceType
## Its box's size in the world. A piece turned a quarter has its model's x
## and z swapped here; the box itself never turns. A piece also given a turn
## (setup) keeps the size of its quarter turns here, its box being the box
## round its turned cubes (box).
var size := Vector3.ONE
## How many quarter turns about y its model is turned.
var yaw_quarters := 0
## A turn of any angle, about any axis, on top of its quarter turns: its
## basis is turn times its quarter turns. The identity for a piece on the
## grid; a piece turned 30 degrees about y, or tilted to lie sloped, has its
## own.
var turn := Basis.IDENTITY
## Its whole health, for a piece without cubes; a piece with cubes keeps its
## health in them (PieceView.health), and these stay 0.
var health := 0.0
var max_health := 0.0
var piece_id := -1
## The piece_id of the piece as built, shared by every part it splits into
## (B3): its own piece_id for a piece as built.
var origin_id := -1
var building: Building
## Where the piece stood: its global transform once its building placed it.
## Its wear is drawn in this frame (see pin_wear), so a falling piece keeps
## its patches, rust and brick courses: it takes over the piece's mesh, and
## with it the frame. Anything else drawn from the piece copies this value: a
## mesh placed at `local` in the piece, as a chunk of rubble or a cube that
## flies off it, is pinned to `rest_frame * local`.
var rest_frame := Transform3D.IDENTITY

## Its mesh: its cubes' mesh, its type's model, or its box.
var view: MeshInstance3D
## Its cubes, which draw and collide it, where its type has a cube model;
## null otherwise.
var cubes: PieceView

## Its own graybox material, darkened as it loses health; null when it is
## drawn with its type's shared surface material.
var _material: StandardMaterial3D
## A part's box as it was made, in the piece's own frame: the box of the
## cells it was split off with (see built_box); empty for a piece as built.
var _made_box := AABB()


## Sets the piece up as a piece of a type, piece_size being the size of its
## model, turned by yaw quarters about y and then by piece_turn, of any angle
## (turn). A piece drawn from cubes has its type's size, as its cubes do.
func setup(piece_type: PieceType, piece_size: Vector3, yaw := 0, piece_turn := Basis.IDENTITY) -> void:
	type = piece_type
	yaw_quarters = posmod(yaw, 4)
	turn = piece_turn
	size = Vector3(piece_size.z, piece_size.y, piece_size.x) if yaw_quarters % 2 == 1 else piece_size
	basis = turn * Basis(Vector3.UP, yaw_quarters * PI * 0.5)
	max_health = type.health_per_cubic_metre * volume()
	health = max_health
	collision_layer = Layers.WORLD
	collision_mask = 0
	if not type.cube_pieces().is_empty():
		assert(size_problem(type, piece_size) == "", size_problem(type, piece_size))
		cubes = PieceView.new(type, self)
		view = cubes.mesh
		max_health = 0.0
		health = 0.0
		return
	# A piece without cubes (D12) has the box of its quarter turns (box), which
	# a turn would not follow.
	assert(turn == Basis.IDENTITY, "%s: a piece without cubes takes no turn" % type.id)
	var narrow := piece_size - Vector3(JOINT, 0.0, JOINT)
	if type.model_mesh():
		view = MeshInstance3D.new()
		view.mesh = type.model_mesh()
	elif type.material:
		view = Graybox.box_mesh_instance(piece_size, type.material)
	else:
		_material = Graybox.make_material(type.color)
		view = Graybox.box_mesh_instance(narrow, _material)
	add_child(view)
	add_child(Graybox.box_collider(narrow))


## Sets the piece up as a part of a piece whose cubes came apart: of its
## type, size and turn, holding the piece's cubes at cells, which the piece
## stops holding (PieceView.split_off). Its building places it where the
## piece stands and gives it the piece's rest frame.
func setup_part(piece: BuildingPiece, cells: Array[Vector3i]) -> void:
	type = piece.type
	yaw_quarters = piece.yaw_quarters
	turn = piece.turn
	size = piece.size
	basis = piece.basis
	collision_layer = Layers.WORLD
	collision_mask = 0
	cubes = piece.cubes.split_off(cells, self)
	view = cubes.mesh
	_made_box = PieceView.Shared.cells_box(cells, type.size)


## What is wrong with a piece's size for its type, or "" when nothing is: a
## type with a cube model is drawn and hit from cubes cut from its box, so its
## pieces must be the type's size, before any turn.
static func size_problem(piece_type: PieceType, piece_size: Vector3) -> String:
	if piece_type.cube_pieces().is_empty() or piece_size.is_equal_approx(piece_type.size):
		return ""
	return "%s: a piece of %s, but its cubes are cut from %s" % [piece_type.id, piece_size, piece_type.size]


## Records where the piece stands as its rest frame and pins its mesh's wear
## there. Its building calls it once the piece is placed.
func record_rest_frame() -> void:
	rest_frame = global_transform
	pin_wear(view, rest_frame * view.transform)


## Draws a mesh's wear as it was with the mesh at `frame` in the world, however
## the mesh moves after (the surface shader's rest_* instance uniforms). A
## mesh never pinned draws its wear where it is, as scenery that never moves.
static func pin_wear(view: GeometryInstance3D, frame: Transform3D) -> void:
	view.set_instance_shader_parameter(&"rest_x", frame.basis.x)
	view.set_instance_shader_parameter(&"rest_y", frame.basis.y)
	view.set_instance_shader_parameter(&"rest_z", frame.basis.z)
	view.set_instance_shader_parameter(&"rest_origin", frame.origin)


func volume() -> float:
	return size.x * size.y * size.z


## Its mass: its mass as built (built_mass) for a piece without cubes. A
## piece with cubes weighs that share of it its standing cubes are of its
## cubes as built (D6, share_of), so a part weighs its share of the piece.
func mass() -> float:
	if cubes == null:
		return built_mass()
	return share_of(built_mass(), cubes)


## Its mass as built: its type's density times its box's volume, whatever
## cubes it has lost since; a part's is its whole piece's. A fragment of one
## of its cubes weighs a cube's share of it (CubeHits), and a falling piece
## keeps it (FallingPiece.replace).
func built_mass() -> float:
	return type.density * volume()


## What weighs the share of a mass as built that the standing cubes of a view
## are of its type's cubes (D6).
static func share_of(built: float, view: PieceView) -> float:
	return built * view.standing_count() / maxf(view.type.cube_pieces().size(), 1.0)


## Its box in the world; buildings are not turned, and a turned piece's box
## is its model's box turned. A piece with cubes has the box of its standing
## cubes' cells: its type's box while it is whole, where its cubes fill it
## (the light pole's stop 0.5 m short of its top, cubes-stage-1.md, "Known
## difference"). A piece with a turn (turn) has the box round those cells
## turned.
func box() -> AABB:
	if cubes == null:
		return AABB(global_position - size * 0.5, size)
	return _placed(cubes.cell_bounds())


## Its centre of mass in plan view, in world x and z: the mean of its
## standing cubes' centres, every cube weighing the same (D7); its box's
## centre for a piece without cubes, or with none standing.
func plan_centre() -> Vector2:
	var centre := global_position
	if cubes and cubes.standing_count() > 0:
		var sum := Vector3.ZERO
		var cells := cubes.standing_cells()
		for cell in cells:
			sum += PieceType.cell_center(cell, type.size)
		centre = global_transform * (sum / cells.size())
	return Vector2(centre.x, centre.z)


## How high its lowest standing cube reaches down, in the world: the bottom of
## its box for a piece on the grid or without cubes; for a piece with a turn,
## the lowest corner of its standing cubes.
func lowest() -> float:
	if cubes == null or turn == Basis.IDENTITY or cubes.standing_count() == 0:
		return box().position.y
	var place := global_transform
	var row := Vector3(place.basis.x.y, place.basis.y.y, place.basis.z.y)
	var low := INF
	for cell in cubes.standing_cells():
		low = minf(low, row.dot(PieceType.cell_center(cell, type.size)))
	return place.origin.y + low - (absf(row.x) + absf(row.y) + absf(row.z)) * PieceType.CELL / 2.0


## Its box as it was made, in the world, whatever cubes it has lost since: a
## piece's as built, its model's box where it stands (as box() was before its
## cubes counted, cube structures 1b, task 2); a part's, the box of the cubes
## it was split off with. What a broken piece throws is as big as this
## (ImpactEffects.on_piece_broken), as its cubes are gone by then. A piece
## with a turn (turn) has the box round its model's box turned.
func built_box() -> AABB:
	if _made_box.size == Vector3.ZERO and turn == Basis.IDENTITY:
		return AABB(global_position - size * 0.5, size)
	if _made_box.size == Vector3.ZERO:
		var model := Vector3(size.z, size.y, size.x) if yaw_quarters % 2 == 1 else size
		return _placed(AABB(-model * 0.5, model))
	return _placed(_made_box)


## A box in the piece's own frame placed where the piece stands, turned by its
## quarter turns, with exact entries, so a whole piece's box is the same to the
## last bit as its type's box placed where it stands. With a turn (turn), the
## box round the local box turned and placed.
func _placed(local: AABB) -> AABB:
	if turn != Basis.IDENTITY:
		return global_transform * local
	var quarters := Basis(Vector3.UP, yaw_quarters * PI * 0.5)
	quarters = Basis(quarters.x.round(), quarters.y.round(), quarters.z.round())
	var a := quarters * local.position
	var b := quarters * local.end
	return AABB(global_position + a.min(b), (b - a).abs())


## Its type's colour, darkened by the health it has lost.
func current_color() -> Color:
	return type.color.lerp(WORN, (1.0 - health / max_health) * 0.6)


## How cracked it is drawn: 0 down to CRACK_FROM of its health, rising to 1
## as it loses the rest. A piece with cubes counts the health left in them
## over their health as built (D3).
func crack_amount() -> float:
	return crack_of(cubes.health_share() if cubes else health / max_health)


## How cracked a share of health left is drawn: 0 down to CRACK_FROM, rising
## to 1 at none (D3). A falling piece's cubes crack as a standing piece's.
static func crack_of(share: float) -> float:
	return clampf((CRACK_FROM - share) / CRACK_FROM, 0.0, 1.0)


## Takes up to amount of the health of its cube at a cell, and returns how
## much it took. A cube it destroys flies off, pushed by push; its building
## then runs what follows (Building.batch). A piece on its way out, broken or
## fallen (its cubes then the falling body's), takes none.
func damage_cell(cell: Vector3i, amount: float, push := Vector3.ZERO) -> float:
	if cubes == null or is_queued_for_deletion():
		return 0.0
	var used := cubes.damage(cell, amount)
	if used <= 0.0:
		return 0.0
	if not cubes.is_standing(cell):
		CubeHits.fly_off(self, cubes, [cell], push)
	_cubes_changed()
	return used


## Draws its cubes as they are now: its mesh drawn again and its colliders
## rebuilt if a cube went since, its cracks as its health share gives them.
## Its building calls it once a batch of hits is over (Building.batch).
func show_cubes() -> void:
	var redraws := cubes.redraws
	cubes.refresh()
	if cubes.redraws != redraws:
		cubes.rebuild_colliders()
	view.set_instance_shader_parameter(&"crack", crack_amount())


## Called by the projectile system, by falling pieces and by a robot ramming
## it. A piece with cubes takes it in its cubes (CubeHits). A piece on its
## way out, broken or fallen, takes none: a crush dealt in the frame it fell
## would reach the falling body's cubes.
func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
	if is_queued_for_deletion():
		return
	if cubes:
		if damage <= 0.0 or cubes.standing_count() == 0:
			return
		CubeHits.take_hit(self, cubes, damage, hit_position, velocity)
		_cubes_changed()
		return
	if health <= 0.0:
		return
	health = maxf(health - damage, 0.0)
	if _material:
		_material.albedo_color = current_color()
	else:
		view.set_instance_shader_parameter(&"crack", crack_amount())
	if health <= 0.0 and building:
		building.break_piece(self, velocity)


## Its cubes changed: its building runs what follows, at the end of the batch
## or at once (Building.note_changed); a piece in no building only shows them.
func _cubes_changed() -> void:
	if building:
		Building.note_changed(self)
	else:
		show_cubes()
