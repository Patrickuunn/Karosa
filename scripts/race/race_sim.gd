class_name RaceSim
extends RefCounted
## Karosa Grand Prix rules, no rendering: karosas pedal laps of a street
## circuit through the chosen map. The streets are rough: potholes,
## manholes, drainage grates, steel plates (slippery in the rain) and
## broken concrete. Weather is random: clear, rain (less grip), storm
## (much less grip, puddles) or a night race. Karosas bump each other.
## s is metres along the circuit (it keeps counting up over laps), x is
## metres right of the centre line.

const CIRCUITS := [
	{"name": "Downtown Loop", "points": [Vector2(-70, -70), Vector2(70, -70), Vector2(70, 70), Vector2(-70, 70)]},
	{"name": "Plaza Dogleg", "points": [Vector2(-70, -70), Vector2(0, -70), Vector2(0, 0), Vector2(70, 0), Vector2(70, 70), Vector2(-70, 70)]},
	{"name": "Market Zigzag", "points": [Vector2(-70, -70), Vector2(70, -70), Vector2(70, 0), Vector2(0, 0), Vector2(0, 70), Vector2(-70, 70)]},
]
const RADIUS := 9.0
const LANE_HALF := 3.7
const WEATHERS := ["Clear", "Rain", "Storm", "Night"]
## Grip multiplier for each weather.
const WEATHER_GRIP := [1.0, 0.78, 0.62, 0.95]
const TOP_SPEED := [7.0, 9.0, 10.0, 11.0]
const GRIP := [4.6, 5.4, 6.0, 7.0]
const PEDAL := 3.2
const STEER_RATE := 0.32
const CURB_PENALTY := 0.6
## Two karosas bump only when their bodies touch: about 1.7 m apart side
## to side (each is about 1.8 m wide) and 3.6 m nose to tail.
const BUMP := Vector2(1.7, 3.6)
## Classes: everyone in a race is in the same class, so nobody is much faster.
## Pedal (no motor) and E-bike (a working motor). Your gears and upgrades
## only add a few percent; potholes, curbs and corners decide the race.
const CLASSES := {"pedal": {"name": "Pedal class", "top": 8.5}, "ebike": {"name": "E-bike class", "top": 10.5}}
var race_class := "pedal"

var circuit := 0
var route: Route
var lap_length := 0.0
var laps := 3
var weather := 0
var seed_value := 1
var elapsed := 0.0
var started := false
## Potholes, manholes, grates, plates and rubble: { kind, s, x, r }.
var hazards: Array[Dictionary] = []
var racers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(race_seed := 1, lap_count := 3) -> void:
	seed_value = race_seed
	laps = maxi(lap_count, 1)
	_rng.seed = hash([race_seed, "grand prix"])
	# Festival maps add their own big provincial road as a circuit.
	circuit = _rng.randi() % (CIRCUITS.size() + (1 if Maps.is_festival() else 0))
	weather = _rng.randi() % WEATHERS.size()
	if circuit >= CIRCUITS.size():
		laps = mini(laps, 2)
		route = Route.new(Maps.ring(), Town.RING_RADIUS)
		lap_length = route.length
		_place_hazards()
		return
	var pts: Array = CIRCUITS[circuit].points
	# Start in the middle of the last straight so every corner is rounded.
	var start: Vector2 = (pts[pts.size() - 1] + pts[0]) / 2.0
	var loop := PackedVector2Array([start])
	for p: Vector2 in pts:
		loop.append(p)
	loop.append(start)
	route = Route.new(loop, RADIUS)
	lap_length = route.length
	_place_hazards()


func circuit_name() -> String:
	return CIRCUITS[circuit].name if circuit < CIRCUITS.size() else "%s Provincial Road" % Maps.info().short.capitalize()


func weather_name() -> String:
	return WEATHERS[weather]


func _place_hazards() -> void:
	var kinds := ["pothole", "pothole", "manhole", "grate", "plate", "rubble", "pothole"]
	var at := 25.0
	while at < lap_length - 20.0:
		var kind: String = kinds[_rng.randi() % kinds.size()]
		var r: float = {"pothole": _rng.randf_range(0.5, 0.9), "manhole": 0.45, "grate": 0.5, "plate": 1.0, "rubble": 1.3}[kind]
		hazards.append({"kind": kind, "s": at, "x": _rng.randf_range(-LANE_HALF + 0.8, LANE_HALF - 0.8), "r": r})
		at += _rng.randf_range(9.0, 22.0)


## A racer. `cart` is { name, wheel_level, gear_top, gear_pull, brake, condition, motor, ai, skill, tires }.
func add_racer(cart: Dictionary) -> int:
	var level := clampi(int(cart.get("wheel_level", 0)), 0, 3)
	var tires: Array = cart.get("tires", [1.0, 1.0, 1.0, 1.0])
	var tire := 0.0
	for p in tires:
		tire += lerpf(0.55, 1.0, clampf(float(p), 0.0, 1.0))
	tire /= maxf(tires.size(), 1.0)
	var condition := clampf(float(cart.get("condition", 100.0)), 1.0, 100.0)
	# Class speed, plus a small edge for better gears and wheels (at most +6%),
	# minus wear and soft tires. AI rivals vary a little with their skill.
	var edge := 1.0 + clampf((float(cart.get("gear_top", 1.0)) - 1.0) * 0.1 + level * 0.01, 0.0, 0.06)
	if bool(cart.get("ai", true)):
		edge = lerpf(0.94, 1.02, clampf(float(cart.get("skill", 0.9)), 0.0, 1.0))
	var top: float = float(CLASSES[race_class].top) * edge * (0.75 + 0.25 * condition / 100.0) * tire
	var slot := racers.size()
	racers.append({
		"name": str(cart.get("name", "Racer")), "ai": bool(cart.get("ai", true)), "skill": float(cart.get("skill", 0.9)),
		"s": -4.0 - floori(slot / 2.0) * 5.0, "x": -1.6 if slot % 2 == 0 else 1.6, "heading": 0.0, "speed": 0.0,
		"top": top, "pull": float(cart.get("gear_pull", 1.0)), "grip": GRIP[1] * tire * WEATHER_GRIP[weather],
		"brake": Workshop.BRAKES[clampi(int(cart.get("brake", 0)), 0, Workshop.BRAKES.size() - 1)].decel + 1.5,
		"integrity": condition, "finished": false, "time": 0.0, "hits": {}, "events": [], "curbs": 0, "flats": 0,
		"remote": bool(cart.get("remote", false)), "wobble": 0.0,
	})
	return slot


func lap_of(i: int) -> int:
	return clampi(floori(maxf(racers[i].s, 0.0) / lap_length) + 1, 1, laps)


func progress(i: int) -> float:
	return racers[i].s / (lap_length * laps)


## Places, best first (finished racers by time, the rest by distance).
func order() -> Array[int]:
	var out: Array[int] = []
	for i in racers.size():
		out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		var ra: Dictionary = racers[a]
		var rb: Dictionary = racers[b]
		if ra.finished and rb.finished:
			return ra.time < rb.time
		if ra.finished != rb.finished:
			return ra.finished
		return ra.s > rb.s)
	return out


func place_of(i: int) -> int:
	return order().find(i) + 1


func all_done() -> bool:
	return racers.all(func(r: Dictionary) -> bool: return r.finished or r.remote)


## World pose of a racer: { pos, yaw }.
func pose(i: int) -> Dictionary:
	var r: Dictionary = racers[i]
	var at := route.sample(fposmod(r.s, lap_length))
	return {"pos": at.pos + at.right * r.x, "yaw": at.yaw - r.heading}


## The fastest you can take the bend ahead without sliding.
func safe_speed(i: int, ahead := 20.0) -> float:
	var curv := route.max_curvature(fposmod(racers[i].s, lap_length) + 2.0, ahead)
	return INF if curv <= 0.0 else sqrt(racers[i].grip / curv)


func _event(r: Dictionary, text: String) -> void:
	r.events = [{"text": text, "time": 2.0}]


## One tick. `inputs` maps racer index -> [pedal, brake, steer] for
## players; AI racers drive themselves. Remote racers are moved by the net.
func step(delta: float, inputs := {}) -> void:
	if not started:
		return
	elapsed += delta
	for i in racers.size():
		var r: Dictionary = racers[i]
		for e: Dictionary in r.events:
			e.time -= delta
		r.events = r.events.filter(func(e: Dictionary) -> bool: return e.time > 0.0)
		if r.finished or r.remote:
			continue
		var c: Array = inputs.get(i, autopilot(i)) if not r.ai else autopilot(i)
		_drive(r, delta, c[0], c[1], c[2])
		if r.s >= lap_length * laps:
			r.finished = true
			r.time = elapsed
	_bumps()


func _drive(r: Dictionary, delta: float, pedal: float, brake: float, steer: float) -> void:
	var speed: float = r.speed
	var top: float = r.top * (0.6 + 0.4 * r.integrity / 100.0)
	speed += PEDAL * r.pull * clampf(pedal, 0.0, 1.0) * (1.0 - clampf(speed / top, 0.0, 1.0)) * delta
	speed -= r.brake * clampf(brake, 0.0, 1.0) * delta
	speed -= (0.35 + 0.02 * speed * speed) * delta
	speed = maxf(speed, 0.0)
	var curv: float = route.sample(fposmod(r.s, lap_length)).curv
	if r.flats > 0:
		r.wobble += delta * speed
		steer += sin(r.wobble * 2.3) * 0.1 * r.flats
	var yaw_rate := speed * clampf(steer, -1.0, 1.0) * STEER_RATE
	var max_rate: float = r.grip / maxf(speed, 0.1)
	yaw_rate = clampf(yaw_rate, -max_rate, max_rate)
	# Too fast into a corner: the karosa runs wide.
	if speed * speed * absf(curv) > r.grip:
		speed *= 1.0 - 0.25 * delta
		r.x -= signf(curv) * (speed * speed * absf(curv) - r.grip) * 0.25 * delta
		_event(r, "Sliding wide! Brake before the corner")
	r.heading = clampf(r.heading + (yaw_rate - speed * curv) * delta, -0.9, 0.9)
	r.x += speed * sin(r.heading) * delta
	r.s += speed * cos(r.heading) * delta
	if absf(r.x) > LANE_HALF:
		r.x = clampf(r.x, -LANE_HALF, LANE_HALF)
		r.heading *= -0.3
		if speed > 2.0:
			speed *= CURB_PENALTY
			r.curbs += 1
			r.integrity = maxf(r.integrity - 1.5 - speed * 0.3, 5.0)
			_event(r, "Hit the curb!")
	r.speed = speed
	_hazards(r)


func _hazards(r: Dictionary) -> void:
	var at := fposmod(r.s, lap_length)
	for k in hazards.size():
		var h: Dictionary = hazards[k]
		if absf(at - h.s) > h.r + 0.6 or absf(r.x - h.x) > h.r + 0.7:
			continue
		var key := "%d_%d" % [k, floori(r.s / lap_length)]
		if r.hits.has(key):
			continue
		r.hits[key] = true
		var v: float = r.speed
		match h.kind:
			"pothole":
				r.speed *= 0.78
				r.integrity = maxf(r.integrity - 1.0 - v * 0.6, 5.0)
				r.heading += _rng.randf_range(-0.15, 0.15)
				if v > 6.0 and _rng.randf() < 0.18:
					r.flats += 1
					r.grip *= 0.85
					r.top *= 0.9
					_event(r, "Lubak! A flat tire!")
				else:
					_event(r, "Lubak! Pothole")
			"manhole", "grate":
				r.speed *= 0.93
				r.heading += _rng.randf_range(-0.06, 0.06)
			"plate":
				# Steel plates are slippery when wet.
				if weather in [1, 2]:
					r.heading += _rng.randf_range(-0.3, 0.3)
					_event(r, "Slipped on a wet steel plate!")
			"rubble":
				r.speed *= 0.7
				r.integrity = maxf(r.integrity - 2.0 - v * 0.4, 5.0)
				_event(r, "Broken road!")


## Karosas side by side push each other apart and lose a little speed.
func _bumps() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a: Dictionary = racers[i]
			var b: Dictionary = racers[j]
			if a.finished or b.finished:
				continue
			var ds: float = a.s - b.s
			var dx: float = a.x - b.x
			if absf(ds) < BUMP.y and absf(dx) < BUMP.x:
				var push := (BUMP.x - absf(dx)) * 0.5 * (1.0 if dx >= 0.0 else -1.0)
				if not a.remote:
					a.x += push
				if not b.remote:
					b.x -= push
				var behind: Dictionary = b if ds > 0.0 else a
				if not behind.remote:
					behind.speed *= 0.97
				if absf(ds) < BUMP.y * 0.5:
					a.integrity = maxf(a.integrity - 0.05, 5.0)
					b.integrity = maxf(b.integrity - 0.05, 5.0)


## Drives a racer: inside line in corners, around hazards, brakes for bends.
func autopilot(i: int) -> Array:
	var r: Dictionary = racers[i]
	var at := fposmod(r.s, lap_length)
	var curv: float = route.sample(at).curv
	var ahead := route.max_curvature(at + 4.0, 18.0)
	var bend_sign := 0.0
	for look: float in [6.0, 12.0, 18.0]:
		var c: float = route.sample(fposmod(at + look, lap_length)).curv
		if c != 0.0:
			bend_sign = signf(c)
			break
	var want_x := bend_sign * 1.8 if ahead > 0.0 else 0.0
	for k in hazards.size():
		var h: Dictionary = hazards[k]
		var gap: float = h.s - at
		# Rivals don't always see a pothole in time: a chance to overtake.
		if hash([k, i, floori(r.s / lap_length)]) % 100 > int(float(r.skill) * 70.0):
			continue
		if gap > 0.0 and gap < 16.0 and absf(h.x - want_x) < h.r + 1.1:
			want_x = h.x + (h.r + 1.4) * (1.0 if h.x < 0.0 else -1.0)
			break
	want_x = clampf(want_x, -LANE_HALF + 0.6, LANE_HALF - 0.6)
	var want_heading := clampf((want_x - r.x) * 0.22, -0.3, 0.3)
	var steer := clampf(curv / STEER_RATE + (want_heading - r.heading) * 3.0, -1.0, 1.0)
	var safe: float = safe_speed(i) * (0.85 + 0.15 * float(r.skill))
	var brake := clampf((r.speed - safe) * 0.8, 0.0, 1.0)
	return [1.0 if r.speed < safe else 0.0, brake, steer]
