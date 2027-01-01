class_name SidePull
extends RefCounted

## What happens to a robot on tracks or wheels when nothing drives it on one
## side any more, lost or stopped: that side drags over the ground while the
## other pushes, so it pulls round towards the dragging side.
##
## How hard comes from where the push is and how the mass lies. A push F at a
## distance e beside the centre of mass speeds the robot up by F / m and turns
## it by F * e / I, so for each metre it drives it turns by e * m / I. The
## ground resists the turn, and only a share of it is left. Both sides driving,
## well or badly, hold it straight: their grip takes up the difference.

## The share of the turn that the ground lets through: a track skids round,
## wheels grip across the way they roll. At this share the vehicle, which
## steers less the faster it goes, can be held straight up to about 70% of the
## speed it has left. First values, for the owner's play test (issue #365).
const TRACKS_SHARE := 0.5
const WHEELS_SHARE := 0.25
## Something that drives no further than this from the middle drives both
## sides, in metres.
const MIDDLE := 0.25

## Whether a side drags.
var drags := false
## How far it turns for each metre it drives forwards, in radians, positive to
## the left.
var curvature := 0.0
## Where the dragging side is across the robot, in metres from its origin, to
## the right.
var drag_x := 0.0


## For the modules of a robot, in their design pose.
static func of(modules: Array[RobotModule]) -> SidePull:
	var pull := SidePull.new()
	var middle := 0.0
	for module in modules:
		if module.type.kind == ModuleType.Kind.CORE:
			middle = module.footprint_center().x
	var thrust := 0.0
	var moment := 0.0
	var share := WHEELS_SHARE
	var drives_left := false
	var drives_right := false
	for module in modules:
		if not module.type.is_locomotion() or not module.works():
			continue
		if module.type.handling == ModuleType.Handling.FREE:
			return pull
		if module.type.handling == ModuleType.Handling.TRACKS:
			share = TRACKS_SHARE
		var x := module.footprint_center().x
		drives_left = drives_left or x - middle < MIDDLE
		drives_right = drives_right or x - middle > -MIDDLE
		thrust += module.type.thrust * module.level_factor()
		moment += module.type.thrust * module.level_factor() * x
	if thrust <= 0.0 or drives_left == drives_right:
		return pull
	var push_x := moment / thrust
	pull.drags = true
	pull.drag_x = 2.0 * middle - push_x
	var center := WheelMotion.center_of_mass_of(modules)
	var spread := _spread_of(modules, center)
	if spread > 0.0:
		pull.curvature = (push_x - center.x) / spread * share
	return pull


## Its moment of inertia about the vertical through its centre of mass, over
## its mass, in square metres.
static func _spread_of(modules: Array[RobotModule], center: Vector3) -> float:
	var sum := 0.0
	var mass := 0.0
	for module in modules:
		for cube in module.cubes:
			var away := RobotModule.cell_center(cube.cell) - center
			sum += (away.x * away.x + away.z * away.z + RobotModule.CELL_SIZE * RobotModule.CELL_SIZE / 6.0) * module.type.cube_mass
			mass += module.type.cube_mass
	return sum / mass if mass > 0.0 else 0.0
