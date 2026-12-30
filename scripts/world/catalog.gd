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
## Stock of each shop, in display order.
const SHOPS := {
	"junk": [
		preload("res://data/scraps/chrome_horse.tres"),
		preload("res://data/scraps/brass_bell.tres"),
		preload("res://data/scraps/capiz_window.tres"),
		preload("res://data/scraps/carved_panel.tres"),
		preload("res://data/scraps/jeep_mirrors.tres"),
		preload("res://data/scraps/old_radio.tres"),
	],
	"supply": [
		preload("res://data/scraps/speaker.tres"),
		preload("res://data/scraps/led_lights.tres"),
		preload("res://data/scraps/solar_panel.tres"),
		preload("res://data/scraps/disco_ball.tres"),
		preload("res://data/scraps/float_shell.tres"),
		preload("res://data/scraps/battery.tres"),
	],
	"flowers": [
		preload("res://data/scraps/sampaguita.tres"),
		preload("res://data/scraps/orchids.tres"),
		preload("res://data/scraps/sunflowers.tres"),
		preload("res://data/scraps/roses.tres"),
		preload("res://data/scraps/anthurium.tres"),
	],
}
const SHOP_NAMES := {"junk": "Junk Shop ni Mang Berto", "supply": "Fiesta Supply & Electronics", "flowers": "Dangwa Flower Shop"}
## Every decoration (used for rival floats).
const SCRAPS: Array[ScrapDef] = STREET
const WHEEL_UPGRADE: ScrapDef = preload("res://data/scraps/tricycle_wheels.tres")
const SHELL_UPGRADE: ScrapDef = preload("res://data/scraps/float_shell.tres")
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
