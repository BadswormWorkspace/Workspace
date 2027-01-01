extends SceneTree

## The cards of the unlock pick (#392): nothing on them is under 16 px, the
## smallest text U7 of docs/scrap-arena/first-ten-minutes-design.md allows at
## 900 lines, and what each says stays inside it, whatever the type. Run headless
## from the game folder:
##   godot --headless --path . -s res://tests/test_unlock_pick.gd
## Prints one line per check and exits with code 0 only when all pass.

const SMALLEST := 16

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var types: Array[StringName] = []
	for file in ResourceLoader.list_directory("res://data/modules"):
		types.append(StringName(file.get_basename()))
	var pick := UnlockPick.new(types)
	root.add_child(pick)
	for i in 3:
		await process_frame
	var small := PackedStringArray()
	var spilling := PackedStringArray()
	for i in types.size():
		var card := pick.buttons[i]
		var column := card.get_child(0) as Control
		for label: Label in column.find_children("*", "Label", false, false):
			if label.get_theme_font_size("font_size") < SMALLEST:
				small.append("%s %d px" % [types[i], label.get_theme_font_size("font_size")])
		var last := column.get_child(column.get_child_count() - 1) as Control
		if last.get_global_rect().end.y > card.get_global_rect().end.y:
			spilling.append("%s by %.0f px" % [types[i], last.get_global_rect().end.y - card.get_global_rect().end.y])
	_expect(not types.is_empty() and small.is_empty(), "no text on a card is under %d px: %s" % [SMALLEST, ", ".join(small)])
	_expect(spilling.is_empty(), "what a card says stays inside it: %s" % ", ".join(spilling))
	pick.free()
	print("unlock pick: %s" % ("PASS" if _failures == 0 else "FAIL (%d failed)" % _failures))
	quit(0 if _failures == 0 else 1)


func _expect(condition: bool, description: String) -> void:
	print("%s  %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		_failures += 1
