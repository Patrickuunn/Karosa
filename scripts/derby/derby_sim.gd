class_name DerbySim
extends RefCounted
## Soapbox Derby rules with no rendering. Your karosa rolls down a winding
## hill road on gravity alone, Red Bull style: obstacles to swerve around,
## ramps that throw you into the air and drops that fall away under you.
## Every race draws a new course from its seed.
##
## Downhill physics: gravity along the slope, rolling resistance and air
## drag (0.5 x air density x drag area x speed squared). Brakes come from
## the save: just your knees on a fixed gear, up to car disc brakes.
## Landing hard can shake parts loose, bend the axle or burst a tire.
## Landing very hard, or hard on a bent axle, breaks the karosa apart.
## s is metres down the course, x is metres right of the centre line, y is
## height.

const RADIUS := 20.0
## Height of the start above the finish, in metres.
const DROP := 130.0
const LANE_HALF := 3.6
const G := 9.8
const AIR_DENSITY := 1.2
const STEER_RATE := 0.3
## The crew push you off: this far, this hard.
const PUSH_DISTANCE := 12.0
const PUSH_ACCEL := 2.2
## Seconds added each time you hit the hay bales or an obstacle.
const BALE_PENALTY := 2.0
const HIT_PENALTY := 3.0
## Rolling resistance (fraction of weight) and side grip (m/s2) for each
## wheel set: bicycle, tricycle, motorcycle, car.
const ROLLING := [0.022, 0.017, 0.014, 0.012]
const GRIP := [4.6, 5.4, 6.0, 7.0]
const FLAT_AT := 0.35
## Landing speeds (m/s, straight into the road): hard, damaging, wreck.
## Ramps and drops have a landing slope after them: land on it and it's
## gentle, fly past it at full speed and you hit the flat hard.
const HARD_LANDING := 5.6
const BAD_LANDING := 7.0
const WRECK_LANDING := 9.5
## A bent axle gives way at a smaller jolt.
const WRECK_BENT := 7.0
## The kicker: this long, rising this high.
## Above this speed (m/s) the karosa shakes: now and then a part works
## loose, more often the faster you go.
const SHAKE_SPEED := 12.5
const SHAKE_CHANCE := 0.05
const RAMP_LENGTH := 2.4
const RAMP_HEIGHT := 0.42
## Landing slopes: [drop, length] after a ramp and after a drop.
const RAMP_LANDING := Vector2(2.2, 16.0)
const DROP_LANDING := Vector2(1.8, 8.0)

var route: Route
var course := 0
var finish_s := 0.0
var s := 0.0
var x := 0.0
var y := 0.0
var vy := 0.0
var airborne := false
var air_time := 0.0
var heading := 0.0
var speed := 0.0
var elapsed := 0.0
var penalty := 0.0
var bales_hit := 0
var obstacles_hit := 0
var jumps := 0
var finished := false
var wrecked := false
var sliding := false
var top_speed := 0.0
var integrity := 100.0
var bent_axle := false
## Parts shaken loose this race (the run removes them from the save).
var parts_lost := 0
var hardest_landing := 0.0
## Every landing this race: (speed, impact).
var landings: PackedVector2Array = []
## Ramps, drops and obstacles: { kind, s, x, half, height, name }.
var features: Array[Dictionary] = []
## Short messages for the HUD: { text, time }.
var events: Array[Dictionary] = []
## Things that happened this frame, for sounds: "landed", "hard", "hit", "wreck", "pop", "loose".
var news: PackedStringArray = []

var mass := 160.0
var drag_area := 0.8
var rolling := 0.02
var grip := 5.0
var brake_decel := 2.4
var _tires: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _wobble := 0.0
var _hit_cooldown := 0.0
var _shake_cooldown := 0.0
var _rattle_in := 0.0
## Which wheels burst this race (front left, front right, rear left, rear right).
var burst: Array[bool] = [false, false, false, false]
## Which axle bent: "front", "rear" or "".
var bent_which := ""
var _rng := RandomNumberGenerator.new()


## cart: { mass, height, covered, wheel_level, tires, condition, brake, bent_axle, parts }.
func _init(cart := {}, course_seed := 1) -> void:
	course = course_seed
	_rng.seed = hash([course_seed, 77])
	route = Route.new(course_points(course_seed), RADIUS)
	finish_s = route.length - 12.0
	_place_features()
	# Rider included.
	mass = float(cart.get("mass", 120.0)) + 40.0
	var height := float(cart.get("height", 1.0))
	var level := clampi(int(cart.get("wheel_level", 0)), 0, 3)
	var saved: Array = cart.get("tires", [1.0, 1.0, 1.0, 1.0])
	for i in mini(saved.size(), 4):
		_tires[i] = clampf(float(saved[i]), 0.0, 1.0)
	integrity = clampf(float(cart.get("condition", 100.0)), 1.0, 100.0)
	bent_axle = bool(cart.get("bent_axle", false))
	brake_decel = float(Workshop.BRAKES[clampi(int(cart.get("brake", 0)), 0, Workshop.BRAKES.size() - 1)].decel)
	# Wind: tall builds catch more, a smooth shell catches less.
	drag_area = (0.75 + 0.35 * maxf(height - 1.0, 0.0)) * (0.8 if bool(cart.get("covered", false)) else 1.0)
	rolling = ROLLING[level] / tire_factor() * (1.0 + (100.0 - integrity) / 200.0)
	# Top-heavy carts slide out sooner.
	grip = GRIP[level] * clampf(1.25 - 0.12 * height, 0.7, 1.1) * lerpf(0.6, 1.0, tire_factor())
	# A wet road grips less.
	if bool(cart.get("wet", false)):
		grip *= 0.8
	y = ground_at(0.0)


## A winding hill road, different for every seed: about 650 m long.
## Each map's hill has its own character: Baguyo zig-zags in tight
## switchbacks, Bakolod runs long and fast, Dabao sweeps in wide S-bends.
static func course_points(course_seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([course_seed, 11])
	var style: Dictionary = {"baguio": {"legs": 9, "step": Vector2(50.0, 65.0), "swing": 70.0}, "bacolod": {"legs": 4, "step": Vector2(130.0, 160.0), "swing": 35.0},
		"davao": {"legs": 6, "step": Vector2(80.0, 105.0), "swing": 80.0}}.get(Maps.current, {"legs": 6, "step": Vector2(75.0, 100.0), "swing": 55.0})
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, -100)])
	var px := 0.0
	var pz := -100.0
	for k in int(style.legs):
		pz -= rng.randf_range(style.step.x, style.step.y)
		var swing: float = style.swing
		if Maps.current == "baguio":
			# Switchbacks: alternate hard left and hard right.
			px = (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(40.0, 70.0)
			pts.append(Vector2(px, pz))
			continue
		var nx := clampf(px + rng.randf_range(-swing, swing), -90.0, 90.0)
		if absf(nx - px) < 18.0:
			nx = px + (25.0 if nx >= px else -25.0)
		px = clampf(nx, -90.0, 90.0)
		pts.append(Vector2(px, pz))
	pts.append(Vector2(px, pz - 110.0))
	return pts


## Obstacles to swerve around on the straights, two or three ramps and a
## drop. Nothing goes inside a bend or too near the start and finish.
func _place_features() -> void:
	var names := ["hay bales", "tire stack", "oil drums", "traffic cones", "a bamboo gate"]
	var at := 70.0
	var kinds := ["chicane", "ramp", "chicane", "drop", "ramp", "chicane", "ramp", "chicane"]
	var k := 0
	while at < finish_s - 60.0 and k < kinds.size():
		var straight := route.max_curvature(at - 8.0, 30.0) < 0.02
		if not straight:
			at += 10.0
			continue
		match kinds[k]:
			"chicane":
				# Two obstacles on opposite sides: a quick left-right.
				var side := 1.0 if _rng.randf() < 0.5 else -1.0
				for j in 2:
					features.append({"kind": "obstacle", "s": at + j * 14.0, "x": side * 1.6,
						"half": 1.7, "height": 0.9, "name": names[_rng.randi() % names.size()]})
					side = -side
				at += 28.0
			"ramp":
				features.append({"kind": "ramp", "s": at, "x": 0.0, "half": LANE_HALF, "height": RAMP_HEIGHT, "name": "ramp",
					"land": RAMP_LANDING.x, "land_len": RAMP_LANDING.y})
				at += RAMP_LANDING.y
			"drop":
				var depth := _rng.randf_range(0.9, 1.1) * DROP_LANDING.x
				features.append({"kind": "drop", "s": at, "x": 0.0, "half": LANE_HALF, "height": depth, "name": "drop",
					"land": depth, "land_len": DROP_LANDING.y})
				at += DROP_LANDING.y
		k += 1
		at += _rng.randf_range(45.0, 70.0)
	# Potholes and stretches of broken road between the big features.
	at = 50.0
	while at < finish_s - 30.0:
		var clear := features.all(func(f: Dictionary) -> bool: return absf(f.s - at) > 12.0)
		if clear:
			if _rng.randf() < 0.65:
				features.append({"kind": "pothole", "s": at, "x": _rng.randf_range(-2.8, 2.8), "half": _rng.randf_range(0.5, 0.85), "height": 0.0, "name": "pothole"})
			else:
				features.append({"kind": "cracks", "s": at, "x": 0.0, "half": LANE_HALF, "height": 0.0, "name": "broken road", "length": _rng.randf_range(4.0, 7.0)})
		at += _rng.randf_range(18.0, 34.0)


func tire_factor() -> float:
	var total := 0.0
	for p in _tires:
		total += lerpf(0.45, 1.0, clampf(p, 0.0, 1.0))
	return total / 4.0


func flats() -> int:
	return _tires.filter(func(p: float) -> bool: return p < FLAT_AT).size()


func tires() -> Array[float]:
	return _tires.duplicate()


## Height of the hill at s: steady downhill with a few rolls, lower after
## every drop. Ramps aren't included (see `ground_at`).
func height_at(at_s: float) -> float:
	var t := clampf(at_s / route.length, 0.0, 1.0)
	var h := DROP * (1.0 - t) + 1.2 * sin(at_s / 37.0) * sin(t * PI)
	for f in features:
		if (f.kind == "ramp" or f.kind == "drop") and at_s > f.s:
			# The landing slope, then the road carries on lower.
			h -= f.land * clampf((at_s - f.s) / f.land_len, 0.0, 1.0)
	return h


## The surface you ride on: the hill plus any ramp at s.
func ground_at(at_s: float, at_x := 0.0) -> float:
	var h := height_at(at_s)
	for f in features:
		if f.kind == "ramp" and at_s > f.s - RAMP_LENGTH and at_s < f.s and absf(at_x) <= f.half:
			h += f.height * (at_s - (f.s - RAMP_LENGTH)) / RAMP_LENGTH
	return h


## Downhill slope at s (positive is down).
func slope_at(at_s: float) -> float:
	return (height_at(at_s - 1.0) - height_at(at_s + 1.0)) / 2.0


## World position, yaw and pitch of the cart.
func pose() -> Dictionary:
	var at := route.sample(s)
	var p: Vector3 = at.pos + at.right * x
	p.y = y
	var pitch := atan(slope_at(s))
	if airborne:
		pitch = clampf(atan2(-vy, maxf(speed, 1.0)), -0.6, 0.6)
	elif _on_ramp():
		pitch = atan(slope_at(s)) - 0.15
	return {"pos": p, "yaw": at.yaw - heading, "pitch": pitch}


func _on_ramp() -> bool:
	return ground_at(s, x) > height_at(s) + 0.02


## Total time including penalties.
func total_time() -> float:
	return elapsed + penalty


func progress() -> float:
	return clampf(s / finish_s, 0.0, 1.0)


## The fastest you can take the bend ahead without sliding.
func safe_speed(ahead := 22.0) -> float:
	var curv := route.max_curvature(s + 2.0, ahead)
	return INF if curv <= 0.0 else sqrt(grip / curv)


## The next ramp or drop within `ahead` metres, or {}.
func jump_ahead(ahead := 40.0) -> Dictionary:
	for f in features:
		if (f.kind == "ramp" or f.kind == "drop") and f.s > s and f.s - s < ahead:
			return f
	return {}


## The next obstacle within `ahead` metres, or {}.
func obstacle_ahead(ahead := 30.0) -> Dictionary:
	for f in features:
		if (f.kind == "obstacle" or f.kind == "pothole") and f.s > s - 1.0 and f.s - s < ahead:
			return f
	return {}


func _event(text: String, seconds := 1.6) -> void:
	for e in events:
		if e.text == text:
			e.time = seconds
			return
	events.append({"text": text, "time": seconds})


## push and brake are 0..1, steer is -1..1 (positive right).
func step(delta: float, push: float, brake: float, steer: float) -> void:
	news.clear()
	if finished:
		return
	elapsed += delta
	_hit_cooldown -= delta
	for e in events:
		e.time -= delta
	events = events.filter(func(e: Dictionary) -> bool: return e.time > 0.0)
	steer = clampf(steer, -1.0, 1.0)
	if airborne:
		_fly(delta)
	else:
		_roll(delta, push, brake, steer)
	_check_obstacles()
	if s >= finish_s:
		finished = true


func _roll(delta: float, push: float, brake: float, steer: float) -> void:
	var theta := atan(slope_at(s))
	var accel := G * sin(theta) - G * cos(theta) * rolling - 0.5 * AIR_DENSITY * drag_area * speed * speed / mass
	if s < PUSH_DISTANCE:
		accel += PUSH_ACCEL * clampf(push, 0.0, 1.0)
	# Brakes can't stop harder than the tires grip.
	accel -= minf(brake_decel, grip * 1.3) * clampf(brake, 0.0, 1.0)
	speed = maxf(speed + accel * delta, 0.0)
	top_speed = maxf(top_speed, speed)
	var curv: float = route.sample(s).curv
	# A flat tire wobbles the steering; a bent axle pulls to one side.
	if flats() > 0:
		_wobble += delta * speed
		steer += sin(_wobble * 2.3) * 0.12 * flats()
	if bent_axle:
		steer += 0.12
	# Flat out, the whole karosa shakes and parts can work loose.
	_shake_cooldown -= delta
	if speed > SHAKE_SPEED and _shake_cooldown <= 0.0 and _rng.randf() < (speed - SHAKE_SPEED) * SHAKE_CHANCE * delta:
		_shake_cooldown = 3.0
		parts_lost += 1
		news.append("loose")
		integrity = maxf(integrity - 2.0, 1.0)
		_event("Too fast! Something rattled loose", 2.2)
	# The tires can only turn the cart so hard: too fast into a bend and it
	# runs wide toward the hay bales, however much you steer.
	var yaw_rate := speed * steer * STEER_RATE
	var max_rate := grip / maxf(speed, 0.1)
	sliding = absf(yaw_rate) > max_rate or speed * speed * absf(curv) > grip
	yaw_rate = clampf(yaw_rate, -max_rate, max_rate)
	if sliding and speed > 3.0:
		speed *= 1.0 - 0.15 * delta
		_event("Sliding! Brake before the bend")
	heading = clampf(heading + (yaw_rate - speed * curv) * delta, -0.8, 0.8)
	var old_ground := ground_at(s, x)
	x += speed * sin(heading) * delta
	s += speed * cos(heading) * delta
	_bales()
	var ground := ground_at(s, x)
	var ground_rate := (ground - old_ground) / delta
	# Off the lip of a ramp or the edge of a drop: the road falls away faster
	# than gravity pulls you down, so you fly.
	var lip := ground_rate < vy - G * delta * 1.5 and speed > 4.0
	if lip:
		airborne = true
		air_time = 0.0
		jumps += 1
		_event("Airborne!", 1.2)
		y = old_ground + vy * delta
	else:
		vy = ground_rate
		y = ground


func _fly(delta: float) -> void:
	air_time += delta
	vy -= G * delta
	y += vy * delta
	s += speed * cos(heading) * delta
	x += speed * sin(heading) * delta
	speed = maxf(speed - 0.5 * AIR_DENSITY * drag_area * speed * speed / mass * delta, 0.0)
	_bales()
	var ground := ground_at(s, x)
	if y > ground:
		return
	# Landing: how hard you hit is your speed straight into the road.
	var slope_rate := (ground_at(s + 0.5, x) - ground_at(s - 0.5, x)) * speed * cos(heading)
	var impact := maxf(slope_rate - vy, 0.0)
	airborne = false
	y = ground
	vy = slope_rate
	hardest_landing = maxf(hardest_landing, impact)
	landings.append(Vector2(speed, impact))
	_land(impact)


## What a landing does to the karosa.
func _land(impact: float) -> void:
	news.append("landed")
	if impact >= (WRECK_BENT if bent_axle else WRECK_LANDING):
		wrecked = true
		finished = true
		integrity = 0.0
		news.append("wreck")
		_event("CRASH! The karosa breaks apart!", 4.0)
		return
	if impact < HARD_LANDING:
		return
	news.append("hard")
	var harm := (impact - HARD_LANDING) * 4.0 + 2.0
	integrity = maxf(integrity - harm, 1.0)
	speed *= 0.85
	var text := "Hard landing!"
	if impact >= BAD_LANDING or _rng.randf() < (impact - HARD_LANDING) / (BAD_LANDING - HARD_LANDING) * 0.5:
		parts_lost += 1
		news.append("loose")
		text += " A part shook loose!"
	if impact >= BAD_LANDING:
		if not bent_axle and _rng.randf() < 0.6:
			bent_axle = true
			# A nose-down landing bends the front axle, a flat one the rear.
			bent_which = "front" if atan2(-vy, maxf(speed, 1.0)) > 0.25 else "rear"
			text += " The %s axle bent!" % bent_which
	# Every wheel takes the hit: each can burst on its own.
	var chance := clampf((impact - HARD_LANDING) / (WRECK_LANDING - HARD_LANDING), 0.0, 1.0) * 0.4
	var popped := 0
	for i in 4:
		if _tires[i] >= FLAT_AT and _rng.randf() < chance * (1.2 if i < 2 else 0.9):
			_tires[i] = 0.0
			burst[i] = true
			popped += 1
	if popped > 0:
		news.append("pop")
		text += " %s burst!" % ("A tire" if popped == 1 else "%d tires" % popped)
	_event(text, 2.5)


func _bales() -> void:
	if absf(x) <= LANE_HALF:
		return
	x = clampf(x, -LANE_HALF, LANE_HALF)
	heading *= -0.3
	if speed > 2.0:
		bales_hit += 1
		penalty += BALE_PENALTY
		integrity = maxf(integrity - 2.0 - speed * 0.4, 1.0)
		news.append("bale")
		_event("Into the hay bales! +%.0f s" % BALE_PENALTY, 2.0)
	speed *= 0.55


func _check_obstacles() -> void:
	if _hit_cooldown > 0.0 or (airborne and y > height_at(s) + 0.9):
		return
	_rattle_in -= 1.0 / 60.0
	for f in features:
		if airborne:
			break
		if f.kind == "pothole" and absf(s - f.s) < f.half and absf(x - f.x) < f.half:
			_hit_cooldown = 0.6
			integrity = maxf(integrity - 1.0 - speed * 0.4, 1.0)
			speed *= 0.86
			news.append("hit")
			if speed > 10.0 and _rng.randf() < 0.35:
				parts_lost += 1
				news.append("loose")
			if speed > 9.0 and _rng.randf() < 0.25:
				var i := _rng.randi() % 4
				if _tires[i] >= FLAT_AT:
					_tires[i] = 0.0
					burst[i] = true
					news.append("pop")
			_event("Lubak! Pothole", 1.6)
			return
		if f.kind == "cracks" and s > f.s and s < f.s + f.length:
			if _rattle_in <= 0.0:
				_rattle_in = 0.3
				speed *= 0.97
				integrity = maxf(integrity - 0.3, 1.0)
				news.append("rattle")
				if speed > 12.0 and _rng.randf() < 0.12:
					parts_lost += 1
					news.append("loose")
				_event("Broken road! Rattling", 1.0)
	for f in features:
		if f.kind == "obstacle" and absf(s - f.s) < 0.9 and absf(x - f.x) < f.half:
			_hit_cooldown = 1.0
			obstacles_hit += 1
			penalty += HIT_PENALTY
			integrity = maxf(integrity - 4.0 - speed * 0.6, 1.0)
			news.append("hit")
			if speed > 9.0:
				parts_lost += 1
				news.append("loose")
			if speed > 12.0 and _rng.randf() < 0.4:
				var i := _rng.randi() % 4
				_tires[i] = 0.0
				burst[i] = true
				news.append("pop")
			# A big hit at speed: the axle bends, or a bent one gives way.
			if speed > 13.0:
				if bent_axle and _rng.randf() < 0.5:
					wrecked = true
					finished = true
					integrity = 0.0
					news.append("wreck")
					_event("CRASH! The karosa breaks apart!", 4.0)
					return
				elif not bent_axle and _rng.randf() < 0.4:
					bent_axle = true
					bent_which = "front"
			speed *= 0.45
			x += signf(x - f.x + 0.01) * 0.8
			_event("Smashed through the %s! +%.0f s" % [f.name, HIT_PENALTY], 2.2)
			return


## A simple driver for tests and the rival times: swerves round obstacles,
## brakes for bends and slows for ramps. `care` below 1 brakes less.
static func autopilot(sim: DerbySim, care := 1.0) -> Array:
	var curv: float = sim.route.sample(sim.s).curv
	var want_x := 0.0
	var obstacle := sim.obstacle_ahead(26.0)
	if not obstacle.is_empty():
		want_x = -signf(obstacle.x) * 2.2 if absf(obstacle.x) > 0.1 else 2.2
	var want_heading := clampf((want_x - sim.x) * 0.25, -0.35, 0.35)
	var steer := clampf(curv / STEER_RATE + (want_heading - sim.heading) * 3.0, -1.0, 1.0)
	var safe := sim.safe_speed() * 0.95 / maxf(care, 0.01)
	var jump := sim.jump_ahead(45.0)
	if not jump.is_empty() and care > 0.0:
		safe = minf(safe, 13.0 / care)
	var brake := clampf((sim.speed - safe) * 0.8, 0.0, 1.0) if care > 0.0 else 0.0
	return [1.0, brake, steer]


const RIVALS := [["BRGY. %s", 150.0, 1.0, 0, 3], ["BRGY. %s", 210.0, 1.4, 1, 2], ["BRGY. %s", 260.0, 1.2, 2, 4]]


## Race times for the three rival barangays' soapboxes on this course.
static func rival_times(course_seed := 1, names := PackedStringArray(), wet := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if names.is_empty():
		names = RivalNames.pick(3, course_seed)
	for k in RIVALS.size():
		var rival: Array = RIVALS[k]
		var sim := DerbySim.new({"mass": rival[1], "height": rival[2], "wheel_level": rival[3], "brake": rival[4], "wet": wet}, course_seed)
		var guard := 0
		while not sim.finished and guard < 20000:
			var c := autopilot(sim)
			sim.step(1.0 / 30.0, c[0], c[1], c[2])
			guard += 1
		out.append({"name": rival[0] % names[k], "time": snappedf(sim.total_time() + 1.5, 0.01), "mass": rival[1], "wheel_level": rival[3]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return out
