class_name RivalNames
extends RefCounted
## Made-up barangay names for the rival floats and soapboxes, drawn fresh
## for each fiesta and each derby. Built from Filipino words so they sound
## right, but none is one of the game's own places.

const ROOTS := ["Liwanag", "Masikap", "Bituin", "Dalisay", "Himig", "Tagumpay", "Malinaw", "Talahib", "Bulaklak", "Mabango",
	"Masagana", "Sinag", "Habagat", "Amihan", "Alon", "Tala", "Hiraya", "Dagitab", "Banaag", "Ligaya", "Kislap", "Ulap",
	"Bahaghari", "Paraluman", "Marilag", "Payapa", "Kawayan", "Narra", "Molave", "Dapdap", "Alitaptap", "Duhat", "Mangga",
	"Bagwis", "Lakandula", "Sampalok", "Kamagong", "Anahaw", "Halimuyak", "Takipsilim", "Bukang-liwayway", "Pulang Lupa"]
const PREFIXES := ["", "", "", "Bagong ", "Ibabang ", "Itaas na ", "Mataas na ", "Silangang ", "Kanlurang "]
## Names that are already places in the game, never used for rivals.
const TAKEN := ["Karosa", "San Roque", "Maligaya", "Bagong Silang", "Sto. Nino"]


## `count` different names (upper case, without "BRGY."), the same for the same seed.
static func pick(count: int, seed_value: int) -> PackedStringArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "barangays"])
	var out := PackedStringArray()
	var roots: Array = ROOTS.duplicate()
	while out.size() < count and not roots.is_empty():
		var root: String = roots.pop_at(rng.randi() % roots.size())
		var name: String = PREFIXES[rng.randi() % PREFIXES.size()] + root
		if name in TAKEN:
			continue
		out.append(name.to_upper())
	return out
