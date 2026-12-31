class_name Catalog
extends RefCounted
## Every scrap, shop item and synergy in the game, plus the paint colours.

## Decorations found lying around the barangay.
const STREET: Array[ScrapDef] = [
	preload("res://data/scraps/bamboo_arch.tres"),
	preload("res://data/scraps/paper_flower.tres"),
	preload("res://data/scraps/tin_drum.tres"),
	preload("res://data/scraps/capiz_lantern.tres"),
	preload("res://data/scraps/banana_leaf.tres"),
	preload("res://data/scraps/scrap_tire.tres"),
	preload("res://data/scraps/parol.tres"),
	preload("res://data/scraps/bilao.tres"),
	preload("res://data/scraps/sawali_panel.tres"),
	preload("res://data/scraps/plastic_bottles.tres"),
	preload("res://data/scraps/coconut_shells.tres"),
	preload("res://data/scraps/tarpaulin.tres"),
	preload("res://data/scraps/rice_sack.tres"),
	preload("res://data/scraps/old_umbrella.tres"),
	preload("res://data/scraps/plywood.tres"),
	preload("res://data/scraps/banderitas.tres"),
	preload("res://data/scraps/electric_fan.tres"),
	preload("res://data/scraps/rusty_yero.tres"),
	preload("res://data/scraps/torn_cardboard.tres"),
	preload("res://data/scraps/monobloc.tres"),
	preload("res://data/scraps/old_door.tres"),
	preload("res://data/scraps/bike_frame.tres"),
	preload("res://data/scraps/window_frame.tres"),
	preload("res://data/scraps/jerrycan.tres"),
	preload("res://data/scraps/cracked_mirror.tres"),
	preload("res://data/scraps/broken_mirror.tres"),
]
## Sold by the kilo at the junk shop. They go in your sako, not the backpack.
const RECYCLABLES: Array[ScrapDef] = [
	preload("res://data/scraps/plastik.tres"),
	preload("res://data/scraps/bote.tres"),
	preload("res://data/scraps/lata.tres"),
	preload("res://data/scraps/alum.tres"),
	preload("res://data/scraps/bakal.tres"),
	preload("res://data/scraps/karton.tres"),
]
const BATTERY: ScrapDef = preload("res://data/scraps/battery.tres")
## What each shop can sell. Every shop puts out a different mix every
## morning, with only a few of each item (see `stock` and `stock_count`).
const SHOPS := {
	"junk": [
		preload("res://data/scraps/chrome_horse.tres"),
		preload("res://data/scraps/brass_bell.tres"),
		preload("res://data/scraps/capiz_window.tres"),
		preload("res://data/scraps/carved_panel.tres"),
		preload("res://data/scraps/jeep_mirrors.tres"),
		preload("res://data/scraps/old_radio.tres"),
		preload("res://data/scraps/jeep_horn.tres"),
		preload("res://data/scraps/hubcaps.tres"),
		preload("res://data/scraps/old_sign.tres"),
		preload("res://data/scraps/galvanized_yero.tres"),
		preload("res://data/scraps/chrome_mirror.tres"),
		preload("res://data/scraps/windshield.tres"),
	],
	"supply": [
		preload("res://data/scraps/speaker.tres"),
		preload("res://data/scraps/led_lights.tres"),
		preload("res://data/scraps/solar_panel.tres"),
		preload("res://data/scraps/disco_ball.tres"),
		preload("res://data/scraps/float_shell.tres"),
		preload("res://data/scraps/electric_horn.tres"),
		preload("res://data/scraps/battery.tres"),
		preload("res://data/scraps/videoke.tres"),
		preload("res://data/scraps/strobe_light.tres"),
		preload("res://data/scraps/rope_lights.tres"),
		preload("res://data/scraps/neon_sign.tres"),
		preload("res://data/scraps/ebike_motor.tres"),
		preload("res://data/scraps/ebike_motor_wp.tres"),
		preload("res://data/scraps/solar_panel_wp.tres"),
		preload("res://data/scraps/seal_kit.tres"),
		preload("res://data/scraps/torotot.tres"),
		preload("res://data/scraps/cart_battery.tres"),
		preload("res://data/scraps/headlight.tres"),
		preload("res://data/scraps/taillight.tres"),
	],
	"flowers": [
		preload("res://data/scraps/sampaguita.tres"),
		preload("res://data/scraps/orchids.tres"),
		preload("res://data/scraps/sunflowers.tres"),
		preload("res://data/scraps/roses.tres"),
		preload("res://data/scraps/anthurium.tres"),
		preload("res://data/scraps/gumamela.tres"),
		preload("res://data/scraps/bougainvillea.tres"),
		preload("res://data/scraps/marigold.tres"),
		preload("res://data/scraps/ilang_ilang.tres"),
		preload("res://data/scraps/waling_waling.tres"),
		preload("res://data/scraps/calachuchi.tres"),
		preload("res://data/scraps/mums.tres"),
	],
	"wheels": [
		preload("res://data/scraps/moto_wheels.tres"),
		preload("res://data/scraps/car_wheels.tres"),
		preload("res://data/scraps/moto_mags.tres"),
		preload("res://data/scraps/moto_chrome.tres"),
		preload("res://data/scraps/car_alloy.tres"),
		preload("res://data/scraps/car_chrome.tres"),
		preload("res://data/scraps/wheel_racing.tres"),
		preload("res://data/scraps/wheel_ship.tres"),
		preload("res://data/scraps/wheel_chrome.tres"),
		preload("res://data/scraps/chrome_mirror.tres"),
	],
}
## Gear sets on the tire shop's gear rack. They're always in stock (one of
## each), on their own rack, apart from the daily mix.
const GEAR_RACK: Array[ScrapDef] = [
	preload("res://data/scraps/gear_36.tres"),
	preload("res://data/scraps/gear_44.tres"),
	preload("res://data/scraps/gear_48.tres"),
]
## Brakes on the tire shop's brake rack: always one of each.
const BRAKE_RACK: Array[ScrapDef] = [
	preload("res://data/scraps/brake_vbrake.tres"),
	preload("res://data/scraps/brake_mech_disc.tres"),
	preload("res://data/scraps/brake_hydro_disc.tres"),
	preload("res://data/scraps/brake_moto.tres"),
	preload("res://data/scraps/brake_car.tres"),
]
const SHARDS: ScrapDef = preload("res://data/scraps/shattered_glass.tres")
const GEAR_LEVELS := {&"gear_36": 1, &"gear_44": 2, &"gear_48": 3}
## How many items each shop puts out per day.
const SHOP_SLOTS := {"junk": 6, "supply": 8, "flowers": 6, "wheels": 8, "clothes": 8}
## Junk shop scrap pile: pesos per kilo, and how much Mang Berto's sack holds.
const PILE_PRICE_PER_KG := 6
const PILE_SACK_KG := 40.0
const SHOP_NAMES := {"junk": "Junk Shop ni Mang Berto", "supply": "Fiesta Supply & Electronics", "flowers": "Dangwa Flower Shop",
	"wheels": "Gulong Center ni Mang Tonyo", "clothes": "Ukay-Ukay ni Aling Mercy"}
## Every decoration (used for rival floats).
const SCRAPS: Array[ScrapDef] = STREET
const WHEEL_UPGRADE: ScrapDef = preload("res://data/scraps/tricycle_wheels.tres")
const SHELL_UPGRADE: ScrapDef = preload("res://data/scraps/float_shell.tres")
## Wheel sets by level: 0 bicycle (the cart starts with these), 1 tricycle,
## 2 motorcycle, 3 car.
const WHEEL_LEVELS := {&"tricycle_wheels": 1, &"moto_wheels": 2, &"car_wheels": 3}
const WHEEL_NAMES := ["bicycle", "tricycle", "motorcycle", "car"]
## Rims fit one kind of wheel only.
const RIM_LEVELS := {&"moto_mags": 2, &"moto_chrome": 2, &"car_alloy": 3, &"car_chrome": 3}
const SYNERGIES: Array[SynergyDef] = [
	preload("res://data/synergies/flower_garden.tres"),
	preload("res://data/synergies/light_show.tres"),
	preload("res://data/synergies/bayanihan.tres"),
	preload("res://data/synergies/chrome_kings.tres"),
	preload("res://data/synergies/recycled_art.tres"),
	preload("res://data/synergies/sound_system.tres"),
	preload("res://data/synergies/electric_parade.tres"),
]
## Paint buckets at the workshop. The first four are the flag's colours.
const PAINTS := {
	"Pula (red)": Color(0.86, 0.16, 0.2),
	"Asul (blue)": Color(0.12, 0.3, 0.75),
	"Dilaw (yellow)": Color(1.0, 0.82, 0.12),
	"Puti (white)": Color(0.97, 0.97, 0.95),
	"Rosas (pink)": Color(1.0, 0.45, 0.7),
	"Berde (green)": Color(0.2, 0.68, 0.32),
}


## A random street decoration. luck > 1 makes rare items more likely.
static func random_scrap(rng: RandomNumberGenerator, luck := 1.0) -> ScrapDef:
	return _weighted(STREET, rng, luck)


static func random_recyclable(rng: RandomNumberGenerator) -> ScrapDef:
	return _weighted(RECYCLABLES, rng, 1.0)


static func _weighted(pool: Array[ScrapDef], rng: RandomNumberGenerator, luck: float) -> ScrapDef:
	var weights: Array[float] = []
	var total := 0.0
	for scrap in pool:
		var w := pow(scrap.rarity, 1.0 / luck)
		weights.append(w)
		total += w
	var pick := rng.randf() * total
	for i in pool.size():
		pick -= weights[i]
		if pick <= 0.0:
			return pool[i]
	return pool[0]


static func is_recyclable(scrap: ScrapDef) -> bool:
	return "recyclable" in scrap.tags


static func paint_name(tint: Color) -> String:
	for key: String in PAINTS:
		if PAINTS[key].is_equal_approx(tint):
			return key.get_slice(" ", 0)
	return ""


## Today's goods for a shop. The same day always gives the same stock.
static func stock(kind: String, day_seed: int) -> Array[ScrapDef]:
	if kind == "clothes":
		return Wardrobe.stock(day_seed)
	var pool: Array[ScrapDef] = []
	pool.assign(SHOPS.get(kind, []))
	var count: int = SHOP_SLOTS.get(kind, pool.size())
	if pool.size() <= count:
		return pool
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, day_seed])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	# Fiesta Supply never runs out of batteries for brownouts.
	if kind == "supply" and not BATTERY in pool.slice(0, count):
		pool.erase(BATTERY)
		pool.insert(0, BATTERY)
	# ...or torotots: the cheapest horn is always there.
	var torotot := find(&"torotot")
	if kind == "supply" and torotot and not torotot in pool.slice(0, count):
		pool.erase(torotot)
		pool.insert(1, torotot)
	pool.resize(count)
	return pool


## How many of an item a shop has today. When they're gone, it's sold out
## until a new day.
static func stock_count(kind: String, scrap: ScrapDef, day_seed: int) -> int:
	if "clothes" in scrap.tags:
		return 1 + hash([String(scrap.id), day_seed]) % 2
	if scrap == BATTERY:
		return 6
	if "gear" in scrap.tags or "brake" in scrap.tags:
		return 1
	if scrap == SHELL_UPGRADE or "steering" in scrap.tags or "motor" in scrap.tags:
		return 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, String(scrap.id), day_seed, 9])
	if kind == "flowers":
		return rng.randi_range(2, 5)
	if "upgrade" in scrap.tags:
		return rng.randi_range(1, 2)
	return rng.randi_range(1, 4)


static var _by_id := {}


## Every item by id, for loading saved games.
static func find(id: StringName) -> ScrapDef:
	if _by_id.is_empty():
		var all: Array[ScrapDef] = []
		all.append_array(STREET)
		all.append_array(RECYCLABLES)
		for kind: String in SHOPS:
			all.append_array(SHOPS[kind])
		all.append_array(GEAR_RACK)
		all.append_array(BRAKE_RACK)
		all.append_array([WHEEL_UPGRADE, SHELL_UPGRADE, BATTERY, SHARDS])
		for scrap in all:
			_by_id[scrap.id] = scrap
	return _by_id.get(id, Wardrobe.find(id))


static func wheel_level_of(scrap: ScrapDef) -> int:
	return WHEEL_LEVELS.get(scrap.id, -1)


static func gear_level_of(scrap: ScrapDef) -> int:
	return GEAR_LEVELS.get(scrap.id, -1)


static func rim_level_of(scrap: ScrapDef) -> int:
	return RIM_LEVELS.get(scrap.id, -1)
