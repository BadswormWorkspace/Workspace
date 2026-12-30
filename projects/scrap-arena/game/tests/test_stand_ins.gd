extends SceneTree

## Cube structures 1c, task 2: the real radius and the stand-in. The real
## radius (StandInField.real_radius, D2) is the farthest a damaging thing can
## reach from the player, computed from the game's data at each call: the
## longest shot of the module types, the farthest an enemy type attacks from,
## and the margin for blast and fire. A stand-in (StandIn, D4) draws a
## building's pieces as an undamaged real building draws them, with no
## collider and no physics body. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_stand_ins.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran: a check stopped by a script error before its line
## fails the file.

const ENEMIES_DIR := "res://data/enemies"
## The id of the module type the test registers, and removes again.
const FAST_ID := &"stand_in_test_fast_gun"
## The instance uniforms of the surface shader that pin a piece's wear.
const REST_PARAMETERS: Array[StringName] = [&"rest_x", &"rest_y", &"rest_z", &"rest_origin"]
## How many check lines the file prints when every check runs to its end.
const EXPECTED_CHECKS := 10

var _failures := 0
var _checks_run := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_the_radius()
	_check_the_stand_in()

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("stand ins: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# D2: the sum of the longest shot, the farthest enemy attack and the margin,
# computed here from the same data, so a change of range in the data changes
# the radius with no code change.
func _check_the_radius() -> void:
	var speed := _fastest_shot()
	var reach := _farthest_attack()
	var expected := speed * ProjectileSystem.LIFETIME + reach + StandInField.BLAST_AND_FIRE_MARGIN
	var radius := StandInField.real_radius()
	_expect(is_equal_approx(radius, expected) and expected > 0.0,
		"the real radius is the fastest shot, %.1f m/s, for the projectiles' lifetime, %.1f s, plus the farthest enemy attack, %.1f m, plus the blast and fire margin, %.1f m: %.1f m (real_radius %.1f m)" % [
			speed, ProjectileSystem.LIFETIME, reach, StandInField.BLAST_AND_FIRE_MARGIN, expected, radius])
	var system := ProjectileSystem.new()
	_expect(system.lifetime == ProjectileSystem.LIFETIME,
		"a projectile system's lifetime is ProjectileSystem.LIFETIME by default (%.1f s, LIFETIME %.1f s)" % [system.lifetime, ProjectileSystem.LIFETIME])
	system.free()

	var fast := ModuleType.new()
	fast.id = FAST_ID
	fast.projectile_speed = speed + 25.0
	ModuleCatalog.register(fast)
	var raised := StandInField.real_radius()
	var raised_expected := fast.projectile_speed * ProjectileSystem.LIFETIME + reach + StandInField.BLAST_AND_FIRE_MARGIN
	# Leaves the catalog as the test found it.
	ModuleCatalog._types.erase(FAST_ID)
	_expect(is_equal_approx(raised, raised_expected) and raised > radius,
		"a type registered with a faster shot, %.1f m/s, raises the real radius to %.1f m (%.1f m)" % [fast.projectile_speed, raised_expected, raised])
	_expect(not ModuleCatalog.has_type(FAST_ID) and is_equal_approx(StandInField.real_radius(), radius),
		"with the type removed again, the real radius is back to %.1f m (%.1f m)" % [radius, StandInField.real_radius()])


func _fastest_shot() -> float:
	var speed := 0.0
	for type in ModuleCatalog.all_types():
		speed = maxf(speed, type.projectile_speed)
	return speed


# Read as ModuleCatalog reads its folder, ".remap" included.
func _farthest_attack() -> float:
	var reach := 0.0
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		var file_name := file.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			var enemy := load(ENEMIES_DIR.path_join(file_name)) as EnemyType
			if enemy:
				reach = maxf(reach, enemy.max_attack_range)
	return reach


# D4: a stand-in of the workshop's placements against a real building built
# from the same placements.
func _check_the_stand_in() -> void:
	var placements := DistrictBuildings.workshop()
	var building := Building.new()
	root.add_child(building)
	building.build_from(placements)
	var stand_in := StandIn.new(placements)
	root.add_child(stand_in)

	_expect(stand_in.placements == placements, "a stand-in keeps the placements it was made from (%d)" % stand_in.placements.size())
	var meshes := stand_in.find_children("*", "MeshInstance3D", true, false)
	_expect(meshes.size() == placements.size() and stand_in.get_child_count() == placements.size(),
		"a stand-in of the workshop has a MeshInstance3D for each of its %d placements, and nothing else (%d meshes, %d children)" % [
			placements.size(), meshes.size(), stand_in.get_child_count()])

	var wrong := PackedStringArray()
	for placement in placements:
		var piece_name: String = placement["name"]
		var piece := building.find_piece(piece_name)
		var view := stand_in.get_node_or_null(NodePath(piece_name)) as MeshInstance3D
		if piece == null or view == null:
			wrong.append("%s: missing" % piece_name)
			continue
		var type: PieceType = placement["type"]
		if view.mesh != PieceView.shared_mesh(type) or view.mesh != piece.view.mesh:
			wrong.append("%s: mesh" % piece_name)
		if view.global_transform != piece.view.global_transform:
			wrong.append("%s: transform %s, the real piece's %s" % [piece_name, view.global_transform, piece.view.global_transform])
		for parameter in REST_PARAMETERS:
			var own: Variant = view.get_instance_shader_parameter(parameter)
			var real: Variant = piece.view.get_instance_shader_parameter(parameter)
			if own == null or own != real:
				wrong.append("%s: %s %s, the real piece's %s" % [piece_name, parameter, own, real])
		# A real piece sets crack once it is hit (show_cubes); until then it is
		# drawn with its crack_amount, 0, which the stand-in sets.
		var crack: Variant = view.get_instance_shader_parameter(&"crack")
		var real_crack: Variant = piece.view.get_instance_shader_parameter(&"crack")
		if crack == null or not is_equal_approx(crack, piece.crack_amount()) or (real_crack != null and real_crack != crack):
			wrong.append("%s: crack %s, the real piece's %s (crack_amount %s)" % [piece_name, crack, real_crack, piece.crack_amount()])
	_expect(wrong.is_empty(),
		"each piece of the stand-in has its type's shared mesh, the real piece's transform, rest_x, rest_y, rest_z and rest_origin, and crack 0 (wrong: %s)" % "; ".join(wrong))

	var bodies := stand_in.find_children("*", "CollisionObject3D", true, false)
	var shapes := stand_in.find_children("*", "CollisionShape3D", true, false)
	var odd := meshes.filter(func(mesh: MeshInstance3D) -> bool: return mesh.get_script() != null or not mesh.get_groups().is_empty())
	_expect(bodies.is_empty() and shapes.is_empty() and odd.is_empty() and stand_in.get_groups().is_empty(),
		"a stand-in has no CollisionObject3D and no CollisionShape3D under it, and neither it nor its pieces have a script of their own or a group (%d bodies, %d shapes, %d odd pieces)" % [
			bodies.size(), shapes.size(), odd.size()])

	var box := stand_in.box()
	var real_box := ScaleBench.box_of(building)
	_expect(box == real_box, "a stand-in's box is the box of the real building built from the same placements (%s, the real one %s)" % [box, real_box])
	var moved := StandIn.new(placements)
	moved.position = Vector3(5.0, 0.0, -3.0)
	root.add_child(moved)
	var first := moved.get_node(NodePath(placements[0]["name"])) as MeshInstance3D
	var first_piece := building.find_piece(placements[0]["name"])
	_expect(moved.box() == real_box and first.global_transform.is_equal_approx(first_piece.view.global_transform),
		"placements are where pieces stand in the world: a stand-in moved off the origin draws them and boxes them in the same place (%s; %s, the real piece %s)" % [
			moved.box(), first.global_transform.origin, first_piece.view.global_transform.origin])

	moved.free()
	stand_in.free()
	building.free()


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
