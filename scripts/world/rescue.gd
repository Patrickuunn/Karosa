class_name Rescue
extends Node3D
## Flood rescue. When a storm floods the streets (but not neck-deep), now
## and then a neighbour gets stranded and calls for help. You can say yes
## or no. Ferry them to the evacuation centre at the barangay hall for a
## big fare, but wading through deep water can break your electrics, and
## hidden debris can puncture a tire.

## Water deep enough for people to get stranded, in metres.
const MIN_FLOOD := 0.25
const OFFER_EVERY := Vector2(25.0, 55.0)
## After you decline, nobody asks for a while.
const DECLINE_PAUSE := 90.0
const FARE := Vector2i(150, 260)
const PICKUP_REACH := 5.0
const DROP_REACH := 8.0
const STOP_SPEED := 1.2
const WAIT_SECONDS := 150.0

var world: Node3D
var waiting: Person
var riding: Person
var route := PackedVector3Array()
var fare := 0
## True while the "will you help?" form is up.
var asking := false
var _offer_in := 20.0
var _patience := 0.0
var _route_in := 0.0
var _spot := Vector3.INF
var _rng := RandomNumberGenerator.new()
var _beacon := MeshInstance3D.new()
var _cry: Label3D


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
	glow.albedo_color = Color(1.0, 0.3, 0.25, 0.3)
	_beacon.material_override = glow
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.visible = false
	add_child(_beacon)


func active() -> bool:
	return waiting != null or riding != null


func target() -> Vector3:
	if riding:
		return Town.EVAC
	if waiting:
		return waiting.position
	return Vector3.INF


func label() -> String:
	return "Evacuation centre" if riding else "Stranded neighbour"


func next_point(from: Vector3) -> Vector3:
	for i in range(1, route.size()):
		if Passengers._flat_distance(from, route[i]) > 8.0:
			return route[i]
	return target()


## Flooded enough for rescues, but not so deep the cart can't go.
func flooded() -> bool:
	var shop: Workshop = world.shop
	return world.weather.flood >= MIN_FLOOD and world.weather.flood < Weather.DANGER_DEPTH and not shop.is_parade_day() \
		and shop.hour >= 6.0 and shop.hour < 22.0


func step(delta: float) -> void:
	# Closing the form with Esc counts as no.
	if asking and not world.popups.is_open():
		answer(false)
	if world.weather.flood >= Weather.DANGER_DEPTH and active():
		world.hud.say("The water is too deep now. Your neighbour waded to the evacuation centre with the tanod.", 5.0)
		clear()
		return
	if riding:
		riding.global_position = world.cart.to_global(MeshKit.passenger_seat(world.shop.wheels_on, world.shop.chassis_level))
		riding.rotation.y = world.cart.rotation.y
		_risk(delta)
		if world.driving and absf(world._cart_speed) < STOP_SPEED and Passengers._flat_distance(world.cart.global_position, Town.EVAC) < DROP_REACH:
			_drop_off()
	elif waiting:
		_patience -= delta
		_risk(delta)
		if world.driving and absf(world._cart_speed) < STOP_SPEED and Passengers._flat_distance(world.cart.global_position, waiting.position) < PICKUP_REACH:
			_board()
		elif _patience <= 0.0 or not flooded():
			world.hud.say("A tanod's rescue boat picked up your neighbour.", 4.0)
			clear()
	elif flooded() and not asking and not world.passengers.riding and not world.deliveries.active() and not world.popups.is_open():
		_offer_in -= delta
		if _offer_in <= 0.0:
			_ask()
	_update_route(delta)


## Someone stranded 30 to 110 m away calls for help.
func _ask() -> void:
	_offer_in = _rng.randf_range(OFFER_EVERY.x, OFFER_EVERY.y)
	var from: Vector3 = world.player.global_position
	_spot = world.passengers._sidewalk_spot(from, 30.0, 110.0)
	if _spot == Vector3.INF:
		return
	fare = snappedi(_rng.randi_range(FARE.x, FARE.y), 10)
	asking = true
	Sfx.play("whistle", -6.0, 1.4)
	world.popups.show_rescue(Passengers._flat_distance(from, _spot), fare)


## The answer from the form.
func answer(accepted: bool) -> void:
	asking = false
	if not accepted or _spot == Vector3.INF:
		_offer_in = DECLINE_PAUSE
		world.hud.say("You said no. The tanod will send their boat.", 3.0)
		return
	waiting = Person.create(_rng, Person.Mood.WAVE)
	add_child(waiting)
	waiting.place(_spot, 0.0)
	_cry = Label3D.new()
	_cry.text = "TULONG!"
	_cry.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cry.font = Fonts.display()
	_cry.font_size = 64
	_cry.pixel_size = 0.006
	_cry.outline_size = 12
	_cry.modulate = Color(1, 0.4, 0.3)
	_cry.position = Vector3(0, 2.4, 0)
	_cry.no_depth_test = true
	waiting.add_child(_cry)
	_patience = WAIT_SECONDS
	_route_in = 0.0
	world.hud.say("Follow the red line to your neighbour and stop beside them. Then take them to the barangay hall.", 6.0)


func _board() -> void:
	riding = waiting
	waiting = null
	if riding._body:
		riding._body.collision_layer = 0
	if _cry:
		_cry.queue_free()
		_cry = null
	riding.mood = Person.Mood.SIT
	_route_in = 0.0
	Sfx.play("pickup", -4.0)
	world.hud.say("\"Salamat, salamat!\" Take them to the evacuation centre at the barangay hall. Fare: PHP %d." % fare, 6.0)


func _drop_off() -> void:
	var shop: Workshop = world.shop
	shop.money += fare
	Sfx.play("cash")
	Sfx.play("cheer", -10.0)
	world.hud.say("Your neighbour is safe at the evacuation centre. You earned PHP %d. You now have PHP %d." % [fare, shop.money], 6.0)
	var leaving := riding
	riding = null
	leaving.mood = Person.Mood.WAVE
	leaving.place(Town.EVAC + Vector3(1.5, 0, 1.0), 0.0)
	get_tree().create_timer(3.0, false).timeout.connect(leaving.queue_free)
	_offer_in = _rng.randf_range(OFFER_EVERY.x, OFFER_EVERY.y)
	route.clear()


## Hidden debris in deep water can puncture a tire when you go fast.
func _risk(delta: float) -> void:
	if not world.driving:
		return
	var depth: float = world.weather.depth_at(world.cart.global_position)
	var speed := absf(world._cart_speed)
	if depth > 0.3 and speed > 2.5 and _rng.randf() < delta * 0.012 * speed:
		world._puncture(_rng.randi() % 4)


func clear() -> void:
	for person: Person in [waiting, riding]:
		if person:
			person.queue_free()
	waiting = null
	riding = null
	_cry = null
	fare = 0
	route.clear()
	_beacon.visible = false
	if asking:
		asking = false
		world.popups.close()


func _update_route(delta: float) -> void:
	var goal := target()
	_beacon.visible = goal != Vector3.INF
	if goal == Vector3.INF:
		route.clear()
		return
	_beacon.position = goal + Vector3(0, 8.0, 0)
	_route_in -= delta
	if _route_in <= 0.0:
		_route_in = 0.5
		var from: Vector3 = world.cart.global_position if world.driving else world.player.global_position
		route = Passengers.street_route(from, goal)
