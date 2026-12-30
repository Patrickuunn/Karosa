class_name Workshop
extends RefCounted
## Story rules with no rendering: backpack, money, crafting, the cart and
## the calendar.

const BACKPACK_SIZE := 5
const MIN_DAYS := 2
const MAX_DAYS := 7
const DEFAULT_DAYS := 3
const WAKE_HOUR := 7.0
## Waking up after passing out on the street costs you the morning.
const LATE_WAKE_HOUR := 9.0
const WARNING_HOUR := 21.0
const CURFEW_HOUR := 22.0
## Real seconds per in-game hour. A full day (7:00 to 22:00) is 11 minutes.
const SECONDS_PER_HOUR := 45.0
const MIN_PARTS := 3
const START_MONEY := 50
## Pesos for 1st to 5th place, plus a bonus per judge point.
const PRIZES := [600, 400, 300, 180, 120]
const PRIZE_PER_POINT := 10
## The sako holds recyclables by weight, separate from the backpack.
const SACK_CAPACITY := 20.0
## Flashlight battery drains this much per real second while on.
const BATTERY_DRAIN := 0.55

var grid: SlotGrid
## Each item is { "scrap": ScrapDef, "state": SlotGrid.State, "tint": Color }.
var backpack: Array[Dictionary] = []
var selected := 0
var wheels_on := true
## 0 = bicycle wheels, 1 = tricycle wheels.
var wheel_level := 0
## The float body shell encloses the cart like a real festival float.
var covered := false
## Cart condition, 0 to 100. Potholes and crashes wear it down.
var condition := 100.0
var money := START_MONEY
var parade_day := DEFAULT_DAYS
var day := 1
var hour := WAKE_HOUR
var seasons := 0
var best_place := 0
## Recyclables in the sako: { scrap, kg, condition }.
var sack: Array[Dictionary] = []
var flashlight_charge := 100.0
var batteries := 1


func _init(slot_grid: SlotGrid, days := DEFAULT_DAYS) -> void:
	grid = slot_grid
	parade_day = clampi(days, MIN_DAYS, MAX_DAYS)


# --- Backpack ---

func held() -> Dictionary:
	return backpack[selected] if selected < backpack.size() else {}


func is_full() -> bool:
	return backpack.size() >= BACKPACK_SIZE


func pick_up(scrap: ScrapDef, state := SlotGrid.State.RAW, tint := Color.WHITE) -> bool:
	if is_full():
		return false
	backpack.append({"scrap": scrap, "state": state, "tint": tint})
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


func is_upgrade(item: Dictionary) -> bool:
	return not item.is_empty() and "upgrade" in item.scrap.tags


func is_recyclable(item: Dictionary) -> bool:
	return not item.is_empty() and Catalog.is_recyclable(item.scrap)


# --- Money ---

func sack_weight() -> float:
	var total := 0.0
	for item in sack:
		total += item.kg
	return total


## What one recyclable is worth: kilos x price per kilo x condition.
static func recyclable_value(scrap: ScrapDef, kg: float, condition: float) -> float:
	return kg * scrap.sell_value * condition


## Puts a recyclable in the sako. Returns false if it would be too heavy.
func add_to_sack(scrap: ScrapDef, kg: float, condition := 1.0) -> bool:
	if sack_weight() + kg > SACK_CAPACITY:
		return false
	sack.append({"scrap": scrap, "kg": kg, "condition": condition})
	return true


func recyclables_value() -> int:
	var total := 0.0
	for item in sack:
		total += recyclable_value(item.scrap, item.kg, item.condition)
	for item in backpack:
		if is_recyclable(item):
			total += recyclable_value(item.scrap, item.scrap.weight_range.x, 1.0)
	return floori(total)


## Weight and pesos per kind, for the junk shop receipt.
func sack_summary() -> Dictionary:
	var out := {}
	for item in sack:
		var name: String = item.scrap.display_name
		if not out.has(name):
			out[name] = {"kg": 0.0, "pesos": 0.0, "count": 0}
		out[name].kg += item.kg
		out[name].pesos += recyclable_value(item.scrap, item.kg, item.condition)
		out[name].count += 1
	return out


## Sells everything in the sako. Returns pesos earned.
func sell_recyclables() -> int:
	var earned := recyclables_value()
	sack.clear()
	backpack = backpack.filter(func(item: Dictionary) -> bool: return not is_recyclable(item))
	selected = maxi(mini(selected, backpack.size() - 1), 0)
	money += earned
	return earned


## The tanod confiscates (or a thief takes) everything you carry.
func lose_items() -> void:
	backpack.clear()
	sack.clear()
	selected = 0


## Drains the flashlight. Swaps in a spare battery when it runs out.
## Returns true while there is light.
func use_flashlight(delta: float) -> bool:
	flashlight_charge -= BATTERY_DRAIN * delta
	if flashlight_charge <= 0.0:
		if batteries > 0:
			batteries -= 1
			flashlight_charge = 100.0
		else:
			flashlight_charge = 0.0
			return false
	return true


## Why the item cannot be bought, or "" if it can.
func buy_problem(scrap: ScrapDef) -> String:
	if scrap == Catalog.SHELL_UPGRADE and (covered or backpack.any(func(item: Dictionary) -> bool: return item.scrap == scrap)):
		return "You already have a body shell."
	if is_full() and scrap != Catalog.BATTERY:
		return "Backpack full! Make room first."
	if money < scrap.price:
		return "Not enough money (PHP %d, you have PHP %d)." % [scrap.price, money]
	return ""


func buy(scrap: ScrapDef) -> bool:
	if buy_problem(scrap) != "":
		return false
	money -= scrap.price
	if scrap == Catalog.BATTERY:
		batteries += 1
	else:
		# Shop goods come ready to use: flowers and electronics are finished.
		var ready := scrap.shop == &"flowers" or "electric" in scrap.tags
		pick_up(scrap, SlotGrid.State.PAINTED_LIT if ready else SlotGrid.State.TRIMMED)
	return true


## Prize money for a parade result. Place is 1-based.
static func prize(place: int, judge_points: int) -> int:
	return PRIZES[clampi(place - 1, 0, PRIZES.size() - 1)] + judge_points * PRIZE_PER_POINT


# --- Crafting ---

## Saw: raw -> trimmed.
func trim() -> bool:
	var item := held()
	if item.is_empty() or is_upgrade(item) or is_recyclable(item) or item.state != SlotGrid.State.RAW:
		return false
	item.state = SlotGrid.State.TRIMMED
	return true


## Paint: trimmed (or already painted) -> painted in the chosen colour.
func paint(tint: Color) -> bool:
	var item := held()
	if item.is_empty() or is_upgrade(item) or is_recyclable(item) or item.state == SlotGrid.State.RAW:
		return false
	item.state = SlotGrid.State.PAINTED_LIT
	item.tint = tint
	return true


func repair_needed() -> bool:
	return condition < 99.5


## Pesos for a full repair: P1 for every 2% of damage, nails and all.
func repair_cost() -> int:
	return ceili((100.0 - condition) / 2.0)


## Repairs as much as you can pay for. Returns pesos spent.
func repair() -> int:
	var cost := repair_cost()
	if money >= cost:
		money -= cost
		condition = 100.0
		return cost
	var spent := money
	condition = minf(100.0, condition + spent * 2.0)
	money = 0
	return spent


## Wear from a bump or crash. Returns the new condition.
func damage(amount: float) -> float:
	condition = clampf(condition - amount, 0.0, 100.0)
	return condition


# --- Cart ---

## Why the held item cannot go into a slot, or "" if it can.
func placement_problem(slot: SlotDef) -> String:
	var item := held()
	if item.is_empty():
		return "Pick something up first."
	if is_upgrade(item):
		return "Hold %s anywhere on the cart to fit it." % Keys.hint("use")
	if is_recyclable(item):
		return "Sell bote, bakal and plastik at the junk shop."
	if not grid.placement(slot.id).is_empty():
		return "Taken. Hold %s to unscrew it." % Keys.hint("unscrew")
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


## Fits the held upgrade (tricycle wheels or the body shell).
func fit_upgrade() -> bool:
	var item := held()
	if not is_upgrade(item):
		return false
	if item.scrap == Catalog.SHELL_UPGRADE:
		if covered:
			return false
		covered = true
	else:
		if wheel_level > 0:
			return false
		wheel_level = 1
		wheels_on = true
	drop_held()
	return true


func part_count() -> int:
	return grid.chassis.slots.filter(func(s: SlotDef) -> bool: return not grid.placement(s.id).is_empty()).size()


func parade_ready() -> bool:
	return wheels_on and part_count() >= MIN_PARTS


# --- Calendar ---

func is_parade_day() -> bool:
	return day >= parade_day


func days_left() -> int:
	return parade_day - day


## Shorter deadlines get more scrap each day, and rarer finds.
func scraps_per_day() -> int:
	return 26 + (MAX_DAYS - parade_day) * 4


## Bottles, cans and karton lying around each day.
func recyclables_per_day() -> int:
	return 70 + (MAX_DAYS - parade_day) * 6


func luck() -> float:
	return 1.0 + (MAX_DAYS - parade_day) * 0.15


## Returns true when curfew is reached and the player must sleep.
func advance(delta: float) -> bool:
	if is_parade_day():
		return false
	hour = minf(hour + delta / SECONDS_PER_HOUR, CURFEW_HOUR)
	return hour >= CURFEW_HOUR


func sleep(passed_out := false) -> void:
	day = mini(day + 1, parade_day)
	hour = LATE_WAKE_HOUR if passed_out else WAKE_HOUR


func skip_to_parade() -> bool:
	if not parade_ready():
		return false
	day = parade_day
	hour = WAKE_HOUR
	return true


## The next fiesta: keep the cart, money and upgrades.
func new_season() -> void:
	day = 1
	hour = WAKE_HOUR
	seasons += 1
