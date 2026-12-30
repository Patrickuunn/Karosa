class_name DerbySim
extends RefCounted
## Soapbox Derby rules with no rendering. Your karosa rolls down a winding
## hill road on gravity alone: heavier carts run faster, tall ones catch
## more wind, soft tires drag, and corners taken too fast slide you into
## the hay bales (a time penalty). The cart never tips over.
## s is metres down the course, x is metres right of the centre line.

const POINTS := [Vector2(0, 0), Vector2(0, -110), Vector2(45, -190), Vector2(20, -290), Vector2(-45, -350), Vector2(-40, -450),
	Vector2(25, -530), Vector2(25, -660)]
const RADIUS := 20.0
## Height of the start above the finish, in metres.
const DROP := 130.0
const LANE_HALF := 3.6
const G := 9.8
const STEER_RATE := 0.3
## The crew push you off: this far, this hard.
const PUSH_DISTANCE := 12.0
const PUSH_ACCEL := 2.2
const BRAKE := 5.5
## Seconds added each time you hit the hay bales.
const BALE_PENALTY := 2.0
## Rolling resistance and side grip (m/s2) for each wheel set:
## bicycle, tricycle, motorcycle, car.
const ROLLING := [0.022, 0.017, 0.014, 0.012]
const GRIP := [4.6, 5.4, 6.0, 7.0]
const FLAT_AT := 0.35

var route: Route
var finish_s := 0.0
var s := 0.0
var x := 0.0
var heading := 0.0
var speed := 0.0
var elapsed := 0.0
var penalty := 0.0
var bales_hit := 0
var finished := false
var sliding := false
var top_speed := 0.0
var integrity := 100.0
## Short messages for the HUD: { text, time }.
var events: Array[Dictionary] = []

var mass := 160.0
var drag := 0.5
var rolling := 0.02
var grip := 5.0
var _tires: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _wobble := 0.0


## cart: { mass, height, covered, wheel_level, tires, condition }.
func _init(cart := {}) -> void:
	route = Route.new(PackedVector2Array(POINTS), RADIUS)
	finish_s = route.length - 12.0
	# Rider included.
	mass = float(cart.get("mass", 120.0)) + 40.0
	var height := float(cart.get("height", 1.0))
	var level := clampi(int(cart.get("wheel_level", 0)), 0, 3)
	var saved: Array = cart.get("tires", [1.0, 1.0, 1.0, 1.0])
	for i in mini(saved.size(), 4):
		_tires[i] = clampf(float(saved[i]), 0.0, 1.0)
	integrity = clampf(float(cart.get("condition", 100.0)), 1.0, 100.0)
	# Wind: tall builds catch more, a smooth shell catches less.
	drag = (0.45 + 0.22 * maxf(height - 1.0, 0.0)) * (0.8 if bool(cart.get("covered", false)) else 1.0)
	rolling = ROLLING[level] / tire_factor() * (1.0 + (100.0 - integrity) / 200.0)
	# Top-heavy carts slide out sooner.
	grip = GRIP[level] * clampf(1.25 - 0.12 * height, 0.7, 1.1) * lerpf(0.6, 1.0, tire_factor())


func tire_factor() -> float:
	var total := 0.0
	for p in _tires:
		total += lerpf(0.45, 1.0, clampf(p, 0.0, 1.0))
	return total / 4.0


func flats() -> int:
	return _tires.filter(func(p: float) -> bool: return p < FLAT_AT).size()


## Height of the road at s: steady downhill with a few rolls.
func height_at(at_s: float) -> float:
	var t := clampf(at_s / route.length, 0.0, 1.0)
	return DROP * (1.0 - t) + 1.2 * sin(at_s / 37.0) * sin(t * PI)


## Downhill slope at s (positive is down).
func slope_at(at_s: float) -> float:
	return (height_at(at_s - 1.0) - height_at(at_s + 1.0)) / 2.0


## World position (y is the road height), yaw and pitch of the cart.
func pose() -> Dictionary:
	var at := route.sample(s)
	var p: Vector3 = at.pos + at.right * x
	p.y = height_at(s)
	return {"pos": p, "yaw": at.yaw - heading, "pitch": atan(slope_at(s))}


## Total time including penalties.
func total_time() -> float:
	return elapsed + penalty


func progress() -> float:
	return clampf(s / finish_s, 0.0, 1.0)


## The fastest you can take the bend ahead without sliding.
func safe_speed(ahead := 22.0) -> float:
	var curv := route.max_curvature(s + 2.0, ahead)
	return INF if curv <= 0.0 else sqrt(grip / curv)


func _event(text: String, seconds := 1.6) -> void:
	for e in events:
		if e.text == text:
			e.time = seconds
			return
	events.append({"text": text, "time": seconds})


## push and brake are 0..1, steer is -1..1 (positive right).
func step(delta: float, push: float, brake: float, steer: float) -> void:
	if finished:
		return
	elapsed += delta
	for e in events:
		e.time -= delta
	events = events.filter(func(e: Dictionary) -> bool: return e.time > 0.0)
	steer = clampf(steer, -1.0, 1.0)
	var accel := G * slope_at(s) - G * rolling - drag * speed * speed / mass * 2.0
	if s < PUSH_DISTANCE:
		accel += PUSH_ACCEL * clampf(push, 0.0, 1.0)
	accel -= BRAKE * clampf(brake, 0.0, 1.0)
	speed = maxf(speed + accel * delta, 0.0)
	top_speed = maxf(top_speed, speed)
	var curv: float = route.sample(s).curv
	# A flat tire wobbles the steering.
	if flats() > 0:
		_wobble += delta * speed
		steer += sin(_wobble * 2.3) * 0.12 * flats()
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
	x += speed * sin(heading) * delta
	s += speed * cos(heading) * delta
	if absf(x) > LANE_HALF:
		x = clampf(x, -LANE_HALF, LANE_HALF)
		heading *= -0.3
		if speed > 2.0:
			bales_hit += 1
			penalty += BALE_PENALTY
			integrity = maxf(integrity - 2.0 - speed * 0.4, 0.0)
			_event("Into the hay bales! +%.0f s" % BALE_PENALTY, 2.0)
		speed *= 0.55
	if s >= finish_s:
		finished = true


## A simple driver for tests and the rival times: holds the centre and
## brakes for bends. `care` below 1 brakes less.
static func autopilot(sim: DerbySim, care := 1.0) -> Array:
	var curv: float = sim.route.sample(sim.s).curv
	var want_heading := clampf(-sim.x * 0.25, -0.3, 0.3)
	var steer := clampf(curv / STEER_RATE + (want_heading - sim.heading) * 3.0, -1.0, 1.0)
	var safe := sim.safe_speed() * 0.95 / maxf(care, 0.01)
	var brake := clampf((sim.speed - safe) * 0.8, 0.0, 1.0) if care > 0.0 else 0.0
	return [1.0, brake, steer]


## Race times for the three rival barangays' soapboxes.
static func rival_times() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rival: Array in [["BRGY. SAN ROQUE", 150.0, 1.0, 0], ["BRGY. MALIGAYA", 210.0, 1.4, 1], ["BRGY. STO. NINO", 260.0, 1.2, 2]]:
		var sim := DerbySim.new({"mass": rival[1], "height": rival[2], "wheel_level": rival[3]})
		var guard := 0
		while not sim.finished and guard < 20000:
			var c := autopilot(sim)
			sim.step(1.0 / 30.0, c[0], c[1], c[2])
			guard += 1
		out.append({"name": rival[0], "time": snappedf(sim.total_time() + 1.5, 0.01)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return out
