class_name Traffic
extends Node3D
## Other karosas riding around the barangay streets. They keep to the
## right-hand lane, turn at the crossings and make a U-turn at the ends of
## the streets. Only one karosa crosses an intersection at a time: the first
## to arrive goes first, and if two arrive together the one coming from the
## right has the right of way. They stop for anyone in front of them,
## you and your cart included, and honk if you block them for long (each
## has its own horn: torotot, electric or an old jeepney horn).
## Stuck in a jam for too long, a karosa backs up and turns around.
## Far from you (out of sight) a karosa is taken off the road and comes
## back somewhere near you but behind the camera, so the streets stay busy
## around you without simulating the whole town.

## Tests switch this off so the streets stay empty.
static var enabled := true

const COUNT := 6
const LANE := 2.2
## Stop line: this far from the middle of a crossing.
const STOP := Town.ROAD_HALF + 1.4
const END := Town.EXTENT - 5.0
const CRUISE := 4.5
const TURN_SPEED := 2.6
const ACCEL := 1.8
const DECEL := 5.0
## Look this far ahead for something to stop for.
const LOOK_AHEAD := 6.5
## Two arrivals this close together count as "at the same time".
const SAME_TIME := 1.0
## Blocked this long by another karosa, a karosa backs up and turns round.
const JAM_SECONDS := 7.0
const REVERSE_SECONDS := 1.6
## Taken off the road beyond this distance from you, put back within the ring.
const DESPAWN := 95.0
const RESPAWN := Vector2(45.0, 80.0)
const HORNS := ["torotot", "horn", "horn_old"]

var world: Node3D
## Crossing and street-end nodes: { pos: Vector3, links: Array[int], end: bool }.
var nodes: Array[Dictionary] = []
var cars: Array[Dictionary] = []
## Which car is crossing each node (-1 = free).
var busy: Dictionary = {}
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	setup()


## Builds the street graph and puts the karosas on the road (once).
func setup() -> void:
	if not nodes.is_empty():
		return
	_rng.seed = 2024
	_build_graph()
	if not enabled:
		return
	var starts := [[0, 1], [4, 3], [8, 7], [2, 5], [6, 7], [5, 4]]
	for i in COUNT:
		var pair: Array = starts[i % starts.size()]
		_spawn(i, pair[0], pair[1])


# --- The street graph ---

func _build_graph() -> void:
	var streets: Array = Town.STREETS
	# Crossings 0..8: index = i * 3 + j for x = STREETS[i], z = STREETS[j].
	for i in 3:
		for j in 3:
			nodes.append({"pos": Vector3(streets[i], 0, streets[j]), "links": [], "end": false})
	for i in 3:
		for j in 3:
			var k := i * 3 + j
			if j < 2:
				_link(k, k + 1)
			if i < 2:
				_link(k, k + 3)
	# Street ends, where karosas turn around.
	for i in 3:
		for sgn: float in [-1.0, 1.0]:
			var along := _add_end(Vector3(streets[i], 0, sgn * END))
			_link(along, i * 3 + (0 if sgn < 0.0 else 2))
			var across := _add_end(Vector3(sgn * END, 0, streets[i]))
			_link(across, (0 if sgn < 0.0 else 2) * 3 + i)
	for k in nodes.size():
		busy[k] = -1


func _add_end(p: Vector3) -> int:
	nodes.append({"pos": p, "links": [], "end": true})
	return nodes.size() - 1


func _link(a: int, b: int) -> void:
	nodes[a].links.append(b)
	nodes[b].links.append(a)


static func right_of(dir: Vector3) -> Vector3:
	return dir.cross(Vector3.UP).normalized()


## A point in the right-hand lane of the street from node a toward node b.
func lane_point(a: int, b: int, from_end: float) -> Vector3:
	var pa: Vector3 = nodes[a].pos
	var pb: Vector3 = nodes[b].pos
	var dir := (pb - pa).normalized()
	return pa + dir * from_end + right_of(dir) * LANE


func _stop_gap(node: int) -> float:
	return 0.0 if nodes[node].end else STOP


# --- Cars ---

func _spawn(i: int, from: int, to: int) -> void:
	var body := AnimatableBody3D.new()
	body.name = "Karosa%d" % i
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.2, 4.2)
	shape.shape = box
	shape.position.y = 0.6
	body.add_child(shape)
	var horn: String = HORNS[_rng.randi() % HORNS.size()]
	var model := _model(i, horn)
	body.add_child(model)
	add_child(body)
	var car := {"body": body, "model": model, "from": from, "to": to, "t": _rng.randf_range(0.2, 0.6), "speed": 0.0,
		"state": "lane", "curve": PackedVector3Array(), "next": -1, "arrived": 0.0, "blocked": 0.0, "honked": -10.0,
		"spin": model.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group("wheel")),
		"horn": horn, "jam": 0.0, "away": false, "reverse": 0.0, "back_to": Vector3.ZERO}
	body.set_meta("half", Vector2(1.1, 2.1))
	cars.append(car)
	_place(car, _lane_pos(car), (nodes[to].pos - nodes[from].pos).normalized())


func _model(i: int, horn := "torotot") -> Node3D:
	var grid := SlotGrid.new(load("res://data/chassis/starter.tres"))
	var slots := grid.chassis.slots.filter(func(s: SlotDef) -> bool: return s.socket != SlotDef.Socket.PANEL)
	for k in 3 + _rng.randi() % 4:
		if slots.is_empty():
			break
		var slot: SlotDef = slots.pop_at(_rng.randi() % slots.size())
		var scrap: ScrapDef = Catalog.STREET[_rng.randi() % Catalog.STREET.size()]
		grid.place(slot.id, scrap, SlotGrid.State.PAINTED_LIT, Color.from_hsv(_rng.randf(), 0.6, 0.95))
	var model := MeshKit.cart(grid, true, i % 4, i == 3, {"size": i % 3, "plate": "BRGY-%03d" % (100 + i * 37),
		"horn": true, "horn_id": {"torotot": &"torotot", "horn": &"electric_horn", "horn_old": &"jeep_horn"}[horn], "battery": horn != "torotot",
		"outfit": Wardrobe.random_outfit(_rng)})
	var driver := model.find_child("Driver", true, false) as Node3D
	if driver:
		driver.visible = true
	return model


func _lane_pos(car: Dictionary) -> Vector3:
	var a: int = car.from
	var b: int = car.to
	var length := (nodes[b].pos as Vector3).distance_to(nodes[a].pos) - _stop_gap(a) - _stop_gap(b)
	return lane_point(a, b, _stop_gap(a) + clampf(car.t, 0.0, 1.0) * length)


func _place(car: Dictionary, p: Vector3, dir: Vector3) -> void:
	var body: AnimatableBody3D = car.body
	# The traffic node sits at the origin, so local is world.
	body.position = p
	if dir.length() > 0.01:
		body.rotation.y = atan2(-dir.x, -dir.z)


func bodies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for car in cars:
		out.append(car.body)
	return out


func position_of(i: int) -> Vector3:
	return (cars[i].body as Node3D).position


func _physics_process(delta: float) -> void:
	step(delta)


## One tick for every karosa (tests call this directly).
func step(delta: float) -> void:
	_clock += delta
	var awake := _daytime()
	for car in cars:
		var body: AnimatableBody3D = car.body
		body.visible = awake and not car.away
		body.collision_layer = 1 if awake and not car.away else 0
	if not awake:
		return
	_recycle()
	for i in cars.size():
		if not cars[i].away:
			_drive(i, delta)


func _daytime() -> bool:
	if world == null:
		return true
	var shop: Workshop = world.get("shop")
	return shop != null and shop.hour >= 6.0 and shop.hour < Workshop.CURFEW_HOUR and not shop.is_parade_day()


func _drive(i: int, delta: float) -> void:
	var car := cars[i]
	var body: Node3D = car.body
	var forward := -body.basis.z
	var want := TURN_SPEED if car.state == "turn" else CRUISE
	var reason := _blocker(i, body.position, forward)
	if car.state == "reverse" or car.state == "uturn":
		reason = ""
	if reason != "":
		want = 0.0
		car.blocked += delta
		if reason == "car":
			car.jam += delta
		if reason == "player" and car.blocked > 2.5 and _clock - car.honked > 4.0:
			car.honked = _clock
			_honk(body.position, car.horn)
		elif reason == "car" and car.blocked > 3.0 and _clock - car.honked > 6.0:
			car.honked = _clock
			_honk(body.position, car.horn)
	else:
		car.blocked = 0.0
		car.jam = maxf(car.jam - delta, 0.0)
	# Jammed: back up a little, then turn round into the other lane.
	if car.jam > JAM_SECONDS and car.state in ["lane", "wait"]:
		car.jam = 0.0
		car.state = "reverse"
		car.reverse = REVERSE_SECONDS
	# Stuck inside a crossing behind someone: creep through.
	if car.state == "turn" and reason == "car" and car.blocked > 4.0:
		want = 0.8
	match car.state:
		"reverse":
			car.reverse -= delta
			car.speed = 1.4
			body.position -= forward * car.speed * delta
			if car.reverse <= 0.0:
				var here := body.position
				var back := lane_point(car.to, car.from, 0.0)
				var across: Vector3 = here + right_of(forward) * (-2.0 * LANE)
				across = Vector3(across.x, here.y, across.z)
				car.curve = PackedVector3Array([here, here + forward * 4.0, across + forward * 4.0, across])
				car.t = 0.0
				car.state = "uturn"
				car.back_to = back
		"uturn":
			car.speed = TURN_SPEED * 0.8
			var curve: PackedVector3Array = car.curve
			car.t += car.speed * delta / maxf(_curve_length(curve), 0.1)
			var p := _bezier(curve, minf(car.t, 1.0))
			var ahead := _bezier(curve, minf(car.t + 0.05, 1.0)) - p
			_place(car, p, ahead if car.t < 0.95 else -forward)
			if car.t >= 1.0:
				# Now heading back the way it came.
				var old_to: int = car.to
				car.to = car.from
				car.from = old_to
				var a: Vector3 = nodes[car.from].pos
				var b: Vector3 = nodes[car.to].pos
				var length := b.distance_to(a) - _stop_gap(car.from) - _stop_gap(car.to)
				var along := (p - a).dot((b - a).normalized()) - _stop_gap(car.from)
				car.t = clampf(along / maxf(length, 0.1), 0.0, 0.98)
				if busy.get(old_to, -1) == i:
					busy[old_to] = -1
				car.state = "lane"
		"lane":
			var a: int = car.from
			var b: int = car.to
			var length := (nodes[b].pos as Vector3).distance_to(nodes[a].pos) - _stop_gap(a) - _stop_gap(b)
			var left: float = (1.0 - car.t) * length
			# Slow down for the stop line.
			want = minf(want, maxf(sqrt(2.0 * DECEL * 0.6 * maxf(left - 0.3, 0.0)), TURN_SPEED))
			car.speed = move_toward(car.speed, want, (ACCEL if want > car.speed else DECEL) * delta)
			car.t += car.speed * delta / maxf(length, 0.1)
			if car.t >= 1.0:
				car.t = 1.0
				car.state = "wait"
				car.arrived = _clock
				car.next = _choose_next(car)
			_place(car, _lane_pos(car), (nodes[b].pos - nodes[a].pos).normalized())
		"wait":
			car.speed = 0.0
			if reason == "" and _may_go(i):
				busy[car.to] = i
				car.curve = _turn_curve(car.from, car.to, car.next)
				car.t = 0.0
				car.state = "turn"
		"turn":
			car.speed = move_toward(car.speed, want, (ACCEL if want > car.speed else DECEL) * delta)
			var curve: PackedVector3Array = car.curve
			var length := _curve_length(curve)
			car.t += car.speed * delta / maxf(length, 0.1)
			var p := _bezier(curve, minf(car.t, 1.0))
			var ahead := _bezier(curve, minf(car.t + 0.05, 1.0)) - p
			_place(car, p, ahead if car.t < 0.95 else (nodes[car.next].pos - nodes[car.to].pos).normalized())
			if car.t >= 1.0:
				busy[car.to] = -1
				car.from = car.to
				car.to = car.next
				car.t = 0.0
				car.state = "lane"
	for w: Node3D in car.spin:
		w.rotation.x -= car.speed * delta / 0.4


## Something in the way: "player", "car" or "person", or "" if the lane is clear.
func _blocker(i: int, p: Vector3, forward: Vector3) -> String:
	var right := right_of(forward)
	var check := func(q: Vector3, half_width: float) -> bool:
		var d := q - p
		var ahead := d.dot(forward)
		return ahead > 0.5 and ahead < LOOK_AHEAD and absf(d.dot(right)) < half_width
	for k in cars.size():
		if k != i and check.call(position_of(k), 2.0):
			# Cars waiting at the same crossing behind each other queue up.
			return "car"
	if world:
		var player: Node3D = world.get("player")
		var cart: Node3D = world.get("cart")
		if player and check.call(player.global_position, 1.6):
			return "player"
		if cart and check.call(cart.global_position, 2.4):
			return "player"
		for person: Node3D in world.get("_people"):
			if is_instance_valid(person) and person.visible and check.call(person.global_position, 1.3):
				return "person"
	return ""


func _choose_next(car: Dictionary) -> int:
	var links: Array = nodes[car.to].links
	if nodes[car.to].end:
		return car.from
	var options := links.filter(func(k: int) -> bool: return k != car.from)
	return options[_rng.randi() % options.size()] if not options.is_empty() else car.from


## Right of way at a crossing: it must be free, nobody waiting there may
## have arrived clearly earlier, and of those who arrived together the one
## on the right goes first.
func _may_go(i: int) -> bool:
	var car := cars[i]
	if nodes[car.to].end:
		return true
	if busy[car.to] != -1:
		return false
	var me: Vector3 = (nodes[car.to].pos - nodes[car.from].pos).normalized()
	for k in cars.size():
		var other := cars[k]
		if k == i or other.state != "wait" or other.to != car.to:
			continue
		if other.arrived < car.arrived - SAME_TIME:
			return false
		if absf(other.arrived - car.arrived) <= SAME_TIME:
			var them: Vector3 = (nodes[other.to].pos - nodes[other.from].pos).normalized()
			# They approach from my right when their heading is my heading
			# turned left (driving on the right).
			var from_right := me.cross(them).y > 0.5
			if from_right and not _someone_right_of(k, car.to):
				return false
	return true


## True if a car waiting at `node` has a car on its own right, which would
## make it give way (stops four-way stand-offs).
func _someone_right_of(k: int, node: int) -> bool:
	var me: Vector3 = (nodes[node].pos - nodes[cars[k].from].pos).normalized()
	for other in cars:
		if other == cars[k] or other.state != "wait" or other.to != node:
			continue
		var them: Vector3 = (nodes[node].pos - nodes[other.from].pos).normalized()
		if me.cross(them).y > 0.5:
			return true
	return false


func _turn_curve(from: int, at: int, to: int) -> PackedVector3Array:
	var din: Vector3 = (nodes[at].pos - nodes[from].pos).normalized()
	var dout: Vector3 = (nodes[to].pos - nodes[at].pos).normalized()
	var c: Vector3 = nodes[at].pos
	var gap := _stop_gap(at)
	var a := c - din * gap + right_of(din) * LANE
	var b := c + dout * gap + right_of(dout) * LANE
	if nodes[at].end:
		# A U-turn loop at the end of the street.
		a = c + right_of(din) * LANE
		b = c + right_of(dout) * LANE
		return PackedVector3Array([a, a + din * 5.0, b + din * 5.0, b])
	var k := gap * 0.55
	return PackedVector3Array([a, a + din * k, b - dout * k, b])


static func _bezier(c: PackedVector3Array, t: float) -> Vector3:
	var u := 1.0 - t
	return c[0] * u * u * u + c[1] * 3.0 * u * u * t + c[2] * 3.0 * u * t * t + c[3] * t * t * t


static func _curve_length(c: PackedVector3Array) -> float:
	var total := 0.0
	var last := c[0]
	for k in range(1, 11):
		var p := _bezier(c, k / 10.0)
		total += p.distance_to(last)
		last = p
	return total


func _honk(p: Vector3, kind := "torotot") -> void:
	var player: Node3D = world.get("player") if world else null
	var dist := player.global_position.distance_to(p) if player else 0.0
	if dist < 35.0:
		Sfx.play(kind, -6.0 - dist * 0.4, _rng.randf_range(0.9, 1.15))


## Where you are (on foot or riding), or INF without a world.
func _you() -> Vector3:
	if world == null:
		return Vector3.INF
	var riding: bool = world.get("driving")
	var node: Node3D = world.get("cart") if riding else world.get("player")
	return node.global_position if node else Vector3.INF


## Karosas far from you leave the road; they come back on a street near
## you, out of the camera's view and clear of everyone.
func _recycle() -> void:
	var you := _you()
	if you == Vector3.INF:
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in cars.size():
		var car := cars[i]
		var body: AnimatableBody3D = car.body
		var far := Vector2(body.position.x - you.x, body.position.z - you.z).length() > DESPAWN
		if not car.away and far and car.state in ["lane", "wait"]:
			car.away = true
			body.visible = false
			body.collision_layer = 0
			if busy.get(car.to, -1) == i:
				busy[car.to] = -1
		elif car.away:
			_try_return(i, you, cam)


func _try_return(i: int, you: Vector3, cam: Camera3D) -> void:
	var car := cars[i]
	for attempt in 4:
		var a := _rng.randi() % nodes.size()
		var links: Array = nodes[a].links
		var b: int = links[_rng.randi() % links.size()]
		var t := _rng.randf_range(0.15, 0.85)
		var length := (nodes[b].pos as Vector3).distance_to(nodes[a].pos) - _stop_gap(a) - _stop_gap(b)
		var p := lane_point(a, b, _stop_gap(a) + t * length)
		var d := Vector2(p.x - you.x, p.z - you.z).length()
		if d < RESPAWN.x or d > RESPAWN.y:
			continue
		if cam and (-cam.global_basis.z).dot((p - cam.global_position).normalized()) > -0.1:
			continue
		var clear := true
		for k in cars.size():
			if k != i and not cars[k].away and position_of(k).distance_to(p) < 14.0:
				clear = false
		if not clear:
			continue
		car.from = a
		car.to = b
		car.t = t
		car.state = "lane"
		car.speed = CRUISE * 0.6
		car.away = false
		car.jam = 0.0
		car.blocked = 0.0
		var body: AnimatableBody3D = car.body
		body.visible = true
		body.collision_layer = 1
		_place(car, p, (nodes[b].pos - nodes[a].pos).normalized())
		return
