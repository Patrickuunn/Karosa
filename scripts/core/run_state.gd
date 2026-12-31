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


## Starts over from Day 1 with an empty cart and starting money, in the
## current save slot. `tutorial` plays the first-day tour.
## (Singleplayer only. Multiplayer will not offer a restart.)
static func new_game(days := Workshop.DEFAULT_DAYS, tutorial := false, map_id := "karosa", story := false) -> Workshop:
	chosen_days = days
	workshop = Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")), days)
	workshop.map_id = map_id if Maps.ALL.has(map_id) else "karosa"
	Maps.use(workshop.map_id)
	workshop.tutorial_pending = tutorial
	workshop.fresh_start = true
	workshop.story_pending = story
	# Codes redeemed before there was any save go to the first new game.
	var pending := Settings.take_pending_codes()
	for code: String in pending:
		workshop.money += int(pending[code])
		workshop.redeemed.append(code)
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
	# Guests in a multiplayer game play on the host's world: nothing to save.
	if workshop == null or (Net.on() and not Net.instance.hosting):
		return false
	var ok := SaveGame.write({"shop": workshop.to_dict(), "chosen_days": chosen_days, "world": world})
	if ok:
		Settings.remember_slot(SaveGame.slot)
	return ok


## Loads a saved game into memory (the current slot, or slot `n`).
## Returns false if there is none.
static func load_saved(n := -1) -> bool:
	if n >= 0:
		SaveGame.use_slot(n)
	var data := SaveGame.read()
	if data.is_empty() or not data.has("shop"):
		return false
	workshop = Workshop.from_dict(data.shop, load("res://data/chassis/starter.tres"))
	Maps.use(workshop.map_id)
	grid = workshop.grid
	chosen_days = int(data.get("chosen_days", workshop.parade_day))
	world_state = data.get("world", {})
	Settings.remember_slot(SaveGame.slot)
	return true
