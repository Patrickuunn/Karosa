class_name NightMarket
extends Node3D
## The tiangge on the east road out of town. On fiesta nights (no curfew)
## from 6 PM it fills with vendors, string lights and shoppers, and the
## middle table is yours: sell things you found, sawed and painted.
## Shop-bought things sell for less than you paid, so there's no way to
## buy and resell for profit.

const OPEN_HOUR := 18.0
const SHOPPERS := 10

var world: Node3D
var open := false
## -1 = by the calendar, 1 = always open. Tests set this.
var force := -1
var _people: Array[Person] = []
var _lights: Array[OmniLight3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 77
	var xf := Transform3D(Basis(Vector3.UP, PI), Town.NIGHT_MARKET)
	# String lights over the stalls: bulbs that glow when the market opens.
	var bulb_mat := Mats.obj("plain", Color(1.0, 0.85, 0.45), 2.5)
	for k in 26:
		var bulb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.07
		mesh.height = 0.14
		bulb.mesh = mesh
		bulb.material_override = bulb_mat
		bulb.position = xf * Vector3(-12.5 + k, 2.75 - 0.15 * absf(sin(k * 0.9)), 1.9)
		bulb.visible = false
		add_child(bulb)
		_bulbs.append(bulb)
	for x: float in [-8.0, 0.0, 8.0]:
		var light := OmniLight3D.new()
		light.omni_range = 9.0
		light.light_energy = 1.6
		light.light_color = Color(1.0, 0.82, 0.55)
		light.shadow_enabled = false
		light.position = xf * Vector3(x, 2.6, 2.6)
		light.visible = false
		add_child(light)
		_lights.append(light)


func is_open_now() -> bool:
	var shop: Workshop = world.shop
	if force == 1:
		return true
	return shop.no_curfew() and shop.hour >= OPEN_HOUR and not shop.is_parade_day()


func step(_delta: float) -> void:
	var now := is_open_now()
	if now == open:
		return
	open = now
	for node: Node3D in _lights + _bulbs:
		node.visible = open
	if open:
		_fill()
	else:
		for p in _people:
			if is_instance_valid(p):
				p.queue_free()
		_people.clear()


## Vendors behind the other tables and shoppers strolling past.
func _fill() -> void:
	var xf := Transform3D(Basis(Vector3.UP, PI), Town.NIGHT_MARKET)
	for k in 5:
		if k == 2:
			continue
		var vendor := Person.create(_rng, Person.Mood.TALK)
		add_child(vendor)
		vendor.place(xf * Vector3(-10.0 + k * 5.0, 0, 4.2), 0.0)
		_people.append(vendor)
	var loop := PackedVector3Array([xf * Vector3(-12.0, 0.05, 1.3), xf * Vector3(12.0, 0.05, 1.3), xf * Vector3(12.0, 0.05, 0.4), xf * Vector3(-12.0, 0.05, 0.4)])
	for i in SHOPPERS:
		var shopper := Person.create(_rng, Person.Mood.WALK, _rng.randf() < 0.25)
		shopper.path = loop
		add_child(shopper)
		var start := i % 4
		shopper.place(loop[start].lerp(loop[(start + 1) % 4], _rng.randf()), 0.0)
		shopper._target = (start + 1) % 4
		shopper.speed = _rng.randf_range(0.6, 1.0)
		_people.append(shopper)


## What a painted thing sells for here. Things you found and painted earn
## the most; shop goods go for half their price.
static func price(item: Dictionary) -> int:
	var scrap: ScrapDef = item.scrap
	if scrap.shop != &"":
		return floori(scrap.price * 0.5)
	return 30 + scrap.hype * 5


static func sellable(item: Dictionary) -> bool:
	return not item.is_empty() and item.state == SlotGrid.State.PAINTED_LIT and not "upgrade" in item.scrap.tags \
		and not "recyclable" in item.scrap.tags


func context() -> Dictionary:
	var shop: Workshop = world.shop
	if not is_open_now():
		return {"text": "Your table at the night market. It opens at 6 PM on fiesta nights (no curfew)."}
	if shop.market_sold >= Workshop.MARKET_LIMIT:
		return {"text": "You've sold %d things tonight. The shoppers are all spent! Come back next fiesta night." % shop.market_sold}
	var item := shop.held()
	if not sellable(item):
		return {"text": "Night market! Hold something you've sawed and painted and sell it here. (%d/%d sold tonight)" % [shop.market_sold, Workshop.MARKET_LIMIT]}
	return {"text": "%s Sell your painted %s for PHP %d  (%d/%d sold tonight)" % [Keys.hint("use"), item.scrap.display_name, price(item), shop.market_sold, Workshop.MARKET_LIMIT]}


func sell() -> void:
	var shop: Workshop = world.shop
	var item := shop.held()
	if not is_open_now() or not sellable(item) or shop.market_sold >= Workshop.MARKET_LIMIT:
		return
	var pesos := price(item)
	shop.drop_held()
	shop.money += pesos
	shop.market_sold += 1
	Sfx.play("cash")
	world.hud.update_hotbar(shop)
	world.hud.say("A shopper loved your painted %s and paid PHP %d! You now have PHP %d." % [item.scrap.display_name, pesos, shop.money], 5.0)
