class_name Repairs
extends Node3D
## Repair side jobs at your little stall by the yard fence. From 8 AM to
## 6 PM neighbours bring broken monobloc chairs and electric fans and
## queue on the sidewalk. Hold Use at the stall to fix the one in front.
## How many come each day is random.

const OPEN := Vector2(8.0, 18.0)
const ARRIVE_EVERY := Vector2(30.0, 75.0)
const MAX_QUEUE := 6
## Real seconds a customer waits before giving up.
const PATIENCE := 300.0
const FIX_TIME := 3.5
## Customers a day: at least, at most.
const PER_DAY := Vector2i(3, 9)
## Gap between people in the line, along the sidewalk (east).
const SPACING := 1.3
const JOBS := {
	"chair": {"name": "monobloc chair", "item": &"monobloc", "pay": Vector2i(25, 45)},
	"fan": {"name": "electric fan", "item": &"electric_fan", "pay": Vector2i(40, 75)},
}
const NAMES := ["Aling Rosa", "Mang Ben", "Ate Joy", "Kuya Jun", "Lola Iska", "Tita Baby", "Mang Romy", "Ate Grace", "Kuya Toto", "Aling Maring"]

var world: Node3D
## The line, front first: { person, job, pay, name, wait }.
var queue: Array[Dictionary] = []
var left_today := 0
var fixed_today := 0
var _arrive_in := 6.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func new_day(day: int, seasons: int) -> void:
	clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([day, seasons, "repairs"])
	left_today = dice.randi_range(PER_DAY.x, PER_DAY.y)
	fixed_today = 0
	_arrive_in = _rng.randf_range(4.0, 15.0)


func is_open() -> bool:
	var shop: Workshop = world.shop
	return shop.hour >= OPEN.x and shop.hour < OPEN.y and not shop.is_parade_day()


## Where person `i` in the line stands.
static func spot(i: int) -> Vector3:
	return Town.REPAIR_QUEUE + Vector3(i * SPACING, 0, -0.15 * (i % 2))


func step(delta: float) -> void:
	if is_open() and left_today > 0 and queue.size() < MAX_QUEUE:
		_arrive_in -= delta
		if _arrive_in <= 0.0:
			_arrive_in = _rng.randf_range(ARRIVE_EVERY.x, ARRIVE_EVERY.y)
			arrive()
	for i in range(queue.size() - 1, -1, -1):
		queue[i].wait -= delta
		if queue[i].wait <= 0.0 or not is_open():
			_leave(i, "%s got tired of waiting and took the %s home." % [queue[i].name, JOBS[queue[i].job].name] if is_open() else "")


## A neighbour walks up with something broken and joins the line.
func arrive() -> void:
	if queue.size() >= MAX_QUEUE or left_today <= 0:
		return
	left_today -= 1
	var job: String = "chair" if _rng.randf() < 0.5 else "fan"
	var person := Person.create(_rng, Person.Mood.WALK)
	person.marching = true
	add_child(person)
	var at := spot(queue.size())
	person.place(at + Vector3(14.0, 0, 0), PI / 2.0)
	var held := MeshKit.scrap(Catalog.find(JOBS[job].item))
	held.scale = Vector3.ONE * 0.55
	held.position = Vector3(0, 0.65, -0.35)
	held.rotation.y = 0.4
	person.add_child(held)
	var entry := {"person": person, "job": job, "pay": _rng.randi_range(JOBS[job].pay.x, JOBS[job].pay.y),
		"name": NAMES[_rng.randi() % NAMES.size()], "wait": PATIENCE}
	queue.append(entry)
	_walk_to(person, at)


func _walk_to(person: Person, to: Vector3) -> void:
	person.mood = Person.Mood.WALK
	person.marching = true
	var d := Passengers._flat_distance(person.position, to)
	var turn := atan2(-(to.x - person.position.x), -(to.z - person.position.z))
	if d > 0.05:
		person.rotation.y = turn
	var tween := person.create_tween()
	tween.tween_property(person, "position", to, maxf(d / 1.3, 0.1))
	tween.tween_callback(func() -> void:
		person.mood = Person.Mood.IDLE
		person.marching = false
		# Face the stall across the fence.
		person.rotation.y = PI)


## Prompt at the stall: what you'd fix, or why nobody's there.
func context() -> Dictionary:
	if queue.is_empty():
		if not is_open():
			return {"text": "Your repair stall: \"AYOS SILYA AT BENTILADOR\". Neighbours bring broken chairs and fans here from 8 AM to 6 PM."}
		return {"text": "Your repair stall. Nobody's waiting right now%s." % (", but more neighbours will come today" if left_today > 0 else "; that's everyone for today")}
	var front: Dictionary = queue[0]
	return {"text": "[Hold %s] Fix %s's %s for PHP %d   (%d waiting)" % [Keys.key_name("use"), front.name, JOBS[front.job].name, front.pay, queue.size()],
		"key": Keys.key("use"), "time": FIX_TIME * (0.6 if world.shop.garage else 1.0), "action": finish, "anim": "drill"}


## Fixes the item of the person at the front, who pays and leaves.
func finish() -> void:
	if queue.is_empty():
		return
	var front: Dictionary = queue[0]
	world.shop.money += int(front.pay)
	fixed_today += 1
	Sfx.play("screw", -2.0)
	Sfx.play("cash", -6.0)
	world.hud.say("Fixed %s's %s! \"Salamat, parang bago!\" PHP %d. You now have PHP %d." % [front.name, JOBS[front.job].name, front.pay, world.shop.money], 5.0)
	_leave(0, "")


func _leave(i: int, message: String) -> void:
	var entry: Dictionary = queue[i]
	queue.remove_at(i)
	var person: Person = entry.person
	if is_instance_valid(person):
		person.mood = Person.Mood.WALK
		person.marching = true
		person.rotation.y = PI / 2.0
		var tween := person.create_tween()
		tween.tween_property(person, "position", person.position + Vector3(-16.0, 0, 0), 9.0)
		tween.tween_callback(person.queue_free)
	if message != "":
		world.hud.say(message, 3.5)
	# Everyone behind steps up.
	for k in range(i, queue.size()):
		_walk_to(queue[k].person, spot(k))


func clear() -> void:
	for entry: Dictionary in queue:
		if is_instance_valid(entry.person):
			entry.person.queue_free()
	queue.clear()
