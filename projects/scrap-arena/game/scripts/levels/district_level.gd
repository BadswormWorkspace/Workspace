class_name DistrictLevel
extends RefCounted

## The industrial district at the edge of a town, blocked out in plain boxes
## where a later stage of M2 puts the building kit and the landmarks. It is
## drawn in the cel-shaded look (see Look): every box has a surface material,
## asphalt, concrete, brick, steel or glass. The workshop and the second
## building are made of building pieces, so they already break and fall as in
## M1.
##
## North is -Z; the player faces it at the start. From south to north:
##   - the south approach, where the player starts, with containers, a fence
##     line, barriers and light poles;
##   - the yard, open asphalt where fights happen, with a fence and light poles
##     at its sides;
##   - the apron, where the enemies appear;
##   - the workshop (two storeys) and the second building, with a catwalk
##     between them at the height of the workshop's upper floor and the dummy
##     standing under it.
## Containers, tanks and fences fill the east and west bands, and a water tower
## stands in the north east.
##
## Only detailed machines play here: the player chooses the vehicle or the tank,
## every enemy is a siege tank and the leader is the tank at level 3, and there
## is no dummy.

## Width (x) and depth (z) of the floor inside the perimeter.
const SIZE := Vector2(100.0, 90.0)
## The open yard in the middle, square.
const YARD_SIZE := 44.0
## Where the workshop's back left pillar stands (see Building.build_house). Its
## front faces the yard.
const WORKSHOP_ORIGIN := Vector3(-28.0, 0.0, -41.5)
## The second building: the floor point at its north west corner, and its size.
const SECOND_CORNER := Vector3(7.5, 0.0, -42.0)
const SECOND_SIZE := Vector3(16.0, 5.0, 11.0)
## The catwalk between the buildings: its middle, and its size.
const CATWALK_CENTER := Vector3(0.0, 5.35, -36.5)
const CATWALK_SIZE := Vector3(16.0, 0.3, 3.0)
const RAILING_HEIGHT := 1.0
## The floor point under the middle of the water tower.
const WATER_TOWER_BASE := Vector3(38.0, 0.0, -34.0)
## A shipping container, across its width (x), height and length (z).
const CONTAINER_SIZE := Vector3(2.4, 2.6, 12.0)
const BARRIER_SIZE := Vector3(4.0, 0.9, 0.6)
const TANK_SIZE := Vector3(6.0, 8.0, 6.0)
const FENCE_HEIGHT := 2.2
const FENCE_THICKNESS := 0.15
const LIGHT_POLE_HEIGHT := 9.0

const PLAYER_SPAWN := Vector3(0.0, 0.05, 30.0)
## Under the catwalk.
const DUMMY_SPAWN := Vector3(0.0, 0.05, -36.5)
const ENEMY_SPAWNS: Array[Vector3] = [
	Vector3(-16.0, 0.05, -24.0), Vector3(16.0, 0.05, -24.0), Vector3(0.0, 0.05, -24.0),
]
const ENEMY_VIEW_SPOT := Vector3(0.0, 0.05, 18.0)
const ENEMY_BEHIND_VIEW_SPOT := Vector3(0.0, 0.05, -8.0)

## The designs keys 1 and 2 choose; the vehicle is the default.
const PLAYER_DESIGNS: Array[String] = [
	"res://data/robots/vehicle.tres",
	"res://data/robots/tank.tres",
]
## The waves of a run: three siege tanks, then the leader, the tank at level 3,
## with a siege tank.
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const WAVE_1: Array[String] = [SIEGE_TANK, SIEGE_TANK, SIEGE_TANK]
const FINAL_WAVE: Array[String] = ["res://data/enemies/tank_leader.tres", SIEGE_TANK]

## Paint on steel, as the colour of a surface.steel material (see _painted).
const TANK_PAINT := Color(0.6, 0.6, 0.57)
const WATER_TANK_PAINT := Color(0.42, 0.5, 0.55)
const FENCE_PAINT := Color(0.3, 0.38, 0.44)
const CLADDING_PAINT := Color(0.45, 0.5, 0.55)
const CONTAINER_COLORS: Array[Color] = [
	Color(0.55, 0.24, 0.2), Color(0.2, 0.33, 0.52), Color(0.26, 0.44, 0.32), Color(0.62, 0.48, 0.22),
]
## The yard's asphalt, laid later than the ground's and darker.
const YARD_ASPHALT := Color(0.22, 0.215, 0.21)

## Steel materials painted a colour, made once each (see _painted).
static var _paints := {}


## The district's sky, haze and low sun, and its outlines; the shader global
## cel_look is set to 1 so robots draw cel shaded too.
static func build_environment(arena: Arena) -> void:
	Look.set_cel_look(1.0)
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = Look.environment()
	arena.add_child(world_environment)
	arena.add_child(Look.sun())
	# The camera comes after the level, in the arena's _ready().
	arena.ready.connect(func() -> void: Look.add_outlines(arena.camera_rig.camera), CONNECT_ONE_SHOT)


## Builds the district in the arena and returns the places the arena starts
## things at. The arena has no house and no pillar here.
static func build(arena: Arena) -> ArenaLayout:
	_build_ground(arena)
	_build_perimeter(arena)
	_build_workshop(arena)
	_build_second_building(arena)
	_build_catwalk(arena)
	_build_water_tower(arena)
	_build_west_and_east_bands(arena)
	_build_south_approach(arena)
	_build_light_poles(arena)

	var layout := ArenaLayout.new()
	layout.player_spawn = PLAYER_SPAWN
	layout.dummy_spawn = DUMMY_SPAWN
	layout.enemy_spawns = ENEMY_SPAWNS.duplicate()
	layout.enemy_view_spot = ENEMY_VIEW_SPOT
	layout.enemy_behind_view_spot = ENEMY_BEHIND_VIEW_SPOT
	layout.bounds = AABB(Vector3(-SIZE.x * 0.5, 0.0, -SIZE.y * 0.5), Vector3(SIZE.x, Arena.WALL_HEIGHT, SIZE.y))
	layout.player_designs = PLAYER_DESIGNS.duplicate()
	layout.waves = [WAVE_1, FINAL_WAVE]
	layout.has_dummy = false
	return layout


## The worn asphalt of the ground, and the yard's darker asphalt laid on it.
static func _build_ground(arena: Arena) -> void:
	arena.add_child(_static_box("Floor", Vector3(SIZE.x, 1.0, SIZE.y), Vector3(0.0, -0.5, 0.0), Look.material(&"asphalt")))
	var yard: ShaderMaterial = Look.material(&"asphalt").duplicate()
	yard.set_shader_parameter(&"albedo", YARD_ASPHALT)
	# A plane, not a thin box: the outline pass would catch the box's sides.
	var plane := PlaneMesh.new()
	plane.size = Vector2(YARD_SIZE, YARD_SIZE)
	plane.material = yard
	var asphalt := MeshInstance3D.new()
	asphalt.name = "Yard"
	asphalt.mesh = plane
	asphalt.position = Vector3(0.0, 0.011, 0.0)
	arena.add_child(asphalt)


## Four concrete walls round the floor, as in M1.
static func _build_perimeter(arena: Arena) -> void:
	var concrete := Look.material(&"concrete")
	var half := SIZE * 0.5
	var y := Arena.WALL_HEIGHT * 0.5
	var thickness := Arena.WALL_THICKNESS
	var long_x := SIZE.x + thickness * 2.0
	arena.add_child(_static_box("WallNorth", Vector3(long_x, Arena.WALL_HEIGHT, thickness), Vector3(0.0, y, -half.y - thickness * 0.5), concrete))
	arena.add_child(_static_box("WallSouth", Vector3(long_x, Arena.WALL_HEIGHT, thickness), Vector3(0.0, y, half.y + thickness * 0.5), concrete))
	arena.add_child(_static_box("WallWest", Vector3(thickness, Arena.WALL_HEIGHT, SIZE.y), Vector3(-half.x - thickness * 0.5, y, 0.0), concrete))
	arena.add_child(_static_box("WallEast", Vector3(thickness, Arena.WALL_HEIGHT, SIZE.y), Vector3(half.x + thickness * 0.5, y, 0.0), concrete))


## The M1 house, standing on the north edge with its open front to the yard:
## concrete pillars and floors, brick walls.
static func _build_workshop(arena: Arena) -> void:
	var workshop := Building.new()
	workshop.name = "Workshop"
	arena.add_child(workshop)
	workshop.build_house(WORKSHOP_ORIGIN, _surfaced(Building.PILLAR, &"concrete"), _surfaced(Building.FLOOR, &"concrete"),
		_surfaced(Building.WALL, &"brick"))


## A low building with four walls and a flat roof, as high as the workshop's
## upper floor, so the catwalk can reach it. The roof rests on the walls. Its
## walls are painted steel cladding, its roof concrete.
static func _build_second_building(arena: Arena) -> void:
	var building := Building.new()
	building.name = "SecondBuilding"
	arena.add_child(building)
	var cladding := _surfaced(Building.WALL, &"steel")
	cladding.color = CLADDING_PAINT
	cladding.material = _painted(CLADDING_PAINT)
	var roof := _surfaced(Building.FLOOR, &"concrete")
	var corner := SECOND_CORNER
	var size := SECOND_SIZE
	var thickness := Building.WALL_THICKNESS
	var middle := Vector3(corner.x + size.x * 0.5, size.y * 0.5, corner.z + size.z * 0.5)
	var side_depth := size.z - thickness * 2.0
	building.add_piece(cladding, "BackWall", middle + Vector3(0.0, 0.0, (thickness - size.z) * 0.5), Vector3(size.x, size.y, thickness))
	building.add_piece(cladding, "FrontWall", middle + Vector3(0.0, 0.0, (size.z - thickness) * 0.5), Vector3(size.x, size.y, thickness))
	building.add_piece(cladding, "LeftWall", middle + Vector3((thickness - size.x) * 0.5, 0.0, 0.0), Vector3(thickness, size.y, side_depth))
	building.add_piece(cladding, "RightWall", middle + Vector3((size.x - thickness) * 0.5, 0.0, 0.0), Vector3(thickness, size.y, side_depth))
	building.add_piece(roof, "Roof", Vector3(middle.x, size.y + Building.SLAB * 0.5, middle.z), Vector3(size.x, Building.SLAB, size.z))


## A steel deck from the workshop's upper floor to the second building's
## roof, with a railing on each side. It ends inside the walls it reaches.
static func _build_catwalk(arena: Arena) -> void:
	var steel := Look.material(&"steel")
	arena.add_child(_static_box("Catwalk", CATWALK_SIZE, CATWALK_CENTER, steel))
	var top := CATWALK_CENTER.y + CATWALK_SIZE.y * 0.5
	for side: float in [-1.0, 1.0]:
		var railing_z := CATWALK_CENTER.z + side * (CATWALK_SIZE.z - FENCE_THICKNESS) * 0.5
		arena.add_child(_static_box("CatwalkRailing%s" % ("North" if side < 0.0 else "South"),
			Vector3(CATWALK_SIZE.x, RAILING_HEIGHT, FENCE_THICKNESS), Vector3(CATWALK_CENTER.x, top + RAILING_HEIGHT * 0.5, railing_z), steel))


## A painted steel tank on four steel legs, with a lid.
static func _build_water_tower(arena: Arena) -> void:
	var tower := Node3D.new()
	tower.name = "WaterTower"
	tower.position = WATER_TOWER_BASE
	arena.add_child(tower)
	var leg_height := 12.0
	var leg_size := Vector3(0.7, leg_height, 0.7)
	var tank_size := Vector3(7.0, 5.0, 7.0)
	var spread := 2.6
	for i in 4:
		var corner := Vector3(spread if i % 2 == 0 else -spread, leg_height * 0.5, spread if i < 2 else -spread)
		tower.add_child(_static_box("Leg%d" % i, leg_size, corner, Look.material(&"steel")))
	tower.add_child(_static_box("Tank", tank_size, Vector3(0.0, leg_height + tank_size.y * 0.5, 0.0), _painted(WATER_TANK_PAINT)))
	tower.add_child(_static_box("Lid", Vector3(3.0, 1.5, 3.0), Vector3(0.0, leg_height + tank_size.y + 0.75, 0.0), Look.material(&"steel")))


## Containers, tanks and fences along the west and east sides of the yard.
static func _build_west_and_east_bands(arena: Arena) -> void:
	# West: a row of containers along the wall, two of them stacked, and tanks.
	_container(arena, "ContainerW0", Vector3(-44.0, 0.0, -28.0), false, 0)
	_container(arena, "ContainerW1", Vector3(-44.0, 0.0, -14.0), false, 1)
	_container(arena, "ContainerW2", Vector3(-44.0, CONTAINER_SIZE.y, -14.0), false, 2)
	_container(arena, "ContainerW3", Vector3(-44.0, 0.0, 0.0), false, 3)
	_container(arena, "ContainerW4", Vector3(-36.0, 0.0, 18.0), true, 0)
	_container(arena, "ContainerW5", Vector3(-36.0, CONTAINER_SIZE.y, 18.0), true, 3)
	_box(arena, "TankW0", TANK_SIZE, Vector3(-34.0, 0.0, -8.0), _painted(TANK_PAINT))
	_fence(arena, "FenceW0", Vector3(-27.0, 0.0, -16.0), 12.0, false)
	_fence(arena, "FenceW1", Vector3(-27.0, 0.0, 16.0), 12.0, false)
	# East: tanks along the middle, containers at the south end, a fence each side.
	_box(arena, "TankE0", TANK_SIZE, Vector3(38.0, 0.0, -12.0), _painted(TANK_PAINT))
	_box(arena, "TankE1", TANK_SIZE, Vector3(38.0, 0.0, 6.0), _painted(TANK_PAINT))
	_container(arena, "ContainerE0", Vector3(44.0, 0.0, 22.0), false, 1)
	_container(arena, "ContainerE1", Vector3(44.0, CONTAINER_SIZE.y, 22.0), false, 0)
	_container(arena, "ContainerE2", Vector3(44.0, 0.0, 36.0), false, 2)
	_fence(arena, "FenceE0", Vector3(27.0, 0.0, -16.0), 12.0, false)
	_fence(arena, "FenceE1", Vector3(27.0, 0.0, 16.0), 12.0, false)


## Concrete barriers across the way into the yard, and two beside the apron,
## then containers and fences behind the player's start.
static func _build_south_approach(arena: Arena) -> void:
	var barriers: Array[Vector3] = [
		Vector3(-14.0, 0.0, 23.0), Vector3(-8.0, 0.0, 24.5), Vector3(8.0, 0.0, 24.5), Vector3(14.0, 0.0, 23.0),
		Vector3(-31.0, 0.0, -27.0), Vector3(31.0, 0.0, -27.0),
	]
	for i in barriers.size():
		_box(arena, "Barrier%d" % i, BARRIER_SIZE, barriers[i], Look.material(&"concrete"))
	_container(arena, "ContainerS0", Vector3(-30.0, 0.0, 38.0), true, 1)
	_container(arena, "ContainerS1", Vector3(30.0, 0.0, 38.0), true, 0)
	_fence(arena, "FenceS0", Vector3(-20.0, 0.0, 41.0), 14.0, true)
	_fence(arena, "FenceS1", Vector3(20.0, 0.0, 41.0), 14.0, true)


## A steel pole with a glass lamp head at each corner of the yard, and two on
## the approach.
static func _build_light_poles(arena: Arena) -> void:
	var half := YARD_SIZE * 0.5 + 4.0
	var spots: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(-half, half), Vector2(half, half),
		Vector2(-12.0, 34.0), Vector2(12.0, 34.0)]
	for i in spots.size():
		_box(arena, "LightPole%d" % i, Vector3(0.35, LIGHT_POLE_HEIGHT, 0.35), Vector3(spots[i].x, 0.0, spots[i].y), Look.material(&"steel"))
		_box(arena, "LightPole%dHead" % i, Vector3(1.6, 0.3, 0.6), Vector3(spots[i].x, LIGHT_POLE_HEIGHT, spots[i].y), Look.material(&"glass"))


## A static box standing on the floor, or on what is below, at a point under
## its middle.
static func _box(arena: Arena, node_name: String, size: Vector3, base: Vector3, material: Material) -> void:
	arena.add_child(_static_box(node_name, size, base + Vector3(0.0, size.y * 0.5, 0.0), material))


## A painted steel container lying along z, or along x. The color is an index
## into CONTAINER_COLORS.
static func _container(arena: Arena, node_name: String, base: Vector3, along_x: bool, color: int) -> void:
	var size := Vector3(CONTAINER_SIZE.z, CONTAINER_SIZE.y, CONTAINER_SIZE.x) if along_x else CONTAINER_SIZE
	_box(arena, node_name, size, base, _painted(CONTAINER_COLORS[color]))


## A painted steel fence of a length, along x or along z, standing at its
## middle.
static func _fence(arena: Arena, node_name: String, base: Vector3, length: float, along_x: bool) -> void:
	var size := Vector3(length, FENCE_HEIGHT, FENCE_THICKNESS) if along_x else Vector3(FENCE_THICKNESS, FENCE_HEIGHT, length)
	_box(arena, node_name, size, base, _painted(FENCE_PAINT))


## A static box whose origin is its centre, as Graybox.static_box, drawn with
## a material.
static func _static_box(node_name: String, size: Vector3, center: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.add_child(Graybox.box_mesh_instance(size, material))
	body.add_child(Graybox.box_collider(size))
	return body


## A building piece type as the graybox one, of a surface and drawn with its
## material.
static func _surfaced(base: PieceType, surface: StringName) -> PieceType:
	var type: PieceType = base.duplicate()
	type.surface = surface
	type.material = Look.material(surface)
	return type


## The steel material painted a colour; its rust and chips show through.
static func _painted(color: Color) -> Material:
	if not _paints.has(color):
		var paint: ShaderMaterial = Look.material(&"steel").duplicate()
		paint.set_shader_parameter(&"albedo", color)
		_paints[color] = paint
	return _paints[color]
