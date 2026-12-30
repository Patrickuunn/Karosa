class_name RunState
extends RefCounted
## Everything that survives a scene change.

static var grid: SlotGrid
static var workshop: Workshop
static var mouse_scale := 1.0


static func ensure() -> Workshop:
	if workshop == null:
		workshop = Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")))
		grid = workshop.grid
	return workshop


## Starts over with an empty cart (used by tests).
static func reset() -> void:
	workshop = null
	grid = null
