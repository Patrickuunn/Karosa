class_name RunState
extends RefCounted
## Everything that survives a scene change.

static var grid: SlotGrid
static var workshop: Workshop
## Deadline chosen on the new-game screen.
static var chosen_days := Workshop.DEFAULT_DAYS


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
	return workshop


static func reset() -> void:
	workshop = null
	grid = null
	chosen_days = Workshop.DEFAULT_DAYS
