extends SceneTree

## A destroyed robot's wreck is drawn burnt, so it does not pass for a live one
## (issue #146); what a live robot loses is not. Run headless from the game
## folder:
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_wrecks_look_burnt.gd
## Prints one line per check and exits with code 0 only when all pass.

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for path: String in ["res://data/robots/tank.tres", "res://data/robots/vehicle.tres"]:
		await _check_a_robot(path)
	print("wrecks look burnt: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_a_robot(path: String) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var robot := _robot(world, path)
	var other := _robot(world, path)
	other.position.x = 20.0
	await physics_frame
	var name := robot.design.display_name
	_expect(_burnt(robot) == 0, "%s: a live robot is not drawn burnt" % name)

	var lost: Array[Debris] = []
	robot.modules_detached.connect(func(debris: Debris, _modules: Array[RobotModule]) -> void: lost.append(debris))
	robot.give_way(robot.get_joints()[0])
	_expect(lost.size() == 1 and _meshes(lost[0]) > 0 and _burnt(lost[0]) == 0 and _burnt(robot) == 0,
		"%s: what a live robot loses is not, nor what is left of it" % name)

	var scrap: Array[Debris] = []
	robot.scrap_detached.connect(func(debris: Debris) -> void: scrap.append(debris))
	lost.clear()
	robot.destroy_module(robot.get_core())
	var wreck := 0
	var burnt := 0
	for debris in lost + scrap:
		wreck += _meshes(debris)
		burnt += _burnt(debris)
	_expect(not robot.alive and wreck > 0 and burnt == wreck, "%s: with its core destroyed its whole wreck is (%d of %d meshes)" % [
		name, burnt, wreck])
	_expect(_burnt(other) == 0, "%s: another robot of its design is not" % name)
	world.free()
	await physics_frame


func _robot(world: Node3D, path: String) -> RobotBody:
	var robot := RobotBody.new()
	robot.design = load(path)
	world.add_child(robot)
	return robot


static func _meshes(body: Node) -> int:
	return body.find_children("*", "MeshInstance3D", true, false).size()


## How many of a body's meshes are drawn burnt on every surface.
static func _burnt(body: Node) -> int:
	var count := 0
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var all := true
		for surface in mesh.mesh.get_surface_count():
			var amount: Variant = (mesh.mesh.surface_get_material(surface) as ShaderMaterial).get_shader_parameter(&"burnt")
			all = all and amount != null and amount > 0.0
		count += 1 if all else 0
	return count


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
