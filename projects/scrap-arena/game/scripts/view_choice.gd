class_name ViewChoice
extends RefCounted

## Which view the player fights in: from behind the machine, or from the
## gunner's seat (docs/scrap-arena/first-person-design.md). It outlives the
## arena, so a restart keeps it, and in play the game: keep_in names the file it
## is kept in. Checks, benches and captures name none, so they always start
## behind the machine and never change the player's choice.

const PATH := "user://view.cfg"
const SECTION := "view"
const KEY := "gunner_seat"

static var gunner_seat := false
static var _path := ""


## Whether the game runs to be played, from the engine's arguments: not headless
## and not a script of its own, as benches and captures are.
static func is_for_play(arguments: PackedStringArray, headless: bool) -> bool:
	return not (headless or arguments.has("-s") or arguments.has("--script"))


## Keeps the choice in a file from now on, starting from what it holds; in none
## with an empty path.
static func keep_in(path: String) -> void:
	_path = path
	var file := ConfigFile.new()
	if not path.is_empty() and file.load(path) == OK:
		gunner_seat = file.get_value(SECTION, KEY, false) == true


static func choose(seated: bool) -> void:
	gunner_seat = seated
	if _path.is_empty():
		return
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY, seated)
	var error := file.save(_path)
	if error != OK:
		push_warning("The choice of view was not kept: %s" % error_string(error))
