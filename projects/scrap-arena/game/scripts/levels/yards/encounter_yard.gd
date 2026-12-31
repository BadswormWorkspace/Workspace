class_name EncounterYard
extends Arena

## A graybox yard of one Proving City encounter (issue #218, see
## docs/scrap-arena/proving-city-encounters-design.md): flat asphalt, concrete
## perimeter walls and the district's sky, light and cel look, with one wave of
## siege tanks and no dummy. The vehicle is the player's first design and key 2
## gives the tank, as in the district. A wave with no leader ends with its
## banner, and there is no victory screen.
##
## Each yard is a scene of its own, opened by its path:
##   godot --path . res://scenes/yards/overpass.tscn
##
## North is -Z; the player starts in the south, facing north.

## The building the collapse bench would bring down (ArenaLayout.largest_building).
var layout_building: Building


## Width (x) and depth (z) of the floor inside the perimeter.
func yard_size() -> Vector2:
	return Vector2(60.0, 60.0)


func player_spawn() -> Vector3:
	return Vector3(0.0, 0.05, 24.0)


func enemy_spawns() -> Array[Vector3]:
	return [Vector3(0.0, 0.05, -24.0)]


## The enemy types of the yard's only wave.
func enemy_wave() -> Array[String]:
	return [DistrictLevel.SIEGE_TANK]


## The yard's own buildings and walls.
func _build_yard() -> void:
	pass


func _build_level() -> void:
	DistrictLevel.build_environment(self)
	var size := yard_size()
	var half := size * 0.5
	solid("Floor", Vector3(size.x, 1.0, size.y), Vector3(0.0, -0.5, 0.0), &"asphalt")
	var y := WALL_HEIGHT * 0.5
	var long_x := size.x + WALL_THICKNESS * 2.0
	solid("WallNorth", Vector3(long_x, WALL_HEIGHT, WALL_THICKNESS), Vector3(0.0, y, -half.y - WALL_THICKNESS * 0.5))
	solid("WallSouth", Vector3(long_x, WALL_HEIGHT, WALL_THICKNESS), Vector3(0.0, y, half.y + WALL_THICKNESS * 0.5))
	solid("WallWest", Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y), Vector3(-half.x - WALL_THICKNESS * 0.5, y, 0.0))
	solid("WallEast", Vector3(WALL_THICKNESS, WALL_HEIGHT, size.y), Vector3(half.x + WALL_THICKNESS * 0.5, y, 0.0))
	_build_yard()

	layout = ArenaLayout.new()
	layout.player_spawn = player_spawn()
	layout.enemy_spawns = enemy_spawns()
	layout.enemy_view_spot = player_spawn()
	layout.bounds = AABB(Vector3(-half.x, 0.0, -half.y), Vector3(size.x, WALL_HEIGHT, size.y))
	layout.player_designs = DistrictLevel.PLAYER_DESIGNS.duplicate()
	layout.design_labels = DistrictLevel.DESIGN_LABELS.duplicate()
	layout.waves = [enemy_wave()]
	layout.has_dummy = false
	layout.largest_building = layout_building


## A static box that nothing breaks, concrete unless told otherwise.
func solid(node_name: String, size: Vector3, center: Vector3, material: StringName = &"concrete") -> void:
	add_child(DistrictLevel._static_box(node_name, size, center, Look.material(material)))
