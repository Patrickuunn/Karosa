class_name RunState
extends RefCounted
## Everything that survives a scene change.

static var grid: SlotGrid
static var workshop: Workshop


static func ensure() -> Workshop:
	if workshop == null:
		workshop = Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")))
		grid = workshop.grid
	return workshop
