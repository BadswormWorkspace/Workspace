class_name ImpactEffects
extends Node3D

## The effects of shots, breaks and falls. Where a shot hits (on_hit): sparks
## from steel and from robots, dust and chips from brick and concrete, shards
## from glass and dust from asphalt, anything else, such as the M1 arena's
## graybox, giving dust. Where a piece breaks, a dust cloud, and shards where
## it had glass; where pieces start to fall, a dust cloud at the foot of each;
## where a falling piece strikes heavily, dust, and a shake of the camera when
## it is near (see on_struck and CameraRig.add_shake); where the vehicle rams
## something, what a shot there would throw, bigger, and a shake (on_rammed).
## All of it also sounds, on the same call (see ImpactSounds): a hit and a ram
## as their surface does, a collapse by how much falls and how hard it lands
## (on_pieces_fell, on_struck), and glass where a pane goes with its piece.
## At the other end of a shot, a heavy gun firing is seen, heard and felt
## (on_fired): fire and smoke at its muzzle, dust off the ground under it, its
## sound, and the recoil of its barrel, its machine and the camera.
##
## What a shot hit is the surface of the mesh under it: the shot's path is cast
## against the mesh (_surface_at), so a shot through a window wall's opening
## meets its glass, and one on the wall beside it its brick.
##
## Each burst is a one-shot GPUParticles3D of its kind (scenes/effects/),
## drawn in the level's look by the effect shaders. It ends on this node's own
## timer, in physics time, once its particles have lived: a hit's burst within
## MAX_HIT_SECONDS, a dust cloud within MAX_CLOUD_SECONDS. At most MAX_PER_KIND
## bursts of a kind are alive; past that, the node of the oldest is reused, so
## no kind ever has more nodes than that. The nodes are made when the effects
## are, so the first burst of a kind costs no more than any other, and none is
## drawn or emits until its burst. Within one physics frame, though, at
## most MAX_PER_KIND bursts of a kind start, and at most MAX_HITS_PER_FRAME
## hits are looked at: past that a burst could only replace one the same frame
## started, so a frame of hundreds of hits costs no more than one of a few
## dozen.

const KINDS: Array[StringName] = [&"sparks", &"dust", &"chips", &"shards", &"dust_cloud"]
const SCENES := {
	&"sparks": preload("res://scenes/effects/sparks.tscn"),
	&"dust": preload("res://scenes/effects/dust.tscn"),
	&"chips": preload("res://scenes/effects/chips.tscn"),
	&"shards": preload("res://scenes/effects/shards.tscn"),
	&"dust_cloud": preload("res://scenes/effects/dust_cloud.tscn"),
}
## An explosion (blast) is a scene of its own, not a kind of burst. At most
## MAX_BLASTS play; past that the oldest starts over. They are made with the
## effects too.
const BLAST := preload("res://scenes/effects/blast.tscn")
## The player's cannon alone keeps three of them playing, and the enemies add
## theirs.
const MAX_BLASTS := 8
## The reach of a blast drawn at its scene's own size, in metres.
const BLAST_REACH := 5.0
## The most seconds a shell's blast stays in the air: as the dust of a hit, so
## that its smoke hides an enemy's warning line no longer.
const SHELL_SECONDS := 1.2
## The guns whose shots have weight (on_fired), and what one looks like at the
## muzzle, a scene as BLAST is: at most MAX_MUZZLE_BLASTS play.
const HEAVY_GUNS: Array[StringName] = [&"heavy_cannon"]
const MUZZLE_BLAST := preload("res://scenes/effects/muzzle_blast.tscn")
const MAX_MUZZLE_BLASTS := 4
## The ground gives dust under a muzzle up to this high over it, in metres.
const MUZZLE_DUST_HEIGHT := 4.5
## How hard a heavy gun's shot shakes the camera: the player's own, which also
## kicks it back (CameraRig.add_kick), and any other's right beside the camera.
const OWN_SHOT_SHAKE := 0.45
const OTHER_SHOT_SHAKE := 0.55
const MAX_PER_KIND := 24
## Hits a physics frame looks at; any more in the same frame throw nothing.
## Twice MAX_PER_KIND, so hits on two kinds of surface can still fill both.
const MAX_HITS_PER_FRAME := 2 * MAX_PER_KIND
## How long a burst may last at most, in seconds: its particles' lifetime is
## within it.
const MAX_HIT_SECONDS := 1.5
const MAX_CLOUD_SECONDS := 4.0
## What a shot hitting each surface throws; a robot counts as the surface
## ROBOT. A surface missing here throws OTHER_KINDS.
const ROBOT := &"robot"
const KINDS_BY_SURFACE := {
	&"steel": [&"sparks"],
	&"robot": [&"sparks"],
	&"brick": [&"dust", &"chips"],
	&"concrete": [&"dust", &"chips"],
	&"glass": [&"shards"],
	&"asphalt": [&"dust"],
}
const OTHER_KINDS: Array[StringName] = [&"dust"]
## Dust is this colour, warm like the district's haze, with DUST_FROM_SURFACE
## of the colour of what it came from mixed in. Chips have their surface's
## colour made CHIP_LIGHTER lighter, as a broken face is, so they show against
## the wall they come from; shards have glass's own, lighter than the pane
## looks; sparks get theirs from their scene.
const DUST := Color(0.8, 0.72, 0.62)
const DUST_FROM_SURFACE := 0.3
const CHIP_LIGHTER := 0.3
const GLASS := Color(0.62, 0.8, 0.86)
## A dust cloud is as big as its scene makes it for a piece this long, in
## metres, and grows or shrinks with the piece, within CLOUD_SCALES.
const CLOUD_SPAN := 4.0
const CLOUD_SCALES := Vector2(0.5, 2.5)
## A cloud at the foot of a piece that starts to fall is this share of the
## one a broken piece of its size throws.
const FALL_CLOUD_SHARE := 0.6
## A falling piece's strike throws dust and shakes the camera from
## SHAKE_FROM_DAMAGE damage, and shakes it fully at FULL_SHAKE_DAMAGE, the
## most a strike does (FallingPiece.MAX_CRUSH). Only falling pieces and parts
## strike: a destroyed cube flies off as a CubeFragment, which strikes
## nothing, so flying cubes never shake it; pieces and parts landing hard do.
## The shake is full up to SHAKE_NEAR metres from the camera, weaker further
## off, and none from SHAKE_FAR.
const SHAKE_FROM_DAMAGE := 50.0
const FULL_SHAKE_DAMAGE := FallingPiece.MAX_CRUSH
const SHAKE_NEAR := 10.0
const SHAKE_FAR := 45.0
## A ram shakes the camera from any blow, since a ram is one from
## RamRule.MIN_RAM_SPEED, and fully at RAM_FULL_SHAKE_DAMAGE, a little more
## than the vehicle's blow at its top speed, with the same falloff as a
## strike's. Its bursts are 1 plus that share as big as a shot's.
const RAM_FULL_SHAKE_DAMAGE := 60.0
## What a collapse sounds like. Pieces that start to fall together rumble from
## RUMBLE_FROM_MASS of them, at full level at RUMBLE_FULL_MASS, which half the
## workshop passes; from BEND_FROM_MASS of steel, it is heard giving way.
const RUMBLE_FROM_MASS := 300.0
const RUMBLE_FULL_MASS := 900.0
const BEND_FROM_MASS := 25.0
## A strike sounds as debris from DEBRIS_FROM_DAMAGE, and from CRASH_FROM_DAMAGE
## (steel from STEEL_CRASH_FROM_DAMAGE) as a heavy crash, at full level at
## FULL_SHAKE_DAMAGE.
const DEBRIS_FROM_DAMAGE := 8.0
const CRASH_FROM_DAMAGE := 100.0
const STEEL_CRASH_FROM_DAMAGE := 40.0
## A shot's path is cast against the mesh from this far before the hit to
## this far after it, in metres: the box a piece collides as may lie inside
## its model, or outside it.
const PROBE_BEFORE := 0.3
const PROBE_AFTER := 1.0
## The ground, at height 0 in both levels, which chips and shards land on.
const GROUND_SIZE := 400.0
const STRUCTURES_DIR := "res://data/structures"

## The camera a heavy strike shakes; none when null.
var camera_rig: CameraRig
## The sounds of the hits, made with the effects.
var sounds: ImpactSounds
## The engines and tracks of the machines followed, made with the effects.
var drive: DriveSounds
## The recoil of the machines whose heavy guns fire.
var recoil := ShotRecoil.new()

## The bursts of each kind, as Slots, by kind.
var _slots := {}
var _blasts: Array[Blast] = []
var _muzzle_blasts: Array[Blast] = []
## Each kind's scene's own process material, the sizes and speeds a burst of
## scale 1 has, and the bounds it is drawn in, by kind.
var _base := {}
var _base_bounds := {}
## Physics time, in seconds, since the effects began.
var _time := 0.0
## The physics frame the counts below are of: hits looked at, and bursts
## started of each kind, by kind; and the heavy guns that fired in it.
var _frame := -1
var _fired_this_frame: Array[RobotModule] = []
var _hits_this_frame := 0
var _started_this_frame := {}

## The surface of each piece type, by id, for falling pieces, which know only
## their type's id (see _surface_at).
static var _kind_surfaces := {}


## One burst's node, and when its burst started and ends, in this node's time.
class Slot:
	var node: GPUParticles3D
	var started := -INF
	var ends := -INF


func _ready() -> void:
	# Bursts are placed when they start; nothing of them moves with physics.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for kind in KINDS:
		var slots: Array[Slot] = []
		_slots[kind] = slots
		for i in MAX_PER_KIND:
			_make_slot(kind)
	_blasts = _make_blasts(BLAST, "Blast", MAX_BLASTS)
	_muzzle_blasts = _make_blasts(MUZZLE_BLAST, "MuzzleBlast", MAX_MUZZLE_BLASTS)
	var ground := GPUParticlesCollisionBox3D.new()
	ground.name = "Ground"
	ground.size = Vector3(GROUND_SIZE, 2.0, GROUND_SIZE)
	ground.position = Vector3(0.0, -1.0, 0.0)
	add_child(ground)
	sounds = ImpactSounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	drive = DriveSounds.new()
	drive.name = "DriveSounds"
	add_child(drive)


func _physics_process(delta: float) -> void:
	_time += delta
	recoil.update(delta)
	for kind: StringName in _slots:
		for slot: Slot in _slots[kind]:
			if slot.node.visible and slot.ends <= _time:
				slot.node.emitting = false
				slot.node.visible = false


## Ends every burst, every blast, every recoil and every sound at once.
func clear() -> void:
	sounds.clear()
	recoil.clear()
	for made in _blasts + _muzzle_blasts:
		made.stop()
	for kind: StringName in _slots:
		for slot: Slot in _slots[kind]:
			slot.node.emitting = false
			slot.node.visible = false
			slot.ends = -INF


## The explosions playing.
func active_blasts() -> int:
	return _playing(_blasts).size()


## The heavy guns' shots still seen at their muzzles.
func active_muzzle_blasts() -> int:
	return _playing(_muzzle_blasts).size()


## The bursts alive, of every kind.
func active_count() -> int:
	var count := 0
	for kind in KINDS:
		count += active_count_of(kind)
	return count


## The bursts of a kind alive.
func active_count_of(kind: StringName) -> int:
	var count := 0
	for slot: Slot in _slots.get(kind, []):
		if slot.ends > _time:
			count += 1
	return count


## A shot hit a collider at a point of a face whose normal is hit_normal,
## travelling at velocity: it throws what the surface there gives
## (KINDS_BY_SURFACE), as big as burst_scale says, and plays its sound, as
## loud. For ProjectileSystem.hit.
func on_hit(collider: Object, hit_position: Vector3, hit_normal: Vector3, velocity: Vector3,
		burst_scale := 1.0) -> void:
	_count_frame()
	if not is_instance_valid(collider) or _hits_this_frame >= MAX_HITS_PER_FRAME:
		return
	_hits_this_frame += 1
	var path := velocity if not velocity.is_zero_approx() else -hit_normal
	var found := _surface_at(collider, hit_position, path)
	var surface: StringName = found[0]
	var colour: Color = found[1]
	# The face of a cut has no sound of its own: it sounds as its piece does.
	sounds.play_hit(_piece_surface(collider) if surface == &"cut" else surface, hit_position, burst_scale)
	for kind: StringName in KINDS_BY_SURFACE.get(surface, OTHER_KINDS):
		_burst(kind, hit_position, hit_normal, burst_scale, _colour_for(kind, colour))


## A burst of a kind at a point, thrown out along normal, as big as
## burst_scale says (1 for a shot's hit), in the colour it has off no
## particular surface: dust and dust clouds in DUST, chips in a lighter DUST,
## shards in GLASS, sparks as their scene has them.
func burst(kind: StringName, at: Vector3, normal: Vector3, burst_scale := 1.0) -> void:
	_burst(kind, at, normal, burst_scale, _colour_for(kind, DUST))


## A piece broke: a dust cloud where it stood, as big as the piece as it was
## made (BuildingPiece.built_box: its cubes are gone by now, so its box() is
## empty), in its colour, and shards from each pane of glass it had. For
## Building.piece_broken.
func on_piece_broken(piece: BuildingPiece) -> void:
	var box := piece.built_box()
	var colour := _colour_of(piece.type.material) if piece.type.material else piece.type.color
	_burst(&"dust_cloud", box.get_center(), Vector3.UP, _cloud_scale(box.size), _colour_for(&"dust_cloud", colour))
	if piece.view:
		for pane in _glass_of(piece.view):
			_burst(&"shards", piece.view.global_transform * pane.get_center(), piece.view.global_basis.z,
				clampf(pane.get_longest_axis_size() / 2.0, 0.5, 1.5), GLASS)
			sounds.play(&"glass_burst", piece.view.global_transform * pane.get_center())
	sounds.play(&"debris", box.get_center())
	if piece.building:
		_watch(piece.building.get_falling())


## Pieces lost their support: a dust cloud at the foot of each, a rumble at
## the middle of them if they are many or heavy enough, the groan of the steel
## among them, and they report their strikes. For Building.pieces_fell.
func on_pieces_fell(pieces: Array[FallingPiece]) -> void:
	var mass := 0.0
	var middle := Vector3.ZERO
	var steel := 0.0
	var steel_middle := Vector3.ZERO
	for body in pieces:
		if not is_instance_valid(body) or body.view == null:
			continue
		var box := body.view.global_transform * body.view.get_aabb()
		var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		_burst(&"dust_cloud", foot, Vector3.UP, _cloud_scale(box.size) * FALL_CLOUD_SHARE, DUST)
		mass += body.mass
		middle += box.get_center() * body.mass
		if _piece_surface(body) == &"steel":
			steel += body.mass
			steel_middle += box.get_center() * body.mass
	if mass >= RUMBLE_FROM_MASS:
		sounds.play(&"rumble", middle / mass, clampf(mass / RUMBLE_FULL_MASS, 0.4, 1.0))
	if steel >= BEND_FROM_MASS:
		sounds.play(&"steel_bend", steel_middle / steel)
	_watch(pieces)


## A falling piece of a surface struck something at a point with that much
## damage (see FallingPiece.struck). It sounds as heavy as it is, and from
## SHAKE_FROM_DAMAGE it throws dust there and shakes the camera, more for a
## heavier strike and less further from the camera, not at all from SHAKE_FAR.
func on_struck(at: Vector3, damage: float, surface := &"") -> void:
	var steel := surface == &"steel"
	if damage >= (STEEL_CRASH_FROM_DAMAGE if steel else CRASH_FROM_DAMAGE):
		sounds.play(&"steel_crash" if steel else &"collapse", at, clampf(damage / FULL_SHAKE_DAMAGE, 0.35, 1.0))
	elif damage >= DEBRIS_FROM_DAMAGE:
		sounds.play(&"debris", at, clampf(damage / CRASH_FROM_DAMAGE, 0.25, 1.0))
	if damage < SHAKE_FROM_DAMAGE:
		return
	var heavy := clampf(damage / FULL_SHAKE_DAMAGE, 0.0, 1.0)
	_burst(&"dust", at, Vector3.UP, 1.0 + heavy, DUST)
	_shake_at(at, heavy)


## Something exploded at a point: a flash, fire, smoke and a ring of dust, the
## sound of it, with the tearing of its steel if it was a barrel or a tank, and
## a shake of the camera, full near it and none from SHAKE_FAR. All of it is as
## big, as loud and as strong as size says, 1 for a barrel's, and gone in longest
## seconds if it would last more; sound is the one it plays, a barrel's unless
## a shell's (on_blasted). It does no damage: that is the Reactor's.
func blast(at: Vector3, of_steel := true, size := 1.0, longest := INF, sound := &"blast") -> void:
	_next_blast(_blasts).start(at, Basis.IDENTITY, NAN, size, longest)
	sounds.play(sound, at, size)
	if of_steel:
		sounds.play(&"blast_metal", at, size)
	_shake_at(at, size)


## A shell exploded at a point: a blast as big as its reach. For
## ProjectileSystem.blasted.
func on_blasted(at: Vector3, reaction: Reaction) -> void:
	blast(at, false, reaction.blast_radius / BLAST_REACH, SHELL_SECONDS, &"shell_blast")


## A robot's weapon fired from a muzzle, in a direction of length 1. A heavy
## gun (HEAVY_GUNS) throws fire and smoke from its muzzle and dust off the
## ground under it, sounds, and recoils: its barrel and its machine as they are
## drawn (ShotRecoil), and the camera if it is the player's; another's only
## shakes the camera, less further off. Nothing of it touches the shot, the
## aim or how the machine moves. A gun that fires several projectiles at once
## does all this once. Other weapons do nothing here. For
## RobotBody.weapon_fired, with the robot bound to it.
func on_fired(weapon: RobotModule, muzzle: Vector3, direction: Vector3, robot: RobotBody) -> void:
	if not HEAVY_GUNS.has(weapon.type.id):
		return
	_count_frame()
	if _fired_this_frame.has(weapon):
		return
	_fired_this_frame.append(weapon)
	_next_blast(_muzzle_blasts).start(muzzle, Basis.looking_at(direction, Vector3.UP if absf(direction.y) < 0.99 else Vector3.RIGHT),
		_ground_under(muzzle))
	sounds.play(&"cannon", muzzle)
	recoil.fire(robot, weapon, direction)
	if camera_rig and camera_rig.target == robot:
		camera_rig.add_kick(1.0)
		camera_rig.add_shake(OWN_SHOT_SHAKE)
	else:
		_shake_at(muzzle, OTHER_SHOT_SHAKE)


## The vehicle rammed a collider at a point of a face whose normal is normal,
## meeting it at velocity, with a blow that hard (see PlayerRobot.rammed): it
## throws what a shot there would, bigger for a harder blow, and shakes the
## camera, more for a harder blow and less further from the camera, not at
## all from SHAKE_FAR.
func on_rammed(collider: Object, at: Vector3, normal: Vector3, velocity: Vector3, blow: float) -> void:
	var heavy := clampf(blow / RAM_FULL_SHAKE_DAMAGE, 0.0, 1.0)
	on_hit(collider, at, normal, velocity, 1.0 + heavy)
	_shake_at(at, heavy)


## Shakes the camera that much at a point, fully up to SHAKE_NEAR metres from
## it, less further off and not at all from SHAKE_FAR.
func _shake_at(at: Vector3, strength: float) -> void:
	if camera_rig == null or camera_rig.camera == null:
		return
	var distance := camera_rig.camera.global_position.distance_to(at)
	var near := 1.0 - clampf((distance - SHAKE_NEAR) / (SHAKE_FAR - SHAKE_NEAR), 0.0, 1.0)
	if near > 0.0:
		camera_rig.add_shake(strength * near)


## What a shot travelling along path hit at a point of a collider, as
## [surface, colour]: ROBOT for a robot or what came off one; for a piece,
## standing or fallen, or any other body drawn by a mesh, the surface of the
## mesh's first face along the path (see Look.MATERIALS), or the piece type's
## surface where the material is the type's own (a painted copy's), or where
## the path meets no face. The colour is the surface's.
func _surface_at(collider: Object, point: Vector3, path: Vector3) -> Array:
	if collider is RobotBody or collider is Debris:
		return [ROBOT, Color.WHITE]
	var view: MeshInstance3D
	var fallback := _piece_surface(collider)
	if collider is BuildingPiece:
		view = (collider as BuildingPiece).view
	elif collider is FallingPiece:
		view = (collider as FallingPiece).view
	elif collider is Node:
		for child in (collider as Node).get_children():
			if child is MeshInstance3D:
				view = child
				break
	var fallback_colour := _colour_of(Look.material(fallback)) if Look.MATERIALS.has(fallback) else DUST
	if view == null or view.mesh == null:
		return [fallback, fallback_colour]
	var index := _surface_index_at(view, point, path)
	if index < 0:
		return [fallback, fallback_colour]
	var material := view.get_active_material(index)
	return [_surface_of(material, fallback), _colour_of(material)]


## The surface of a piece's type, standing or fallen; empty for anything else.
func _piece_surface(collider: Object) -> StringName:
	if collider is BuildingPiece:
		return (collider as BuildingPiece).type.surface
	if collider is FallingPiece:
		return _surface_of_kind((collider as FallingPiece).kind)
	return &""


## Starts a burst of a kind in a colour, unless the kind has started
## MAX_PER_KIND bursts this physics frame already.
func _burst(kind: StringName, at: Vector3, normal: Vector3, burst_scale: float, colour: Color) -> void:
	if not SCENES.has(kind):
		push_error("ImpactEffects: no effect of kind %s" % kind)
		return
	_count_frame()
	if int(_started_this_frame.get(kind, 0)) >= MAX_PER_KIND:
		return
	_started_this_frame[kind] = int(_started_this_frame.get(kind, 0)) + 1
	var slot := _slot_for(kind)
	var node := slot.node
	var material := node.process_material as ParticleProcessMaterial
	var base := _base[kind] as ParticleProcessMaterial
	material.color = colour
	material.scale_min = base.scale_min * burst_scale
	material.scale_max = base.scale_max * burst_scale
	material.emission_sphere_radius = base.emission_sphere_radius * burst_scale
	material.emission_box_extents = base.emission_box_extents * burst_scale
	# Spread grows with the size, and the speed that carries it more slowly.
	var speed := sqrt(burst_scale)
	material.initial_velocity_min = base.initial_velocity_min * speed
	material.initial_velocity_max = base.initial_velocity_max * speed
	var bounds: AABB = _base_bounds[kind]
	node.visibility_aabb = AABB(bounds.position * burst_scale, bounds.size * burst_scale)
	node.global_transform = Transform3D(_facing(normal), at)
	node.visible = true
	node.restart()
	slot.started = _time
	slot.ends = _time + node.lifetime


## The height of the ground within MUZZLE_DUST_HEIGHT under a point, or NAN.
func _ground_under(point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(point, point + Vector3.DOWN * MUZZLE_DUST_HEIGHT, Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return NAN if hit.is_empty() else (hit["position"] as Vector3).y


func _make_blasts(scene: PackedScene, called: String, count: int) -> Array[Blast]:
	var blasts: Array[Blast] = []
	for i in count:
		var made: Blast = scene.instantiate()
		made.name = "%s%d" % [called, i]
		add_child(made)
		blasts.append(made)
	return blasts


## The one to start next: one that is over, else the oldest.
static func _next_blast(blasts: Array[Blast]) -> Blast:
	var next := blasts[0]
	for made in blasts:
		if not made.is_playing():
			return made
		if made.age() > next.age():
			next = made
	return next


static func _playing(blasts: Array[Blast]) -> Array[Blast]:
	return blasts.filter(func(made: Blast) -> bool: return made.is_playing())


## Starts the counts of a new physics frame, once the frame has changed.
func _count_frame() -> void:
	var frame := Engine.get_physics_frames()
	if frame != _frame:
		_frame = frame
		_hits_this_frame = 0
		_started_this_frame.clear()
		_fired_this_frame.clear()


## A slot for a new burst of a kind: one whose burst is over, else the oldest.
func _slot_for(kind: StringName) -> Slot:
	var slots: Array[Slot] = _slots[kind]
	for slot in slots:
		if slot.ends <= _time:
			return slot
	var oldest := slots[0]
	for slot in slots:
		if slot.started < oldest.started:
			oldest = slot
	return oldest


## A new idle node for bursts of a kind, made with the effects, with its own
## copy of the kind's process material, so each burst can have its colour and
## size.
func _make_slot(kind: StringName) -> Slot:
	var slots: Array[Slot] = _slots[kind]
	var slot := Slot.new()
	slot.node = (SCENES[kind] as PackedScene).instantiate() as GPUParticles3D
	slot.node.name = "%s%d" % [String(kind).to_pascal_case(), slots.size()]
	if not _base.has(kind):
		_base[kind] = slot.node.process_material
		_base_bounds[kind] = slot.node.visibility_aabb
	slot.node.process_material = slot.node.process_material.duplicate()
	slot.node.visible = false
	add_child(slot.node)
	slots.append(slot)
	return slot


## The colour a burst of a kind takes from a surface of that colour.
static func _colour_for(kind: StringName, surface_colour: Color) -> Color:
	match kind:
		&"chips":
			return surface_colour.lightened(CHIP_LIGHTER)
		&"shards":
			return GLASS
		&"dust", &"dust_cloud":
			return DUST.lerp(surface_colour, DUST_FROM_SURFACE)
	return Color.WHITE


## How big a dust cloud is for a box of that size.
static func _cloud_scale(size: Vector3) -> float:
	var longest := maxf(size.x, maxf(size.y, size.z))
	return clampf(longest / CLOUD_SPAN, CLOUD_SCALES.x, CLOUD_SCALES.y)


## A basis whose y is normal, the way a burst is thrown.
static func _facing(normal: Vector3) -> Basis:
	var up := normal.normalized() if not normal.is_zero_approx() else Vector3.UP
	var side := up.cross(Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP).normalized()
	return Basis(side, up, side.cross(up))


## The surface a material draws (a key of Look.MATERIALS), or fallback.
static func _surface_of(material: Material, fallback: StringName) -> StringName:
	for surface: StringName in Look.MATERIALS:
		if Look.MATERIALS[surface] == material:
			return surface
	return fallback


## The colour a material draws in: the albedo of a surface or graybox material.
static func _colour_of(material: Material) -> Color:
	var shader_material := material as ShaderMaterial
	if shader_material:
		var albedo: Variant = shader_material.get_shader_parameter(&"albedo")
		if albedo is Color:
			return albedo
		if albedo is Vector3:
			return Color(albedo.x, albedo.y, albedo.z)
	var standard := material as BaseMaterial3D
	if standard:
		return standard.albedo_color
	return DUST


## The surface of a piece type by its id: that of its file in
## data/structures, which a painted copy shares; empty without one.
static func _surface_of_kind(kind: StringName) -> StringName:
	if not _kind_surfaces.has(kind):
		var path := "%s/%s.tres" % [STRUCTURES_DIR, kind]
		var type := load(path) as PieceType if ResourceLoader.exists(path) else null
		_kind_surfaces[kind] = type.surface if type else &""
	return _kind_surfaces[kind]


## The index of the surface of a mesh's first face along the path through a
## point, or -1 when the path meets none. A mesh of one surface needs no cast.
static func _surface_index_at(view: MeshInstance3D, point: Vector3, path: Vector3) -> int:
	var mesh := view.mesh
	if mesh.get_surface_count() <= 1:
		return 0 if mesh.get_surface_count() == 1 else -1
	var lookup := _lookup_of(mesh)
	var to_mesh := view.global_transform.affine_inverse()
	var along := path.normalized()
	var hit := (lookup[0] as TriangleMesh).intersect_segment(to_mesh * (point - along * PROBE_BEFORE),
		to_mesh * (point + along * PROBE_AFTER))
	if hit.is_empty():
		return -1
	var face: int = hit["face_index"]
	var ends: PackedInt32Array = lookup[1]
	for i in ends.size():
		if face < ends[i]:
			return i
	return -1


## Each pane of glass a mesh is drawn with, as its box in the mesh's space.
static func _glass_of(view: MeshInstance3D) -> Array[AABB]:
	var panes: Array[AABB] = []
	if view.mesh == null:
		return panes
	for i in view.mesh.get_surface_count():
		if _surface_of(view.get_active_material(i), &"") == &"glass":
			var boxes: Array = _lookup_of(view.mesh)[2]
			panes.append(boxes[i])
	return panes


## A mesh's faces for casting against: [the TriangleMesh of its faces, surface
## by surface, where each surface's faces end in it, the box of each surface].
## A mesh a PieceView draws gives it through its &"surface_lookup_source"
## meta, made from the view's arrays and never stale; any other mesh's is
## read from it once and kept on it, and whoever redraws it drops that.
static func _lookup_of(mesh: Mesh) -> Array:
	if mesh.has_meta(&"surface_lookup_source"):
		var source: Callable = mesh.get_meta(&"surface_lookup_source")
		if source.is_valid():
			return source.call()
	if not mesh.has_meta(&"surface_lookup"):
		var faces := mesh.get_faces()
		var triangles := TriangleMesh.new()
		triangles.create_from_faces(faces)
		var ends := PackedInt32Array()
		var boxes: Array[AABB] = []
		var end := 0
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var start := end
			end += (indices.size() if not indices.is_empty() else vertices.size()) / 3
			ends.append(end)
			var box := AABB(faces[start * 3], Vector3.ZERO) if end > start else AABB()
			for corner in range(start * 3, end * 3):
				box = box.expand(faces[corner])
			boxes.append(box)
		mesh.set_meta(&"surface_lookup", [triangles, ends, boxes])
	return mesh.get_meta(&"surface_lookup")


## Lets each body report its strikes, with its surface, once.
func _watch(bodies: Array[FallingPiece]) -> void:
	for body in bodies:
		if is_instance_valid(body) and not body.struck.is_connected(on_struck):
			body.struck.connect(on_struck.bind(_piece_surface(body)))
