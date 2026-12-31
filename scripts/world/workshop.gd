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
## On a no-curfew day you can stay out until sunrise (7:00 the next morning).
const SUNRISE_HOUR := 31.0
const NO_CURFEW_PERCENT := 18
## Real seconds the barangay hall takes to process a permit.
const PERMIT_SECONDS := Vector2(120.0, 180.0)
## The filing fee for a karosa permit, in pesos (it changes day to day).
const PERMIT_FEE := Vector2i(100, 200)
## Chainring and sprocket sets, slowest first. top multiplies top speed,
## pull multiplies how hard you can accelerate (bigger gears are heavier
## to push off with). Bought at the tire shop, fitted in order.
const GEARS := [
	{"id": &"", "name": "Stock gears 28T x 20T", "front": 28, "rear": 20, "top": 1.0, "pull": 1.0},
	{"id": &"gear_36", "name": "Fixie gears 36T x 18T", "front": 36, "rear": 18, "top": 1.12, "pull": 0.93},
	{"id": &"gear_44", "name": "Fixie gears 44T x 17T", "front": 44, "rear": 17, "top": 1.25, "pull": 0.86},
	{"id": &"gear_48", "name": "Track gears 48T x 15T", "front": 48, "rear": 15, "top": 1.4, "pull": 0.78},
]
## Savings goals, bought at the savings board at home.
const GOALS := {
	"garage": {"name": "Bigger garage", "price": 1500,
		"blurb": "A roofed garage over your parking spot with a proper tool wall.\nSawing, painting and drilling go faster, bench repairs cost half,\nand tires keep their air overnight when the cart is parked inside."},
	"float": {"name": "Roofed float chassis", "price": 3000,
		"blurb": "A steel float frame with a built-in canopy roof.\nThe judges love it (more hype, sturdier in the parade),\nand passengers pay 10% more for the shade."},
}
## Most painted things the night market buys from you in one night.
const MARKET_LIMIT := 6
## The shelf at home: how many things it holds at each size, and what the
## next size costs.
const STORAGE_SLOTS := [6, 10, 15, 20]
const STORAGE_COST := [150, 300, 500]
## Tanod fines by how many times you've been caught this fiesta. The
## first time is a warning; after that it goes up to a cap.
const TANOD_FINES := [0, 50, 100, 150, 200, 250]
## Horns that run on electricity and need a karosa battery.
const ELECTRIC_HORNS: Array[StringName] = [&"electric_horn", &"jeep_horn"]
## Chance a flooded motor or solar panel breaks: bare, or with the seal kit.
const WATER_BREAK := 0.7
const SEALED_BREAK := 0.25
const ELECTRIC_REPAIR := 150
## Spots taken by the passenger sofa.
const SOFA_SLOTS: Array[StringName] = [&"deck_rear_left", &"deck_rear_right", &"panel_rear"]
## What Mang Berto pays per kilo for old things, by the first matching tag.
## All are below the scrap pile's price, so reselling never makes money.
const SELL_PER_KG := {"metal": 5.0, "electric": 5.0, "plastic": 4.0, "wood": 3.0, "rubber": 3.0, "cloth": 3.0}
const MIN_PARTS := 3
const START_MONEY := 50
## Pesos for 1st to 5th place, plus a bonus per judge point.
const PRIZES := [600, 400, 300, 180, 120]
const PRIZE_PER_POINT := 10
## The sako holds recyclables by weight, separate from the backpack.
const SACK_CAPACITY := 20.0
## Flashlight battery drains this much per real second while on.
const BATTERY_DRAIN := 0.55
## The chassis can be widened and lengthened twice (wheels off), and no
## more, so the cart still fits the streets.
const MAX_CHASSIS := 3
const CHASSIS_COST := [80, 150, 300]
## Widening is a separate job: new cross beams and a wider axle.
const MAX_WIDTH := 2
const WIDTH_COST := [150, 300]
## Brakes, weakest first, as the slowing (m/s2) they give. Level 0 is your
## knees pushing back on the fixed-gear pedals. Motorcycle brakes need
## motorcycle wheels or bigger; car brakes need car wheels.
const BRAKES := [
	{"id": &"", "name": "your knees (fixed gear)", "decel": 2.4, "wheels": 0},
	{"id": &"brake_vbrake", "name": "bicycle V-brakes", "decel": 4.2, "wheels": 0},
	{"id": &"brake_mech_disc", "name": "mechanical disc brakes", "decel": 5.0, "wheels": 0},
	{"id": &"brake_hydro_disc", "name": "hydraulic disc brakes", "decel": 5.8, "wheels": 0},
	{"id": &"brake_moto", "name": "motorcycle disc brakes", "decel": 6.8, "wheels": 2},
	{"id": &"brake_car", "name": "car disc brakes", "decel": 8.0, "wheels": 3},
]
## A bent axle costs this much extra to straighten at the saw bench.
const AXLE_COST := 120
## Headlight battery use and solar top-up, in % per second.
const HEADLIGHT_DRAIN := 0.25
const SOLAR_CHARGE := 0.4
## Glass parts on the cart that shatter in a wreck, and what they become.
const GLASS_PARTS := [&"chrome_mirror", &"cracked_mirror", &"jeep_mirrors", &"disco_ball", &"capiz_window"]
## Right tire pressure for each wheel set: bicycle, tricycle, motorcycle, car.
const RATED_PSI := [40, 35, 30, 32]
## Vulcanizing shop prices.
## Patching costs more for bigger tires: bicycle, tricycle, motorcycle, car.
const PATCH_COSTS := [30, 35, 45, 60]
const AIR_COST := 5
## Below this share of the right pressure a tire counts as flat.
const FLAT_AT := 0.35
## Order of the four tires.
const TIRE_NAMES := ["front left", "front right", "rear left", "rear right"]

var grid: SlotGrid
## Each item is { "scrap": ScrapDef, "state": SlotGrid.State, "tint": Color }.
var backpack: Array[Dictionary] = []
## Index of the item in your hand, or -1 for bare hands.
var selected := 0
var wheels_on := true
## 0 = bicycle, 1 = tricycle, 2 = motorcycle, 3 = car (see Catalog).
var wheel_level := 0
## Id of the fitted rims, or "" for the ones the wheels came with.
var rims: StringName = &""
## Id of the fitted horn, or "" for none (Space does nothing).
var horn: StringName = &""
## Times the chassis was extended (0 to MAX_CHASSIS).
var chassis_level := 0
## Air in each tire as a share of the right pressure (1.0 = exactly right).
var tires: Array[float] = [1.0, 1.0, 1.0, 1.0]
var punctured: Array[bool] = [false, false, false, false]
## Old wheels and rims that came off but didn't fit in the backpack.
var spill: Array[Dictionary] = []
## Mang Berto lends you a sack for his scrap pile. Unpaid scrap in it:
## { scrap, kg, daily }, where daily is the pile pickup's index.
var has_pile_sack := false
## Fitted steering wheel design, or "" for the plain one.
var steering: StringName = &""
## Fitted e-bike motor, or "".
var motor: StringName = &""
var motor_broken := false
var solar_broken := false
var sealed := false
## Karosa permit. permit_wait is seconds left, -1 if nothing was filed.
var permit_wait := -1.0
var licensed := false
var plate := ""
var driver_name := ""
## Stayed up all night: dizzy until you sleep.
var dizzy := false
## Gear set fitted (index into GEARS).
var gear := 0
## Savings goals bought, and the one you're saving for.
var garage := false
var float_chassis := false
var goal := "garage"
## Requests on today's barangay board that you've done (by index).
var requests_done: Array[int] = []
## Painted things sold at tonight's night market.
var market_sold := 0
## Gift codes already used in this save.
var redeemed: Array[String] = []
## Things kept on the shelf at home, and its size (index into STORAGE_SLOTS).
var storage: Array[Dictionary] = []
var storage_level := 0
## Times the tanod caught you after curfew this fiesta.
var tanod_strikes := 0
## A 12-volt battery on the karosa, for electric horns.
var cart_battery := false
## Parades won (1st place). Rival barangays build bigger floats after each.
var parade_wins := 0
## The first-day tour still has to play (new games only).
var tutorial_pending := false
## Set by RunState.new_game: the world wakes you up in bed.
var fresh_start := false
## Play the family story before waking up (new games).
var story_pending := false
var pile_sack: Array[Dictionary] = []
## The float body shell encloses the cart like a real festival float.
var covered := false
## Cart condition, 0 to 100. Potholes and crashes wear it down.
var condition := 100.0
## Chassis width steps (chassis_level is the length).
var width_level := 0
## Index into BRAKES.
var brake := 0
var windshield := false
var headlight := false
var taillight := false
## What you wear (Wardrobe outfit) and the clothes you own.
var outfit: Dictionary = Wardrobe.STARTER.duplicate()
var wardrobe: Array[String] = []
## The map this game is played on (see Maps).
var map_id := "karosa"
## Karosa Battery charge (%) for the headlight.
var cart_charge := 100.0
var bent_axle := false
## Your karosa's and team's names, registered once at the barangay hall.
var karosa_name := ""
var team_name := ""
## Parts that came off in the Soapbox Derby, waiting at the home shelter.
var wreck: Array[Dictionary] = []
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
	return backpack[selected] if selected >= 0 and selected < backpack.size() else {}


func bare_hands() -> bool:
	return held().is_empty()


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


## Index -1 puts the item away (bare hands); it stays in the backpack.
func select(index: int) -> void:
	if index == -1 or (index >= 0 and index < backpack.size()):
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
static func recyclable_value(scrap: ScrapDef, kg: float, quality: float) -> float:
	return kg * scrap.sell_value * quality


## Puts a recyclable in the sako. Returns false if it would be too heavy.
func add_to_sack(scrap: ScrapDef, kg: float, quality := 1.0) -> bool:
	if sack_weight() + kg > SACK_CAPACITY:
		return false
	sack.append({"scrap": scrap, "kg": kg, "condition": quality})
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
	if selected >= 0:
		selected = maxi(mini(selected, backpack.size() - 1), 0)
	money += earned
	return earned


## Everything you carry is taken.
func lose_items() -> void:
	backpack.clear()
	sack.clear()
	selected = 0


## What one carried thing is worth, for working out the most valuable.
static func item_value(item: Dictionary) -> int:
	var scrap: ScrapDef = item.scrap
	if Catalog.is_recyclable(scrap):
		return roundi(recyclable_value(scrap, scrap.weight_range.x, 1.0))
	return maxi(scrap.price, resale_value(scrap))


## Takes only the most valuable thing you carry (one backpack item, or the
## whole sako if that's worth more). Returns its name, or "" if you had nothing.
func lose_most_valuable() -> String:
	var best := -1
	var best_value := -1
	for i in backpack.size():
		var value := item_value(backpack[i])
		if value > best_value:
			best_value = value
			best = i
	var sack_value := 0
	for item in sack:
		sack_value += roundi(recyclable_value(item.scrap, item.kg, item.condition))
	if not sack.is_empty() and sack_value > best_value:
		sack.clear()
		return "your sako of recyclables"
	if best < 0:
		return ""
	var gone: String = backpack[best].scrap.display_name
	backpack.remove_at(best)
	selected = clampi(selected, -1, backpack.size() - 1)
	if selected < 0 and not backpack.is_empty():
		selected = 0
	return gone


## Passing out on the street: some nights everything is stolen, other
## nights only the most valuable thing. `roll` < 0.5 means everything.
## Returns { all, what } where what names the lost thing (or "").
func street_theft(roll: float) -> Dictionary:
	if backpack.is_empty() and sack.is_empty():
		return {"all": false, "what": ""}
	if roll < 0.5:
		lose_items()
		return {"all": true, "what": "everything you were carrying"}
	return {"all": false, "what": lose_most_valuable()}


## Caught by the tanod after curfew. The first time is a warning; then a
## growing fine (up to PHP 250). If you can't pay it all, they keep your
## most valuable thing instead of the rest. Returns { strike, fine, paid, kept }.
func tanod_penalty() -> Dictionary:
	tanod_strikes += 1
	var fine: int = TANOD_FINES[mini(tanod_strikes - 1, TANOD_FINES.size() - 1)]
	var paid := mini(fine, money)
	money -= paid
	var kept := ""
	if paid < fine:
		kept = lose_most_valuable()
	return {"strike": tanod_strikes, "fine": fine, "paid": paid, "kept": kept}


func next_tanod_fine() -> int:
	return TANOD_FINES[mini(tanod_strikes, TANOD_FINES.size() - 1)]


# --- Shelf at home ---

func storage_slots() -> int:
	return STORAGE_SLOTS[clampi(storage_level, 0, STORAGE_SLOTS.size() - 1)]


func storage_full() -> bool:
	return storage.size() >= storage_slots()


## Puts backpack item `i` on the shelf.
func store(i: int) -> bool:
	if i < 0 or i >= backpack.size() or storage_full() or is_recyclable(backpack[i]):
		return false
	storage.append(backpack[i])
	backpack.remove_at(i)
	selected = clampi(selected, -1, backpack.size() - 1)
	if selected < 0 and not backpack.is_empty():
		selected = 0
	return true


## Takes shelf item `i` back into the backpack.
func take(i: int) -> bool:
	if i < 0 or i >= storage.size() or is_full():
		return false
	backpack.append(storage[i])
	storage.remove_at(i)
	selected = backpack.size() - 1
	return true


## What the next shelf size costs, or -1 at the biggest.
func storage_upgrade_cost() -> int:
	return STORAGE_COST[storage_level] if storage_level < STORAGE_COST.size() else -1


func upgrade_storage() -> bool:
	var cost := storage_upgrade_cost()
	if cost < 0 or money < cost:
		return false
	money -= cost
	storage_level += 1
	return true


# --- Horn ---

## Why the horn won't sound, or "" if it will.
func horn_problem() -> String:
	if horn == &"":
		return "No horn on this cart. Buy a torotot or an electric horn at Fiesta Supply, or look for an old jeepney horn at the junk shop."
	if horn in ELECTRIC_HORNS and not cart_battery:
		return "Your %s needs power. Fit a Karosa Battery from Fiesta Supply, or use a torotot (no battery needed)." % Catalog.find(horn).display_name
	return ""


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
	if "clothes" in scrap.tags:
		if String(scrap.id) in wardrobe:
			return "You already have that. Change clothes by talking to Aling Mercy."
		return "Not enough money (PHP %d, you have PHP %d)." % [scrap.price, money] if money < scrap.price else ""
	if scrap == Catalog.SHELL_UPGRADE and (covered or backpack.any(func(item: Dictionary) -> bool: return item.scrap == scrap)):
		return "You already have a body shell."
	if (scrap.id == horn or scrap.id == rims) and scrap.id != &"":
		return "That's already on your cart."
	if "cart_battery" in scrap.tags and cart_battery:
		return "Your karosa already has a battery."
	if Catalog.wheel_level_of(scrap) == wheel_level:
		return "Your cart already runs on %s wheels." % Catalog.WHEEL_NAMES[wheel_level]
	var gear_problem := _gear_problem(scrap)
	if gear_problem != "":
		return gear_problem
	if "brake" in scrap.tags and _brake_problem(scrap) != "":
		return _brake_problem(scrap)
	if "glass" in scrap.tags and glass_fitted(scrap.id):
		return "That's already on your cart."
	if is_full() and scrap != Catalog.BATTERY:
		return "Backpack full! Make room first."
	if money < scrap.price:
		return "Not enough money (PHP %d, you have PHP %d)." % [scrap.price, money]
	return ""


func buy(scrap: ScrapDef) -> bool:
	if buy_problem(scrap) != "":
		return false
	money -= scrap.price
	if "clothes" in scrap.tags:
		# Clothes go on straight away and stay in your wardrobe.
		if not String(scrap.id) in wardrobe:
			wardrobe.append(String(scrap.id))
		wear(String(scrap.id))
	elif scrap == Catalog.BATTERY:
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
	return condition < 99.5 or bent_axle


## Pesos for a full repair: P1 for every 2% of damage, nails and all, and
## more to straighten a bent axle.
func repair_cost() -> int:
	return ceili((100.0 - condition) / (4.0 if garage else 2.0)) + (AXLE_COST if bent_axle else 0)


## Repairs as much as you can pay for. Returns pesos spent.
func repair() -> int:
	var cost := repair_cost()
	if money >= cost:
		money -= cost
		condition = 100.0
		bent_axle = false
		return cost
	var spent := money
	condition = minf(100.0, condition + spent * (4.0 if garage else 2.0))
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
	if "shards" in item.scrap.tags:
		return "Shattered glass won't go back on. Sell it to Mang Berto and buy new glass."
	if licensed and slot.id in SOFA_SLOTS:
		return "The passenger sofa is here."
	if not grid.placement(slot.id).is_empty():
		return "Taken. Hold %s to unscrew it." % Keys.hint("unscrew")
	if item.scrap.mass > slot.max_mass:
		return "Too heavy here (%.0f kg, max %.0f kg)." % [item.scrap.mass, slot.max_mass]
	if not grid.can_place(slot.id, item.scrap):
		if slot.socket == SlotDef.Socket.MIRROR:
			return "Only a side mirror goes here."
		if slot.socket == SlotDef.Socket.PLANTER:
			return "Only flowers go in the flower boxes."
		if slot.socket == SlotDef.Socket.PANEL:
			return "Walls and roofs need a flat piece: plywood, yero, sawali, cardboard, a door or tarpaulin."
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
	if "solar" in placed.scrap.tags:
		solar_broken = false
	grid.remove(slot_id)
	selected = backpack.size() - 1
	return true


## Why the held upgrade can't be fitted, or "" if it can.
func upgrade_problem(item: Dictionary) -> String:
	if not is_upgrade(item):
		return ""
	var scrap: ScrapDef = item.scrap
	if scrap == Catalog.SHELL_UPGRADE:
		return "The body shell is already on." if covered else ""
	if "horn" in scrap.tags:
		return "That horn is already fitted." if horn == scrap.id else ""
	if "cart_battery" in scrap.tags:
		return "Your karosa already has a battery." if cart_battery else ""
	var wheel := Catalog.wheel_level_of(scrap)
	if wheel >= 0:
		return "Your cart already runs on %s wheels." % Catalog.WHEEL_NAMES[wheel] if wheel == wheel_level else ""
	if "steering" in scrap.tags:
		return "That steering wheel is already fitted." if steering == scrap.id else ""
	if "gear" in scrap.tags:
		return _gear_problem(scrap)
	if "brake" in scrap.tags:
		return _brake_problem(scrap)
	if "glass" in scrap.tags:
		if glass_fitted(scrap.id):
			return "Your karosa already has a %s." % scrap.display_name
		return ""
	if "motor" in scrap.tags:
		if motor == scrap.id and not motor_broken:
			return "That motor is already fitted."
		return "Mount a solar panel first. The motor runs on it." if solar_slot() == &"" else ""
	if "seal" in scrap.tags:
		if sealed:
			return "Already sealed."
		return "Nothing electric to seal yet." if motor == &"" and solar_slot() == &"" else ""
	var rim := Catalog.rim_level_of(scrap)
	if rim >= 0:
		if rim != wheel_level:
			return "These rims only fit %s wheels. Fit %s wheels first." % [Catalog.WHEEL_NAMES[rim], Catalog.WHEEL_NAMES[rim]]
		if not wheels_on:
			return "Put the wheels back on first."
		return "Those rims are already fitted." if rims == scrap.id else ""
	return ""


## Fits the held upgrade: wheels, rims, a horn or the body shell. Parts it
## replaces go back in the backpack (or into `spill` if there's no room).
func fit_upgrade() -> bool:
	var item := held()
	if not is_upgrade(item) or upgrade_problem(item) != "":
		return false
	var scrap: ScrapDef = item.scrap
	drop_held()
	if scrap == Catalog.SHELL_UPGRADE:
		covered = true
	elif "steering" in scrap.tags:
		_give_back(steering)
		steering = scrap.id
	elif "gear" in scrap.tags:
		_give_back(GEARS[gear].id)
		gear = Catalog.gear_level_of(scrap)
	elif "motor" in scrap.tags:
		if not motor_broken:
			_give_back(motor)
		motor = scrap.id
		motor_broken = false
	elif "seal" in scrap.tags:
		sealed = true
	elif "brake" in scrap.tags:
		_give_back(BRAKES[brake].id)
		brake = brake_level_of(scrap.id)
	elif "glass" in scrap.tags:
		set(String(scrap.id), true)
	elif "horn" in scrap.tags:
		_give_back(horn)
		horn = scrap.id
	elif "cart_battery" in scrap.tags:
		cart_battery = true
	elif Catalog.wheel_level_of(scrap) >= 0:
		_give_back(rims)
		rims = &""
		_give_back(_wheel_id(wheel_level))
		wheel_level = Catalog.wheel_level_of(scrap)
		wheels_on = true
		# Brakes made for bigger wheels come off smaller ones.
		if BRAKES[brake].wheels > wheel_level:
			_give_back(BRAKES[brake].id)
			brake = 0
		# New tires come at the right pressure.
		tires = [1.0, 1.0, 1.0, 1.0]
		punctured = [false, false, false, false]
	else:
		_give_back(rims)
		rims = scrap.id
	return true


static func _wheel_id(level: int) -> StringName:
	for id: StringName in Catalog.WHEEL_LEVELS:
		if Catalog.WHEEL_LEVELS[id] == level:
			return id
	return &""


func _give_back(id: StringName) -> void:
	var scrap := Catalog.find(id) if id != &"" else null
	if scrap == null:
		return
	if is_full():
		spill.append({"scrap": scrap, "state": SlotGrid.State.TRIMMED, "tint": Color.WHITE})
	else:
		backpack.append({"scrap": scrap, "state": SlotGrid.State.TRIMMED, "tint": Color.WHITE})


# --- Junk shop scrap pile ---

func pile_weight() -> float:
	var total := 0.0
	for item in pile_sack:
		total += item.kg
	return total


func pile_cost() -> int:
	return ceili(pile_weight() * Catalog.PILE_PRICE_PER_KG)


## Why this piece can't go in the sack, or "".
func pile_problem(kg: float) -> String:
	if not has_pile_sack:
		return "Ask Mang Berto for a sack first (talk to him at his booth)."
	if pile_weight() + kg > Catalog.PILE_SACK_KG:
		return "The sack is full (%.1f/%.0f kg). Pay Mang Berto for what's in it first." % [pile_weight(), Catalog.PILE_SACK_KG]
	return ""


func add_to_pile_sack(scrap: ScrapDef, kg: float, daily: int) -> bool:
	if pile_problem(kg) != "":
		return false
	pile_sack.append({"scrap": scrap, "kg": kg, "daily": daily})
	return true


## Pays for the sack. Returns the scrap bought, or [] if you can't pay.
func pay_pile_sack() -> Array[Dictionary]:
	var bought: Array[Dictionary] = []
	var cost := pile_cost()
	if pile_sack.is_empty() or money < cost:
		return bought
	money -= cost
	bought.assign(pile_sack)
	pile_sack.clear()
	return bought


# --- Chassis size ---

## Why the chassis can't be extended right now, or "" if it can.
func extend_problem() -> String:
	if chassis_level >= MAX_CHASSIS:
		return "The chassis is as long as it goes. Any longer and it won't take the corners."
	if wheels_on:
		return "Take the wheels off (hold %s) to lengthen the chassis." % Keys.key_name("wheels")
	if money < chassis_cost():
		return "Lengthening the chassis costs PHP %d for wood and bolts. You have PHP %d." % [chassis_cost(), money]
	return ""


func chassis_cost() -> int:
	return CHASSIS_COST[mini(chassis_level, MAX_CHASSIS - 1)]


## Makes the chassis longer.
func extend_chassis() -> bool:
	if extend_problem() != "":
		return false
	money -= chassis_cost()
	chassis_level += 1
	return true


func widen_problem() -> String:
	if width_level >= MAX_WIDTH:
		return "The chassis is as wide as it goes. Any wider and it won't fit the streets."
	if wheels_on:
		return "Take the wheels off (hold %s) to widen the chassis." % Keys.key_name("wheels")
	if money < widen_cost():
		return "Widening the chassis costs PHP %d for beams and a wider axle. You have PHP %d." % [widen_cost(), money]
	return ""


func widen_cost() -> int:
	return WIDTH_COST[mini(width_level, MAX_WIDTH - 1)]


func widen_chassis() -> bool:
	if widen_problem() != "":
		return false
	money -= widen_cost()
	width_level += 1
	return true


## Length and width in one number for the models: length + 10 x width.
func size_code() -> int:
	return chassis_level + 10 * width_level


# --- Brakes, glass and the battery ---

static func brake_level_of(id: StringName) -> int:
	for i in BRAKES.size():
		if BRAKES[i].id == id and id != &"":
			return i
	return -1


func _brake_problem(scrap: ScrapDef) -> String:
	var level := brake_level_of(scrap.id)
	if level == brake:
		return "Those brakes are already fitted."
	var need: int = BRAKES[level].wheels
	if wheel_level < need:
		return "%s only fit %s wheels or bigger." % [scrap.display_name, Catalog.WHEEL_NAMES[need]]
	return ""


## How hard the brakes slow the cart (m/s2).
func brake_decel() -> float:
	return BRAKES[brake].decel


func brake_name() -> String:
	return BRAKES[brake].name


func glass_fitted(id: StringName) -> bool:
	return id in [&"windshield", &"headlight", &"taillight"] and bool(get(String(id)))


## True when the headlight can shine: fitted, a battery, and some charge.
func headlight_ready() -> bool:
	return headlight and cart_battery and cart_charge > 0.0


## Drains the battery while the headlight is on; the solar panel tops it up
## in daylight. Returns false when the light goes out.
func use_headlight(delta: float, on: bool, daylight: float) -> bool:
	if solar_slot() != &"" and not solar_broken:
		cart_charge = minf(cart_charge + SOLAR_CHARGE * daylight * delta, 100.0)
	if on and headlight_ready():
		cart_charge = maxf(cart_charge - HEADLIGHT_DRAIN * delta, 0.0)
	return headlight_ready()


## Hard landings and crashes in the derby shake loose decorations. They go
## to the home shelter (`wreck`) to be picked up and drilled back on.
## Returns the names of what fell off.
func shake_loose(count: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var names: PackedStringArray = []
	var loose := grid.chassis.slots.filter(func(s: SlotDef) -> bool: return s.socket != SlotDef.Socket.PANEL and not grid.placement(s.id).is_empty())
	for k in mini(count, loose.size()):
		var slot: SlotDef = loose.pop_at(rng.randi_range(0, loose.size() - 1))
		var placed := grid.placement(slot.id)
		names.append(placed.scrap.display_name)
		wreck.append(_broken_if_glass(placed))
		grid.remove(slot.id)
	return names


## The karosa broke into pieces: every part goes to the shelter, glass
## shatters, the wheels come off and the axle is bent.
func wreck_karosa() -> void:
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if not placed.is_empty():
			wreck.append(_broken_if_glass(placed))
			grid.remove(slot.id)
	var shards := Catalog.find(&"shattered_glass")
	for id: StringName in [&"windshield", &"headlight", &"taillight"]:
		if glass_fitted(id):
			set(String(id), false)
			wreck.append({"scrap": shards, "state": SlotGrid.State.RAW, "tint": Color.WHITE})
	wheels_on = false
	bent_axle = true
	condition = minf(condition, 15.0)
	for i in 4:
		if randf() < 0.5:
			puncture(i)


func _broken_if_glass(placed: Dictionary) -> Dictionary:
	var item := {"scrap": placed.scrap, "state": placed.get("state", 0), "tint": placed.get("tint", Color.WHITE)}
	if placed.scrap.id in GLASS_PARTS or "mirror" in placed.scrap.tags:
		item = {"scrap": Catalog.find(&"broken_mirror"), "state": SlotGrid.State.RAW, "tint": Color.WHITE}
	return item


## Puts on a piece of clothing you own (or the free "no hat").
func wear(id: String) -> bool:
	if not Wardrobe.ITEMS.has(id) or not (id in wardrobe or id in Wardrobe.STARTER.values() or Wardrobe.ITEMS[id].price == 0):
		return false
	outfit[Wardrobe.ITEMS[id].slot] = id
	return true


## Everything you can put on: what you bought, what you started with, no hat.
func clothes_owned() -> Array[String]:
	var out: Array[String] = []
	for id: String in Wardrobe.ITEMS:
		if id in wardrobe or id in Wardrobe.STARTER.values() or Wardrobe.ITEMS[id].price == 0:
			out.append(id)
	return out


## Registers the karosa's and team's names. They're permanent.
func register_names(karosa: String, team: String) -> bool:
	karosa = karosa.strip_edges().substr(0, 24)
	team = team.strip_edges().substr(0, 24)
	if karosa_name != "" or karosa == "" or team == "":
		return false
	karosa_name = karosa
	team_name = team
	return true


# --- Tires ---

func rated_psi() -> int:
	return RATED_PSI[wheel_level]


func tire_psi(i: int) -> int:
	return roundi(tires[i] * rated_psi())


func is_flat(i: int) -> bool:
	return tires[i] < FLAT_AT


func punctures() -> int:
	return punctured.count(true)


## Tires that are low but not punctured.
func low_tires() -> int:
	var n := 0
	for i in 4:
		if not punctured[i] and tires[i] < 0.97:
			n += 1
	return n


func patch_price() -> int:
	return PATCH_COSTS[wheel_level]


func patch_cost() -> int:
	return punctures() * patch_price()


func air_cost() -> int:
	return low_tires() * AIR_COST


## Patches every puncture and fills those tires. Returns pesos spent, or -1
## if you can't pay.
func patch_tires() -> int:
	var cost := patch_cost()
	if cost <= 0 or money < cost:
		return -1
	money -= cost
	for i in 4:
		if punctured[i]:
			punctured[i] = false
			tires[i] = 1.0
	return cost


## Pumps every low tire to exactly the right pressure, never more: too much
## air and a tire can burst. Returns pesos spent, or -1 if you can't pay.
func inflate_tires() -> int:
	var cost := air_cost()
	if cost <= 0 or money < cost:
		return -1
	money -= cost
	for i in 4:
		if not punctured[i]:
			tires[i] = 1.0
	return cost


func puncture(i: int) -> bool:
	if punctured[i]:
		return false
	punctured[i] = true
	return true


## Air escapes from punctured tires. Returns true if a tire just went flat.
func leak(delta: float) -> bool:
	var went_flat := false
	for i in 4:
		if punctured[i] and tires[i] > 0.0:
			var was_flat := is_flat(i)
			tires[i] = maxf(tires[i] - 0.06 * delta, 0.0)
			went_flat = went_flat or (is_flat(i) and not was_flat)
	return went_flat


## How well the tires roll: 1.0 when all are at the right pressure.
func tire_factor() -> float:
	var total := 0.0
	for p in tires:
		total += lerpf(0.45, 1.0, clampf(p, 0.0, 1.0))
	return total / 4.0


## Positive when the left side is softer, so the cart drifts left.
func tire_pull() -> float:
	return ((tires[1] + tires[3]) - (tires[0] + tires[2])) / 2.0


## Everything the cart model needs besides the grid.
func cart_look() -> Dictionary:
	return {"size": size_code(), "rims": rims, "tires": tires.duplicate(), "horn": horn != &"",
		"steering": steering, "motor": motor, "sofa": licensed, "plate": plate, "float": float_chassis, "gear": gear,
		"battery": cart_battery, "horn_id": horn, "brake": brake, "windshield": windshield, "headlight": headlight,
		"taillight": taillight, "name": karosa_name, "outfit": outfit}


# --- Gears ---

## Why a gear set can't be bought or fitted, or "" if it can. Gears go on
## one step at a time.
func _gear_problem(scrap: ScrapDef) -> String:
	var level := Catalog.gear_level_of(scrap)
	if level < 0:
		return ""
	if level <= gear:
		return "You already have %s." % ("these gears" if level == gear else "faster gears")
	if level > gear + 1:
		return "Fit the %s first, one step at a time." % GEARS[gear + 1].name
	return ""


func gear_name() -> String:
	return GEARS[gear].name


## How much faster the cart's top speed is with these gears.
func gear_top() -> float:
	return GEARS[gear].top


## How hard you can push off: bigger gears accelerate more slowly.
func gear_pull() -> float:
	return GEARS[gear].pull


## Pedal crank turns for every turn of the rear wheels.
func crank_ratio() -> float:
	return float(GEARS[gear].rear) / float(GEARS[gear].front)


# --- Savings goals ---

func goal_price(id: String) -> int:
	return int(GOALS[id].price) if GOALS.has(id) else 0


func owns_goal(id: String) -> bool:
	return garage if id == "garage" else float_chassis if id == "float" else false


## Why a goal can't be bought, or "".
func goal_problem(id: String) -> String:
	if not GOALS.has(id):
		return "Unknown goal."
	if owns_goal(id):
		return "You already have it."
	if money < goal_price(id):
		return "You need PHP %d more." % (goal_price(id) - money)
	return ""


func buy_goal(id: String) -> bool:
	if goal_problem(id) != "":
		return false
	money -= goal_price(id)
	if id == "garage":
		garage = true
	else:
		float_chassis = true
	# Start saving for the other one.
	for other: String in GOALS:
		if not owns_goal(other):
			goal = other
	return true


## The goal you're saving for, or "" once both are bought.
func current_goal() -> String:
	if GOALS.has(goal) and not owns_goal(goal):
		return goal
	for id: String in GOALS:
		if not owns_goal(id):
			return id
	return ""


# --- Permit and passengers ---

## Today's filing fee for the karosa permit (PHP 100 to 200).
func permit_fee() -> int:
	var steps := floori((PERMIT_FEE.y - PERMIT_FEE.x) / 10.0)
	return PERMIT_FEE.x + (absi(hash([day, seasons, "permit"])) % (steps + 1)) * 10


## Why you can't file for a permit right now, or "".
func permit_problem() -> String:
	if licensed:
		return "You already have a permit."
	if permit_wait >= 0.0:
		return "Your request is already being processed."
	if money < permit_fee():
		return "The filing fee is PHP %d. You have PHP %d." % [permit_fee(), money]
	return ""


## Pays the filing fee and starts processing. Returns false if you can't.
func file_permit(seconds: float) -> bool:
	if permit_problem() != "":
		return false
	money -= permit_fee()
	permit_wait = seconds
	return true


func permit_ready() -> bool:
	return not licensed and permit_wait == 0.0


func tick_permit(delta: float) -> bool:
	if permit_wait <= 0.0:
		return false
	permit_wait = maxf(permit_wait - delta, 0.0)
	return permit_wait == 0.0


## Signs the permit: new plate, and the rice-sack sofa goes on the back.
func claim_permit(signature: String) -> bool:
	if not permit_ready() or signature.strip_edges() == "":
		return false
	driver_name = signature.strip_edges().left(24)
	licensed = true
	permit_wait = -1.0
	plate = "BK-%04d" % (absi(hash([driver_name, seasons, day])) % 10000)
	for slot_id in SOFA_SLOTS:
		var placed := grid.placement(slot_id)
		if placed.is_empty():
			continue
		if is_full():
			spill.append(placed.duplicate())
		else:
			backpack.append(placed.duplicate())
		grid.remove(slot_id)
	return true


# --- Electric drive ---

func solar_slot() -> StringName:
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if not placed.is_empty() and "solar" in placed.scrap.tags:
			return slot.id
	return &""


## The motor only runs with a working solar panel on the cart.
func motor_power() -> bool:
	return motor != &"" and not motor_broken and solar_slot() != &"" and not solar_broken


## Flood water reached the electrics. Returns the names of what broke.
## `roll` overrides the dice for tests (0 breaks, 1 survives).
func soak_electrics(roll := -1.0) -> PackedStringArray:
	var broke := PackedStringArray()
	var chance := SEALED_BREAK if sealed else WATER_BREAK
	if motor != &"" and not motor_broken and not "waterproof" in Catalog.find(motor).tags:
		if (randf() if roll < 0.0 else roll) < chance:
			motor_broken = true
			broke.append("e-bike motor")
	var slot := solar_slot()
	if slot != &"" and not solar_broken and not "waterproof" in grid.placement(slot).scrap.tags:
		if (randf() if roll < 0.0 else roll) < chance:
			solar_broken = true
			broke.append("solar panel")
	return broke


func electric_repair_cost() -> int:
	return (int(motor_broken) + int(solar_broken)) * ELECTRIC_REPAIR


func repair_electrics() -> bool:
	var cost := electric_repair_cost()
	if cost <= 0 or money < cost:
		return false
	money -= cost
	motor_broken = false
	solar_broken = false
	return true


# --- Selling to Mang Berto ---

static func resale_value(scrap: ScrapDef) -> int:
	if "upgrade" in scrap.tags:
		return maxi(floori(scrap.price * 0.4), 40)
	if scrap.shop != &"":
		return floori(scrap.price * 0.4)
	var rate := 2.0
	for tag: String in SELL_PER_KG:
		if tag in scrap.tags:
			rate = SELL_PER_KG[tag]
			break
	return maxi(floori(scrap.mass * rate), 1)


## Sells the chosen backpack items (by index) and, if asked, the recyclables.
## Returns pesos earned.
func sell_items(indices: Array, recyclables: bool) -> int:
	var earned := 0
	var sorted := indices.duplicate()
	sorted.sort()
	sorted.reverse()
	for i: int in sorted:
		if i >= 0 and i < backpack.size() and not is_recyclable(backpack[i]):
			earned += resale_value(backpack[i].scrap)
			backpack.remove_at(i)
	money += earned
	if recyclables:
		earned += sell_recyclables()
	if selected >= 0:
		selected = maxi(mini(selected, backpack.size() - 1), 0)
	return earned


# --- No-curfew nights ---

static func no_curfew_day(on_day: int, season: int, deadline: int) -> bool:
	return on_day > 1 and absi(hash([on_day, season, deadline, 404])) % 100 < NO_CURFEW_PERCENT


func no_curfew() -> bool:
	return no_curfew_day(day, seasons, parade_day)


func bedtime() -> float:
	return SUNRISE_HOUR if no_curfew() else CURFEW_HOUR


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
	var limit := bedtime()
	hour = minf(hour + delta / SECONDS_PER_HOUR, limit)
	return hour >= limit


## `sheltered`: the cart spent the night in the garage.
func sleep(passed_out := false, sheltered := false) -> void:
	day = mini(day + 1, parade_day)
	hour = LATE_WAKE_HOUR if passed_out else WAKE_HOUR
	# The karosa battery charges at home overnight.
	if not passed_out:
		cart_charge = 100.0
	dizzy = false
	requests_done.clear()
	market_sold = 0
	# Tires lose a little air overnight, like real ones (not in the garage).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, seasons, 31])
	for i in 4:
		var loss := rng.randf_range(0.03, 0.08)
		if not (sheltered and garage and not punctured[i]):
			tires[i] = maxf(tires[i] - loss, 0.0)


## Sunrise after a night without sleep: a new day, but you're dizzy.
func all_nighter() -> void:
	sleep()
	dizzy = true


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
	requests_done.clear()
	market_sold = 0
	tanod_strikes = 0


# --- Saving ---

static func _item_to_dict(item: Dictionary) -> Dictionary:
	return {"id": String(item.scrap.id), "state": int(item.get("state", 0)), "tint": item.get("tint", Color.WHITE).to_html()}


static func _item_from_dict(d: Dictionary) -> Dictionary:
	var scrap := Catalog.find(StringName(d.get("id", "")))
	if scrap == null:
		return {}
	return {"scrap": scrap, "state": clampi(int(d.get("state", 0)), 0, 2), "tint": Color.html(d.get("tint", "ffffffff"))}


func to_dict() -> Dictionary:
	var placed := {}
	for slot in grid.chassis.slots:
		var p := grid.placement(slot.id)
		if not p.is_empty():
			placed[String(slot.id)] = _item_to_dict(p)
	return {
		"money": money, "parade_day": parade_day, "day": day, "hour": hour, "seasons": seasons, "best_place": best_place,
		"wheels_on": wheels_on, "wheel_level": wheel_level, "rims": String(rims), "horn": String(horn), "covered": covered,
		"chassis_level": chassis_level, "condition": condition, "tires": Array(tires), "punctured": Array(punctured),
		"flashlight_charge": flashlight_charge, "batteries": batteries, "selected": selected, "has_pile_sack": has_pile_sack,
		"steering": String(steering), "motor": String(motor), "motor_broken": motor_broken, "solar_broken": solar_broken, "sealed": sealed,
		"permit_wait": permit_wait, "licensed": licensed, "plate": plate, "driver_name": driver_name, "dizzy": dizzy,
		"gear": gear, "garage": garage, "float_chassis": float_chassis, "goal": goal, "requests_done": Array(requests_done),
		"market_sold": market_sold, "redeemed": Array(redeemed), "tutorial_pending": tutorial_pending,
		"storage": storage.map(_item_to_dict), "storage_level": storage_level, "tanod_strikes": tanod_strikes,
		"cart_battery": cart_battery, "parade_wins": parade_wins,
		"width_level": width_level, "brake": brake, "windshield": windshield, "headlight": headlight, "taillight": taillight,
		"cart_charge": cart_charge, "bent_axle": bent_axle, "karosa_name": karosa_name, "team_name": team_name,
		"wreck": wreck.map(_item_to_dict),
		"outfit": outfit, "wardrobe": Array(wardrobe), "map_id": map_id,
		"backpack": backpack.map(_item_to_dict), "placed": placed,
		"sack": sack.map(func(item: Dictionary) -> Dictionary: return {"id": String(item.scrap.id), "kg": item.kg, "condition": item.condition}),
	}


static func from_dict(d: Dictionary, chassis: ChassisDef) -> Workshop:
	var shop := Workshop.new(SlotGrid.new(chassis), int(d.get("parade_day", DEFAULT_DAYS)))
	shop.money = int(d.get("money", START_MONEY))
	shop.day = clampi(int(d.get("day", 1)), 1, shop.parade_day)
	shop.seasons = int(d.get("seasons", 0))
	shop.hour = clampf(float(d.get("hour", WAKE_HOUR)), WAKE_HOUR, shop.bedtime() - 0.05)
	shop.best_place = int(d.get("best_place", 0))
	shop.wheels_on = bool(d.get("wheels_on", true))
	shop.wheel_level = clampi(int(d.get("wheel_level", 0)), 0, 3)
	shop.rims = StringName(d.get("rims", ""))
	shop.horn = StringName(d.get("horn", ""))
	shop.covered = bool(d.get("covered", false))
	shop.chassis_level = clampi(int(d.get("chassis_level", 0)), 0, MAX_CHASSIS)
	shop.condition = clampf(float(d.get("condition", 100.0)), 0.0, 100.0)
	var saved_tires: Array = d.get("tires", [])
	var saved_holes: Array = d.get("punctured", [])
	for i in 4:
		if i < saved_tires.size():
			shop.tires[i] = clampf(float(saved_tires[i]), 0.0, 1.0)
		if i < saved_holes.size():
			shop.punctured[i] = bool(saved_holes[i])
	shop.flashlight_charge = clampf(float(d.get("flashlight_charge", 100.0)), 0.0, 100.0)
	shop.batteries = maxi(int(d.get("batteries", 1)), 0)
	shop.has_pile_sack = bool(d.get("has_pile_sack", false))
	shop.steering = StringName(d.get("steering", ""))
	shop.motor = StringName(d.get("motor", ""))
	if shop.motor != &"" and Catalog.find(shop.motor) == null:
		shop.motor = &""
	shop.motor_broken = bool(d.get("motor_broken", false))
	shop.solar_broken = bool(d.get("solar_broken", false))
	shop.sealed = bool(d.get("sealed", false))
	shop.permit_wait = float(d.get("permit_wait", -1.0))
	shop.licensed = bool(d.get("licensed", false))
	shop.plate = str(d.get("plate", ""))
	shop.driver_name = str(d.get("driver_name", ""))
	shop.dizzy = bool(d.get("dizzy", false))
	shop.gear = clampi(int(d.get("gear", 0)), 0, GEARS.size() - 1)
	shop.garage = bool(d.get("garage", false))
	shop.float_chassis = bool(d.get("float_chassis", false))
	shop.goal = str(d.get("goal", "garage"))
	for index in d.get("requests_done", []):
		shop.requests_done.append(int(index))
	shop.market_sold = maxi(int(d.get("market_sold", 0)), 0)
	for code in d.get("redeemed", []):
		shop.redeemed.append(str(code))
	shop.tutorial_pending = bool(d.get("tutorial_pending", false))
	shop.storage_level = clampi(int(d.get("storage_level", 0)), 0, STORAGE_SLOTS.size() - 1)
	for entry: Dictionary in d.get("storage", []):
		var stored := _item_from_dict(entry)
		if not stored.is_empty() and not shop.storage_full():
			shop.storage.append(stored)
	shop.tanod_strikes = maxi(int(d.get("tanod_strikes", 0)), 0)
	shop.cart_battery = bool(d.get("cart_battery", false))
	shop.parade_wins = maxi(int(d.get("parade_wins", 0)), 0)
	# Older saves widened and lengthened together.
	shop.width_level = clampi(int(d.get("width_level", mini(shop.chassis_level, MAX_WIDTH))), 0, MAX_WIDTH)
	shop.brake = clampi(int(d.get("brake", 0)), 0, BRAKES.size() - 1)
	for id: String in ["windshield", "headlight", "taillight", "bent_axle"]:
		shop.set(id, bool(d.get(id, false)))
	shop.cart_charge = clampf(float(d.get("cart_charge", 100.0)), 0.0, 100.0)
	shop.karosa_name = str(d.get("karosa_name", ""))
	var worn: Variant = d.get("outfit", {})
	if worn is Dictionary and not worn.is_empty():
		shop.outfit = worn
	for id in d.get("wardrobe", []):
		shop.wardrobe.append(str(id))
	shop.map_id = str(d.get("map_id", "karosa")) if Maps.ALL.has(str(d.get("map_id", "karosa"))) else "karosa"
	shop.team_name = str(d.get("team_name", ""))
	for entry: Dictionary in d.get("wreck", []):
		var piece := _item_from_dict(entry)
		if not piece.is_empty():
			shop.wreck.append(piece)
	for entry: Dictionary in d.get("backpack", []):
		var item := _item_from_dict(entry)
		if not item.is_empty() and not shop.is_full():
			shop.backpack.append(item)
	shop.selected = clampi(int(d.get("selected", 0)), -1, shop.backpack.size() - 1)
	var placed: Dictionary = d.get("placed", {})
	for slot_id: String in placed:
		var item := _item_from_dict(placed[slot_id])
		if not item.is_empty():
			shop.grid.place(StringName(slot_id), item.scrap, item.state, item.tint)
	for entry: Dictionary in d.get("sack", []):
		var scrap := Catalog.find(StringName(entry.get("id", "")))
		if scrap:
			shop.add_to_sack(scrap, float(entry.get("kg", 0.0)), float(entry.get("condition", 1.0)))
	return shop
