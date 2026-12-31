extends EncounterYard

## The overpass: a street between two rows of stacked containers, crossed by a
## slab on four pillars, its top 5 m up. The slab stands on three pillars and
## falls on the two of one side. The containers leave a gap at each end, so a
## side lane goes round from behind the player to 14 m north of the overpass.

## The middle of each row of containers, from the middle of the street, and the
## middles of their three lengths along it.
const CONTAINER_X := 7.75
const CONTAINER_Z: Array[float] = [-8.0, 4.0, 16.0]
## The pillars' middles, from the overpass's middle along x and z.
const PILLAR_AT := 4.5


func yard_size() -> Vector2:
	return Vector2(60.0, 80.0)


func player_spawn() -> Vector3:
	return Vector3(0.0, 0.05, 30.0)


func enemy_spawns() -> Array[Vector3]:
	return [Vector3(0.0, 0.05, -28.0)]


func _build_yard() -> void:
	var pillar := DistrictBuildings.PILLAR
	var slab := DistrictBuildings.SLAB
	var placements: Array[Dictionary] = []
	for z: float in [-PILLAR_AT, PILLAR_AT]:
		for x: float in [-PILLAR_AT, PILLAR_AT]:
			placements.append(DistrictBuildings._placed(pillar, "Pillar%s%s" % ["N" if z < 0.0 else "S", "W" if x < 0.0 else "E"],
				Vector3(x, pillar.size.y * 0.5, z)))
	placements.append(DistrictBuildings._placed(slab, "Deck", Vector3(0.0, pillar.size.y + slab.size.y * 0.5, 0.0)))
	layout_building = DistrictLevel._building(self, "Overpass", placements)
	for i in CONTAINER_Z.size():
		DistrictLevel._containers(self, "ContainersWest%d" % i, Vector3(-CONTAINER_X, 0.0, CONTAINER_Z[i]), false, [0, 1])
		DistrictLevel._containers(self, "ContainersEast%d" % i, Vector3(CONTAINER_X, 0.0, CONTAINER_Z[i]), false, [2, 3])
