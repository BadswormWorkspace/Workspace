class_name MountBench
extends Node3D

## The mount bench: a behaviour test of the owner's mount rules, not a game
## feature. Three bays side by side carry the same cannon on a rigid plate, a
## rotor and a hinge (see MountBay), and the controls of the approved HTML
## bench drive all three at once: a target angle, the payload distance,
## Reverse target and Reset bench, and per bay Break mount, Brace and a readout
## of the actual angle and the stop. Impact hits all three cannons with the
## same impulse. Run it with a window from the game folder:
##   godot --path . res://scenes/mount_bench.tscn
##
## Command-line options, after "--":
##   --break-torque=<N m>  --impulse=<N s>
##       Start with another breaking threshold or impact impulse.
##   --capture=<absolute path.png> --scenario=<name> [--capture-frames=<n>]
##       Play a scenario, save a native capture of the viewport and quit.
##       motion-0.5, motion-1.5: the step from 0 to 65 degrees at that payload
##       distance, captured n physics frames in (default 24, 0.4 s).
##       break: the rotor breaks a second in, captured n frames later (default
##       75). braced-break: the same with the rotor braced.
##       impact-0.5, impact-1.5: every cannon hit 2.5 s in, at that distance,
##       captured n frames later (default 20).
##       clip: the step at 0.5 m for 3 s, then at 1.5 m for 4 s, for a clip with
##       --write-movie; captures its last frame.

## Where a hit breaks a mount: its torque about the mount's axis, in newton
## metres. Provisional, to tune in Godot: see the bench's evidence.
@export var break_torque := 800.0:
	set(value):
		break_torque = value
		for bay in bays:
			bay.break_torque = value
## The impulse Impact hits each cannon with, in newton seconds.
@export var impact_impulse := 40.0

const DEFAULT_TARGET := 65.0
const BAY_MOUNTS: Array[MountBay.Mount] = [MountBay.Mount.PLATE, MountBay.Mount.ROTOR, MountBay.Mount.HINGE]
## Where each bay stands along x, in metres. The hinge's arm and cannon reach
## to its right.
const BAY_X: Array[float] = [-7.0, 0.0, 6.0]
## How high the bays' names hang.
const TITLE_HEIGHT := 4.6
## The floor's 0.5 m grid covers this much, in metres, around the bays.
const GRID_EXTENT := Vector2(26.0, 12.0)
const GRID_CENTER := Vector3(0.0, 0.0, -1.5)
## The camera looks over the bays from behind and to the left, as the game's
## camera looks over a robot, so the plate is on the left as in the panels.
const CAMERA_POSITION := Vector3(-3.0, 12.5, 12.5)
const CAMERA_TARGET := Vector3(0.6, 0.0, -2.2)

var bays: Array[MountBay] = []
var target_slider: HSlider
var target_label: Label
var distance_option: OptionButton
var reverse_button: Button
var reset_button: Button
var impact_button: Button
var time_label: Label
var impact_label: Label
var break_buttons: Array[Button] = []
var brace_toggles: Array[CheckButton] = []
var status_labels: Array[Label] = []
var load_labels: Array[Label] = []

## Seconds since the command, the distance or the bench last changed.
var _since_change := 0.0


func _ready() -> void:
	MountBay.register_types()
	var options := _command_line()
	break_torque = float(options.get("break-torque", break_torque))
	impact_impulse = float(options.get("impulse", impact_impulse))
	_build_world()
	for i in BAY_MOUNTS.size():
		var bay := MountBay.create(BAY_MOUNTS[i])
		bay.position = Vector3(BAY_X[i], 0.0, 0.0)
		bay.command_degrees = DEFAULT_TARGET
		bay.break_torque = break_torque
		add_child(bay)
		bays.append(bay)
		add_child(_title(bay))
	_build_ui()
	if options.has("capture"):
		_run_scenario.call_deferred(options)


func _physics_process(delta: float) -> void:
	_since_change += delta


func _process(_delta: float) -> void:
	for i in bays.size():
		status_labels[i].text = bays[i].status_text()
		load_labels[i].text = bays[i].load_text()
		break_buttons[i].disabled = bays[i].is_broken()
	time_label.text = "t %.2f s" % _since_change
	impact_label.text = "Impact %.0f N·s · breaks over %.0f N·m (provisional)" % [impact_impulse, break_torque]


func _on_target_changed(value: float) -> void:
	target_label.text = "%d°" % roundi(value)
	for bay in bays:
		bay.command_degrees = value
	_since_change = 0.0


func _on_distance_selected(index: int) -> void:
	for bay in bays:
		bay.distance = MountBay.DISTANCES[index]
		bay.rebuild(true)
	_since_change = 0.0


func _on_reverse() -> void:
	target_slider.value = -target_slider.value


func _on_reset() -> void:
	target_slider.value = DEFAULT_TARGET
	distance_option.select(0)
	for i in bays.size():
		brace_toggles[i].set_pressed_no_signal(false)
		bays[i].braced = false
		bays[i].distance = MountBay.DISTANCES[0]
		bays[i].command_degrees = DEFAULT_TARGET
		bays[i].rebuild()
	_since_change = 0.0


func _on_impact() -> void:
	for bay in bays:
		bay.impact(impact_impulse)


func _on_brace_toggled(on: bool, index: int) -> void:
	bays[index].braced = on
	bays[index].rebuild()


func _build_world() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	add_child(sun)
	add_child(Graybox.static_box("Floor", Vector3(80, 1, 60), Vector3(0, -0.5, 0), Color(0.32, 0.34, 0.36)))
	add_child(_floor_grid())
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 50.0
	add_child(camera)
	camera.look_at_from_position(CAMERA_POSITION, CAMERA_TARGET)
	camera.current = true


## Thin lines every 0.5 m, the module grid, over the floor around the bays.
func _floor_grid() -> Node3D:
	var material := Graybox.make_material(Color(0.26, 0.28, 0.3))
	var grid := Node3D.new()
	grid.name = "Grid"
	grid.position = GRID_CENTER
	var step := RobotModule.CELL_SIZE
	for i in int(GRID_EXTENT.y / step) + 1:
		var along_x := Graybox.box_mesh_instance(Vector3(GRID_EXTENT.x, 0.01, 0.02), material)
		along_x.position = Vector3(0.0, 0.005, -GRID_EXTENT.y * 0.5 + i * step)
		grid.add_child(along_x)
	for i in int(GRID_EXTENT.x / step) + 1:
		var along_z := Graybox.box_mesh_instance(Vector3(0.02, 0.01, GRID_EXTENT.y), material)
		along_z.position = Vector3(-GRID_EXTENT.x * 0.5 + i * step, 0.005, 0.0)
		grid.add_child(along_z)
	return grid


func _title(bay: MountBay) -> Label3D:
	var label := Label3D.new()
	label.name = "%sTitle" % bay.name
	label.text = MountBay.TITLES[bay.mount]
	label.font_size = 72
	label.outline_size = 16
	label.modulate = ModuleCatalog.get_type(MountBay.JOINT_TYPES[bay.mount]).color.lightened(0.2)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var reach := 1.0 if bay.mount == MountBay.Mount.HINGE else 0.0
	label.position = bay.position + Vector3(reach, TITLE_HEIGHT, -0.5)
	return label


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Controls"
	add_child(layer)
	var screen := VBoxContainer.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)

	# The bar wraps onto a second line in a narrow window.
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override(&"h_separation", 12)
	bar.add_theme_constant_override(&"v_separation", 4)
	screen.add_child(_panel(bar))
	bar.add_child(_label("Target angle"))
	target_slider = HSlider.new()
	target_slider.min_value = -90.0
	target_slider.max_value = 90.0
	target_slider.step = 1.0
	target_slider.value = DEFAULT_TARGET
	target_slider.custom_minimum_size = Vector2(260, 0)
	target_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	target_slider.value_changed.connect(_on_target_changed)
	bar.add_child(target_slider)
	target_label = _label("%d°" % roundi(DEFAULT_TARGET))
	target_label.custom_minimum_size = Vector2(44, 0)
	bar.add_child(target_label)
	bar.add_child(_label("Payload distance"))
	distance_option = OptionButton.new()
	for distance in MountBay.DISTANCES:
		distance_option.add_item("%.1f m" % distance)
	distance_option.item_selected.connect(_on_distance_selected)
	bar.add_child(distance_option)
	reverse_button = _button("Reverse target", _on_reverse)
	bar.add_child(reverse_button)
	reset_button = _button("Reset bench", _on_reset)
	bar.add_child(reset_button)
	impact_button = _button("Impact", _on_impact)
	bar.add_child(impact_button)
	impact_label = _label("")
	bar.add_child(impact_label)
	time_label = _label("")
	time_label.custom_minimum_size = Vector2(70, 0)
	bar.add_child(time_label)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(gap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	screen.add_child(row)
	for i in bays.size():
		var bay := bays[i]
		var column := VBoxContainer.new()
		var title := _label(MountBay.TITLES[bay.mount])
		title.add_theme_font_size_override(&"font_size", 20)
		title.add_theme_color_override(&"font_color", ModuleCatalog.get_type(MountBay.JOINT_TYPES[bay.mount]).color)
		column.add_child(title)
		column.add_child(_label(MountBay.VIEWS[bay.mount]))
		var buttons := HBoxContainer.new()
		var break_button := _button("Break mount", bay.break_mount)
		buttons.add_child(break_button)
		break_buttons.append(break_button)
		var brace := CheckButton.new()
		brace.text = "Brace"
		brace.toggled.connect(_on_brace_toggled.bind(i))
		buttons.add_child(brace)
		brace_toggles.append(brace)
		column.add_child(buttons)
		var status := _label("")
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(status)
		status_labels.append(status)
		var load_line := _label("")
		load_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		load_line.add_theme_font_size_override(&"font_size", 13)
		column.add_child(load_line)
		load_labels.append(load_line)
		var panel := _panel(column)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(panel)
	_process(0.0)


static func _panel(content: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var margin := MarginContainer.new()
	for side in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	margin.add_child(content)
	panel.add_child(margin)
	return panel


static func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func _button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	return button


static func _command_line() -> Dictionary:
	var options := {}
	for argument: String in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	return options


func _run_scenario(options: Dictionary) -> void:
	var scenario: String = options.get("scenario", "motion-0.5")
	var frames := int(options.get("capture-frames", "-1"))
	match scenario:
		"motion-0.5", "motion-1.5":
			_choose_distance(1 if scenario == "motion-1.5" else 0)
			await _physics_frames(frames if frames >= 0 else 24)
		"break", "braced-break":
			if scenario == "braced-break":
				brace_toggles[1].button_pressed = true
			await _physics_frames(60)
			bays[1].break_mount()
			await _physics_frames(frames if frames >= 0 else 75)
		"impact-0.5", "impact-1.5":
			_choose_distance(1 if scenario == "impact-1.5" else 0)
			await _physics_frames(150)
			_on_impact()
			await _physics_frames(frames if frames >= 0 else 20)
		"clip":
			await _physics_frames(180)
			_on_reset()
			_choose_distance(1)
			await _physics_frames(240)
		_:
			push_error("Unknown mount bench scenario '%s'" % scenario)
			get_tree().quit(2)
			return
	await RenderingServer.frame_post_draw
	var path: String = options["capture"]
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("%s: %s" % [path, "saved" if error == OK else "failed with error %d" % error])
	get_tree().quit(0 if error == OK else 1)


func _choose_distance(index: int) -> void:
	distance_option.select(index)
	_on_distance_selected(index)


func _physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
