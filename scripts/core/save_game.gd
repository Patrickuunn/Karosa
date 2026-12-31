class_name SaveGame
extends RefCounted
## Save slots in Godot's user folder. Slot 0 is the default save
## (user://save.json): it can be replaced by Restart but never deleted, and
## the Soapbox Derby uses its karosa. New games after the first go in extra
## slots (save_1.json, save_2.json ...), which can be deleted. Each file is
## plain JSON: the workshop (cart, money, days) plus where you and your cart
## are in the barangay, so a save is a few kilobytes.

const VERSION := 1
## The default save plus 7 extra slots. More than this is refused, so the
## menu never has to list hundreds of files.
const MAX_SLOTS := 8

## Tests point this somewhere else so they never touch a real save.
static var base := "user://save"
## The slot the game is playing in.
static var slot := 0
## File of the current slot.
static var path := "user://save.json"


static func path_for(n: int) -> String:
	return base + (".json" if n == 0 else "_%d.json" % n)


## Plays in slot `n` from now on: saving and Continue use its file.
static func use_slot(n: int) -> void:
	slot = clampi(n, 0, MAX_SLOTS - 1)
	path = path_for(slot)


static func exists(n := -1) -> bool:
	return FileAccess.file_exists(path if n < 0 else path_for(n))


## Writes the current slot (or slot `n`). Returns true on success.
static func write(data: Dictionary, n := -1) -> bool:
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	var target := path if n < 0 else path_for(n)
	# Write a new file first, so a crash mid-save can't ruin the old one,
	# and keep the previous save as a backup.
	var temp := target + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the game to %s" % target)
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	if FileAccess.file_exists(target):
		DirAccess.copy_absolute(target, target + ".bak")
	return DirAccess.rename_absolute(temp, target) == OK


## The saved data, or {} if there is none or it can't be read.
static func read(n := -1) -> Dictionary:
	if not exists(n):
		return {}
	var target := path if n < 0 else path_for(n)
	for file_path: String in [target, target + ".bak"]:
		if not FileAccess.file_exists(file_path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
			continue
		var parsed: Variant = json.data
		if parsed is Dictionary and int(parsed.get("version", 0)) == VERSION:
			return parsed
	return {}


## Removes a save file. Tests and Restart use this; players can only delete
## extra slots (see `delete_slot`).
static func erase(n := -1) -> void:
	if exists(n):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path if n < 0 else path_for(n)))


## Deletes an extra save. The default save (slot 0) can't be deleted.
static func delete_slot(n: int) -> bool:
	if n <= 0 or n >= MAX_SLOTS or not exists(n):
		return false
	erase(n)
	return true


## Every slot that has a save, default first.
static func slots() -> Array[int]:
	var out: Array[int] = []
	for n in MAX_SLOTS:
		if exists(n):
			out.append(n)
	return out


## Where a new game goes: the default slot if it's free, otherwise the
## first free extra slot, or -1 when every slot is used.
static func free_slot() -> int:
	for n in MAX_SLOTS:
		if not exists(n):
			return n
	return -1


static func slot_name(n: int) -> String:
	return "Default save" if n == 0 else "Save %d" % (n + 1)


## "Day 2 of 3, PHP 140" for the Continue button.
static func summary(n := -1) -> String:
	var data := read(n)
	var shop: Dictionary = data.get("shop", {})
	if shop.is_empty():
		return ""
	var text := "Day %d of %d, PHP %d" % [int(shop.get("day", 1)), int(shop.get("parade_day", 3)), int(shop.get("money", 0))]
	var map_id := str(shop.get("map_id", "karosa"))
	if map_id != "karosa" and Maps.ALL.has(map_id):
		text = "%s, %s" % [Maps.info(map_id).short.capitalize(), text]
	var placed: Dictionary = shop.get("placed", {})
	if placed.size() > 0:
		text += ", %d part%s" % [placed.size(), "" if placed.size() == 1 else "s"]
	return text


## True when any save has a karosa that could start the parade: wheels on
## and at least the minimum number of parts. This unlocks the Soapbox Derby.
static func derby_ready() -> bool:
	return not derby_slots().is_empty()


## The saves whose karosa can race in the derby.
static func derby_slots() -> Array[int]:
	var out: Array[int] = []
	for n in slots():
		if karosa_ready(n):
			out.append(n)
	return out


static func karosa_ready(n: int) -> bool:
	var shop: Dictionary = read(n).get("shop", {})
	if shop.is_empty():
		return false
	var placed: Dictionary = shop.get("placed", {})
	return bool(shop.get("wheels_on", true)) and placed.size() >= Workshop.MIN_PARTS
