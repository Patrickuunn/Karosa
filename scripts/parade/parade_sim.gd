class_name ParadeSim
extends RefCounted
## Parade rules with no rendering. The float sways but never tips over;
## heavy swaying, potholes and crashes wear its integrity down instead, and
## it breaks down at zero.
## The float drives along the route:
## s is metres along the street, x is metres right of the centre line.
## Call step() every physics frame.

const CRUISE := 4.6
const MAX_SPEED := 7.0
const LANE_HALF := 3.3
const FLOAT_LENGTH := 5.0
const FLOW_GAP := Vector2(4.0, 12.0)
const STEER_RATE := 0.3
const WHEEL_X := 1.0
## Difficulty knobs.
const LEAN_GAIN := 5.5
const POTHOLE_KICK := 55.0
const BALANCE_POWER := 70.0
const JUDGE_REACH := 14.0
const TIME_LIMIT := 240.0
## Most the deck visibly tilts, in degrees.
const MAX_VISUAL_LEAN := 7.0

var route: Route
var finish_s := 0.0
var potholes: Array[Dictionary] = []
var judge_s: Array[float] = []
var gusts: Array[Vector3] = []

var elapsed := 0.0
var s := 0.0
var x := 0.0
## Heading relative to the street, positive to the right.
var heading := 0.0
var speed := 0.0
var lean := 0.0
var lean_speed := 0.0
var flow := 70.0
var integrity := 100.0
var hype := 0.0
var tip_limit := 30.0
var lead_s := 0.0
var lead_speed := CRUISE
var follow_s := 0.0
var finished := false
var wiped_out := false
var scraping := false
var performing := false
## Slot ids of props that broke off. Only cosmetics are affected.
var lost_slots: Array[StringName] = []
## Hype earned in front of each judge stand.
var judge_hype: Array[float] = []
var potholes_hit := 0
## Short messages for the HUD: { text, time }.
var events: Array[Dictionary] = []

var _stats: BuildStats
var _breakable: Array[SlotDef] = []
var _hit: Dictionary = {}
var _flow_total := 0.0
var _wheel_level := 0
var _covered := false


func _init(grid: SlotGrid, stats: BuildStats, layout: Dictionary, wheel_level := 0, start_integrity := 100.0, covered := false) -> void:
	_stats = stats
	_wheel_level = wheel_level
	_covered = covered
	integrity = clampf(start_integrity, 1.0, 100.0)
	route = layout.route
	finish_s = layout.finish_s
	potholes = layout.potholes
	judge_s = layout.judge_s
	gusts = layout.gusts
	s = Town.PARADE_START_S
	lead_s = s + FLOAT_LENGTH + 8.0
	follow_s = s - FLOAT_LENGTH - 8.0
	judge_hype.resize(judge_s.size())
	judge_hype.fill(0.0)
	tip_limit = clampf(stats.tip_angle_deg * 0.6, 12.0, 40.0) + [0.0, 4.0, 5.0, 6.0][clampi(wheel_level, 0, 3)]
	for slot in grid.chassis.slots:
		# Walls and the roof are bolted on; only decorations can break off.
		if not grid.placement(slot.id).is_empty() and slot.socket != SlotDef.Socket.PANEL:
			_breakable.append(slot)
	# Highest props break first.
	_breakable.sort_custom(func(a: SlotDef, b: SlotDef) -> bool: return a.local_pos.y > b.local_pos.y)


## Top-heavy floats rock more: 0.5 for a bare cart, up to 2.
func height_factor() -> float:
	return clampf(_stats.com.y + maxf(_stats.height - 2.5, 0.0) * 0.4, 0.5, 2.0)


func max_speed() -> float:
	return MAX_SPEED + [0.0, 1.2, 1.6, 2.0][clampi(_wheel_level, 0, 3)]


func gap() -> float:
	return lead_s - s - FLOAT_LENGTH


func follow_gap() -> float:
	return s - follow_s - FLOAT_LENGTH


func progress() -> float:
	return clampf((s - Town.PARADE_START_S) / (finish_s - Town.PARADE_START_S), 0.0, 1.0)


func judge_index() -> int:
	for i in judge_s.size():
		if absf(s - judge_s[i]) < JUDGE_REACH:
			return i
	return -1


func in_judge_zone() -> bool:
	return judge_index() >= 0


## Sharpest bend in the next stretch, for the "corner ahead" warning.
func corner_ahead(distance := 18.0) -> float:
	return route.max_curvature(s + 2.0, distance)


func gust_at(at_s: float) -> float:
	for g in gusts:
		if at_s >= g.x and at_s < g.y:
			return g.z
	return 0.0


func gust_ahead(distance := 15.0) -> float:
	return gust_at(s + distance) if gust_at(s) == 0.0 else 0.0


## How far the deck visibly leans, in degrees (positive is right).
func visual_lean() -> float:
	return clampf(lean / tip_limit, -1.0, 1.0) * MAX_VISUAL_LEAN


## World position and yaw of the player's float.
func pose() -> Dictionary:
	var at := route.sample(s)
	return {"pos": at.pos + at.right * x, "yaw": at.yaw - heading}


## throttle, steer and balance are -1..1. Positive steer and balance are right.
func step(delta: float, throttle: float, steer: float, perform: bool, balance := 0.0) -> void:
	if finished:
		return
	elapsed += delta
	performing = perform
	for e in events:
		e.time -= delta
	events = events.filter(func(e: Dictionary) -> bool: return e.time > 0.0)
	_step_drive(delta, clampf(throttle, -1.0, 1.0), clampf(steer, -1.0, 1.0))
	_step_convoy(delta)
	_step_potholes()
	_step_sway(delta, clampf(steer, -1.0, 1.0), perform, clampf(balance, -1.0, 1.0))
	_step_damage(delta)
	_step_score(delta, perform)
	if integrity <= 0.0:
		wiped_out = true
		finished = true
		_event("Your karosa broke down!")
	elif s >= finish_s:
		finished = true
	elif elapsed >= TIME_LIMIT:
		finished = true
		_event("Time's up!")


func average_flow() -> float:
	return _flow_total / maxf(elapsed, 0.001)


func final_score() -> int:
	if wiped_out:
		return roundi(hype * 0.5)
	return roundi(hype + integrity * 2.0 + average_flow())


func _event(text: String, seconds := 2.0) -> void:
	for e in events:
		if e.text == text:
			e.time = seconds
			return
	events.append({"text": text, "time": seconds})


func _step_drive(delta: float, throttle: float, steer: float) -> void:
	var accel: float = 3.0 * 180.0 / maxf(_stats.total_mass, 180.0) * [1.0, 1.15, 1.2, 1.15][clampi(_wheel_level, 0, 3)]
	if throttle >= 0.0:
		speed += throttle * accel * delta
	else:
		speed += throttle * 5.0 * delta
	speed -= speed * 0.08 * delta
	speed = clampf(speed, 0.0, max_speed())
	var curv: float = route.sample(s).curv
	var yaw_rate := speed * steer * STEER_RATE
	heading = clampf(heading + (yaw_rate - speed * curv) * delta, -0.9, 0.9)
	x += speed * sin(heading) * delta
	s += speed * cos(heading) * delta
	scraping = absf(x) > LANE_HALF
	if scraping:
		x = clampf(x, -LANE_HALF, LANE_HALF)
		heading *= 0.6
		speed *= 1.0 - 1.8 * delta
		integrity -= 5.0 * delta * (0.4 + speed / CRUISE)
		hype = maxf(hype - 4.0 * delta, 0.0)
		lean_speed -= signf(x) * 30.0 * delta
		_event("Scraping the curb!")


func _step_convoy(delta: float) -> void:
	var target := CRUISE + 0.6 * sin(elapsed * 0.4)
	if route.max_curvature(lead_s + 2.0, 12.0) > 0.0:
		target = 3.2
	if lead_s > route.length - 6.0:
		target = 0.0
	lead_speed = move_toward(lead_speed, target, 1.5 * delta)
	lead_s += lead_speed * delta
	if gap() < 0.6:
		s = lead_s - FLOAT_LENGTH - 0.6
		if speed > lead_speed + 0.5:
			integrity -= 6.0
			_event("Bumped the float ahead!")
		speed = minf(speed, lead_speed * 0.5)
	# The float behind keeps its distance and honks when you dawdle.
	var behind_target := minf(CRUISE + 0.5, maxf(0.0, (follow_gap() - 7.0) * 0.8 + speed))
	follow_s = minf(follow_s + behind_target * delta, s - FLOAT_LENGTH - 2.0)
	var in_flow := gap() >= FLOW_GAP.x and gap() <= FLOW_GAP.y
	flow = clampf(flow + (10.0 if in_flow else -12.0) * delta, 0.0, 100.0)
	if follow_gap() < 2.5 and speed < 1.0:
		flow = maxf(flow - 4.0 * delta, 0.0)
		_event("The float behind is honking at you!")
	_flow_total += flow * delta


func _step_potholes() -> void:
	for i in potholes.size():
		if _hit.has(i):
			continue
		var hole := potholes[i]
		if absf(s - hole.s) > hole.r + 0.3:
			continue
		var side := 0.0
		if absf(x + WHEEL_X - hole.x) < hole.r * 0.7:
			side = 1.0
		elif absf(x - WHEEL_X - hole.x) < hole.r * 0.7:
			side = -1.0
		if side == 0.0:
			continue
		_hit[i] = true
		potholes_hit += 1
		var force := 0.5 + speed / CRUISE
		lean_speed += side * POTHOLE_KICK * height_factor() * force
		integrity -= 4.0 * force
		hype = maxf(hype - 3.0, 0.0)
		speed *= 0.8
		_event("Pothole! Lubak!")


func _step_sway(delta: float, steer: float, perform: bool, balance: float) -> void:
	var tall := height_factor()
	var turning := speed * speed * steer * STEER_RATE
	var push := -turning * LEAN_GAIN * tall
	push += gust_at(s) * tall
	push += _stats.com.x * 40.0
	if perform:
		push += 22.0 * sin(elapsed * 4.0) * tall
	push += balance * BALANCE_POWER
	var stiffness := 2.0 + _stats.tip_angle_deg / 20.0 + (1.0 if _wheel_level > 0 else 0.0)
	var damping := 1.6 + (0.4 if _wheel_level > 0 else 0.0)
	lean_speed += (push - stiffness * lean - damping * lean_speed) * delta
	lean = clampf(lean + lean_speed * delta, -tip_limit * 1.3, tip_limit * 1.3)
	if gust_at(s) != 0.0:
		_event("Crosswind! Lean into it (%s/%s)" % [Keys.key_name("lean_left"), Keys.key_name("lean_right")], 1.0)


func _step_damage(delta: float) -> void:
	var strain := absf(lean) / tip_limit
	if strain > 0.6:
		integrity -= (strain - 0.6) * 30.0 * delta * 60.0 / (60.0 + _stats.integrity) * (0.7 if _covered else 1.0)
		_event("It's swaying too much! Steady it", 0.5)
	integrity = maxf(integrity, 0.0)
	# One prop falls off for every 25 integrity lost.
	var should_be_lost := mini(int((100.0 - integrity) / 25.0), _breakable.size())
	while lost_slots.size() < should_be_lost:
		lost_slots.append(_breakable[lost_slots.size()].id)
		_event("A prop fell off!")


func _step_score(delta: float, perform: bool) -> void:
	var intact := 1.0
	if not _breakable.is_empty():
		intact -= 0.6 * lost_slots.size() / _breakable.size()
	var rate := (2.0 + _stats.hype / 10.0) * intact * flow / 100.0
	var judge := judge_index()
	if judge >= 0:
		rate *= 2.0
	if perform and speed < 6.0:
		rate *= 1.6
	hype += rate * delta
	if judge >= 0:
		judge_hype[judge] += rate * delta
