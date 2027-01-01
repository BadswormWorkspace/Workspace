extends SceneTree

## The fight HUD (#324, docs/scrap-arena/combat-hud-handoff.md): the core as a
## bar with its number, the state and the salvage in a panel bottom left, the
## wave under the keys, every text readable on its backing and scaled with the
## window. Run headless from the game folder:
##   godot --headless --path . -s res://tests/test_combat_hud.gd
## Prints one line per check and exits with code 0 only when all pass.

const DISTRICT_SCENE := "res://scenes/district.tscn"
const M1_SCENE := "res://scenes/arena.tscn"
const WINDOW := Vector2i(1600, 900)
const LEAST_FONT := 16
const LEAST_CONTRAST := 4.5

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = WINDOW
	Arena.enemies_enabled = true
	Arena.enemies_hold_fire = true
	await _check_what_the_panel_says()
	await _check_that_it_reads()
	await _check_that_it_covers_nothing()
	await _check_a_hit_on_the_core()
	await _check_it_leaves_with_the_fight()
	await _check_the_dummy_of_the_bench()
	print("combat hud: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _check_what_the_panel_says() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var hud := arena.combat_hud
	_expect(hud.visible and hud.panel.visible and hud.core_number.text == "80 / 80"
		and is_equal_approx(hud.core_bar.value, 80.0) and is_equal_approx(hud.core_bar.max_value, 80.0),
		"the core is a full bar with its number: %s" % hud.core_number.text)
	_expect(hud.state.text == "Weapons 1 · Mobility 100% · Car steering",
		"the state says what fires, how fast it goes and how it steers: %s" % hud.state.text)
	_expect(hud.salvage.text == "Parts 0 · Scrap 0", "the salvage held: %s" % hud.salvage.text)
	_expect(hud.wave.text == "Wave 1 · enemies 1/1", "the wave and the enemies left: %s" % hud.wave.text)
	arena.inventory.add(&"cannon")
	arena.inventory.scrap = 12
	await process_frame
	_expect(hud.salvage.text == "Parts 1 · Scrap 12", "it follows the inventory: %s" % hud.salvage.text)
	var said := " ".join(_labels(hud).map(func(label: Label) -> String: return label.text))
	_expect(not said.contains("intact") and not said.contains("damaged") and not said.contains("Bonuses"),
		"the module counts and the bonuses are gone from the fight: %s" % said)
	arena.free()


func _check_that_it_reads() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var labels := _labels(arena.combat_hud)
	labels.append(arena._hint)
	for label: Label in labels:
		var size := label.get_theme_font_size("font_size")
		var backing := _backing_of(label)
		# Over pure white, the worst the backing can have behind it.
		var behind := Color.WHITE.lerp(Color(backing.r, backing.g, backing.b), backing.a)
		var contrast := _contrast(label.get_theme_color("font_color"), behind)
		_expect(size >= LEAST_FONT and contrast >= LEAST_CONTRAST,
			"\"%s\" reads: %d px, %.1f:1 on its backing over white" % [label.text, size, contrast])
	var at_900 := labels.map(func(label: Label) -> int: return label.get_theme_font_size("font_size"))
	root.size = WINDOW * 2
	await _frames(3)
	var at_1800 := labels.map(func(label: Label) -> int: return label.get_theme_font_size("font_size"))
	_expect(at_1800 == at_900.map(func(size: int) -> int: return size * 2),
		"every text grows with the window: %s at 900 lines, %s at 1800" % [at_900, at_1800])
	root.size = WINDOW
	arena.free()


func _check_that_it_covers_nothing() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var panel := arena.combat_hud.panel.get_global_rect()
	var screen := arena.combat_hud.size
	var ring := minf(screen.x, screen.y) * ThreatIndicator.RING_SHARE + ThreatIndicator.THREAT_SIZE * 1.5
	var centre := screen * 0.5
	var nearest := centre.clamp(panel.position, panel.end)
	_expect(panel.position.x >= 0.0 and panel.end.y <= screen.y and panel.position.x < 48.0
		and panel.end.y > screen.y - 48.0, "the panel is in the bottom left corner: %s in %s" % [panel, screen])
	_expect(centre.distance_to(nearest) > ring, "no threat arrow reaches it: %.0f > %.0f" % [centre.distance_to(nearest), ring])
	_expect(panel.position.y > screen.y + arena._message.offset_bottom,
		"it starts below the middle message: %.0f > %.0f" % [panel.position.y, screen.y + arena._message.offset_bottom])
	var keys := arena._hint.get_global_rect()
	var wave := arena.combat_hud.wave.get_global_rect()
	_expect(keys.end.y <= wave.position.y and wave.end.y < AimedEnemy.LINE_TOP,
		"keys, then wave, above the enemy's line: %s, %s" % [keys, wave])
	# Looking round, a held aim out of view towards the bottom left would put its
	# arrow where the panel is.
	var arrow: Vector2 = arena._crosshair._at_the_edge(Vector2(-1.0, 1.0).normalized())
	_expect(not panel.has_point(arrow), "the arrow to a held aim keeps off the panel: %s" % arrow)
	arena.free()


func _check_a_hit_on_the_core() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	var hud := arena.combat_hud
	_expect(not hud.is_flashing(), "the bar is still before any hit")
	var core: RobotModule = arena.player._core
	arena.player.damage_cube(core, core.cubes[0], 4.0)
	await process_frame
	await process_frame
	_expect(hud.core_number.text == "%d / 80" % ceili(arena.player.core_health()) and hud.core_bar.value < 80.0,
		"a hit takes it off the bar and the number: %s" % hud.core_number.text)
	_expect(hud.is_flashing(), "the bar flashes")
	await _frames(int(CombatHud.FLASH_SECONDS * 60.0) + 5)
	_expect(not hud.is_flashing(), "and stops")
	arena.free()


func _check_it_leaves_with_the_fight() -> void:
	var arena := await _arena(DISTRICT_SCENE)
	arena.phase = Arena.Phase.CLEARED
	arena.open_workshop()
	await _frames(2)
	_expect(not arena.combat_hud.visible and not arena._hint.visible, "the workshop has its own screen")
	arena.workshop.finish()
	await _frames(5)
	_expect(arena.combat_hud.visible and arena.combat_hud.wave.text.begins_with("Wave 2") and arena._hint.visible,
		"the next wave brings it back: %s" % arena.combat_hud.wave.text)
	arena.free()


func _check_the_dummy_of_the_bench() -> void:
	Arena.enemies_enabled = false
	var arena := await _arena(M1_SCENE)
	_expect(arena.combat_hud.wave.text == "Dummy weapons %d" % arena.dummy.get_weapons().size(),
		"the bench says what its dummy still has: %s" % arena.combat_hud.wave.text)
	arena.free()
	Arena.enemies_enabled = true


func _arena(scene: String) -> Arena:
	Arena.player_design_path = ""
	var arena: Arena = load(scene).instantiate()
	root.add_child(arena)
	if arena.dummy:
		arena.dummy.fire_enabled = false
	await _frames(10)
	return arena


func _frames(count: int) -> void:
	for i in count:
		await process_frame


static func _labels(under: Node) -> Array:
	return under.find_children("*", "Label", true, false)


## The colour behind a label: its own box, or the panel it stands in.
static func _backing_of(label: Label) -> Color:
	var own := label.get_theme_stylebox("normal") as StyleBoxFlat
	if own:
		return own.bg_color
	var parent := label.get_parent()
	while parent:
		if parent is PanelContainer:
			var box := (parent as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
			if box:
				return box.bg_color
		parent = parent.get_parent()
	return Color(0.0, 0.0, 0.0, 0.0)


static func _contrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear()
	var y := b.srgb_to_linear()
	var first := 0.2126 * x.r + 0.7152 * x.g + 0.0722 * x.b
	var second := 0.2126 * y.r + 0.7152 * y.g + 0.0722 * y.b
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
