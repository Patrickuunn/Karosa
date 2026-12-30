class_name RunState
extends RefCounted
## Everything that survives a scene change, and the save file behind it.

static var grid: SlotGrid
static var workshop: Workshop
## Deadline chosen on the new-game screen.
static var chosen_days := Workshop.DEFAULT_DAYS
## Where the player, cart and dropped items were when the game was saved.
## The world reads this once when it loads, then clears it.
static var world_state := {}


static func ensure() -> Workshop:
	if workshop == null:
		new_game(chosen_days)
	return workshop


## Starts over from Day 1 with an empty cart and starting money.
## (Singleplayer only. Multiplayer will not offer a restart.)
static func new_game(days := Workshop.DEFAULT_DAYS) -> Workshop:
	chosen_days = days
	workshop = Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")), days)
	grid = workshop.grid
	world_state = {}
	return workshop


static func reset() -> void:
	workshop = null
	grid = null
	chosen_days = Workshop.DEFAULT_DAYS
	world_state = {}


## Saves the workshop and, from free roam, the world around it.
static func save(world := {}) -> bool:
	if workshop == null:
		return false
	return SaveGame.write({"shop": workshop.to_dict(), "chosen_days": chosen_days, "world": world})


## Loads the saved game into memory. Returns false if there is none.
static func load_saved() -> bool:
	var data := SaveGame.read()
	if data.is_empty() or not data.has("shop"):
		return false
	workshop = Workshop.from_dict(data.shop, load("res://data/chassis/starter.tres"))
	grid = workshop.grid
	chosen_days = int(data.get("chosen_days", workshop.parade_day))
	world_state = data.get("world", {})
	return true
