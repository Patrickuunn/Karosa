class_name ParadeSim
extends RefCounted
## Parade rules with no rendering. Call step() every physics frame.
## Positive lean is to the right.

const DURATION := 75.0
const CRUISE_SPEED := 4.0
const MAX_SPEED := 7.0
const FLOW_GAP := Vector2(6.0, 14.0)
const WARNING_TIME := 2.0
## Difficulty knobs.
const PUSH_SCALE := 3.0
const BALANCE_POWER := 150.0

## Road events: when they start (s), how long (s), sideways push (deg/s^2).
const EVENTS: Array[Dictionary] = [
	{"at": 6.0, "time": 3.0, "push": 45.0, "name": "Curve"},
	{"at": 14.0, "time": 0.6, "push": -120.0, "name": "Pothole"},
	{"at": 21.0, "time": 4.0, "push": -55.0, "name": "Curve"},
	{"at": 31.0, "time": 3.0, "push": 50.0, "name": "Crosswind"},
	{"at": 39.0, "time": 0.6, "push": 140.0, "name": "Pothole"},
	{"at": 46.0, "time": 4.0, "push": 65.0, "name": "Curve"},
	{"at": 56.0, "time": 3.0, "push": -60.0, "name": "Crosswind"},
	{"at": 64.0, "time": 0.6, "push": -150.0, "name": "Pothole"},
	{"at": 68.0, "time": 4.0, "push": -60.0, "name": "Curve"},
]
## Judge stands as [start, end] in seconds.
const JUDGE_ZONES: Array[Vector2] = [Vector2(10, 18), Vector2(34, 43), Vector2(60, 72)]

var elapsed := 0.0
var speed := CRUISE_SPEED
var gap := 10.0
var lean := 0.0
var lean_speed := 0.0
var flow := 70.0
var integrity := 100.0
var hype := 0.0
var tip_limit := 30.0
var finished := false
var wiped_out := false
## Slot ids of props that broke off. Only cosmetics are affected.
var lost_slots: Array[StringName] = []

var _stats: BuildStats
var _breakable: Array[SlotDef] = []


func _init(grid: SlotGrid, stats: BuildStats) -> void:
	_stats = stats
	tip_limit = clampf(stats.tip_angle_deg * 0.6, 12.0, 40.0)
	for slot in grid.chassis.slots:
		if not grid.placement(slot.id).is_empty():
			_breakable.append(slot)
	# Highest props break first.
	_breakable.sort_custom(func(a: SlotDef, b: SlotDef) -> bool: return a.local_pos.y > b.local_pos.y)


func lead_speed() -> float:
	return CRUISE_SPEED + 1.2 * sin(elapsed * 0.35)


func active_event() -> Dictionary:
	for event in EVENTS:
		if elapsed >= event.at and elapsed < event.at + event.time:
			return event
	return {}


func upcoming_event() -> Dictionary:
	for event in EVENTS:
		if elapsed < event.at and elapsed >= event.at - WARNING_TIME:
			return event
	return {}


func in_judge_zone() -> bool:
	return JUDGE_ZONES.any(func(z: Vector2) -> bool: return elapsed >= z.x and elapsed < z.y)


## throttle and balance are -1..1. Positive balance pushes the lean right.
func step(delta: float, throttle: float, balance: float, perform: bool) -> void:
	if finished:
		return
	elapsed += delta
	_step_speed(delta, throttle)
	_step_sway(delta, balance, perform)
	_step_damage(delta)
	_step_score(delta, perform)
	if absf(lean) >= tip_limit or integrity <= 0.0:
		wiped_out = true
		finished = true
	elif elapsed >= DURATION:
		finished = true


func final_score() -> int:
	return roundi(hype * (0.5 if wiped_out else 1.0) + (0.0 if wiped_out else integrity * 2.0))


func _step_speed(delta: float, throttle: float) -> void:
	var acceleration := 3.0 * 180.0 / maxf(_stats.total_mass, 180.0)
	speed = clampf(speed + clampf(throttle, -1.0, 1.0) * acceleration * delta, 0.0, MAX_SPEED)
	gap += (lead_speed() - speed) * delta
	if gap < 2.0:
		gap = 2.0
		speed *= 0.5
		integrity -= 8.0
	var in_flow := gap >= FLOW_GAP.x and gap <= FLOW_GAP.y
	flow = clampf(flow + (10.0 if in_flow else -15.0) * delta, 0.0, 100.0)


func _step_sway(delta: float, balance: float, perform: bool) -> void:
	var height_factor := clampf(_stats.com.y, 0.5, 2.0)
	var push := 0.0
	var event := active_event()
	if not event.is_empty():
		push = event.push * PUSH_SCALE * height_factor * (0.5 + 0.5 * speed / CRUISE_SPEED)
	push += _stats.com.x * 40.0  # A lopsided build leans all the time.
	if perform:
		push += 25.0 * sin(elapsed * 4.0) * height_factor
	var stiffness := 2.0 + _stats.tip_angle_deg / 20.0
	lean_speed += (push + clampf(balance, -1.0, 1.0) * BALANCE_POWER - stiffness * lean - 1.6 * lean_speed) * delta
	lean += lean_speed * delta


func _step_damage(delta: float) -> void:
	var strain := absf(lean) / tip_limit
	if strain > 0.5:
		integrity -= (strain - 0.5) * 30.0 * delta * 60.0 / (60.0 + _stats.integrity)
	integrity = maxf(integrity, 0.0)
	# One prop falls off for every 25 integrity lost.
	var should_be_lost := mini(int((100.0 - integrity) / 25.0), _breakable.size())
	while lost_slots.size() < should_be_lost:
		lost_slots.append(_breakable[lost_slots.size()].id)


func _step_score(delta: float, perform: bool) -> void:
	var intact := 1.0
	if not _breakable.is_empty():
		intact -= 0.6 * lost_slots.size() / _breakable.size()
	var rate := (2.0 + _stats.hype / 10.0) * intact * flow / 100.0
	if in_judge_zone():
		rate *= 2.0
	if perform:
		rate *= 1.6
	hype += rate * delta
