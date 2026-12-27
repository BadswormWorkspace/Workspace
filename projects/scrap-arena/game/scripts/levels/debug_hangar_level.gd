class_name DebugHangarLevel
extends RefCounted

## The debug hangar's level, a development tool (see DebugHangar), drawn in the
## district's cel-shaded look (see Look) with the district's building kit. No
## waves, no enemies, no dummy.
##
## North is -Z. From south to north:
##   - the hangar: four concrete walls round a square floor, open to the sky so
##     the editor's orbit camera can look down at the vehicle, with a low
##     concrete platform in the middle where the editor's vehicle stands,
##     facing north, and a wide door in the north wall;
##   - the yard beyond the door, darker asphalt, where the copy of the design
##     starts facing north at COPY_START. Straight ahead lies the straight of
##     the preview loop, with a concrete ramp on it; past the ramp, barriers
##     and fence lines, light props the copy can shoot and ram, and a light
##     pole at each corner of the yard.
## Concrete walls close the whole level. The hangar's walls are kit pieces and
## can break, as the district's do.

## The floor inside the perimeter: x from -FLOOR_HALF_WIDTH to FLOOR_HALF_WIDTH,
## z from FLOOR_NORTH to FLOOR_SOUTH.
const FLOOR_HALF_WIDTH := 26.0
const FLOOR_NORTH := -52.0
const FLOOR_SOUTH := 34.0
## The space inside the hangar's walls, from the floor up to their top.
const HANGAR := AABB(Vector3(-10.0, 0.0, 10.0), Vector3(20.0, 4.5, 20.0))
## Half the width of the door in the hangar's north wall, between its jambs.
const DOOR_HALF_WIDTH := 5.0
## The platform in the middle of the hangar: its size, and where the editor's
## vehicle stands on it, facing north through the door.
const PLATFORM_SIZE := Vector3(8.0, 0.3, 8.0)
const PLATFORM := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.35, 20.0))
## Where the copy starts in the yard, facing north down the loop's straight.
const COPY_START := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 3.0))
## The yard's asphalt: x from -YARD_HALF_WIDTH to YARD_HALF_WIDTH, z from
## YARD_NORTH to the hangar's north wall.
const YARD_HALF_WIDTH := 24.0
const YARD_NORTH := -50.0
## The ramp on the straight: its size, how steeply it rises towards the north,
## and where its low south edge meets the floor.
const RAMP_SIZE := Vector3(6.0, 0.5, 8.0)
const RAMP_DEGREES := 12.0
const RAMP_FOOT := Vector3(0.0, 0.0, -10.0)

## The group of the yard's targets, the buildings build_targets makes.
const TARGETS_GROUP := &"debug_hangar_targets"

const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const CONCRETE_PILLAR := preload("res://data/structures/concrete_pillar.tres")

const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"


## The district's sky, haze, low sun and outlines.
static func build_environment(arena: Arena) -> void:
	DistrictLevel.build_environment(arena)


## Builds the hangar and the yard in the arena and returns the layout: the copy
## starts as the player at COPY_START.
static func build(arena: Arena) -> ArenaLayout:
	_build_ground(arena)
	_build_perimeter(arena)
	var hangar := build_hangar(arena)
	arena.add_child(DistrictLevel._static_box("Platform", PLATFORM_SIZE,
		Vector3(PLATFORM.origin.x, PLATFORM_SIZE.y * 0.5, PLATFORM.origin.z), Look.material(&"concrete")))
	arena.add_child(_ramp())
	build_targets(arena)

	var layout := ArenaLayout.new()
	layout.player_spawn = COPY_START.origin
	layout.dummy_spawn = COPY_START.origin
	layout.enemy_view_spot = COPY_START.origin
	layout.enemy_behind_view_spot = COPY_START.origin
	layout.bounds = AABB(Vector3(-FLOOR_HALF_WIDTH, 0.0, FLOOR_NORTH),
		Vector3(FLOOR_HALF_WIDTH * 2.0, Arena.WALL_HEIGHT, FLOOR_SOUTH - FLOOR_NORTH))
	layout.player_designs = [VEHICLE_DESIGN]
	layout.design_labels = {VEHICLE_DESIGN: "vehicle"}
	layout.waves = []
	layout.has_dummy = false
	layout.largest_building = hangar
	return layout


## The ground's worn asphalt, and the yard's darker asphalt laid on it.
static func _build_ground(arena: Arena) -> void:
	var size := Vector3(FLOOR_HALF_WIDTH * 2.0, 1.0, FLOOR_SOUTH - FLOOR_NORTH)
	arena.add_child(DistrictLevel._static_box("Floor", size, Vector3(0.0, -0.5, (FLOOR_NORTH + FLOOR_SOUTH) * 0.5),
		Look.material(&"asphalt")))
	var yard: ShaderMaterial = Look.material(&"asphalt").duplicate()
	yard.set_shader_parameter(&"albedo", DistrictLevel.YARD_ASPHALT)
	# A plane, not a thin box: the outline pass would catch the box's sides.
	var plane := PlaneMesh.new()
	plane.size = Vector2(YARD_HALF_WIDTH * 2.0, HANGAR.position.z - YARD_NORTH)
	plane.material = yard
	var asphalt := MeshInstance3D.new()
	asphalt.name = "Yard"
	asphalt.mesh = plane
	asphalt.position = Vector3(0.0, 0.011, (YARD_NORTH + HANGAR.position.z) * 0.5)
	arena.add_child(asphalt)


## Four concrete walls round the floor, as in the district.
static func _build_perimeter(arena: Arena) -> void:
	var concrete := Look.material(&"concrete")
	var y := Arena.WALL_HEIGHT * 0.5
	var thickness := Arena.WALL_THICKNESS
	var width := FLOOR_HALF_WIDTH * 2.0 + thickness * 2.0
	var depth := FLOOR_SOUTH - FLOOR_NORTH
	var middle_z := (FLOOR_NORTH + FLOOR_SOUTH) * 0.5
	arena.add_child(DistrictLevel._static_box("WallNorth", Vector3(width, Arena.WALL_HEIGHT, thickness), Vector3(0.0, y, FLOOR_NORTH - thickness * 0.5), concrete))
	arena.add_child(DistrictLevel._static_box("WallSouth", Vector3(width, Arena.WALL_HEIGHT, thickness), Vector3(0.0, y, FLOOR_SOUTH + thickness * 0.5), concrete))
	arena.add_child(DistrictLevel._static_box("WallWest", Vector3(thickness, Arena.WALL_HEIGHT, depth), Vector3(-FLOOR_HALF_WIDTH - thickness * 0.5, y, middle_z), concrete))
	arena.add_child(DistrictLevel._static_box("WallEast", Vector3(thickness, Arena.WALL_HEIGHT, depth), Vector3(FLOOR_HALF_WIDTH + thickness * 0.5, y, middle_z), concrete))


## Builds the hangar's walls whole, as the Building named Hangar, and returns
## it. The debug hangar builds them again when a driven test ends.
static func build_hangar(arena: Arena) -> Building:
	return DistrictLevel._building(arena, "Hangar", _hangar_walls())


## The hangar's walls, kit concrete walls just outside HANGAR: five along the
## back and each side, one each side of the door at the front, the door's jambs
## and the corners concrete pillars. Named Back0..4, West0..4 and East0..4
## from north to south or west to east, FrontWest and FrontEast,
## JambWest and JambEast, Corner<North|South><West|East>.
static func _hangar_walls() -> Array[Dictionary]:
	var placements: Array[Dictionary] = []
	var wall := CONCRETE_WALL.size
	var west := HANGAR.position.x
	var east := HANGAR.end.x
	var north := HANGAR.position.z
	var south := HANGAR.end.z
	var half := wall.z * 0.5
	for i in 5:
		var along := (i + 0.5) * wall.x
		placements.append(DistrictLevel._standing(CONCRETE_WALL, "Back%d" % i, Vector3(west + along, 0.0, south + half)))
		placements.append(DistrictLevel._standing(CONCRETE_WALL, "West%d" % i, Vector3(west - half, 0.0, north + along), 1))
		placements.append(DistrictLevel._standing(CONCRETE_WALL, "East%d" % i, Vector3(east + half, 0.0, north + along), 1))
	placements.append(DistrictLevel._standing(CONCRETE_WALL, "FrontWest", Vector3(west + wall.x * 0.5, 0.0, north - half)))
	placements.append(DistrictLevel._standing(CONCRETE_WALL, "FrontEast", Vector3(east - wall.x * 0.5, 0.0, north - half)))
	var jamb := CONCRETE_PILLAR.size.x * 0.5
	placements.append(DistrictLevel._standing(CONCRETE_PILLAR, "JambWest", Vector3(-DOOR_HALF_WIDTH - jamb, 0.0, north - half)))
	placements.append(DistrictLevel._standing(CONCRETE_PILLAR, "JambEast", Vector3(DOOR_HALF_WIDTH + jamb, 0.0, north - half)))
	for z: float in [north - half, south + half]:
		for x: float in [west - jamb, east + jamb]:
			placements.append(DistrictLevel._standing(CONCRETE_PILLAR, "Corner%s%s" % ["North" if z < north else "South",
				"West" if x < 0.0 else "East"], Vector3(x, 0.0, z)))
	return placements


## A concrete slab tilted up towards the north, its low south edge on the
## floor at RAMP_FOOT: a car takes it at speed and leaves its north edge in the
## air.
static func _ramp() -> StaticBody3D:
	var angle := deg_to_rad(RAMP_DEGREES)
	var basis := Basis(Vector3.RIGHT, angle)
	# The top south edge of the slab, from its middle, once tilted.
	var top_south := basis * Vector3(0.0, RAMP_SIZE.y * 0.5, RAMP_SIZE.z * 0.5)
	var ramp := DistrictLevel._static_box("Ramp", RAMP_SIZE, RAMP_FOOT - top_south, Look.material(&"concrete"))
	ramp.basis = basis
	return ramp


## Builds the light props the copy can shoot and ram, whole, and returns
## them, each in TARGETS_GROUP: two barriers either side of the straight past
## the ramp, a fence line each side of the yard and one across its north end,
## and a light pole at each corner of the yard. The debug hangar builds them
## again each time the preview loop starts.
static func build_targets(arena: Arena) -> Array[Building]:
	var names: Array[String] = []
	var barriers: Array[Vector3] = [Vector3(-6.0, 0.0, -28.0), Vector3(6.0, 0.0, -28.0)]
	for i in barriers.size():
		names.append("Barrier%d" % i)
		DistrictLevel._building(arena, names[-1], [DistrictLevel._standing(DistrictLevel.BARRIER, "Barrier", barriers[i], 1)])
	DistrictLevel._fence(arena, "FenceWest", Vector3(-14.0, 0.0, -26.0), 4, false)
	DistrictLevel._fence(arena, "FenceEast", Vector3(14.0, 0.0, -26.0), 4, false)
	DistrictLevel._fence(arena, "FenceNorth", Vector3(0.0, 0.0, -44.0), 3, true)
	names.append_array(["FenceWest", "FenceEast", "FenceNorth"])
	var spots: Array[Vector2] = [Vector2(-20.0, -6.0), Vector2(20.0, -6.0), Vector2(-20.0, -44.0), Vector2(20.0, -44.0)]
	for i in spots.size():
		names.append("LightPole%d" % i)
		# The model's lamp reaches towards +x; half a turn sends it towards -x.
		DistrictLevel._building(arena, names[-1], [DistrictLevel._standing(DistrictLevel.LIGHT_POLE, "LightPole",
			Vector3(spots[i].x, 0.0, spots[i].y), 0 if spots[i].x < 0.0 else 2)])
	var built: Array[Building] = []
	for target_name in names:
		var target := arena.get_node(target_name) as Building
		target.add_to_group(TARGETS_GROUP)
		built.append(target)
	return built
