class_name Deliveries
extends Node3D
## Delivery jobs from Aling Pacing's depot past the south rice fields:
## blocks of ice, water jugs and sacks of rice for the barangay's sari-sari
## stores. The goods ride in the big basket behind the driver's seat.
## Potholes, crashes, curbs and sharp turns at speed can throw them out:
## ice and jugs break, rice sacks can be picked up again. Deliver
## everything intact for a bonus. Ice melts, so don't dawdle.

const KINDS := {
	"ice": {"one": "block of ice", "many": "blocks of ice", "kg": 12.0, "pay": 14, "count": Vector2i(3, 6), "breaks": true, "grip": 1.0},
	"water": {"one": "water jug", "many": "water jugs", "kg": 19.0, "pay": 18, "count": Vector2i(2, 5), "breaks": true, "grip": 0.8},
	"rice": {"one": "sack of rice", "many": "sacks of rice", "kg": 25.0, "pay": 26, "count": Vector2i(2, 3), "breaks": false, "grip": 0.5},
}
const BASE_PAY := 35
const PAY_PER_METRE := 0.18
## Share of the pay added when nothing fell off.
const INTACT_BONUS := 0.5
## The cart must be parked this close to Aling Pacing to load up.
const LOAD_REACH := 14.0
const DROP_REACH := 7.0
const STOP_SPEED := 1.2
## Ice pays in full for this many seconds, then melts down to half pay.
const ICE_FRESH := 180.0
const ICE_MELTED := 480.0

var world: Node3D
## The job in progress: { kind, count, aboard, fallen, store, pos, pay, time }.
var job := {}
## Aling Pacing's next job, shown before you take it.
var _offer := {}
var route := PackedVector3Array()
var done_today := 0
var _route_in := 0.0
var _beacon := MeshInstance3D.new()
var _rng := RandomNumberGenerator.new()
## Fallen rice sacks lying on the road.
var _dropped: Array[StaticBody3D] = []


func _ready() -> void:
	_rng.randomize()
	var column := CylinderMesh.new()
	column.top_radius = 0.5
	column.bottom_radius = 0.5
	column.height = 14.0
	_beacon.mesh = column
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.75, 0.2, 0.28)
	_beacon.material_override = glow
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.visible = false
	add_child(_beacon)


func active() -> bool:
	return not job.is_empty()


## Where the route leads, or Vector3.INF.
func target() -> Vector3:
	return job.pos if active() else Vector3.INF


func label() -> String:
	return "Delivery"


func next_point(from: Vector3) -> Vector3:
	for i in range(1, route.size()):
		if Passengers._flat_distance(from, route[i]) > 8.0:
			return route[i]
	return target()


## Weight of the goods in the basket, for the cart's top speed.
func cargo_mass() -> float:
	return float(KINDS[job.kind].kg) * job.aboard if active() else 0.0


## The next job Aling Pacing has: what, how many, and which store.
func offer() -> Dictionary:
	if not _offer.is_empty():
		return _offer
	var stores: Array = world.town.stores.filter(func(s: Dictionary) -> bool: return absf(s.pos.x) < Town.EXTENT and absf(s.pos.z) < Town.EXTENT)
	if stores.is_empty():
		return {}
	var kind: String = KINDS.keys()[_rng.randi() % KINDS.size()]
	var info: Dictionary = KINDS[kind]
	var store: Dictionary = stores[_rng.randi() % stores.size()]
	var count := _rng.randi_range(info.count.x, info.count.y)
	var metres := Passengers._length(Passengers.street_route(Town.DEPOT_KEEPER, store.pos))
	var pay := snappedi(BASE_PAY + metres * PAY_PER_METRE + count * int(info.pay), 5)
	_offer = {"kind": kind, "count": count, "aboard": count, "fallen": 0, "store": store.name, "place": store.label, "pos": store.pos, "pay": pay, "time": 0.0, "metres": metres}
	return _offer


## Prompt at the depot.
func context() -> Dictionary:
	var use_key := Keys.hint("use")
	if active():
		return {"text": "Aling Pacing: \"Your %s for %s are in the basket. Go, go!\"\n%s Cancel this delivery (no pay)" % [
			_goods(job.kind, job.aboard), job.place, use_key]}
	var shop: Workshop = world.shop
	if shop.is_parade_day():
		return {"text": "Aling Pacing: \"No deliveries today, it's the fiesta!\""}
	var o := offer()
	if o.is_empty():
		return {}
	var text := "Aling Pacing, Bigasan at Yelo: %s Take a delivery: %d %s for %s, %d m away.\nPay PHP %d, plus PHP %d if nothing falls off." % [
		use_key, o.count, KINDS[o.kind].many, o.place, roundi(o.metres), o.pay, roundi(o.pay * INTACT_BONUS)]
	if o.kind == "ice":
		text += " Ice melts: be quick!"
	if not _cart_close():
		return {"text": text + "\nPark your karosa here first (with its wheels on) so she can load the basket.", "warn": true}
	return {"text": text}


func _cart_close() -> bool:
	var shop: Workshop = world.shop
	return shop.wheels_on and Passengers._flat_distance(world.cart.global_position, Town.DEPOT_KEEPER) < LOAD_REACH


## E at the depot: take the offered job, or cancel the one you have.
func use() -> void:
	if active():
		clear()
		world.hud.say("Aling Pacing took the goods back. \"Next time, iho.\"", 4.0)
		return
	if world.shop.is_parade_day() or offer().is_empty():
		return
	if world.passengers.riding or world.rescue.active():
		world.hud.flash_warning("Finish the ride you're on first.")
		Sfx.play("error")
		return
	if not _cart_close():
		world.hud.flash_warning("Park your karosa beside the depot first, with its wheels on.")
		Sfx.play("error")
		return
	job = _offer.duplicate()
	_offer = {}
	_fill_basket()
	_route_in = 0.0
	Sfx.play("thud", -6.0, 0.8)
	world.hud.say("Loaded %d %s into your basket. Take them to %s: follow the orange line and stop in front.\nDrive carefully: potholes, crashes and sharp turns can throw them out." % [
		job.count, KINDS[job.kind].many, job.place], 7.0)


static func _goods(kind: String, n: int) -> String:
	return "%d %s" % [n, KINDS[kind].one if n == 1 else KINDS[kind].many]


## Shows what's aboard in the cart's basket. Called after every cart rebuild.
func _fill_basket() -> void:
	var holder := world._cart_model.find_child("Cargo", true, false) as Node3D if world._cart_model else null
	if holder == null:
		return
	for child in holder.get_children():
		child.queue_free()
	if not active():
		return
	for i in job.aboard:
		var piece := MeshKit.cargo(job.kind)
		piece.position = MeshKit.cargo_spot(i, job.aboard)
		piece.rotation.y = 0.2 * (i % 2)
		holder.add_child(piece)


func step(delta: float) -> void:
	if not active():
		_beacon.visible = false
		route.clear()
		return
	job.time += delta
	if world.driving and absf(world._cart_speed) < STOP_SPEED and Passengers._flat_distance(world.cart.global_position, job.pos) < DROP_REACH:
		_deliver()
		return
	_beacon.visible = true
	_beacon.position = job.pos + Vector3(0, 7.0, 0)
	_route_in -= delta
	if _route_in <= 0.0:
		_route_in = 0.5
		var from: Vector3 = world.cart.global_position if world.driving else world.player.global_position
		route = Passengers.street_route(from, job.pos)


## How much the ice is still worth (1 = fresh).
func freshness() -> float:
	if not active() or job.kind != "ice":
		return 1.0
	return lerpf(1.0, 0.5, clampf((job.time - ICE_FRESH) / (ICE_MELTED - ICE_FRESH), 0.0, 1.0))


func _deliver() -> void:
	var shop: Workshop = world.shop
	if job.aboard <= 0:
		world.hud.say("%s: \"Nothing left in the basket? Sayang!\"" % job.store, 4.0)
		clear()
		return
	var pay := roundi(job.pay * float(job.aboard) / job.count * freshness())
	var bonus := roundi(job.pay * INTACT_BONUS) if job.fallen == 0 and job.aboard == job.count else 0
	shop.money += pay + bonus
	done_today += 1
	Sfx.play("cash")
	var text := "%s: \"Salamat!\" Delivered %s. Paid PHP %d" % [job.store, _goods(job.kind, job.aboard), pay]
	if bonus > 0:
		text += " + PHP %d for not dropping anything!" % bonus
	elif job.fallen > 0:
		text += ". No bonus: %d fell off." % job.fallen
	if job.kind == "ice" and freshness() < 0.99:
		text += " (The ice had started to melt.)"
	world.hud.say(text + "\nYou now have PHP %d. Aling Pacing has more jobs." % shop.money, 7.0)
	clear()


## A jolt (0 to 1) might throw goods out of the basket.
func jostle(strength: float) -> void:
	if not active() or job.aboard <= 0:
		return
	var chance := clampf(strength, 0.0, 1.0) * 0.45 * float(KINDS[job.kind].grip)
	if randf() >= chance:
		return
	job.aboard -= 1
	job.fallen += 1
	_fill_basket()
	var cart: Node3D = world.cart
	var from := cart.to_global(Vector3(0, 1.2, 0.86))
	var land: Vector3 = from + cart.global_basis.x * (1.8 if randf() < 0.5 else -1.8) + cart.global_basis.z * 1.5
	land.y = world.ground_y(land)
	var piece := MeshKit.cargo(job.kind)
	add_child(piece)
	piece.global_position = from
	var tween := create_tween()
	tween.tween_property(piece, "global_position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(piece, "rotation", Vector3(randf_range(-1.5, 1.5), randf() * TAU, randf_range(-1.5, 1.5)), 0.45)
	Sfx.play("thud", 0.0, 1.2)
	if KINDS[job.kind].breaks:
		Sfx.play("crash", -8.0, 1.6)
		tween.tween_interval(1.2)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.05, 0.4)
		tween.tween_callback(piece.queue_free)
		world.hud.flash_warning("A %s fell out and broke! %d left in the basket." % [KINDS[job.kind].one, job.aboard])
		return
	# A rice sack can be picked up and put back.
	piece.queue_free()
	var body := StaticBody3D.new()
	body.collision_layer = world.LAYER_INTERACT
	body.collision_mask = 0
	body.set_meta("kind", "cargo")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 0.5, 0.8)
	shape.shape = box
	shape.position.y = 0.25
	body.add_child(shape)
	body.add_child(MeshKit.cargo(job.kind))
	add_child(body)
	body.global_position = land
	body.rotation.y = randf() * TAU
	_dropped.append(body)
	world.hud.flash_warning("A sack of rice fell off! Pick it up (%s) and it goes back in the basket." % Keys.key_name("use"))


func cargo_context() -> Dictionary:
	if Passengers._flat_distance(world.player.global_position, world.cart.global_position) > 7.0:
		return {"text": "A sack of rice from your delivery. Bring your karosa closer to load it back.", "warn": true}
	return {"text": "%s Put the sack of rice back in the basket" % Keys.hint("use")}


func pick_up(node: Node3D) -> void:
	if not active() or Passengers._flat_distance(world.player.global_position, world.cart.global_position) > 7.0:
		world.hud.flash_warning("Bring your karosa closer to load it back.")
		Sfx.play("error")
		return
	_dropped.erase(node)
	node.queue_free()
	job.aboard += 1
	_fill_basket()
	Sfx.play("pickup", -4.0, 0.7)
	world.hud.say("Back in the basket (%s). The bonus is gone, but you'll still be paid for it." % _goods(job.kind, job.aboard), 4.0)


## Ends the job: on sleep, a flood, the parade, or when it's done.
func clear() -> void:
	job = {}
	route.clear()
	_beacon.visible = false
	for body in _dropped:
		if is_instance_valid(body):
			body.queue_free()
	_dropped.clear()
	_fill_basket()


func new_day() -> void:
	clear()
	_offer = {}
	done_today = 0
