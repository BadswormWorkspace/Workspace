class_name RobotDesign
extends Resource

## A robot as data: which block types sit in which cells, facing where.
## Stored in res://data/robots/*.tres. Cells use x right, y up, z back; the
## robot faces -Z.

const DEFAULT_FACING := Vector3i(0, 0, -1)

@export var display_name := ""
## Multiplied into every block colour, to tell robots apart.
@export var tint := Color(1, 1, 1)
## Entries: {"type": StringName, "cell": Vector3i, "facing": Vector3i (optional)}.
@export var blocks: Array[Dictionary] = []


func add_block(type_id: StringName, cell: Vector3i, facing := DEFAULT_FACING) -> RobotDesign:
	blocks.append({"type": type_id, "cell": cell, "facing": facing})
	return self
