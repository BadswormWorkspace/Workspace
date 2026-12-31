extends EncounterYard

## The old-town square: 18 x 18 m among brick houses, with a siege tank in it.
## No way out is wide enough for the tank, whatever the player brings down: the
## alley south is 3.5 m, and solid jambs on the square's side of the two
## breakable walls leave each panel an opening of 3.75 m (the tank is 4 m wide,
## the vehicle 3).
## The west house is open to the south and faces the square with a window wall
## and a brick wall; the east side is a run of two brick panels between
## concrete pillars.

## The height of the walls nothing breaks.
const HIGH := 4.5
## The west house's north west corner on the floor; it is a floor slab wide.
const HOUSE_CORNER := Vector3(-19.0, 0.0, -15.0)
## The middle of the east run's line, and of its pillars and panels along it.
const RUN_X := 9.5
const RUN_PILLARS: Array[float] = [-15.0, -10.0, -5.0]
const RUN_PANELS: Array[float] = [-12.5, -7.5]
## The faces the jambs stand against, on the square's side of the two walls, and
## how far each jamb comes into the square.
const EAST_FACE := 9.0
const WEST_FACE := -9.0
const JAMB := 0.5


func yard_size() -> Vector2:
	return Vector2(56.0, 76.0)


func player_spawn() -> Vector3:
	return Vector3(0.0, 0.05, 30.0)


## Towards the square's corners, so a vehicle standing to one side of it leaves
## the tank room to appear; one across the very middle leaves none (the tank
## needs a clear square of nearly 10 m), and the wave waits for it to move.
func enemy_spawns() -> Array[Vector3]:
	return [Vector3(-3.5, 0.05, -14.0), Vector3(3.5, 0.05, -6.0), Vector3(3.5, 0.05, -14.0), Vector3(-3.5, 0.05, -6.0)]


func _build_yard() -> void:
	_block("NorthSide", -10.0, 10.0, -19.5, -19.0)
	_block("SouthSideWest", -10.0, -2.25, -1.0, -0.5)
	_block("SouthSideEast", 2.25, 10.0, -1.0, -0.5)
	_block("AlleyWest", -2.25, -1.75, -1.0, 12.0)
	_block("AlleyEast", 1.75, 2.25, -1.0, 12.0)
	_block("AlleyScreen", -5.0, 5.0, 20.75, 21.25)
	_block("WestSideNorth", -10.0, -9.0, -19.0, -15.0)
	_block("WestSideSouth", -10.0, -9.0, -5.0, -1.0)
	_block("EastSideNorth", 9.0, 10.0, -19.0, -15.5)
	_block("EastSideSouth", 9.0, 10.0, -4.5, -1.0)
	_block("EastJambNorth", EAST_FACE - JAMB, EAST_FACE, -15.5, -14.375)
	_block("EastJambMiddle", EAST_FACE - JAMB, EAST_FACE, -10.625, -9.375)
	_block("EastJambSouth", EAST_FACE - JAMB, EAST_FACE, -5.625, -4.5)
	_block("WestJambNorth", WEST_FACE, WEST_FACE + JAMB, -15.0, -13.875)
	_block("WestJambMiddle", WEST_FACE, WEST_FACE + JAMB, -10.125, -9.875)
	_block("WestJambSouth", WEST_FACE, WEST_FACE + JAMB, -6.125, -5.0)
	layout_building = DistrictLevel._building(self, "WestHouse", _house())
	DistrictLevel._building(self, "EastRun", _east_run())


## A solid wall between two x and two z, standing on the floor.
func _block(node_name: String, x0: float, x1: float, z0: float, z1: float) -> void:
	solid(node_name, Vector3(x1 - x0, HIGH, z1 - z0), Vector3((x0 + x1) * 0.5, HIGH * 0.5, (z0 + z1) * 0.5))


## Four pillars, a slab for a roof and walls on the back, the west and the side
## facing the square: WallRight0 is the window, WallRight1 the brick beside it.
func _house() -> Array[Dictionary]:
	var pillar := DistrictBuildings.PILLAR
	var slab := DistrictBuildings.SLAB
	var span := slab.size.x
	var inset := pillar.size.x * 0.5
	var c := HOUSE_CORNER
	var placements: Array[Dictionary] = []
	for z: float in [c.z + inset, c.z + span - inset]:
		for x: float in [c.x + inset, c.x + span - inset]:
			placements.append(DistrictBuildings._placed(pillar, "Pillar%s%s" % ["Back" if z < c.z + span * 0.5 else "Front",
				"Left" if x < c.x + span * 0.5 else "Right"], Vector3(x, pillar.size.y * 0.5, z)))
	var brick := DistrictBuildings.BRICK_WALL
	DistrictBuildings._add_walls(placements, "WallRight", [DistrictBuildings.WINDOW_WALL, brick], c, "Right", 0.0)
	DistrictBuildings._add_walls(placements, "WallBack", [brick, brick], c, "Back", 0.0)
	DistrictBuildings._add_walls(placements, "WallLeft", [brick, brick], c, "Left", 0.0)
	placements.append(DistrictBuildings._placed(slab, "Roof", Vector3(c.x + span * 0.5, pillar.size.y + slab.size.y * 0.5, c.z + span * 0.5)))
	return placements


func _east_run() -> Array[Dictionary]:
	var pillar := DistrictBuildings.PILLAR
	var wall := DistrictBuildings.BRICK_WALL
	var placements: Array[Dictionary] = []
	for i in RUN_PILLARS.size():
		placements.append(DistrictBuildings._placed(pillar, "Pillar%d" % i, Vector3(RUN_X, pillar.size.y * 0.5, RUN_PILLARS[i])))
	# A kit wall lies along x: a quarter turn lays it along the run.
	for i in RUN_PANELS.size():
		placements.append(DistrictBuildings._placed(wall, "Panel%d" % i, Vector3(RUN_X, wall.size.y * 0.5, RUN_PANELS[i]), 1))
	return placements
