class_name Requests
extends RefCounted
## The barangay requests board: three new requests every morning, such as
## "bring 3 kg of aluminum" or "find a capiz window". Rules only, no
## rendering. Today's list comes from the day, so it's the same after a
## reload; Workshop.requests_done remembers which ones you finished.

const COUNT := 3
## Neighbours who post on the board.
const WHO := ["Kapitana Lorna", "Mang Isko", "Aling Nena", "Kuya Boy", "Ate Liza", "Lola Pacita", "Father Ben", "Coach Dodong",
	"Tita Merly", "Mang Tonyo"]
## Recyclables people ask for, with the kilos they want: [id, min, max].
const RECYCLE_ASKS := [["alum", 0.4, 1.0], ["plastik", 1.0, 2.5], ["lata", 1.0, 2.5], ["bakal", 2.0, 5.0], ["karton", 2.0, 5.0], ["bote", 2.0, 4.0]]
## Things people want found.
const FIND_ASKS := [&"capiz_window", &"capiz_lantern", &"monobloc", &"electric_fan", &"bilao", &"parol", &"old_umbrella", &"jerrycan",
	&"window_frame", &"brass_bell", &"old_radio", &"coconut_shells", &"bamboo_arch", &"tin_drum"]
const WHY := {
	&"capiz_window": "for the chapel's side window", &"capiz_lantern": "for the barangay hall", &"monobloc": "for the wake tonight",
	&"electric_fan": "it's so hot in the karinderya", &"bilao": "for the kakanin sale", &"parol": "for my lola's window",
	&"old_umbrella": "for the tricycle terminal", &"jerrycan": "to store water before the storm", &"window_frame": "to fix my sari-sari store",
	&"brass_bell": "for the school", &"old_radio": "my lolo misses his drama shows", &"coconut_shells": "for a school project",
	&"bamboo_arch": "for a wedding at the chapel", &"tin_drum": "for the drum and lyre band",
}


## Today's requests: { kind, text, who, reward, id, kg, tint }.
static func today(day: int, seasons: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, seasons, "board"])
	var out: Array[Dictionary] = []
	var kinds := ["recycle", "find", "paint"]
	# One of each kind most days, two finds some days.
	if rng.randf() < 0.35:
		kinds[2] = "find"
	var used := {}
	for kind: String in kinds:
		var who: String = WHO[rng.randi() % WHO.size()]
		match kind:
			"recycle":
				var ask: Array = RECYCLE_ASKS[rng.randi() % RECYCLE_ASKS.size()]
				var scrap := Catalog.find(StringName(ask[0]))
				var kg := snappedf(rng.randf_range(ask[1], ask[2]), 0.1)
				out.append({"kind": kind, "id": scrap.id, "kg": kg, "who": who,
					"text": "Bring %.1f kg of %s in your sako" % [kg, scrap.display_name.to_lower()],
					"reward": ceili(kg * scrap.sell_value * 1.8) + 25})
			"find":
				var id: StringName = FIND_ASKS[rng.randi() % FIND_ASKS.size()]
				while used.has(id):
					id = FIND_ASKS[rng.randi() % FIND_ASKS.size()]
				used[id] = true
				var scrap := Catalog.find(id)
				out.append({"kind": kind, "id": id, "who": who,
					"text": "Find a %s, %s" % [scrap.display_name.to_lower(), WHY.get(id, "please")],
					"reward": maxi(Workshop.resale_value(scrap) * 3, 50) + 30})
			_:
				var names := Catalog.PAINTS.keys()
				var paint: String = names[rng.randi() % names.size()]
				out.append({"kind": "paint", "tint": Catalog.PAINTS[paint], "who": who,
					"text": "Saw and paint anything %s for the fiesta" % paint,
					"reward": 70})
	return out


## The backpack index of something that satisfies the request, or -1.
static func _matching_item(req: Dictionary, shop: Workshop) -> int:
	for i in shop.backpack.size():
		var item := shop.backpack[i]
		if shop.is_upgrade(item) or shop.is_recyclable(item):
			continue
		if req.kind == "find" and item.scrap.id == req.id:
			return i
		if req.kind == "paint" and item.state == SlotGrid.State.PAINTED_LIT and item.tint.is_equal_approx(req.tint) and item.scrap.shop == &"":
			return i
	return -1


static func _sack_kg(req: Dictionary, shop: Workshop) -> float:
	var total := 0.0
	for item in shop.sack:
		if item.scrap.id == req.id:
			total += item.kg
	return total


static func can_do(req: Dictionary, shop: Workshop) -> bool:
	if req.kind == "recycle":
		return _sack_kg(req, shop) >= float(req.kg) - 0.001
	return _matching_item(req, shop) >= 0


## Hands over what the request asks for and pays. Returns the pesos, or -1.
static func complete(req: Dictionary, index: int, shop: Workshop) -> int:
	if index in shop.requests_done or not can_do(req, shop):
		return -1
	if req.kind == "recycle":
		# Biggest pieces first, until there's enough.
		var mine := shop.sack.filter(func(item: Dictionary) -> bool: return item.scrap.id == req.id)
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kg > b.kg)
		var given := 0.0
		for item: Dictionary in mine:
			if given >= float(req.kg) - 0.001:
				break
			given += item.kg
			shop.sack.erase(item)
	else:
		var i := _matching_item(req, shop)
		shop.backpack.remove_at(i)
		if shop.selected >= shop.backpack.size():
			shop.selected = shop.backpack.size() - 1
	shop.money += int(req.reward)
	shop.requests_done.append(index)
	return int(req.reward)
