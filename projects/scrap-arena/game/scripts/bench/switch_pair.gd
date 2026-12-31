class_name SwitchPair
extends RefCounted

## Two captures of one building of the scale bench (ScaleBench), seen from the
## drive's camera: the frame before it becomes real and the frame it does, with
## what differs between them (cube structures plan 1c, task 5). The camera is
## held still and nothing else in the city moves, so only the switch from
## stand-in to real can differ. For a capture run: it holds the field and makes
## buildings real at once, and its images are read back from the GPU.
##
## The building is picked by a rule (pick): of the stand-ins left, each looked
## at from the first place on the drive's loop, metre by metre, from which the
## field would queue it, those wholly in the image with at least LEAST_SHOWN of
## their pixels not hidden by other buildings; of these, the one that shows the
## most pixels.

## The least share of a building's pixels that other buildings may leave shown
## for it to be picked. Not all of them: at the distance of the switch, about
## 430 m, nothing in the bench's city stands clear down to the ground.
const LEAST_SHOWN := 0.75
## How many frames are drawn from the place before the field goes on, so that
## what the camera's move leaves behind is over.
const SETTLE_FRAMES := 30
## The most frames the capture waits for the switch: more than any building
## has pieces, as each frame adds one at least.
const MOST_FRAMES := 1200
## The names the two images are saved under.
const BEFORE := "cubes-stage-2c-switch-before"
const AFTER := "cubes-stage-2c-switch-after"


## Holds the camera where the building picked comes within the field's reach,
## with every stand-in nearer than it made real, lets the field make it real
## over its frames, and saves the two images to the bench's capture_dir as
## BEFORE and AFTER. Returns name, pieces, the distance of its box from the
## camera in plan view and along, how far round the drive's loop, in metres;
## its cover (covered, shown, rect) with screen, the screen's pixels; differ,
## what differs between the two images, and noise, the same between the two
## frames before the switch (compare); and also_real, the other buildings made
## real in the same frame. Empty, with an error, when there is no building to
## pick, no image, or no switch in MOST_FRAMES.
static func capture(bench: ScaleBench) -> Dictionary:
	var picked := pick(bench)
	if picked.is_empty():
		push_error("switch pair: no stand-in left that the drive would see become real, whole in the image and %.0f %% shown" % (LEAST_SHOWN * 100.0))
		return {}
	var field := bench.field
	var stand_in: StandIn = picked.stand_in
	var cover_of: Dictionary = picked.cover
	var size := _screen(bench)
	var result := {"name": String(stand_in.name), "pieces": stand_in.placements.size(), "along": picked.along, "covered": cover_of.covered,
		"shown": cover_of.shown, "rect": cover_of.rect, "screen": size.x * size.y}
	# The frame each building becomes real in, by its name.
	var real_in := {}
	var note := func(building: Building) -> void: real_in[String(building.name)] = Engine.get_process_frames()
	field.player = null
	bench.place_on_loop(picked.along)
	var eye := bench.camera.global_position
	result["distance"] = StandInField.plan_distance(picked.stand_in_box, eye)
	# Moved at once, not driven (D7). Not the one picked, which the field makes
	# real over frames as in the drive.
	field.make_real_within(eye, result.distance - 0.001)
	field.became_real.connect(note)
	var earlier: Image = null
	var before: Image = null
	var after: Image = null
	for frame in MOST_FRAMES:
		await RenderingServer.frame_post_draw
		var image := bench.frame_image()
		if image == null or image.is_empty():
			push_error("switch pair: no image of the frame: a capture run must be rendered")
			break
		if real_in.has(result.name):
			after = image
			break
		earlier = before
		before = image
		if frame == SETTLE_FRAMES - 1:
			field.player = bench.camera
	field.became_real.disconnect(note)
	field.player = bench.camera
	if after == null:
		push_error("switch pair: %s was not captured becoming real" % result.name)
		return {}
	bench.save_capture(before, BEFORE)
	bench.save_capture(after, AFTER)
	result["differ"] = compare(before, after)
	result["noise"] = compare(earlier, before)
	result["also_real"] = PackedStringArray(real_in.keys().filter(func(other: String) -> bool:
		return other != result.name and real_in[other] == real_in[result.name]))
	return result


## The building of the pair by the rule above: stand_in and stand_in_box, its
## box; along, the metres round the drive's loop of the place it is seen from;
## and cover, what it covers of the screen from there. Empty when none is
## fit. The camera is left where it was.
static func pick(bench: ScaleBench) -> Dictionary:
	var camera := bench.camera
	var was := camera.global_transform
	var field := bench.field
	var size := _screen(bench)
	var reach := field.reach_in_use()
	var from := {}
	for along in ceili(bench.loop_length()):
		bench.place_on_loop(along)
		for stand_in in field.stand_ins:
			if not from.has(stand_in) and StandInField.plan_distance(stand_in.box(), camera.global_position) <= reach:
				from[stand_in] = along
	# Every building's box, and its pieces' boxes, by the building.
	var boxes := {}
	var pieces := {}
	for stand_in in field.stand_ins:
		boxes[stand_in] = stand_in.box()
		pieces[stand_in] = stand_in.placements.map(func(placement: Dictionary) -> AABB: return StandIn.box_of(placement))
	for building in bench.buildings:
		if not building.get_pieces().is_empty():
			boxes[building] = ScaleBench.box_of(building)
			pieces[building] = building.get_pieces().map(func(piece: BuildingPiece) -> AABB: return piece.box())
	var best := {}
	for stand_in: StandIn in from:
		bench.place_on_loop(from[stand_in])
		var eye := camera.global_transform
		var rect := _on_screen(eye, camera.fov, size, boxes[stand_in])
		var own: Array[AABB] = []
		own.assign(pieces[stand_in])
		# Only what may be in the way: worked out by building first.
		var others: Array[AABB] = []
		for other: Node3D in boxes:
			if other != stand_in and _may_hide(_on_screen(eye, camera.fov, size, boxes[other]), rect):
				others.append_array(pieces[other])
		var cover_of := cover(eye, camera.fov, size, own, others)
		if cover_of.whole and cover_of.shown > 0 and cover_of.shown >= LEAST_SHOWN * cover_of.covered \
				and (best.is_empty() or cover_of.shown > best.cover.shown):
			best = {"stand_in": stand_in, "stand_in_box": stand_in.box(), "along": from[stand_in], "cover": cover_of}
	camera.global_transform = was
	return best


## What a building covers of a screen of size pixels, seen from eye by a camera
## with a vertical field of view of fov degrees, by the boxes of its pieces:
## covered, the pixels whose middle's line of sight meets one; shown, those
## where no box of others is in front of it; rect, the pixels round it all;
## whole, whether it is all in the image. A window's glass hides, as its
## piece's box does. The ground is not looked at: nothing here is under it.
## A building not whole in the image covers nothing.
static func cover(eye: Transform3D, fov: float, size: Vector2i, pieces: Array[AABB], others: Array[AABB]) -> Dictionary:
	var found := {"rect": Rect2i(), "whole": false, "covered": 0, "shown": 0}
	var rect := Rect2()
	for i in pieces.size():
		var on_screen := _on_screen(eye, fov, size, pieces[i])
		if not on_screen.has_area():
			return found
		rect = on_screen if i == 0 else rect.merge(on_screen)
	if not rect.has_area() or not Rect2(Vector2.ZERO, size).encloses(rect):
		return found
	var low := Vector2i(rect.position.floor())
	var high := Vector2i(rect.end.ceil())
	found.rect = Rect2i(low, high - low)
	found.whole = true
	var in_the_way := others.filter(func(box: AABB) -> bool: return _may_hide(_on_screen(eye, fov, size, box), rect))
	var focal := _focal(fov, size)
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var toward := (eye.basis * Vector3((x + 0.5 - size.x / 2.0) / focal, (size.y / 2.0 - y - 0.5) / focal, -1.0)).normalized()
			var nearest := INF
			for box in pieces:
				var met: Variant = box.intersects_ray(eye.origin, toward)
				if met != null:
					nearest = minf(nearest, eye.origin.distance_to(met))
			if nearest == INF:
				continue
			found.covered += 1
			var at := eye.origin + toward * nearest
			if not in_the_way.any(func(box: AABB) -> bool: return box.intersects_segment(eye.origin, at) != null):
				found.shown += 1
	return found


## How two images of the same size differ, by their colours at 8 bits a
## channel, as they are saved: pixels, how many differ; most, the most any
## channel of any of them does, of 255; box, the pixels round them, empty
## without any. Empty for images of two sizes.
static func compare(before: Image, after: Image) -> Dictionary:
	if before.get_size() != after.get_size():
		return {}
	var width := before.get_width()
	var a := _colours(before)
	var b := _colours(after)
	var pixels := 0
	var most := 0
	var low := Vector2i(width, before.get_height())
	var high := Vector2i(-1, -1)
	for y in before.get_height():
		var row := y * width * 3
		# Most rows are the same.
		if a.slice(row, row + width * 3) == b.slice(row, row + width * 3):
			continue
		for x in width:
			var at := row + x * 3
			var by := maxi(maxi(absi(a[at] - b[at]), absi(a[at + 1] - b[at + 1])), absi(a[at + 2] - b[at + 2]))
			if by > 0:
				pixels += 1
				most = maxi(most, by)
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	return {"pixels": pixels, "most": most, "box": Rect2i(low, high - low + Vector2i.ONE) if pixels > 0 else Rect2i()}


## An image's colours, three bytes a pixel, leaving the image as it is.
static func _colours(image: Image) -> PackedByteArray:
	var copy: Image = image.duplicate()
	copy.convert(Image.FORMAT_RGB8)
	return copy.get_data()


static func _screen(bench: ScaleBench) -> Vector2i:
	return Vector2i(bench.get_viewport().get_visible_rect().size)


## How many pixels a metre is a metre from the camera, whose field of view is
## vertical (Camera3D.KEEP_HEIGHT).
static func _focal(fov: float, size: Vector2i) -> float:
	return size.y / 2.0 / tan(deg_to_rad(fov) / 2.0)


## The rectangle of the screen round a box, in pixels, wherever it is, in the
## image or out of it; empty for one that is not all in front of the camera.
static func _on_screen(eye: Transform3D, fov: float, size: Vector2i, box: AABB) -> Rect2:
	var to_eye := eye.affine_inverse()
	var focal := _focal(fov, size)
	var rect := Rect2()
	for i in 8:
		var corner := to_eye * box.get_endpoint(i)
		if corner.z > -0.05:
			return Rect2()
		var at := Vector2(size.x / 2.0 + corner.x / -corner.z * focal, size.y / 2.0 - corner.y / -corner.z * focal)
		rect = Rect2(at, Vector2.ZERO) if i == 0 else rect.expand(at)
	return rect


## Whether a box, by its rectangle of the screen (_on_screen), may be in front
## of what is in rect: one round or behind the camera, without a rectangle,
## may.
static func _may_hide(on_screen: Rect2, rect: Rect2) -> bool:
	return not on_screen.has_area() or on_screen.intersects(rect)
