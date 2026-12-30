class_name Catalog
extends RefCounted
## Every scrap and synergy in the game, plus the paint colours.

const SCRAPS: Array[ScrapDef] = [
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
	preload("res://data/scraps/chrome_horse.tres"),
	preload("res://data/scraps/rice_sack.tres"),
	preload("res://data/scraps/old_umbrella.tres"),
	preload("res://data/scraps/plywood.tres"),
	preload("res://data/scraps/banderitas.tres"),
	preload("res://data/scraps/electric_fan.tres"),
]
const WHEEL_UPGRADE: ScrapDef = preload("res://data/scraps/tricycle_wheels.tres")
const SYNERGIES: Array[SynergyDef] = [
	preload("res://data/synergies/flower_garden.tres"),
	preload("res://data/synergies/light_show.tres"),
	preload("res://data/synergies/bayanihan.tres"),
	preload("res://data/synergies/chrome_kings.tres"),
	preload("res://data/synergies/recycled_art.tres"),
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


static func random_scrap(rng: RandomNumberGenerator) -> ScrapDef:
	var total := 0.0
	for scrap in SCRAPS:
		total += scrap.rarity
	var pick := rng.randf() * total
	for scrap in SCRAPS:
		pick -= scrap.rarity
		if pick <= 0.0:
			return scrap
	return SCRAPS[0]


static func paint_name(tint: Color) -> String:
	for key: String in PAINTS:
		if PAINTS[key].is_equal_approx(tint):
			return key.get_slice(" ", 0)
	return ""
