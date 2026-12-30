class_name Workshop
extends RefCounted
## Story rules with no rendering: backpack, crafting, cart and the calendar.

const BACKPACK_SIZE := 5
const PARADE_DAY := 3
const WAKE_HOUR := 7.0
## Waking up after passing out on the street costs you the morning.
const LATE_WAKE_HOUR := 9.0
const WARNING_HOUR := 21.0
const CURFEW_HOUR := 22.0
const SECONDS_PER_HOUR := 30.0
const MIN_PARTS := 3

var grid: SlotGrid
## Each item is { "scrap": ScrapDef, "state": SlotGrid.State, "tint": Color }.
var backpack: Array[Dictionary] = []
var selected := 0
var wheels_on := true
## 0 = bicycle wheels, 1 = tricycle wheels.
var wheel_level := 0
var day := 1
var hour := WAKE_HOUR
var seasons := 0


func _init(slot_grid: SlotGrid) -> void:
	grid = slot_grid


func held() -> Dictionary:
	return backpack[selected] if selected < backpack.size() else {}


func is_full() -> bool:
	return backpack.size() >= BACKPACK_SIZE


func pick_up(scrap: ScrapDef) -> bool:
	if is_full():
		return false
	backpack.append({"scrap": scrap, "state": SlotGrid.State.RAW, "tint": Color.WHITE})
	selected = backpack.size() - 1
	return true


func drop_held() -> Dictionary:
	var item := held()
	if not item.is_empty():
		backpack.remove_at(selected)
		selected = maxi(mini(selected, backpack.size() - 1), 0)
	return item


func select(index: int) -> void:
	if index >= 0 and index < backpack.size():
		selected = index


func cycle(step: int) -> void:
	if not backpack.is_empty():
		selected = posmod(selected + step, backpack.size())


func is_upgrade(item: Dictionary) -> bool:
	return not item.is_empty() and "upgrade" in item.scrap.tags


## Saw: raw -> trimmed.
func trim() -> bool:
	var item := held()
	if item.is_empty() or is_upgrade(item) or item.state != SlotGrid.State.RAW:
		return false
	item.state = SlotGrid.State.TRIMMED
	return true


## Paint: trimmed (or already painted) -> painted in the chosen colour.
func paint(tint: Color) -> bool:
	var item := held()
	if item.is_empty() or is_upgrade(item) or item.state == SlotGrid.State.RAW:
		return false
	item.state = SlotGrid.State.PAINTED_LIT
	item.tint = tint
	return true


## Why the held item cannot go into a slot, or "" if it can.
func placement_problem(slot: SlotDef) -> String:
	var item := held()
	if item.is_empty():
		return "Pick something up first."
	if is_upgrade(item):
		return "Fit wheels from anywhere on the cart."
	if not grid.placement(slot.id).is_empty():
		return "Taken. Press R to unscrew it."
	if item.scrap.mass > slot.max_mass:
		return "Too heavy here (%.0f kg, max %.0f kg)." % [item.scrap.mass, slot.max_mass]
	if not grid.can_place(slot.id, item.scrap):
		return "Only light items can go up top."
	return ""


func attach(slot_id: StringName) -> bool:
	var item := held()
	var slot := grid.find_slot(slot_id)
	if slot == null or placement_problem(slot) != "":
		return false
	grid.place(slot_id, item.scrap, item.state, item.tint)
	drop_held()
	return true


func detach(slot_id: StringName) -> bool:
	var placed := grid.placement(slot_id)
	if placed.is_empty() or is_full():
		return false
	backpack.append(placed.duplicate())
	grid.remove(slot_id)
	selected = backpack.size() - 1
	return true


func upgrade_wheels() -> bool:
	if not is_upgrade(held()) or wheel_level > 0:
		return false
	drop_held()
	wheel_level = 1
	wheels_on = true
	return true


func part_count() -> int:
	return grid.chassis.slots.filter(func(s: SlotDef) -> bool: return not grid.placement(s.id).is_empty()).size()


func parade_ready() -> bool:
	return wheels_on and part_count() >= MIN_PARTS


func is_parade_day() -> bool:
	return day >= PARADE_DAY


func days_left() -> int:
	return PARADE_DAY - day


## Returns true when curfew is reached and the player must sleep.
func advance(delta: float) -> bool:
	if is_parade_day():
		return false
	hour = minf(hour + delta / SECONDS_PER_HOUR, CURFEW_HOUR)
	return hour >= CURFEW_HOUR


func sleep(passed_out := false) -> void:
	day = mini(day + 1, PARADE_DAY)
	hour = LATE_WAKE_HOUR if passed_out else WAKE_HOUR


func skip_to_parade() -> bool:
	if not parade_ready():
		return false
	day = PARADE_DAY
	hour = WAKE_HOUR
	return true


func new_season() -> void:
	day = 1
	hour = WAKE_HOUR
	seasons += 1
