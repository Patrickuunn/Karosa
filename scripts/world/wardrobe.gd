class_name Wardrobe
extends RefCounted
## Clothes: what's sold at the ukay-ukay (a new rack every morning), what
## you own, and how people and your rider are dressed. Outfits are plain
## dictionaries { shirt, bottom, hat, shoes, hair } of item ids, so they
## save and travel over the network easily.

const SLOTS := ["shirt", "bottom", "hat", "shoes"]
## Every piece: id -> { name, slot, style, color, price }.
const ITEMS := {
	"sando_yellow": {"name": "Yellow sando", "slot": "shirt", "style": "sando", "color": Color(1.0, 0.82, 0.15), "price": 40},
	"sando_white": {"name": "White sando", "slot": "shirt", "style": "sando", "color": Color(0.96, 0.96, 0.94), "price": 35},
	"tee_red": {"name": "Red T-shirt", "slot": "shirt", "style": "tee", "color": Color(0.88, 0.18, 0.2), "price": 60},
	"tee_blue": {"name": "Blue T-shirt", "slot": "shirt", "style": "tee", "color": Color(0.18, 0.38, 0.85), "price": 60},
	"tee_green": {"name": "Green T-shirt", "slot": "shirt", "style": "tee", "color": Color(0.25, 0.65, 0.35), "price": 60},
	"polo_pink": {"name": "Pink polo", "slot": "shirt", "style": "polo", "color": Color(0.95, 0.55, 0.7), "price": 90},
	"polo_navy": {"name": "Navy polo", "slot": "shirt", "style": "polo", "color": Color(0.12, 0.18, 0.4), "price": 90},
	"jersey_purple": {"name": "Basketball jersey", "slot": "shirt", "style": "jersey", "color": Color(0.5, 0.2, 0.7), "price": 120},
	"floral_polo": {"name": "Floral polo", "slot": "shirt", "style": "floral", "color": Color(0.98, 0.6, 0.2), "price": 110},
	"barong": {"name": "Barong Tagalog", "slot": "shirt", "style": "barong", "color": Color(0.97, 0.95, 0.86), "price": 250},
	"hoodie_grey": {"name": "Grey hoodie (for Baguio)", "slot": "shirt", "style": "hoodie", "color": Color(0.55, 0.56, 0.6), "price": 150},
	"shorts_blue": {"name": "Blue shorts", "slot": "bottom", "style": "shorts", "color": Color(0.15, 0.3, 0.75), "price": 45},
	"shorts_khaki": {"name": "Khaki shorts", "slot": "bottom", "style": "shorts", "color": Color(0.7, 0.6, 0.42), "price": 50},
	"shorts_red": {"name": "Red jersey shorts", "slot": "bottom", "style": "shorts", "color": Color(0.85, 0.15, 0.2), "price": 55},
	"jeans": {"name": "Maong jeans", "slot": "bottom", "style": "pants", "color": Color(0.22, 0.3, 0.5), "price": 120},
	"slacks_black": {"name": "Black slacks", "slot": "bottom", "style": "pants", "color": Color(0.1, 0.1, 0.12), "price": 110},
	"cap_red": {"name": "Red cap (backwards)", "slot": "hat", "style": "cap", "color": Color(0.9, 0.15, 0.2), "price": 50},
	"cap_black": {"name": "Black cap", "slot": "hat", "style": "cap", "color": Color(0.12, 0.12, 0.14), "price": 50},
	"bucket_hat": {"name": "Bucket hat", "slot": "hat", "style": "bucket", "color": Color(0.85, 0.8, 0.65), "price": 70},
	"salakot": {"name": "Salakot", "slot": "hat", "style": "salakot", "color": Color(0.9, 0.78, 0.5), "price": 90},
	"no_hat": {"name": "No hat", "slot": "hat", "style": "none", "color": Color.WHITE, "price": 0},
	"tsinelas_blue": {"name": "Blue tsinelas", "slot": "shoes", "style": "slippers", "color": Color(0.2, 0.45, 0.85), "price": 30},
	"tsinelas_green": {"name": "Green tsinelas", "slot": "shoes", "style": "slippers", "color": Color(0.25, 0.7, 0.35), "price": 30},
	"rubber_shoes": {"name": "White rubber shoes", "slot": "shoes", "style": "shoes", "color": Color(0.95, 0.95, 0.95), "price": 160},
	"bota": {"name": "Yellow rain boots", "slot": "shoes", "style": "boots", "color": Color(1.0, 0.85, 0.1), "price": 130},
}
## What your rider wears on a new game (the original look).
const STARTER := {"shirt": "sando_yellow", "bottom": "shorts_blue", "hat": "cap_red", "shoes": "tsinelas_blue", "hair": 0}
const SKIN := [Color(0.55, 0.38, 0.26), Color(0.66, 0.47, 0.33), Color(0.76, 0.56, 0.4), Color(0.47, 0.32, 0.22)]
const HAIR := [Color(0.07, 0.06, 0.06), Color(0.15, 0.1, 0.07), Color(0.35, 0.22, 0.12), Color(0.55, 0.55, 0.55)]
## The rack holds this many pieces a day.
const RACK := 8

static var _defs: Array[ScrapDef] = []


## The clothes as shop items, made once.
static func defs() -> Array[ScrapDef]:
	if _defs.is_empty():
		for id: String in ITEMS:
			var item: Dictionary = ITEMS[id]
			if item.price <= 0:
				continue
			var def := ScrapDef.new()
			def.id = StringName(id)
			def.display_name = item.name
			def.tags = PackedStringArray(["clothes", item.slot])
			def.mass = 0.0
			def.rarity = 0.0
			def.shop = &"clothes"
			def.price = item.price
			def.blurb = "Second-hand but good as new. You put it on straight away."
			_defs.append(def)
	return _defs


## Today's rack: a different mix every morning.
static func stock(day_seed: int) -> Array[ScrapDef]:
	var pool: Array[ScrapDef] = defs().duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ukay", day_seed])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	pool.resize(mini(RACK, pool.size()))
	return pool


static func find(id: StringName) -> ScrapDef:
	for def in defs():
		if def.id == id:
			return def
	return null


static func piece(outfit: Dictionary, slot: String) -> Dictionary:
	var id: String = outfit.get(slot, STARTER[slot])
	return ITEMS.get(id, ITEMS[STARTER[slot]])


## A random everyday outfit for a neighbour.
static func random_outfit(rng: RandomNumberGenerator) -> Dictionary:
	var out := {"hair": rng.randi() % 4, "skin": rng.randi() % SKIN.size()}
	for slot: String in SLOTS:
		var options := ITEMS.keys().filter(func(id: String) -> bool: return ITEMS[id].slot == slot)
		out[slot] = options[rng.randi() % options.size()]
	if rng.randf() < 0.55:
		out.hat = "no_hat"
	return out


# --- Building bodies ---

## The head: a rounded block with hair, eyes that look ahead, a small
## smile and ears, then the hat. Origin at the neck; front is -Z.
static func head(parent: Node3D, base_y: float, skin: Color, outfit: Dictionary) -> void:
	var skin_mat := Mats.obj("plain", skin)
	var hair_mat := Mats.obj("plain", HAIR[int(outfit.get("hair", 0)) % HAIR.size()])
	MeshKit.tube(parent, 0.07, 0.07, 0.08, skin_mat, Vector3(0, base_y + 0.02, 0))
	var skull := MeshKit.box(parent, Vector3(0.3, 0.29, 0.29), skin_mat, Vector3(0, base_y + 0.2, 0))
	skull.name = "Skull"
	MeshKit.ball(parent, 0.155, skin_mat, Vector3(0, base_y + 0.2, 0), 0.95)
	for x: float in [-0.155, 0.155]:
		MeshKit.box(parent, Vector3(0.03, 0.07, 0.05), skin_mat, Vector3(x, base_y + 0.2, 0.01))
	# Eyes: white with a dark pupil, and brows.
	for x: float in [-0.07, 0.07]:
		MeshKit.box(parent, Vector3(0.065, 0.055, 0.01), Mats.obj("plain", Color(0.97, 0.97, 0.95)), Vector3(x, base_y + 0.22, -0.152))
		MeshKit.box(parent, Vector3(0.032, 0.04, 0.012), Mats.obj("plain", Color(0.06, 0.05, 0.05)), Vector3(x, base_y + 0.215, -0.158))
		MeshKit.box(parent, Vector3(0.07, 0.015, 0.01), hair_mat, Vector3(x, base_y + 0.265, -0.152))
	MeshKit.box(parent, Vector3(0.09, 0.018, 0.01), Mats.obj("plain", Color(0.55, 0.18, 0.18)), Vector3(0, base_y + 0.12, -0.152))
	MeshKit.box(parent, Vector3(0.032, 0.05, 0.03), skin_mat, Vector3(0, base_y + 0.17, -0.16))
	# Hair: a cap of hair, longer at the back for style 2, a bun for 3.
	var style := int(outfit.get("hair", 0))
	MeshKit.box(parent, Vector3(0.32, 0.09, 0.31), hair_mat, Vector3(0, base_y + 0.34, 0.005))
	MeshKit.box(parent, Vector3(0.32, 0.18, 0.06), hair_mat, Vector3(0, base_y + 0.27, 0.14))
	if style == 2:
		MeshKit.box(parent, Vector3(0.3, 0.3, 0.07), hair_mat, Vector3(0, base_y + 0.13, 0.16))
	elif style == 3:
		MeshKit.ball(parent, 0.07, hair_mat, Vector3(0, base_y + 0.38, 0.12))
	var hat := piece(outfit, "hat")
	var hat_mat := Mats.obj("fabric", hat.color)
	match hat.style:
		"cap":
			MeshKit.box(parent, Vector3(0.33, 0.08, 0.33), hat_mat, Vector3(0, base_y + 0.37, 0))
			MeshKit.box(parent, Vector3(0.22, 0.03, 0.16), hat_mat, Vector3(0, base_y + 0.34, 0.22))
		"bucket":
			MeshKit.tube(parent, 0.2, 0.15, 0.12, hat_mat, Vector3(0, base_y + 0.39, 0))
			MeshKit.tube(parent, 0.24, 0.24, 0.02, hat_mat, Vector3(0, base_y + 0.34, 0))
		"salakot":
			MeshKit.tube(parent, 0.32, 0.02, 0.16, Mats.obj("nipa", hat.color), Vector3(0, base_y + 0.44, 0))


## The torso: shirt in its style, plus details (collar, jersey number,
## floral dots, barong embroidery, hood). Size is the shirt box.
static func shirt(parent: Node3D, size: Vector3, centre: Vector3, outfit: Dictionary) -> StandardMaterial3D:
	var item := piece(outfit, "shirt")
	var mat := Mats.obj("fabric", item.color)
	MeshKit.box(parent, size, mat, centre)
	var front := centre.z - size.z / 2.0 - 0.005
	var top := centre.y + size.y / 2.0
	match item.style:
		"polo":
			for x: float in [-0.06, 0.06]:
				MeshKit.box(parent, Vector3(0.09, 0.05, 0.02), Mats.obj("fabric", (item.color as Color).lightened(0.4)), Vector3(x, top - 0.03, front))
		"jersey":
			MeshKit.text(parent, "23", Vector3(0, centre.y + 0.02, front - 0.004), 0.004, Color(1, 1, 1), Vector3(0, PI, 0))
		"floral":
			for k in 5:
				MeshKit.box(parent, Vector3(0.05, 0.05, 0.01), Mats.obj("fabric", Color(0.95, 0.95, 0.4) if k % 2 else Color(0.9, 0.25, 0.4)),
					Vector3(-0.12 + k * 0.06, centre.y + (0.08 if k % 2 else -0.06), front))
		"barong":
			MeshKit.box(parent, Vector3(0.08, size.y * 0.8, 0.01), Mats.obj("fabric", Color(0.85, 0.8, 0.65)), Vector3(0, centre.y, front))
		"hoodie":
			MeshKit.box(parent, Vector3(size.x * 0.7, 0.12, 0.1), mat, Vector3(0, top - 0.02, centre.z + size.z / 2.0 + 0.02))
		"sando":
			pass
	return mat


static func bottom_mat(outfit: Dictionary) -> StandardMaterial3D:
	return Mats.obj("fabric", piece(outfit, "bottom").color)


static func long_legs(outfit: Dictionary) -> bool:
	return piece(outfit, "bottom").style == "pants"


static func shoe_mat(outfit: Dictionary) -> StandardMaterial3D:
	return Mats.obj("plain", piece(outfit, "shoes").color)


static func sleeves(outfit: Dictionary) -> bool:
	return piece(outfit, "shirt").style != "sando"
