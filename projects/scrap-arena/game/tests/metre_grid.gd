extends RefCounted

## The robots of stages 2 to 2c were drawn on a grid of 1 m cells, and stage 2d
## halved the cube with the same shapes. These helpers let the earlier checks
## keep naming the places they were written for: each 1 m cell is now the
## eight cells that fill it.

const CORNERS: Array[Vector3i] = [
	Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
	Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
## The old cells were centred on whole metres in x and z, where the new grid
## has its corners.
const SHIFT := Vector3i(-1, 0, -1)


## One of the cells inside a 1 m cell, enough to find the module there.
static func cell(metre_cell: Vector3i) -> Vector3i:
	return metre_cell * 2


## The eight cells that fill a 1 m cell.
static func block(metre_cell: Vector3i) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for corner in CORNERS:
		cells.append(metre_cell * 2 + corner + SHIFT)
	return cells


## Where a module of a converted type sits so that its first 1 m block fills a
## given 1 m cell, as the conversion of the designs placed it.
static func origin(metre_cell: Vector3i, facing := RobotDesign.DEFAULT_FACING) -> Vector3i:
	var basis := RobotModule.facing_basis(facing)
	var low := Vector3i(99, 99, 99)
	for corner in CORNERS:
		low = low.min(Vector3i((basis * Vector3(corner)).round()))
	return metre_cell * 2 - low + SHIFT


## Shoots away every cube a module has inside a 1 m cell.
static func destroy_block(robot: RobotBody, module: RobotModule, metre_cell: Vector3i) -> void:
	for at in block(metre_cell):
		var cube := module.cube_at(at)
		if cube:
			robot.damage_cube(module, cube, cube.health)
