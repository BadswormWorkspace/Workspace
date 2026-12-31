class_name DistrictLevel
extends RefCounted

## The industrial district at the edge of a town, drawn in the cel-shaded look
## (see Look). Its buildings, landmarks and props are built from the kit's
## pieces (art/kit/build_kit.py, data/structures/), each with its model cut
## into cubes, and every one of them stands and falls by its cubes (see
## Building): the workshop, the annex, the catwalk and the water
## tower are placed by DistrictBuildings; each container stack, tank, fence
## line, barrier and light pole here is a building of its own.
##
## North is -Z; the player faces it at the start. From south to north:
##   - the south approach, where the player starts, with containers, a fence
##     line, barriers and light poles;
##   - the yard, open asphalt where fights happen, with a fence and light poles
##     at its sides;
##   - the apron, where the enemies appear;
##   - the workshop (two storeys, with a shed at its west end) and the annex,
##     with the catwalk between them at the height of the workshop's upper
##     floor.
## Containers, tanks and fences fill the east and west bands, and the water
## tower stands in the north east.
##
## Only detailed machines play here: the player chooses the vehicle or the tank,
## every enemy is a siege tank and the leader is the tank at level 3, and there
## is no dummy.

## Width (x) and depth (z) of the floor inside the perimeter.
const SIZE := Vector2(100.0, 90.0)
## The open yard in the middle, square.
const YARD_SIZE := 44.0

const PLAYER_SPAWN := Vector3(0.0, 0.05, 30.0)
## The district has no dummy; a dummy would start in the middle of the yard.
const DUMMY_SPAWN := Vector3(0.0, 0.05, 0.0)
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
## What the hint on the screen calls each of those designs.
const DESIGN_LABELS := {
	"res://data/robots/vehicle.tres": "vehicle",
	"res://data/robots/tank.tres": "tank",
}
## The waves of a run: a siege tank, then two, then the leader, the tank at
## level 3, with a siege tank (docs/scrap-arena/opening-waves-design.md).
const SIEGE_TANK := "res://data/enemies/siege_tank.tres"
const WAVE_1: Array[String] = [SIEGE_TANK]
const WAVE_2: Array[String] = [SIEGE_TANK, SIEGE_TANK]
const FINAL_WAVE: Array[String] = ["res://data/enemies/tank_leader.tres", SIEGE_TANK]
## What the benches fight: the first wave as it was when the frame times on
## record were measured, so that new ones compare with them.
const BENCH_WAVE: Array[String] = [SIEGE_TANK, SIEGE_TANK, SIEGE_TANK]

const CONTAINER := preload("res://data/structures/container.tres")
const STORAGE_TANK := preload("res://data/structures/storage_tank.tres")
const FENCE_PANEL := preload("res://data/structures/fence_panel.tres")
const BARRIER := preload("res://data/structures/barrier.tres")
const LIGHT_POLE := preload("res://data/structures/light_pole.tres")

## Paint on steel, as the colour of a surface.steel material (see
## DistrictBuildings.painted).
const TANK_PAINT := Color(0.6, 0.6, 0.57)
const FENCE_PAINT := Color(0.3, 0.38, 0.44)
const CONTAINER_COLORS: Array[Color] = [
	Color(0.55, 0.24, 0.2), Color(0.2, 0.33, 0.52), Color(0.26, 0.44, 0.32), Color(0.62, 0.48, 0.22),
]
## The yard's asphalt, laid later than the ground's and darker.
const YARD_ASPHALT := Color(0.22, 0.215, 0.21)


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
	var workshop := _building(arena, "Workshop", DistrictBuildings.workshop())
	_building(arena, "Annex", DistrictBuildings.annex())
	_building(arena, "Catwalk", DistrictBuildings.catwalk())
	_building(arena, "WaterTower", DistrictBuildings.water_tower())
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
	layout.design_labels = DESIGN_LABELS.duplicate()
	layout.waves = [WAVE_1, WAVE_2, FINAL_WAVE]
	layout.bench_wave = BENCH_WAVE.duplicate()
	layout.has_dummy = false
	layout.largest_building = workshop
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


## Containers, tanks and fences along the west and east sides of the yard.
static func _build_west_and_east_bands(arena: Arena) -> void:
	# West: a row of containers along the wall, two of them stacked, and a tank.
	_containers(arena, "ContainerW0", Vector3(-44.25, 0.0, -28.0), false, [0])
	_containers(arena, "ContainerW1", Vector3(-44.25, 0.0, -14.0), false, [1, 2])
	_containers(arena, "ContainerW3", Vector3(-44.25, 0.0, 0.0), false, [3])
	_containers(arena, "ContainerW4", Vector3(-36.0, 0.0, 18.25), true, [0, 3])
	_tank(arena, "TankW0", Vector3(-34.0, 0.0, -8.0), 0)
	_fence(arena, "FenceW0", Vector3(-27.0, 0.0, -16.0), 4, false)
	_fence(arena, "FenceW1", Vector3(-27.0, 0.0, 16.0), 4, false)
	# East: tanks along the middle, containers at the south end, a fence each side.
	_tank(arena, "TankE0", Vector3(38.0, 0.0, -12.0), 2)
	_tank(arena, "TankE1", Vector3(38.0, 0.0, 6.0), 2)
	_containers(arena, "ContainerE0", Vector3(44.25, 0.0, 22.0), false, [1, 0])
	_containers(arena, "ContainerE2", Vector3(44.25, 0.0, 36.0), false, [2])
	_fence(arena, "FenceE0", Vector3(27.0, 0.0, -16.0), 4, false)
	_fence(arena, "FenceE1", Vector3(27.0, 0.0, 16.0), 4, false)


## Concrete barriers across the way into the yard, and two beside the apron,
## then containers and fences behind the player's start.
static func _build_south_approach(arena: Arena) -> void:
	var barriers: Array[Vector3] = [
		Vector3(-14.0, 0.0, 23.0), Vector3(-8.0, 0.0, 24.5), Vector3(8.0, 0.0, 24.5), Vector3(14.0, 0.0, 23.0),
		Vector3(-31.0, 0.0, -27.0), Vector3(31.0, 0.0, -27.0),
	]
	for i in barriers.size():
		_building(arena, "Barrier%d" % i, [_standing(BARRIER, "Barrier", barriers[i], 1)])
	_containers(arena, "ContainerS0", Vector3(-30.0, 0.0, 38.25), true, [1])
	_containers(arena, "ContainerS1", Vector3(30.0, 0.0, 38.25), true, [0])
	_fence(arena, "FenceS0", Vector3(-20.0, 0.0, 41.0), 4, true)
	_fence(arena, "FenceS1", Vector3(20.0, 0.0, 41.0), 4, true)


## A light pole at each corner of the yard, and two on the approach, their
## lamps reaching towards the middle.
static func _build_light_poles(arena: Arena) -> void:
	var half := YARD_SIZE * 0.5 + 4.0
	var spots: Array[Vector2] = [Vector2(-half, -half), Vector2(half, -half), Vector2(-half, half), Vector2(half, half),
		Vector2(-12.0, 34.0), Vector2(12.0, 34.0)]
	for i in spots.size():
		# The model's lamp reaches towards +x; half a turn sends it towards -x.
		_building(arena, "LightPole%d" % i, [_standing(LIGHT_POLE, "LightPole", Vector3(spots[i].x, 0.0, spots[i].y),
			0 if spots[i].x < 0.0 else 2)])


## A building of kit pieces, added to the arena and built from placements.
static func _building(arena: Arena, node_name: String, placements: Array[Dictionary]) -> Building:
	var building := Building.new()
	building.name = node_name
	arena.add_child(building)
	building.build_from(placements)
	return building


## A placement of a kit piece standing on the floor, or on what is below, at a
## point under its middle.
static func _standing(type: PieceType, piece_name: String, base: Vector3, yaw_quarters := 0) -> Dictionary:
	return {"type": type, "name": piece_name, "center": base + Vector3(0.0, type.size.y * 0.5, 0.0),
		"yaw_quarters": yaw_quarters}


## A stack of painted containers lying along z, or along x, the lowest on the
## floor at base. The colours are indices into CONTAINER_COLORS, lowest first.
## A container is 2.5 m across, so its base is a quarter metre off the whole
## metres across it, which puts its box's edges on the 0.5 m grid of the
## cubes.
static func _containers(arena: Arena, node_name: String, base: Vector3, along_x: bool, colours: Array[int]) -> void:
	var placements: Array[Dictionary] = []
	for level in colours.size():
		var type := DistrictBuildings.painted(CONTAINER, CONTAINER_COLORS[colours[level]])
		placements.append(_standing(type, "Container%d" % level, base + Vector3(0.0, level * CONTAINER.size.y, 0.0),
			1 if along_x else 0))
	_building(arena, node_name, placements)


## A painted storage tank on the floor at base, turned by yaw quarters.
static func _tank(arena: Arena, node_name: String, base: Vector3, yaw_quarters: int) -> void:
	_building(arena, node_name, [_standing(DistrictBuildings.painted(STORAGE_TANK, TANK_PAINT), "Tank", base, yaw_quarters)])


## A line of painted fence panels, along x or along z, centred on base.
static func _fence(arena: Arena, node_name: String, base: Vector3, panels: int, along_x: bool) -> void:
	var type := DistrictBuildings.painted(FENCE_PANEL, FENCE_PAINT)
	var placements: Array[Dictionary] = []
	for i in panels:
		var along := (i + 0.5 - panels * 0.5) * FENCE_PANEL.size.z
		var offset := Vector3(along, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, along)
		placements.append(_standing(type, "Panel%d" % i, base + offset, 1 if along_x else 0))
	_building(arena, node_name, placements)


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
