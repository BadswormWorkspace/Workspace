extends SceneTree

## Checks of a heavy cannon's shot (#103): it is seen at the muzzle and heard on
## the call that fires it, the player's and an enemy's; the recoil moves what is
## drawn of the gun and the machine, and the camera, and nothing else: not the
## colliders, the muzzle, the aim or the machine; and all of it is over after.
## How it looks and sounds is not checked here.
## Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_cannon_shot.gd
## Prints one line per check and exits with code 0 only when all pass.

const TANK_DESIGN := "res://data/robots/tank.tres"
const VEHICLE_DESIGN := "res://data/robots/vehicle.tres"
const DISTRICT_SCENE := "res://scenes/district.tscn"
const PLACE := Vector3(7.0, 0.05, -24.0)
const ATTACK_LIMIT := 8.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Arena.enemies_enabled = false
	BonusRules.enabled = false
	InputActions.ensure()
	Arena.player_design_path = TANK_DESIGN
	var arena: Arena = load(DISTRICT_SCENE).instantiate()
	root.add_child(arena)
	await _physics_frames(10)
	await _check_a_shot(arena)
	await _check_the_aim(arena)
	await _check_a_gun_torn_off(arena)
	await _check_a_leaning_machine(arena)
	await _check_a_fan(arena)
	await _check_another_gun(arena)
	arena.free()
	await _check_an_enemys_shot()
	print("cannon shot: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_a_shot(arena: Arena) -> void:
	var player := await _tank(arena)
	var effects := arena.effects
	var gun := _gun_of(player)
	var before := _solid(player)
	var muzzle := player.to_global(gun.pose() * gun.muzzle_local())
	var fired := player.fire_weapons_at(muzzle - player.global_basis.z * 30.0, Layers.PLAYER_SHOTS)
	var seen := effects._playing(effects._muzzle_blasts)
	_expect(fired == 1 and seen.size() == 1 and seen[0].global_position.is_equal_approx(muzzle)
			and (-seen[0].global_basis.z).is_equal_approx(-player.global_basis.z),
		"a shot of the heavy cannon throws one blast (%d), at its muzzle and along its barrel" % seen.size())
	var heard := effects.sounds.active_count_of(&"cannon")
	var expected := int(effects.sounds.takes.has(&"cannon"))
	_expect(heard == expected, "and sounds once if its files are here (%d of %d)" % [heard, expected])

	var slid := 0.0
	var tipped := 0.0
	var tracks_moved := false
	var solid_moved := false
	var kicked := 0.0
	for i in 12:
		await physics_frame
		slid = maxf(slid, (gun.view.mesh.transform.origin - gun.pose().origin).z)
		for module in player.get_modules():
			var still := module.view.mesh.transform.is_equal_approx(module.pose() * module.view.motion)
			if module.type.kind == ModuleType.Kind.LOCOMOTION:
				tracks_moved = tracks_moved or not still
			elif module.type.id == &"hull":
				tipped = maxf(tipped, module.view.mesh.transform.basis.get_euler().x)
		solid_moved = solid_moved or not _same(_solid(player), before)
		await process_frame
		kicked = maxf(kicked, arena.camera_rig.kicked())
	_expect(slid > ShotRecoil.SLIDE * 0.8 and tipped > deg_to_rad(ShotRecoil.TIP_DEGREES) * 0.6 and not tracks_moved,
		"the gun is drawn sliding back (%.2f m) and the hull tipping, its front up (%.1f degrees), on tracks that stay" % [slid, rad_to_deg(tipped)])
	_expect(kicked > 0.3 and arena.camera_rig.shake > 0.0, "the camera is kicked back (%.2f)" % kicked)
	_expect(not solid_moved, "the machine, its colliders and its muzzle do not move")

	await _physics_frames(150)
	var out := player.get_modules().filter(func(module: RobotModule) -> bool:
		return not module.view.mesh.transform.is_equal_approx(module.pose() * module.view.motion))
	_expect(out.is_empty() and effects.recoil.active_count() == 0 and effects.active_muzzle_blasts() == 0
			and arena.camera_rig.kicked() == 0.0 and is_equal_approx(arena.camera_rig.camera.fov, CameraRig.FOV),
		"2.5 s later all is drawn where it is and nothing plays (%d out of place)" % out.size())


## The crosshair's point is the same through the kick.
func _check_the_aim(arena: Arena) -> void:
	await _tank(arena)
	await _physics_frames(30)
	var rig := arena.camera_rig
	var exclude: Array[RID] = [arena.player.get_rid()]
	var still := rig.get_aim_point(exclude)
	rig.add_kick(1.0)
	var furthest := 0.0
	var widest := 0.0
	for i in 20:
		await physics_frame
		furthest = maxf(furthest, rig.get_aim_point(exclude).distance_to(still))
		widest = maxf(widest, rig.camera.fov - CameraRig.FOV)
	_expect(widest > 1.0 and furthest < 0.01, "the kick widens the view (%.1f degrees) and leaves the crosshair's point (%.4f m)" % [widest, furthest])


## A gun that comes off as it recoils is drawn where it is felt.
func _check_a_gun_torn_off(arena: Arena) -> void:
	var player := await _tank(arena)
	var gun := _gun_of(player)
	var view := gun.view
	var pieces: Array[Debris] = []
	player.modules_detached.connect(func(debris: Debris, modules: Array[RobotModule]) -> void:
		if modules.has(gun):
			pieces.append(debris))
	player.fire_weapons_at(player.to_global(gun.pose() * gun.muzzle_local()) - player.global_basis.z * 30.0, Layers.PLAYER_SHOTS)
	await _physics_frames(4)
	var recoiling := not view.kick.is_equal_approx(Transform3D.IDENTITY)
	player.destroy_module(gun.mount)
	var off := INF
	if pieces.size() == 1:
		off = view.mesh.transform.origin.distance_to(gun.pose().origin)
	_expect(recoiling and off < 0.01, "a gun torn off as it recoils comes off where its colliders are (%.3f m off)" % off)
	await _physics_frames(90)


## A machine drawn leaning, as one that lost wheels is, recoils from its lean
## and comes back to it.
func _check_a_leaning_machine(arena: Arena) -> void:
	var player := await _tank(arena)
	var gun := _gun_of(player)
	var lean := WheelMotion.lean_transform(Vector3(0.1, 0.12, 0.06))
	for module in player.get_modules():
		module.view.lean = lean
		module.view.place()
	var leaning := lean * gun.pose() * gun.view.motion
	player.fire_weapons_at(player.to_global(gun.pose() * gun.muzzle_local()) - player.global_basis.z * 30.0, Layers.PLAYER_SHOTS)
	var slid := 0.0
	for i in 12:
		await physics_frame
		var moved := gun.view.mesh.transform.origin - leaning.origin
		slid = maxf(slid, moved.dot(lean.basis * gun.pose().basis * -Vector3(gun.facing)))
	await _physics_frames(150)
	var out := player.get_modules().filter(func(module: RobotModule) -> bool:
		return not module.view.mesh.transform.is_equal_approx(lean * module.pose() * module.view.motion))
	_expect(slid > ShotRecoil.SLIDE * 0.8 and out.is_empty(),
		"a leaning machine's gun slides back along its leaning barrel (%.2f m), and all returns to the lean (%d out of place)" % [slid, out.size()])


## Several projectiles of a gun in one tick are one shot to see and hear.
func _check_a_fan(arena: Arena) -> void:
	var player := await _tank(arena)
	var gun := _gun_of(player)
	var muzzle := player.to_global(gun.pose() * gun.muzzle_local())
	for i in 5:
		player.weapon_fired.emit(gun, muzzle, Vector3.FORWARD)
	var in_a_tick := arena.effects.active_muzzle_blasts()
	for i in 10:
		await _physics_frames(2)
		player.weapon_fired.emit(gun, muzzle, Vector3.FORWARD)
	_expect(in_a_tick == 1 and arena.effects.active_muzzle_blasts() == ImpactEffects.MAX_MUZZLE_BLASTS,
		"five projectiles in a tick make %d blast, and ten shots in a row never over %d (%d)" % [
			in_a_tick, ImpactEffects.MAX_MUZZLE_BLASTS, arena.effects.active_muzzle_blasts()])
	arena.effects.clear()
	_expect(arena.effects.active_muzzle_blasts() == 0 and arena.effects.recoil.active_count() == 0
			and gun.view.kick == Transform3D.IDENTITY, "clear ends them and their recoil")


func _check_another_gun(arena: Arena) -> void:
	arena.effects.clear()
	arena.replace_player(load(VEHICLE_DESIGN) as RobotDesign, Transform3D(Basis.IDENTITY, PLACE))
	await _physics_frames(40)
	var fired := arena.player.fire_weapons_at(arena.player.get_center_global() + Vector3(0.0, 1.0, -30.0), Layers.PLAYER_SHOTS)
	_expect(fired > 0 and arena.effects.active_muzzle_blasts() == 0 and arena.effects.recoil.active_count() == 0,
		"the vehicle's own gun does none of it (%d shots)" % fired)


func _check_an_enemys_shot() -> void:
	Arena.enemies_enabled = true
	Arena.player_design_path = VEHICLE_DESIGN
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	arena.dummy.fire_enabled = false
	await _physics_frames(10)
	var enemy := arena.keep_only_enemy(&"siege_tank")
	arena.stage_enemy(enemy)
	var ticks := 0
	while enemy.shots_fired == 0 and ticks < ATTACK_LIMIT * 60:
		await physics_frame
		ticks += 1
	_expect(enemy.shots_fired == 1 and arena.effects.active_muzzle_blasts() == 1 and arena.effects.recoil.active_count() == 1
			and arena.camera_rig.kick == 0.0 and arena.camera_rig.shake > 0.0,
		"an enemy's cannon does it too, and shakes the camera (%.2f) without a kick" % arena.camera_rig.shake)
	enemy.free()
	await _physics_frames(5)
	_expect(arena.effects.recoil.active_count() == 0, "a machine gone as it recoils ends its recoil")
	arena.free()


func _tank(arena: Arena) -> PlayerRobot:
	arena.effects.clear()
	arena.replace_player(load(TANK_DESIGN) as RobotDesign, Transform3D(Basis.IDENTITY, PLACE))
	await _physics_frames(40)
	return arena.player


static func _gun_of(robot: RobotBody) -> RobotModule:
	for module in robot.get_modules():
		if module.type.id == &"heavy_cannon":
			return module
	return null


## Where the machine, its colliders and its muzzle are.
static func _solid(robot: RobotBody) -> Array[Transform3D]:
	var places: Array[Transform3D] = [robot.global_transform]
	for module in robot.get_modules():
		for collider in module.view.colliders:
			places.append(collider.global_transform)
	var gun := _gun_of(robot)
	places.append(Transform3D(Basis.IDENTITY, robot.to_global(gun.pose() * gun.muzzle_local())))
	return places


static func _same(places: Array[Transform3D], others: Array[Transform3D]) -> bool:
	if places.size() != others.size():
		return false
	for i in places.size():
		if not places[i].is_equal_approx(others[i]):
			return false
	return true


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame
