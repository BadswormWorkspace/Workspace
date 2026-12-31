extends SceneTree
## Captures of an encounter yard (issue #218), standing and after its test's
## wreck, from a camera of its own high to the south. Run windowed, from the
## game folder:
##   godot --path . -s res://tests/capture_yards.gd -- yard=square out=<folder>
## Writes <yard>-standing.png and <yard>-fallen.png, and for the square
## square-breach.png, close on the east run. The folder must be outside the
## repository: no image is committed.

## Pieces broken for the fallen view, as each yard's test breaks them.
const WRECK := {
	"overpass": [["Overpass", "PillarSW"], ["Overpass", "PillarSE"]],
	"square": [["EastRun", "Panel0"], ["WestHouse", "WallRight0"]],
	"depot": [["Tower", "Leg0"], ["Tower", "Leg2"]],
}
## Camera place and the point it looks at.
const VIEWS := {
	"overpass": [Vector3(34.0, 26.0, 40.0), Vector3(0.0, 1.0, -2.0)],
	"square": [Vector3(20.0, 34.0, 36.0), Vector3(0.0, 0.0, -3.0)],
	"depot": [Vector3(30.0, 26.0, 38.0), Vector3(0.0, 3.0, -3.0)],
}
const BREACH_VIEW := [Vector3(24.0, 9.0, -2.0), Vector3(9.0, 1.5, -12.5)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"yard": "overpass", "out": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.split("=")
		opt[pair[0]] = pair[1]
	if opt.out == "" or not DirAccess.dir_exists_absolute(opt.out):
		push_error("out=<an existing folder> is required")
		quit(1)
		return
	Arena.player_design_path = "res://data/robots/vehicle.tres"
	var arena: Arena = load("res://scenes/yards/%s.tscn" % opt.yard).instantiate()
	arena.enemies_hold_fire = true
	root.add_child(arena)
	current_scene = arena
	await _frames(30)
	var camera := Camera3D.new()
	camera.fov = 55.0
	arena.add_child(camera)
	await _shoot(camera, VIEWS[opt.yard], "%s/%s-standing.png" % [opt.out, opt.yard])
	for pair: Array in WRECK[opt.yard]:
		var building := arena.get_node(pair[0]) as Building
		building.break_piece(building.find_piece(pair[1]))
	await _frames(480)
	await _shoot(camera, VIEWS[opt.yard], "%s/%s-fallen.png" % [opt.out, opt.yard])
	if opt.yard == "square":
		await _shoot(camera, BREACH_VIEW, "%s/square-breach.png" % opt.out)
	quit()


func _shoot(camera: Camera3D, view: Array, path: String) -> void:
	camera.look_at_from_position(view[0], view[1])
	camera.current = true
	await _frames(5)
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(path)
	print("CAPTURE %s %s" % [path, error_string(error)])


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
