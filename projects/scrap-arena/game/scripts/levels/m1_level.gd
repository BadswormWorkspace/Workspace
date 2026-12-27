class_name M1Level
extends RefCounted

## The M1 test bench, not part of the game: the M1 arena, a graybox floor and
## four walls, cover, a tall pillar for camera-collision checks, loose crates to
## shoot at and a two-storey house that collapses. The M1 checks, benches and
## captures run in it, so its places stay the Arena constants they name. Only
## scenes/arena.tscn opens it; the game opens the district (see DistrictLevel).
##
## Its machines are the prototypes, the robots made only of plain cubes: the
## starter, the strider, the target dummy, and the gunner, walker and Warlord
## enemy types. They are test fixtures, kept outside the game's data in
## res://tests/fixtures/prototypes (see the README there), and the bench adds
## their module types to the catalog when it is built.

## The designs keys 1, 2, 3 and 4 choose; the starter is the default.
const PLAYER_DESIGNS: Array[String] = [
	"res://tests/fixtures/prototypes/robots/player_starter.tres",
	"res://tests/fixtures/prototypes/robots/strider.tres",
	"res://data/robots/tank.tres",
	"res://data/robots/vehicle.tres",
]
## What the hint on the screen calls each of those designs.
const DESIGN_LABELS := {
	"res://tests/fixtures/prototypes/robots/player_starter.tres": "starter",
	"res://tests/fixtures/prototypes/robots/strider.tres": "robot",
	"res://data/robots/tank.tres": "tank",
	"res://data/robots/vehicle.tres": "vehicle",
}
const DUMMY_DESIGN := "res://tests/fixtures/prototypes/robots/target_dummy.tres"
## The waves of a run, as the enemy types each brings, one enemy of each. The
## final wave brings the leader, the Warlord, with a gunner.
const WAVE_1: Array[String] = [
	"res://tests/fixtures/prototypes/enemies/gunner.tres",
	"res://tests/fixtures/prototypes/enemies/walker.tres",
	"res://data/enemies/siege_tank.tres",
]
const FINAL_WAVE: Array[String] = [
	"res://tests/fixtures/prototypes/enemies/warlord.tres",
	"res://tests/fixtures/prototypes/enemies/gunner.tres",
]
## The prototypes' module types, which no game design uses.
const PROTOTYPE_MODULES_DIR := "res://tests/fixtures/prototypes/modules"


## Adds the prototypes' module types to the catalog, for this run only, so
## their designs can be built. The bench does it when it is built; a check
## that builds a prototype on its own does it first.
static func register_prototypes() -> void:
	ModuleCatalog.register_folder(PROTOTYPE_MODULES_DIR)


## The sky, the sun and the tonemapping, as they have been since stage 1. The
## shader global cel_look is set to 0, so robots draw as they always have.
static func build_environment(arena: Arena) -> void:
	Look.set_cel_look(0.0)
	var sky_material := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	arena.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	arena.add_child(sun)


## Builds the floor, walls, cover, pillar, crates and house in the arena, and
## sets the arena's pillar, crates and house, once the prototypes' module types
## are in the catalog. Returns the places the arena starts things at.
static func build(arena: Arena) -> ArenaLayout:
	register_prototypes()
	var half := Arena.ARENA_SIZE * 0.5
	arena.add_child(Graybox.static_box("Floor", Vector3(Arena.ARENA_SIZE, 1.0, Arena.ARENA_SIZE), Vector3(0.0, -0.5, 0.0), Color(0.32, 0.34, 0.36)))
	arena.add_child(Graybox.floor_grid(Vector2(Arena.ARENA_SIZE, Arena.ARENA_SIZE), Color(0.42, 0.45, 0.48)))

	var wall_color := Color(0.55, 0.57, 0.6)
	var wall_y := Arena.WALL_HEIGHT * 0.5
	var long := Arena.ARENA_SIZE + Arena.WALL_THICKNESS * 2.0
	arena.add_child(Graybox.static_box("WallNorth", Vector3(long, Arena.WALL_HEIGHT, Arena.WALL_THICKNESS), Vector3(0.0, wall_y, -half - Arena.WALL_THICKNESS * 0.5), wall_color))
	arena.add_child(Graybox.static_box("WallSouth", Vector3(long, Arena.WALL_HEIGHT, Arena.WALL_THICKNESS), Vector3(0.0, wall_y, half + Arena.WALL_THICKNESS * 0.5), wall_color))
	arena.add_child(Graybox.static_box("WallWest", Vector3(Arena.WALL_THICKNESS, Arena.WALL_HEIGHT, Arena.ARENA_SIZE), Vector3(-half - Arena.WALL_THICKNESS * 0.5, wall_y, 0.0), wall_color))
	arena.add_child(Graybox.static_box("WallEast", Vector3(Arena.WALL_THICKNESS, Arena.WALL_HEIGHT, Arena.ARENA_SIZE), Vector3(half + Arena.WALL_THICKNESS * 0.5, wall_y, 0.0), wall_color))

	arena.pillar = Graybox.static_box("Pillar", Arena.PILLAR_SIZE, Arena.PILLAR_POSITION + Vector3(0.0, Arena.PILLAR_SIZE.y * 0.5, 0.0), Color(0.62, 0.5, 0.42))
	arena.add_child(arena.pillar)

	var cover_color := Color(0.5, 0.52, 0.46)
	arena.add_child(Graybox.static_box("CoverA", Vector3(4.0, 1.8, 1.0), Vector3(-10.0, 0.9, 6.0), cover_color))
	arena.add_child(Graybox.static_box("CoverB", Vector3(1.0, 1.8, 4.0), Vector3(12.0, 0.9, 8.0), cover_color))
	arena.add_child(Graybox.static_box("CoverC", Vector3(3.0, 3.0, 3.0), Vector3(-14.0, 1.5, -14.0), cover_color))

	for i in Arena.CRATE_COUNT:
		var center := Arena.CRATE_ORIGIN + Vector3(i * 1.6, 0.5, 0.0)
		var crate := Graybox.rigid_box("Crate%d" % i, Vector3.ONE, center, Color(0.35, 0.55, 0.75), 10.0)
		arena.add_child(crate)
		arena.crates.append(crate)

	arena.house = Building.new()
	arena.house.name = "House"
	arena.add_child(arena.house)
	arena.house.build_house(Arena.HOUSE_ORIGIN)

	var layout := ArenaLayout.new()
	layout.player_spawn = Arena.PLAYER_SPAWN
	layout.dummy_spawn = Arena.DUMMY_SPAWN
	layout.enemy_spawns = Arena.ENEMY_SPAWNS.duplicate()
	layout.enemy_view_spot = Arena.ENEMY_VIEW_SPOT
	layout.enemy_behind_view_spot = Arena.ENEMY_BEHIND_VIEW_SPOT
	layout.bounds = AABB(Vector3(-half, 0.0, -half), Vector3(Arena.ARENA_SIZE, Arena.WALL_HEIGHT, Arena.ARENA_SIZE))
	layout.player_designs = PLAYER_DESIGNS.duplicate()
	layout.design_labels = DESIGN_LABELS.duplicate()
	layout.waves = [WAVE_1, FINAL_WAVE]
	layout.has_dummy = true
	layout.dummy_design = DUMMY_DESIGN
	layout.largest_building = arena.house
	return layout
