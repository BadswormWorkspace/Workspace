extends SceneTree

## Cube structures 1c, task 5: the scale bench's captures of one building
## becoming real (SwitchPair), the frame before the switch and the frame of
## it, from the drive's camera held still: which building it picks, that the
## two images are of the right frames, and what it finds different between
## them. A headless run draws nothing, so the images here are made by the
## test. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_switch_pair.gd
## Prints one line per check and exits with code 0 only when all pass and
## every check line ran: a check stopped by a script error before its line
## fails the file.

## The scale bench's small city of test_scale_bench.gd, with its radius and
## lead: the drive's first camera has one lot of four within their sum.
const CITY_SIZE := 120.0
const RADIUS := 45.0
const LEAD := 27.0
## The window's size, in pixels: the gate's runs'.
const VIEW := Vector2i(1600, 900)
## How many check lines the file prints when every check runs to its end.
const EXPECTED_CHECKS := 16

var _failures := 0
var _checks_run := 0

## Where the captures of the test go, deleted at its end: this process's alone,
## as every working copy on the PC shares user:// (#251).
var _captures := "user://test_switch_pair_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_the_comparison()
	_check_the_cover()
	_check_the_line()
	root.size = VIEW
	DirAccess.make_dir_recursive_absolute(_captures)
	var bench := StampedBench.new()
	bench.city_size = CITY_SIZE
	bench.real_radius_override = RADIUS
	bench.lead_override = LEAD
	root.add_child(bench)
	bench.build()
	bench.capture_dir = _captures
	# A headless run never says that a frame was drawn: the test says it, after
	# the field's work.
	var drawn := Probe.new(func() -> void: RenderingServer.frame_post_draw.emit())
	root.add_child(drawn)
	_check_the_pick(bench)
	await _check_the_capture(bench)
	await _check_a_phase(bench)
	drawn.free()
	bench.free()
	for file in DirAccess.get_files_at(_captures):
		DirAccess.remove_absolute(_captures.path_join(file))
	DirAccess.remove_absolute(_captures)

	if _checks_run != EXPECTED_CHECKS:
		print("FAIL  %d check lines ran of %d: a check stopped before its line, as on a script error" % [_checks_run, EXPECTED_CHECKS])
		_failures += 1
	print("switch pair: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


# How many pixels of two images differ, the most any channel differs by, of
# 255, and the box that holds them.
func _check_the_comparison() -> void:
	var before := Image.create_empty(40, 30, false, Image.FORMAT_RGB8)
	before.fill(Color8(100, 110, 120))
	var same := SwitchPair.compare(before, before.duplicate())
	_expect(same.pixels == 0 and same.most == 0 and same.box == Rect2i(), "two equal images do not differ (%s)" % same)
	var after: Image = before.duplicate()
	after.set_pixel(3, 5, Color8(100, 120, 120))
	after.set_pixel(31, 9, Color8(98, 110, 20))
	after.set_pixel(7, 28, Color8(101, 110, 120))
	var differ := SwitchPair.compare(before, after)
	_expect(differ.pixels == 3 and differ.most == 100 and differ.box == Rect2i(3, 5, 29, 24),
		"three pixels changed are three that differ, by the most any channel changed, 100, in the box round them (%s)" % differ)
	var corners: Image = before.duplicate()
	corners.set_pixel(0, 0, Color8(100, 110, 121))
	corners.set_pixel(39, 29, Color8(99, 110, 120))
	var whole := SwitchPair.compare(before, corners)
	_expect(whole.pixels == 2 and whole.most == 1 and whole.box == Rect2i(0, 0, 40, 30), "the image's own corners are compared, to one level of a channel (%s)" % whole)
	var clear: Image = after.duplicate()
	clear.convert(Image.FORMAT_RGBA8)
	clear.set_pixel(20, 20, Color8(100, 110, 120, 10))
	var formats := SwitchPair.compare(before, clear)
	_expect(formats == differ, "images of two formats are compared by their colours alone, not by alpha (%s)" % formats)
	_expect(before.get_format() == Image.FORMAT_RGB8 and clear.get_format() == Image.FORMAT_RGBA8, "the images compared are left as they were")
	_expect(SwitchPair.compare(before, Image.create_empty(40, 29, false, Image.FORMAT_RGB8)).is_empty(), "images of two sizes are not compared")


# What a building covers of the screen and how much of it nothing hides,
# worked out from boxes: a camera with a field of view of 90 degrees over 100
# pixels has 50 pixels to a metre a metre away, 5 at 10 m.
func _check_the_cover() -> void:
	var target: Array[AABB] = [AABB(Vector3(-1.0, -1.0, -12.0), Vector3(2.0, 2.0, 2.0))]
	var left_half: Array[AABB] = [AABB(Vector3(-5.0, -5.0, -6.0), Vector3(5.0, 10.0, 1.0))]
	var wall: Array[AABB] = [AABB(Vector3(-5.0, -5.0, -6.0), Vector3(10.0, 10.0, 1.0))]
	var behind: Array[AABB] = [AABB(Vector3(-5.0, -5.0, -16.0), Vector3(10.0, 10.0, 1.0)), AABB(Vector3(-5.0, -5.0, 3.0), Vector3(10.0, 10.0, 1.0))]
	var none: Array[AABB] = []
	var size := Vector2i(200, 100)
	var seen := []
	for eye: Transform3D in [Transform3D.IDENTITY, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(40.0, 7.0, -3.0))]:
		var placed := func(boxes: Array[AABB]) -> Array[AABB]:
			var moved: Array[AABB] = []
			for box in boxes:
				moved.append(eye * box)
			return moved
		for others: Array[AABB] in [none, behind, left_half, wall]:
			var cover := SwitchPair.cover(eye, 90.0, size, placed.call(target), placed.call(others))
			seen.append([cover.whole, cover.covered, cover.shown, cover.rect])
	var rect := Rect2i(95, 45, 10, 10)
	var expected := [[true, 100, 100, rect], [true, 100, 100, rect], [true, 100, 50, rect], [true, 100, 0, rect]]
	# Turned by a quarter, the rectangle's edges may fall a pixel out by rounding.
	var near := seen.size() == 8
	for i in seen.size():
		var want: Array = expected[i % 4]
		near = near and seen[i][0] == want[0] and seen[i][1] == want[1] and seen[i][2] == want[2] and rect.grow(1).encloses(seen[i][3]) and (seen[i][3] as Rect2i).encloses(rect)
	_expect(near, "a box 2 m wide 10 m away covers 100 pixels: all shown with nothing in front of it, half behind a wall over its left, none behind a whole wall, wherever the camera looks (%s)" % str(seen))
	var two: Array[AABB] = [target[0], AABB(Vector3(2.0, -1.0, -12.0), Vector3(1.0, 1.0, 2.0))]
	var gap := SwitchPair.cover(Transform3D.IDENTITY, 90.0, size, two, none)
	_expect(gap.covered >= 125 and gap.covered <= 140 and (gap.rect as Rect2i).size.x == 20, "a building covers what its pieces do, not the gaps between them (%s)" % gap)
	var beside: Array[AABB] = [AABB(Vector3(19.0, -1.0, -12.0), Vector3(3.0, 2.0, 2.0))]
	_expect(not SwitchPair.cover(Transform3D.IDENTITY, 90.0, size, beside, none).whole and not SwitchPair.cover(Transform3D.IDENTITY, 90.0, size, [behind[1]] as Array[AABB], none).whole,
		"a building partly out of the image, or behind the camera, is not whole in it")


func _check_the_line() -> void:
	var result := {"name": "Lot_2_16", "pieces": 6, "distance": 428.59, "along": 1121, "covered": 249, "shown": 219, "screen": 1440000,
		"rect": Rect2i(608, 425, 14, 28), "also_real": PackedStringArray(),
		"differ": {"pixels": 3, "most": 12, "box": Rect2i(610, 430, 5, 6)}, "noise": {"pixels": 0, "most": 0, "box": Rect2i()}}
	var line := ScaleBenchReport.switch_line(result)
	_expect(line == "switch pair: Lot_2_16, 6 pieces, 428.6 m from the camera, 1121 m along the drive's loop, 219 pixels of the screen's 1440000 (0.0152 %), 88 % of those its pieces' boxes cover, the rest hidden by other buildings, in x 608 to 621, y 425 to 452"
		+ " | before and after the switch: 3 pixels differ, by 12 of 255 at most, in x 610 to 614, y 430 to 435 | the two frames before it: 0 pixels differ | also made real in that frame: none",
		"the report's line names the pair's building, where it is, what it covers and what differs (%s)" % line)


# The rule: of the stand-ins left, each looked at from the first place on the
# drive's loop from which the field would queue it, those whole in the image
# and with LEAST_SHOWN of their pixels not hidden by other buildings; of
# these, the one that shows the most pixels.
func _check_the_pick(bench: ScaleBench) -> void:
	var camera := bench.camera.global_transform
	var pick := SwitchPair.pick(bench)
	var left := bench.field.stand_ins.size()
	_expect(not pick.is_empty() and pick.stand_in in bench.field.stand_ins and left == 3 and bench.camera.global_transform == camera,
		"the pick is one of the stand-ins left, %d, and leaves the camera where it was (%s)" % [left, pick])
	if pick.is_empty():
		_expect(false, "the pick's place cannot be checked without one")
		return
	# Every stand-in by the rule, with every other building's pieces in the way.
	var most := {}
	for stand_in in bench.field.stand_ins:
		for along in ceili(bench.loop_length()):
			bench.place_on_loop(along)
			if StandInField.plan_distance(stand_in.box(), bench.camera.global_position) <= RADIUS + LEAD:
				var others: Array[AABB] = []
				for other in bench.field.stand_ins:
					if other != stand_in:
						for placement in other.placements:
							others.append(StandIn.box_of(placement))
				for building in bench.buildings:
					for piece in building.get_pieces():
						others.append(piece.box())
				var own: Array[AABB] = []
				for placement in stand_in.placements:
					own.append(StandIn.box_of(placement))
				var cover := SwitchPair.cover(bench.camera.global_transform, bench.camera.fov, VIEW, own, others)
				print("      %s at %d m: %s" % [stand_in.name, along, cover])
				if cover.whole and cover.shown >= SwitchPair.LEAST_SHOWN * cover.covered and cover.shown > most.get("shown", 0):
					most = {"name": stand_in.name, "along": along, "shown": cover.shown, "covered": cover.covered}
				break
	bench.camera.global_transform = camera
	_expect(not most.is_empty() and pick.stand_in.name == most.name and int(pick.along) == most.along and pick.cover.shown == most.shown and pick.cover.covered == most.covered,
		"it is the one that shows the most pixels, from the first place on the drive's loop within the field's reach of it, of those whole in the image and %.0f %% shown (%s at %d m, %s; expected %s)" % [
			SwitchPair.LEAST_SHOWN * 100.0, pick.stand_in.name, pick.along, pick.cover, most])


# The two images are of the frame before the switch and of the frame of it, one
# after the other, from one place, and are saved as they were taken.
func _check_the_capture(bench: StampedBench) -> void:
	var picked := SwitchPair.pick(bench)
	var watched: String = picked.stand_in.name if not picked.is_empty() else ""
	var made := {}
	var note := func(building: Building) -> void: made[String(building.name)] = Engine.get_process_frames()
	bench.field.became_real.connect(note)
	bench.watched = watched
	var result: Dictionary = await SwitchPair.capture(bench)
	bench.field.became_real.disconnect(note)
	var before := _saved("before")
	var after := _saved("after")
	var switched: int = made.get(watched, -1)
	var stamps := [StampedBench.frame_of(before), StampedBench.is_real(before), StampedBench.frame_of(after), StampedBench.is_real(after)]
	_expect(switched >= 0 and stamps == [(switched - 1) % 256, false, switched % 256, true],
		"the pair is saved of the frame before %s becomes real and of the frame it does, %d (frames, of 256, and whether real: %s)" % [watched, switched, stamps])
	var places := {}
	for place: Transform3D in bench.taken_from:
		places[place] = true
	_expect(places.size() == 1 and bench.taken_from.size() > SwitchPair.SETTLE_FRAMES and result.get("name", "") == watched
		and bench.field.player == bench.camera and is_equal_approx(result.get("distance", 0.0), StandInField.plan_distance(picked.stand_in_box, bench.taken_from[0].origin)),
		"every frame of the wait, %d, is from one place, at the distance reported (%d places, %s), and the field goes on for the camera" % [
			bench.taken_from.size(), places.size(), result])
	# The stamps differ: the frame's pixel, and after the switch the building's.
	var differ: Dictionary = result.get("differ", {})
	var noise: Dictionary = result.get("noise", {})
	_expect(differ.get("pixels", -1) == 2 and differ.get("most", -1) == 255 and differ.get("box") == Rect2i(0, 0, 2, 1) and noise.get("pixels", -1) == 1
		and result.get("also_real", null) == PackedStringArray(),
		"what differs between the two is reported beside what differs between the two frames before the switch (%s, %s)" % [differ, noise])


# The phases' captures are plan 1c's.
func _check_a_phase(bench: ScaleBench) -> void:
	await bench.run_phase(&"drive", 2)
	var path := _captures.path_join("cubes-stage-2c-scale-drive.png")
	_expect(FileAccess.file_exists(path), "with capture_dir a phase's middle frame is saved as %s (%s)" % [path.get_file(), ", ".join(DirAccess.get_files_at(_captures))])


func _saved(moment: String) -> Image:
	var path := _captures.path_join("cubes-stage-2c-switch-%s.png" % moment)
	return Image.load_from_file(path) if FileAccess.file_exists(path) else Image.create_empty(8, 8, false, Image.FORMAT_RGB8)


func _expect(condition: bool, description: String) -> void:
	_checks_run += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1


# A bench whose frames are images the test can tell apart: the frame's number,
# of 256, in the red of the first pixel, and in the second whether the
# building watched is real. Notes where the camera is in each.
class StampedBench:
	extends ScaleBench

	var watched := ""
	var taken_from: Array[Transform3D] = []

	func frame_image() -> Image:
		taken_from.append(camera.global_transform)
		var image := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
		image.set_pixel(0, 0, Color8(Engine.get_process_frames() % 256, 0, 0))
		if buildings.any(func(building: Building) -> bool: return building.name == watched):
			image.set_pixel(1, 0, Color8(255, 255, 255))
		return image

	static func frame_of(image: Image) -> int:
		return image.get_pixel(0, 0).r8

	static func is_real(image: Image) -> bool:
		return image.get_pixel(1, 0).r8 == 255


# Runs a callable in each frame after the field's work.
class Probe:
	extends Node

	var _look: Callable

	func _init(look: Callable) -> void:
		_look = look
		process_priority = 1000

	func _process(_delta: float) -> void:
		_look.call()
