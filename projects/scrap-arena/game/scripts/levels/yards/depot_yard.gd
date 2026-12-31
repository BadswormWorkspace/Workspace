extends EncounterYard

## The depot: the district's water tower in the middle of a yard, two siege
## tanks coming from the north and four stacks of containers to break their
## line. Two legs of one side cut bring the tower down: Leg0 and Leg1 are its
## south legs, Leg0 and Leg2 its east ones.

## The stacks south of the tower lie along x, those beside it along z.
const SOUTH_X := 12.0
const SOUTH_Z := 10.25
const SIDE_X := 18.25
const SIDE_Z := -6.0


func yard_size() -> Vector2:
	return Vector2(60.0, 60.0)


func player_spawn() -> Vector3:
	return Vector3(0.0, 0.05, 26.0)


func enemy_spawns() -> Array[Vector3]:
	return [Vector3(-12.0, 0.05, -24.0), Vector3(12.0, 0.05, -24.0)]


func enemy_wave() -> Array[String]:
	return [DistrictLevel.SIEGE_TANK, DistrictLevel.SIEGE_TANK]


func _build_yard() -> void:
	var placements := DistrictBuildings.water_tower()
	for placement in placements:
		placement["center"] -= DistrictBuildings.WATER_TOWER_BASE
	layout_building = DistrictLevel._building(self, "Tower", placements)
	DistrictLevel._containers(self, "ContainersSouthWest", Vector3(-SOUTH_X, 0.0, SOUTH_Z), true, [0, 1])
	DistrictLevel._containers(self, "ContainersSouthEast", Vector3(SOUTH_X, 0.0, SOUTH_Z), true, [1, 2])
	DistrictLevel._containers(self, "ContainersWest", Vector3(-SIDE_X, 0.0, SIDE_Z), false, [2, 3])
	DistrictLevel._containers(self, "ContainersEast", Vector3(SIDE_X, 0.0, SIDE_Z), false, [3, 0])
