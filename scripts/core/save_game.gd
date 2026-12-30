class_name SaveGame
extends RefCounted
## One save slot in user://save.json: the workshop (cart, money, days) plus
## where you and your cart are in the barangay. Written as plain JSON, so a
## save is a few kilobytes and autosaving costs almost nothing.

const VERSION := 1

## Tests point this somewhere else so they never touch a real save.
static var path := "user://save.json"


static func exists() -> bool:
	return FileAccess.file_exists(path)


static func write(data: Dictionary) -> bool:
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the game to %s" % path)
		return false
	file.store_string(JSON.stringify(data))
	return true


## The saved data, or {} if there is none or it can't be read.
static func read() -> Dictionary:
	if not exists():
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary and int(parsed.get("version", 0)) == VERSION:
		return parsed
	return {}


static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## "Day 2 of 3, PHP 140" for the Continue button.
static func summary() -> String:
	var data := read()
	var shop: Dictionary = data.get("shop", {})
	if shop.is_empty():
		return ""
	return "Day %d of %d, PHP %d" % [int(shop.get("day", 1)), int(shop.get("parade_day", 3)), int(shop.get("money", 0))]
