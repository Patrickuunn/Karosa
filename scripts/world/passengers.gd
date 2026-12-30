class_name Passengers
extends Node3D
## Passenger work. With a karosa permit, people wave for a ride: stop beside them,
## they sit on the rice-sack sofa, and you pedal them to where the route on
## the map leads. Fares grow with distance; rough driving costs you tip.

## Seconds between calls, and how long someone waits.
const CALL_EVERY := Vector2(10.0, 22.0)
const WAIT_SECONDS := 120.0
## How close the cart must be (the passenger stands on the sidewalk).
const PICKUP_REACH := 5.0
const DROP_REACH := 7.0
const STOP_SPEED := 1.2
const BASE_FARE := 30
const FARE_PER_METRE := 0.7

var world: Node3D
## The person waiting for a ride, or riding.
var waiting: Person
var riding: Person
var destination := Vector3.ZERO
## Points along the streets from the cart to the pickup or drop-off.
var route := PackedVector3Array()
var fare := 0
var _call_in := 4.0
var _patience := 0.0
var _route_in := 0.0
var _beacon := MeshInstance3D.new()
var _rng := RandomNumberGenerator.new()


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
	glow.albedo_color = Color(0.3, 1.0, 0.55, 0.28)
	_beacon.material_override = glow
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.visible = false
	add_child(_beacon)


## Where the route leads, or Vector3.INF if there's no job.
func target() -> Vector3:
	if riding:
		return destination
	if waiting:
		return waiting.position
	return Vector3.INF


## True when new passengers may call.
func working() -> bool:
	var shop: Workshop = world.shop
	return shop.licensed and not shop.is_parade_day() and shop.wheels_on and world.weather.flood < 0.3 \
		and shop.hour >= 6.0 and shop.hour < 21.5 and not world.deliveries.active() and not world.rescue.active()


func step(delta: float) -> void:
	var shop: Workshop = world.shop
	if riding:
		var s := MeshKit.passenger_seat(shop.wheels_on, shop.chassis_level)
		riding.global_position = world.cart.to_global(s)
		riding.rotation.y = world.cart.rotation.y
		if world.driving and absf(world._cart_speed) < STOP_SPEED and _flat_distance(world.cart.global_position, destination) < DROP_REACH:
			_drop_off()
	elif waiting:
		_patience -= delta
		if world.driving and absf(world._cart_speed) < STOP_SPEED and _flat_distance(world.cart.global_position, waiting.position) < PICKUP_REACH:
			board()
		elif _patience <= 0.0 or not working():
			world.hud.say("The passenger got tired of waiting and walked off.", 3.0)
			clear()
	elif working():
		_call_in -= delta
		if _call_in <= 0.0:
			call_passenger()
	_update_route(delta)


## Someone on a sidewalk 20 to 70 m away waves for a ride.
func call_passenger() -> void:
	_call_in = _rng.randf_range(CALL_EVERY.x, CALL_EVERY.y)
	if waiting or riding:
		return
	var from: Vector3 = world.player.global_position
	var spot := _sidewalk_spot(from, 20.0, 70.0)
	if spot == Vector3.INF:
		return
	waiting = Person.create(_rng, Person.Mood.WAVE)
	add_child(waiting)
	waiting.place(spot, 0.0)
	_patience = WAIT_SECONDS
	_route_in = 0.0
	Sfx.play("whistle", -14.0, 1.3)
	world.hud.say("PARA! A passenger is waiting %d m away. Follow the green line on your map and stop beside them." % roundi(_flat_distance(from, spot)), 6.0)


func board() -> void:
	riding = waiting
	waiting = null
	# Sitting on the sofa: no collision, so the cart doesn't push them.
	if riding._body:
		riding._body.collision_layer = 0
	riding.mood = Person.Mood.SIT
	var here: Vector3 = world.cart.global_position
	destination = _sidewalk_spot(here, 60.0, 200.0)
	if destination == Vector3.INF:
		destination = Vector3(Town.ROAD_HALF + 1.2, 0.12, 40.0)
	var metres := _length(street_route(here, destination))
	# The roofed float chassis gives shade: passengers pay 10% more.
	fare = snappedi((BASE_FARE + metres * FARE_PER_METRE) * (1.1 if world.shop.float_chassis else 1.0), 5)
	_route_in = 0.0
	Sfx.play("pickup", -4.0)
	world.hud.say("\"Sakay na po!\" Take them to the green beacon, %d m away. Fare: PHP %d. Drive carefully for the full fare." % [roundi(metres), fare], 6.0)


## A bump or crash with a passenger aboard costs part of the fare.
func rattle(share := 0.1) -> void:
	if riding:
		fare = maxi(BASE_FARE, roundi(fare * (1.0 - share)))


func _drop_off() -> void:
	var shop: Workshop = world.shop
	shop.money += fare
	Sfx.play("cash")
	world.hud.say("\"Salamat po!\" You earned PHP %d. You now have PHP %d." % [fare, shop.money], 5.0)
	var leaving := riding
	riding = null
	var yaw: float = world.cart.rotation.y
	leaving.mood = Person.Mood.WAVE
	leaving.place(destination, yaw)
	get_tree().create_timer(3.0, false).timeout.connect(leaving.queue_free)
	_call_in = _rng.randf_range(CALL_EVERY.x, CALL_EVERY.y)
	_route_in = 0.0


## Cancels any job (flood, sleep, or giving up).
func clear() -> void:
	for person: Person in [waiting, riding]:
		if person:
			person.queue_free()
	waiting = null
	riding = null
	fare = 0
	route.clear()
	_beacon.visible = false
	_call_in = _rng.randf_range(CALL_EVERY.x, CALL_EVERY.y)


func _update_route(delta: float) -> void:
	var goal := target()
	_beacon.visible = goal != Vector3.INF
	if goal == Vector3.INF:
		route.clear()
		return
	_beacon.position = goal + Vector3(0, 9.5 if waiting else 7.0, 0)
	_route_in -= delta
	if _route_in <= 0.0:
		_route_in = 0.5
		var from: Vector3 = world.cart.global_position if world.driving else world.player.global_position
		route = street_route(from, goal)


## The next corner of the route to steer for.
func next_point(from: Vector3) -> Vector3:
	for i in range(1, route.size()):
		if _flat_distance(from, route[i]) > 8.0:
			return route[i]
	return target()


func _sidewalk_spot(near: Vector3, low: float, high: float) -> Vector3:
	for attempt in 80:
		var road: float = Town.STREETS[_rng.randi() % Town.STREETS.size()]
		var off := road + (1.0 if _rng.randf() < 0.5 else -1.0) * (Town.ROAD_HALF + 0.8)
		var along := _rng.randf_range(-90.0, 90.0)
		var p := Vector3(off, 0.12, along) if _rng.randf() < 0.5 else Vector3(along, 0.12, off)
		var d := _flat_distance(near, p)
		var at_crossing := Town.STREETS.any(func(c: float) -> bool: return absf(along - c) < Town.LOT_EDGE + 2.0)
		if d >= low and d <= high and not at_crossing and world.is_clear(p):
			return p
	return Vector3.INF


static func _flat_distance(a: Vector3, c: Vector3) -> float:
	return Vector2(a.x - c.x, a.z - c.z).length()


static func _length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in points.size() - 1:
		total += _flat_distance(points[i], points[i + 1])
	return total


## The nearest point on the street grid, and the lines it lies on.
static func _snap(p: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for c: float in Town.STREETS:
		for vertical: bool in [true, false]:
			var q := Vector2(c, clampf(p.z, -Town.EXTENT, Town.EXTENT)) if vertical else Vector2(clampf(p.x, -Town.EXTENT, Town.EXTENT), c)
			var d := q.distance_squared_to(Vector2(p.x, p.z))
			if d < best_d:
				best_d = d
				best = {"at": q}
	return best


## Shortest way along the barangay's streets from `from` to `to`.
static func street_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var nodes: Array[Vector2] = [_snap(from).at, _snap(to).at]
	for x: float in Town.STREETS:
		for z: float in Town.STREETS:
			nodes.append(Vector2(x, z))
	# Neighbours: consecutive nodes along each street.
	var links := {}
	for i in nodes.size():
		links[i] = []
	for c: float in Town.STREETS:
		for axis in 2:
			var on: Array = range(nodes.size()).filter(func(i: int) -> bool: return is_equal_approx(nodes[i].x if axis == 0 else nodes[i].y, c))
			on.sort_custom(func(a: int, b: int) -> bool:
				return (nodes[a].y if axis == 0 else nodes[a].x) < (nodes[b].y if axis == 0 else nodes[b].x))
			for k in on.size() - 1:
				links[on[k]].append(on[k + 1])
				links[on[k + 1]].append(on[k])
	var dist := {0: 0.0}
	var came := {}
	var open: Array[int] = [0]
	while not open.is_empty():
		var current := open[0]
		for i in open:
			if dist[i] < dist[current]:
				current = i
		open.erase(current)
		if current == 1:
			break
		for other: int in links[current]:
			var d: float = dist[current] + nodes[current].distance_to(nodes[other])
			if d < dist.get(other, INF):
				dist[other] = d
				came[other] = current
				open.append(other)
	var path: Array[Vector2] = [nodes[1]]
	var step_back := 1
	while came.has(step_back):
		step_back = came[step_back]
		path.push_front(nodes[step_back])
	var out := PackedVector3Array([from])
	for q in path:
		out.append(Vector3(q.x, 0, q.y))
	out.append(to)
	return out
