class_name RobotBody
extends CharacterBody3D

## A robot built from a RobotDesign. Each block has its own collider, health
## and function. A destroyed block disappears; whatever is no longer linked to
## the core comes off as Debris. Losing the core destroys the robot.
## Subclasses decide how the robot drives and aims.

signal block_destroyed(block: RobotBlock)
## Emitted once per group of blocks that came off.
signal blocks_detached(debris: Debris, blocks: Array[RobotBlock])
signal destroyed

## Colour a block fades towards as it loses health.
const DAMAGED := Color(0.12, 0.1, 0.09)
## How far a hit point is pushed along the shot to find the block it entered.
const HIT_PROBE := 0.05

@export var design: RobotDesign
@export var move_speed := 9.0
@export var acceleration := 40.0

## Where shots are added; set by the arena.
var projectiles: ProjectileSystem
var alive := true
## Projectiles fired so far.
var shots_fired := 0

var _blocks: Array[RobotBlock] = []
var _core: RobotBlock
var _mobility := 0.0


## A robot must appear where nothing overlaps it: a loose body caught inside
## it is pushed up by its lower blocks while it steps out of that body, and the
## two climb together without end. Arena._has_room_for_dummy checks the room.
func _ready() -> void:
	if design:
		build(design)


func _physics_process(delta: float) -> void:
	for block in _blocks:
		block.cooldown = maxf(block.cooldown - delta, 0.0)


## Creates the blocks of a design. Blocks that do not link to the core are left
## out with a warning, since the design is faulty.
func build(robot_design: RobotDesign) -> void:
	design = robot_design
	for entry: Dictionary in robot_design.blocks:
		var type := BlockCatalog.get_type(entry["type"])
		if type == null:
			continue
		var block := RobotBlock.new(type, entry["cell"], entry.get("facing", RobotDesign.DEFAULT_FACING))
		_create_nodes(block)
		_blocks.append(block)
		if type.is_core() and _core == null:
			_core = block
	if _core == null:
		push_error("%s: design '%s' has no core" % [name, robot_design.display_name])
	for group: Array[RobotBlock] in _loose_groups():
		push_warning("%s: %d blocks of '%s' are not linked to the core" % [name, group.size(), robot_design.display_name])
		for block in group:
			_remove_block(block)
	_update_mobility()


func get_blocks() -> Array[RobotBlock]:
	return _blocks.duplicate()


func get_core() -> RobotBlock:
	return _core


func get_weapons() -> Array[RobotBlock]:
	var weapons: Array[RobotBlock] = []
	for block in _blocks:
		if block.type.is_weapon():
			weapons.append(block)
	return weapons


## 0 to 1: available thrust against the mass it has to move.
func get_mobility() -> float:
	return _mobility


func find_block_at(cell: Vector3i) -> RobotBlock:
	for block in _blocks:
		if block.occupied_cells().has(cell):
			return block
	return null


## Called by the projectile system. The block is found from where the shot
## entered, which stays right even when a block was removed earlier this tick.
func take_hit(damage: float, hit_position: Vector3, velocity: Vector3) -> void:
	var local := to_local(hit_position + velocity.normalized() * HIT_PROBE) / RobotBlock.CELL_SIZE
	var cell := Vector3i(floori(local.x + 0.5), floori(local.y), floori(local.z + 0.5))
	var block := find_block_at(cell)
	if block:
		damage_block(block, damage)


func damage_block(block: RobotBlock, amount: float) -> void:
	if not alive or not _blocks.has(block) or amount <= 0.0:
		return
	block.health -= amount
	if block.health > 0.0:
		block.material.albedo_color = _block_color(block).lerp(DAMAGED, (1.0 - block.health_ratio()) * 0.7)
		return
	_remove_block(block)
	block_destroyed.emit(block)
	if block == _core:
		_core = null
		_destroy()
		return
	for group: Array[RobotBlock] in _loose_groups():
		_detach(group)
	_update_mobility()


## Fires every weapon that is ready and has the point inside its arc.
## Returns how many shots were fired.
func fire_weapons_at(point: Vector3, collision_mask: int, ignore_cooldown := false) -> int:
	if not alive or projectiles == null:
		return 0
	var fired := 0
	var to_local_basis := global_basis.inverse()
	for block in _blocks:
		if not block.type.is_weapon() or (block.cooldown > 0.0 and not ignore_cooldown):
			continue
		var muzzle := to_global(block.muzzle_local())
		var direction := muzzle.direction_to(point)
		if not WeaponArc.contains(block, to_local_basis * direction):
			continue
		if projectiles.spawn(muzzle, direction * block.type.projectile_speed, collision_mask, block.type.damage):
			block.cooldown = block.type.fire_interval
			fired += 1
	shots_fired += fired
	return fired


## Moves towards a world-space direction, scaled by mobility. A destroyed robot
## has no blocks left to stand on, so it no longer moves at all.
func drive(wish: Vector3, delta: float) -> void:
	if not alive:
		return
	var target := wish * move_speed * _mobility
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _create_nodes(block: RobotBlock) -> void:
	block.material = Graybox.make_material(_block_color(block))
	block.mesh = Graybox.box_mesh_instance(block.size_local() * 0.96, block.material)
	block.mesh.name = "%s_%d_%d_%d" % [block.type.id, block.cell.x, block.cell.y, block.cell.z]
	block.mesh.position = block.center_local()
	add_child(block.mesh)
	if block.type.is_weapon():
		# A barrel along the facing, so the firing direction is visible.
		var along := Vector3(block.facing).abs()
		var barrel := Graybox.box_mesh_instance(Vector3.ONE * 0.25 + along * 0.35, block.material)
		barrel.name = "Barrel"
		barrel.position = Vector3(block.facing) * 0.6
		block.mesh.add_child(barrel)
	block.collider = Graybox.box_collider(block.size_local())
	block.collider.position = block.center_local()
	add_child(block.collider)


func _block_color(block: RobotBlock) -> Color:
	return block.type.color * (design.tint if design else Color.WHITE)


func _remove_block(block: RobotBlock) -> void:
	_blocks.erase(block)
	# Take the collider out now, so a second shot in the same tick cannot hit it.
	for node: Node3D in [block.collider, block.mesh]:
		node.get_parent().remove_child(node)
		node.queue_free()
	block.collider = null
	block.mesh = null


## The groups of blocks with no link to the core.
func _loose_groups() -> Array[Array]:
	var core_index := _blocks.find(_core)
	var loose: Array[Array] = []
	for group in RobotGraph.components(_blocks):
		if core_index < 0 or not group.has(core_index):
			loose.append(_blocks_at(group))
	return loose


func _blocks_at(indices: PackedInt32Array) -> Array[RobotBlock]:
	var result: Array[RobotBlock] = []
	for i in indices:
		result.append(_blocks[i])
	return result


func _detach(group: Array[RobotBlock]) -> void:
	var debris := Debris.new()
	debris.name = "Debris"
	debris.collision_layer = Layers.PROPS
	debris.collision_mask = Layers.WORLD | Layers.PLAYER | Layers.PROPS | Layers.ENEMIES
	var mass := 0.0
	var center := Vector3.ZERO
	for block in group:
		mass += block.type.mass
		center += block.center_local()
		debris.block_types.append(block.type)
	debris.mass = maxf(mass, 1.0)
	get_parent().add_child(debris)
	debris.global_transform = global_transform
	for block in group:
		_blocks.erase(block)
		block.mesh.reparent(debris, true)
		block.collider.reparent(debris, true)
	debris.reset_physics_interpolation()
	# Push the pieces away from the robot's middle, and a little up.
	var outward := global_basis * (center / group.size() - Vector3(0.0, 1.0, 0.0))
	debris.linear_velocity = velocity + outward.normalized() * 2.0 + Vector3.UP * 2.0
	blocks_detached.emit(debris, group)


func _destroy() -> void:
	alive = false
	# Read every group before detaching: detaching changes the indices.
	var groups: Array[Array] = []
	for group in RobotGraph.components(_blocks):
		groups.append(_blocks_at(group))
	for group: Array[RobotBlock] in groups:
		_detach(group)
	_blocks.clear()
	_mobility = 0.0
	collision_layer = 0
	velocity = Vector3.ZERO
	destroyed.emit()


func _update_mobility() -> void:
	var thrust := 0.0
	var mass := 0.0
	for block in _blocks:
		mass += block.type.mass
		if block.type.is_propulsion():
			thrust += block.type.thrust
	_mobility = clampf(thrust / mass, 0.0, 1.0) if mass > 0.0 else 0.0
