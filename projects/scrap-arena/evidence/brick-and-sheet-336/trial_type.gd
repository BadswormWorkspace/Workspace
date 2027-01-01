extends PieceType
## A kit type whose steel cubes have the health of sheet metal (issue #336);
## its concrete ones keep theirs.

var sheet := 40.0


static func made_from(type: PieceType, health: float) -> PieceType:
	var made := new()
	for property in type.get_property_list():
		if property["usage"] & PROPERTY_USAGE_STORAGE and property["name"] not in ["script", "resource_path", "resource_name"]:
			made.set(property["name"], type.get(property["name"]))
	made.sheet = health
	return made


func _health_of(cell: Vector3i) -> float:
	return sheet if cube_material(cell) == &"steel" else super(cell)
