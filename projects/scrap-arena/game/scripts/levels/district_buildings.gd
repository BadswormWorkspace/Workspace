class_name DistrictBuildings
extends RefCounted

## The district's buildings and landmarks, as placements of the kit's pieces
## for Building.build_from: the workshop, the annex, the catwalk between them
## and the water tower. Each placement is a dictionary of the piece's type,
## its name, the centre of its box in the world and its quarter turns about y.
## Heights come from the kit's sizes: a storey is a pillar and a floor slab,
## and the catwalk's legs and deck make the same height, so its deck is level
## with the workshop's upper floor and the annex's roof.
##
## North is -Z. The workshop stands on the north edge with its open front to
## the yard, as the M1 house does, with a shed against its west end; the annex
## stands north east of it, and the catwalk joins the workshop's upper floor
## to the annex's roof. The water tower stands in the north east corner.

const PILLAR := preload("res://data/structures/concrete_pillar.tres")
const SLAB := preload("res://data/structures/floor_slab.tres")
const BRICK_WALL := preload("res://data/structures/brick_wall.tres")
const WINDOW_WALL := preload("res://data/structures/window_wall.tres")
const CONCRETE_WALL := preload("res://data/structures/concrete_wall.tres")
const BEAM := preload("res://data/structures/steel_beam.tres")
const COLUMN := preload("res://data/structures/steel_column.tres")
const STAIRS := preload("res://data/structures/stairs.tres")
const ROOF := preload("res://data/structures/corrugated_roof.tres")
const RAILING := preload("res://data/structures/railing.tres")
const DECK := preload("res://data/structures/catwalk_deck.tres")
const LEG := preload("res://data/structures/catwalk_leg.tres")
const TOWER_LEG := preload("res://data/structures/water_tower_leg.tres")
const TOWER_TANK := preload("res://data/structures/water_tower_tank.tres")
const TOWER_ROOF := preload("res://data/structures/water_tower_roof.tres")

## The workshop's north west corner on the floor, not counting its shed: its
## two bays, each a floor slab wide and deep, extend east (+x) and south (+z).
const WORKSHOP_CORNER := Vector3(-28.0, 0.0, -42.0)
## The annex's north west corner on the floor; it is a floor slab wide and deep.
const ANNEX_CORNER := Vector3(8.0, 0.0, -42.0)
## The catwalk runs along x from the workshop's east side to the annex's west
## side, its middle on this line.
const CATWALK_Z := -35.0
## The floor point under the middle of the water tower.
const WATER_TOWER_BASE := Vector3(38.0, 0.0, -34.0)
## The water tower's legs stand this far from its middle along x and z.
const WATER_TOWER_SPREAD := 3.0
const WATER_TANK_PAINT := Color(0.42, 0.5, 0.55)

## Kit pieces painted a colour, made once each (see painted).
static var _painted_types := {}
## Steel materials painted a colour, made once each (see paint).
static var _paints := {}


## The workshop: two bays side by side and two storeys, as the M1 house, each
## bay standing on its own pillars, so one bay can fall while the other
## stands. The ground floor of bay 0 is open, so a robot can stand under it;
## bay 1 has walls at the back and the east. Upstairs, the back walls have
## windows, bay 0 has its west wall and bay 1 its front and the north half of
## its east side, where the catwalk arrives. A steel roof on beams covers each
## bay, and a steel shed stands against the west end. Pieces are named after
## their bay, storey and place as in the M1 house: Bay0GroundPillarFrontLeft,
## Bay0Floor, Bay1UpperWallBack0, Bay1RoofBeamLeft, Bay1RoofFront, and the
## shed's ShedColumnBackLeft, ShedBeamBack, ShedRoof.
static func workshop() -> Array[Dictionary]:
	var placements: Array[Dictionary] = []
	for bay in 2:
		_add_bay(placements, bay, WORKSHOP_CORNER + Vector3(bay * SLAB.size.x, 0.0, 0.0))
	_add_shed(placements)
	return placements


## The annex: four pillars and eight walls under a floor slab roof, as high as
## the workshop's upper floor, with stairs up its east side to a landing level
## with the roof. Windows look out over the yard and towards the catwalk.
static func annex() -> Array[Dictionary]:
	var placements: Array[Dictionary] = []
	var c := ANNEX_CORNER
	var span := SLAB.size.x
	var inset := PILLAR.size.x * 0.5
	for z: float in [c.z + inset, c.z + span - inset]:
		for x: float in [c.x + inset, c.x + span - inset]:
			placements.append(_placed(PILLAR, "Pillar%s%s" % ["Back" if z < c.z + span * 0.5 else "Front", "Left" if x < c.x + span * 0.5 else "Right"],
				Vector3(x, PILLAR.size.y * 0.5, z)))
	var walls := {
		"Back": [CONCRETE_WALL, CONCRETE_WALL], "Front": [WINDOW_WALL, WINDOW_WALL],
		"Left": [WINDOW_WALL, CONCRETE_WALL], "Right": [CONCRETE_WALL, CONCRETE_WALL],
	}
	for side: String in walls:
		_add_walls(placements, "Wall%s" % side, walls[side], c, side, 0.0)
	placements.append(_placed(SLAB, "Roof", Vector3(c.x + span * 0.5, PILLAR.size.y + SLAB.size.y * 0.5, c.z + span * 0.5)))
	# The stairs rise northwards against the east wall, to a landing at the north end.
	placements.append(_placed(STAIRS, "Stairs", Vector3(c.x + span + STAIRS.size.x * 0.5, STAIRS.size.y * 0.5,
		c.z + 1.0 + STAIRS.size.z * 0.5)))
	return placements


## The catwalk, a landmark of its own: a steel deck on a trestle leg at each
## end, from the workshop's upper floor to the annex's roof, with railings
## along both sides. Breaking its legs drops the deck.
static func catwalk() -> Array[Dictionary]:
	var placements: Array[Dictionary] = []
	var west := WORKSHOP_CORNER.x + SLAB.size.x * 2.0
	var east := ANNEX_CORNER.x
	var middle := (west + east) * 0.5
	var top := LEG.size.y + DECK.size.y
	placements.append(_placed(LEG, "CatwalkLegWest", Vector3(west + LEG.size.x * 0.5, LEG.size.y * 0.5, CATWALK_Z)))
	placements.append(_placed(LEG, "CatwalkLegEast", Vector3(east - LEG.size.x * 0.5, LEG.size.y * 0.5, CATWALK_Z)))
	placements.append(_placed(DECK, "CatwalkDeck", Vector3(middle, LEG.size.y + DECK.size.y * 0.5, CATWALK_Z)))
	var count := int(DECK.size.x / RAILING.size.z)
	for side: String in ["North", "South"]:
		var z := CATWALK_Z + (DECK.size.z - RAILING.size.x) * (-0.5 if side == "North" else 0.5)
		for i in count:
			var x := middle + (i + 0.5 - count * 0.5) * RAILING.size.z
			placements.append(_placed(RAILING, "CatwalkRailing%s%d" % [side, i], Vector3(x, top + RAILING.size.y * 0.5, z), 1))
	return placements


## The water tower, a landmark of its own: a painted tank on four lattice
## legs, under a conical roof. Breaking two legs on a side tips it over.
static func water_tower() -> Array[Dictionary]:
	var placements: Array[Dictionary] = []
	var base := WATER_TOWER_BASE
	for i in 4:
		var x := base.x + (WATER_TOWER_SPREAD if i % 2 == 0 else -WATER_TOWER_SPREAD)
		var z := base.z + (WATER_TOWER_SPREAD if i < 2 else -WATER_TOWER_SPREAD)
		placements.append(_placed(TOWER_LEG, "Leg%d" % i, Vector3(x, TOWER_LEG.size.y * 0.5, z)))
	var tank_bottom := TOWER_LEG.size.y
	placements.append(_placed(painted(TOWER_TANK, WATER_TANK_PAINT), "Tank",
		Vector3(base.x, tank_bottom + TOWER_TANK.size.y * 0.5, base.z)))
	placements.append(_placed(TOWER_ROOF, "Roof",
		Vector3(base.x, tank_bottom + TOWER_TANK.size.y + TOWER_ROOF.size.y * 0.5, base.z)))
	return placements


## A kit piece painted a colour: its main surface is steel painted with it,
## its rust and chips showing through.
static func painted(type: PieceType, colour: Color) -> PieceType:
	var key := "%s %s" % [type.id, colour]
	if not _painted_types.has(key):
		var copy: PieceType = type.duplicate()
		copy.color = colour
		copy.material = paint(colour)
		_painted_types[key] = copy
	return _painted_types[key]


## The steel material painted a colour.
static func paint(colour: Color) -> Material:
	if not _paints.has(colour):
		var material: ShaderMaterial = Look.material(&"steel").duplicate()
		material.set_shader_parameter(&"albedo", colour)
		_paints[colour] = material
	return _paints[colour]


static func _placed(type: PieceType, piece_name: String, center: Vector3, yaw_quarters := 0) -> Dictionary:
	return {"type": type, "name": piece_name, "center": center, "yaw_quarters": yaw_quarters}


## A bay of the workshop whose north west corner on the floor is corner.
static func _add_bay(placements: Array[Dictionary], bay: int, corner: Vector3) -> void:
	var prefix := "Bay%d" % bay
	var span := SLAB.size.x
	var inset := PILLAR.size.x * 0.5
	var storey := PILLAR.size.y + SLAB.size.y
	# Walls by storey and side, from west to east or north to south; null
	# leaves a wall's place open.
	var walls := {
		0: {"Ground": {}, "Upper": {"Back": [WINDOW_WALL, WINDOW_WALL], "Left": [BRICK_WALL, BRICK_WALL]}},
		1: {"Ground": {"Back": [BRICK_WALL, WINDOW_WALL], "Right": [BRICK_WALL, BRICK_WALL]},
			"Upper": {"Back": [WINDOW_WALL, WINDOW_WALL], "Front": [WINDOW_WALL, WINDOW_WALL], "Right": [BRICK_WALL, null]}},
	}
	for level in 2:
		var storey_name: String = ["Ground", "Upper"][level]
		var bottom := level * storey
		for z: float in [corner.z + inset, corner.z + span - inset]:
			for x: float in [corner.x + inset, corner.x + span - inset]:
				placements.append(_placed(PILLAR, "%s%sPillar%s%s" % [prefix, storey_name, "Back" if z < corner.z + span * 0.5 else "Front",
					"Left" if x < corner.x + span * 0.5 else "Right"], Vector3(x, bottom + PILLAR.size.y * 0.5, z)))
		var sides: Dictionary = walls[bay][storey_name]
		for side: String in sides:
			_add_walls(placements, "%s%sWall%s" % [prefix, storey_name, side], sides[side], corner, side, bottom)
		if level == 0:
			placements.append(_placed(SLAB, prefix + "Floor", Vector3(corner.x + span * 0.5, PILLAR.size.y + SLAB.size.y * 0.5, corner.z + span * 0.5)))
	# The roof: a beam along z on each line of upper pillars, and two steel
	# roof panels across the beams.
	var beam_y := storey + PILLAR.size.y + BEAM.size.y * 0.5
	for x: float in [corner.x + inset, corner.x + span - inset]:
		placements.append(_placed(BEAM, "%sRoofBeam%s" % [prefix, "Left" if x < corner.x + span * 0.5 else "Right"],
			Vector3(x, beam_y, corner.z + span * 0.5)))
	var roof_y := beam_y + (BEAM.size.y + ROOF.size.y) * 0.5
	for i in 2:
		placements.append(_placed(ROOF, "%sRoof%s" % [prefix, ["Back", "Front"][i]],
			Vector3(corner.x + span * 0.5, roof_y, corner.z + (i + 0.5) * ROOF.size.z)))


## The walls of one side of a square of pillars a floor slab wide, whose
## north west corner on the floor is corner: between the pillars, centred on
## their line, standing on bottom. A wall along z is a kit wall turned a
## quarter. Named prefix0, prefix1 from west to east or north to south; a
## null type leaves its place open.
static func _add_walls(placements: Array[Dictionary], prefix: String, types: Array, corner: Vector3, side: String,
		bottom: float) -> void:
	var span := SLAB.size.x
	var inset := PILLAR.size.x * 0.5
	var line := {"Back": corner.z + inset, "Front": corner.z + span - inset,
		"Left": corner.x + inset, "Right": corner.x + span - inset}[side] as float
	var along_x := side == "Back" or side == "Front"
	var start := (corner.x if along_x else corner.z) + PILLAR.size.x
	for i in types.size():
		var type := types[i] as PieceType
		if type == null:
			continue
		var along := start + (i + 0.5) * type.size.x
		var center := Vector3(along, bottom + type.size.y * 0.5, line) if along_x else Vector3(line, bottom + type.size.y * 0.5, along)
		placements.append(_placed(type, "%s%d" % [prefix, i], center, 0 if along_x else 1))


## A lean-to shed against the workshop's west end, at the back: a corrugated
## steel roof on two beams along x, each on two steel columns.
static func _add_shed(placements: Array[Dictionary]) -> void:
	var east := WORKSHOP_CORNER.x
	var west := east - BEAM.size.z
	var back := WORKSHOP_CORNER.z
	var front := back + ROOF.size.z
	var inset := COLUMN.size.x * 0.5
	for z: float in [back + inset, front - inset]:
		var row := "Back" if z < (back + front) * 0.5 else "Front"
		for x: float in [west + inset, east - inset]:
			placements.append(_placed(COLUMN, "ShedColumn%s%s" % [row, "Left" if x < (west + east) * 0.5 else "Right"],
				Vector3(x, COLUMN.size.y * 0.5, z)))
		placements.append(_placed(BEAM, "ShedBeam%s" % row, Vector3((west + east) * 0.5, COLUMN.size.y + BEAM.size.y * 0.5, z), 1))
	placements.append(_placed(ROOF, "ShedRoof", Vector3((west + east) * 0.5, COLUMN.size.y + BEAM.size.y + ROOF.size.y * 0.5,
		(back + front) * 0.5)))
