class_name Workshop
extends RefCounted
## Story rules with no rendering: backpack, crafting, cart, and the calendar.

const BACKPACK_SIZE := 4
const PARADE_DAY := 3
const WAKE_HOUR := 6.0
const CURFEW_HOUR := 22.0
const SECONDS_PER_HOUR := 30.0
const MIN_PARTS := 3

var grid: SlotGrid
## Each item is { "scrap": ScrapDef, "state": SlotGrid.State }.
var backpack: Array[Dictionary] = []
var selected := 0
var wheels_on := true
var day := 1
var hour := WAKE_HOUR


func _init(slot_grid: SlotGrid) -> void:
	grid = slot_grid


func held() -> Dictionary:
	return backpack[selected] if selected < backpack.size() else {}


func pick_up(scrap: ScrapDef) -> bool:
	if backpack.size() >= BACKPACK_SIZE:
		return false
	backpack.append({"scrap": scrap, "state": SlotGrid.State.RAW})
	selected = backpack.size() - 1
	return true


## Saw: raw -> trimmed.
func trim() -> bool:
	if held().is_empty() or held().state != SlotGrid.State.RAW:
		return false
	held().state = SlotGrid.State.TRIMMED
	return true


## Paint: trimmed -> painted and lit.
func paint() -> bool:
	if held().is_empty() or held().state != SlotGrid.State.TRIMMED:
		return false
	held().state = SlotGrid.State.PAINTED_LIT
	return true


## Empty slots that can take the held item.
func open_slots() -> Array[SlotDef]:
	var result: Array[SlotDef] = []
	if held().is_empty():
		return result
	for slot in grid.chassis.slots:
		if grid.placement(slot.id).is_empty() and grid.can_place(slot.id, held().scrap):
			result.append(slot)
	return result


func attach(slot_id: StringName) -> bool:
	if held().is_empty() or not grid.placement(slot_id).is_empty():
		return false
	if not grid.place(slot_id, held().scrap, held().state):
		return false
	backpack.remove_at(selected)
	selected = maxi(mini(selected, backpack.size() - 1), 0)
	return true


func detach(slot_id: StringName) -> bool:
	var placed := grid.placement(slot_id)
	if placed.is_empty() or backpack.size() >= BACKPACK_SIZE:
		return false
	backpack.append(placed.duplicate())
	grid.remove(slot_id)
	selected = backpack.size() - 1
	return true


func part_count() -> int:
	return grid.chassis.slots.filter(func(s: SlotDef) -> bool: return not grid.placement(s.id).is_empty()).size()


func parade_ready() -> bool:
	return wheels_on and part_count() >= MIN_PARTS


func is_parade_day() -> bool:
	return day >= PARADE_DAY


## Returns true when curfew is reached and the player must sleep.
func advance(delta: float) -> bool:
	if is_parade_day():
		return false
	hour = minf(hour + delta / SECONDS_PER_HOUR, CURFEW_HOUR)
	return hour >= CURFEW_HOUR


func sleep() -> void:
	day = mini(day + 1, PARADE_DAY)
	hour = WAKE_HOUR


func skip_to_parade() -> bool:
	if not parade_ready():
		return false
	day = PARADE_DAY
	hour = WAKE_HOUR
	return true


func new_season() -> void:
	day = 1
	hour = WAKE_HOUR
