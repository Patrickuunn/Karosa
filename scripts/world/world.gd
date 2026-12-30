extends Node3D
## Free roam in first person: scavenge, buy and sell, saw, paint, drill
## parts onto the cart, ride it around, and get ready before parade day.

const WALK_SPEED := 4.2
const RUN_SPEED := 7.0
const JUMP := 4.2
const GRAVITY := 12.0
const REACH := 3.4
const SAW_TIME := 2.2
const PAINT_TIME := 1.8
const DRILL_TIME := 1.6
const UNSCREW_TIME := 0.9
const WHEEL_TIME := 1.4
const REPAIR_TIME := 3.0
const LAYER_WORLD := 1
const LAYER_INTERACT := 2
## Cart driving.
const WHEELBASE := 2.8
const MAX_STEER := 0.55
const ACCEL := 3.2
const BRAKE := 7.0
## Most the deck tilts in a turn, in degrees. It never tips over.
const MAX_ROLL := 6.0

var shop: Workshop
var town: Town
var sky: DayNight
var hud: Hud
var player := CharacterBody3D.new()
var head := Node3D.new()
var camera := Camera3D.new()
var chase := Camera3D.new()
var view := Node3D.new()
var cart := CharacterBody3D.new()
var driving := false
var _pitch := 0.0
var _cart_model: Node3D
var _deck: Node3D
var _roll := 0.0
var _roll_speed := 0.0
var _cart_speed := 0.0
var _steer := 0.0
var _chase_yaw := 0.0
var _chase_offset := 0.0
var _bump_cooldown := {}
var _rough_time := 0.0
var _scrap_root := Node3D.new()
var _shop_root := Node3D.new()
var _people: Array[Node3D] = []
var _ghost: Node3D
var _ghost_key := ""
var _slot_markers := Node3D.new()
var _view_item: Node3D
var _view_tool: Node3D
var _view_key := ""
var _bench_item: Node3D
var _work := 0.0
var _work_key := ""
var _bob := 0.0
var _step_time := 0.0
var _warned_late := false
var _busy := false
var _sawdust: CPUParticles3D
var _paint_drops: CPUParticles3D
var _sparks: CPUParticles3D
var _cricket_on := false
var _chatter_timer := 0.0
var _last_unstuck := -100.0
## What the player is looking at: { kind, node, point, slot }.
var aim := {}


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	shop = RunState.ensure()
	town = Town.build(self)
	sky = DayNight.new()
	sky.lamps = town.lamps
	add_child(sky)
	for node in town.root.get_node("People").get_children():
		_people.append(node)
	_build_player()
	_build_cart()
	_build_stations()
	add_child(_scrap_root)
	add_child(_shop_root)
	add_child(_slot_markers)
	_build_shops()
	_build_particles()
	hud = Hud.new()
	add_child(hud)
	hud.resumed.connect(_set_paused.bind(false))
	hud.quit_to_menu.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn"))
	hud.unstuck_pressed.connect(func() -> void:
		_set_paused(false)
		unstuck())
	hud.restart_confirmed.connect(restart)
	var places := [[Town.HOUSE, "Home", Color(1, 0.85, 0.3)], [Vector3(-35, 0, -36), "Plaza", Color(0.6, 0.85, 1)],
		[Vector3(58, 0, -12), "Vulcanizing", Color(0.9, 0.7, 0.5)], [Vector3(-12, 0, -53), "Karinderya", Color(1, 0.6, 0.6)],
		[Vector3(-12, 0, -15), "Tindahan", Color(1, 0.6, 0.6)]]
	for entry: Dictionary in town.shops:
		places.append([entry.keeper, entry.name.get_slice(" ", 0) + " " + entry.name.get_slice(" ", 1), Color(0.5, 1.0, 0.5)])
	hud.minimap.places = places
	hud.map.places = places
	sky.focus = player
	spawn_scraps()
	hud.update_hotbar(shop)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.loop("chatter", true, -60.0)
	if shop.is_parade_day():
		_parade_day()
	else:
		hud.fade.modulate.a = 1.0
		hud.fade_through(func() -> void: pass, "Day %d\nBarangay Karosa\n%s" % [shop.day, _countdown_text()], 1.8)
		hud.say("Build a karosa for the fiesta! Find scrap, or sell bote, bakal and plastik at the junk shop for pesos.", 7.0)


func _countdown_text() -> String:
	var left := shop.days_left()
	return "The fiesta parade is today!" if left <= 0 else "The parade is in %d day%s" % [left, "" if left == 1 else "s"]


func _build_player() -> void:
	player.name = "Player"
	player.collision_layer = LAYER_WORLD
	player.collision_mask = LAYER_WORLD
	player.position = Town.PLAYER_START
	player.rotation.y = PI * 0.8
	player.floor_snap_length = 0.3
	add_child(player)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	player.add_child(shape)
	head.position.y = 1.62
	player.add_child(head)
	camera.fov = 75.0
	camera.near = 0.05
	camera.far = 600.0
	head.add_child(camera)
	camera.add_child(view)
	camera.current = true
	chase.fov = 70.0
	chase.far = 600.0
	add_child(chase)
	for side: float in [-1.0, 1.0]:
		var hand := MeshKit.hand()
		hand.name = "Hand%s" % ("L" if side < 0 else "R")
		hand.position = Vector3(side * 0.3, -0.32, -0.45)
		hand.visible = side > 0
		view.add_child(hand)


func _build_cart() -> void:
	cart.name = "Cart"
	cart.collision_layer = LAYER_WORLD
	cart.collision_mask = LAYER_WORLD
	cart.position = Town.CART_HOME
	add_child(cart)
	cart.add_collision_exception_with(player)
	player.add_collision_exception_with(cart)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 1.0, 4.3)
	shape.shape = box
	shape.position.y = 0.6
	cart.add_child(shape)
	# A taller box that only the crosshair hits, so you can aim at roof spots.
	var aim_body := StaticBody3D.new()
	aim_body.name = "AimBox"
	aim_body.collision_layer = LAYER_INTERACT
	aim_body.collision_mask = 0
	aim_body.set_meta("kind", "cart")
	var aim_shape := CollisionShape3D.new()
	var aim_box := BoxShape3D.new()
	aim_box.size = Vector3(2.6, 3.0, 4.7)
	aim_shape.shape = aim_box
	aim_shape.position.y = 1.5
	aim_body.add_child(aim_shape)
	cart.add_child(aim_body)
	refresh_cart()


## Invisible boxes the crosshair can hit.
func _marker(kind: String, pos: Vector3, size: Vector3, data := {}, parent: Node = self) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACT
	body.collision_mask = 0
	body.position = pos
	body.set_meta("kind", kind)
	for key: String in data:
		body.set_meta(key, data[key])
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


func _build_stations() -> void:
	_marker("bench", Town.BENCH + Vector3(0, 0.55, 0), Vector3(1.3, 1.1, 2.4))
	_marker("bed", Town.BED + Vector3(0, 0.45, 0), Vector3(1.8, 1.0, 2.5))
	for bucket: Dictionary in town.paint_buckets:
		_marker("paint", bucket.pos, Vector3(0.55, 0.7, 0.55), {"paint": bucket.name, "color": bucket.color})


## Shopkeepers and the goods on display, each with a price card.
func _build_shops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for entry: Dictionary in town.shops:
		var keeper := Person.create(rng, Person.Mood.TALK)
		keeper.place(entry.keeper, entry.keeper_yaw)
		_shop_root.add_child(keeper)
		_people.append(keeper)
		_marker("keeper", entry.keeper + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9), {"shop": entry.kind, "name": entry.name}, _shop_root)
		for item: Dictionary in entry.items:
			var scrap: ScrapDef = item.scrap
			var model := MeshKit.scrap(scrap, SlotGrid.State.PAINTED_LIT if entry.kind != "junk" else SlotGrid.State.TRIMMED)
			model.position = item.pos
			model.rotation.y = item.yaw
			model.scale = Vector3.ONE * 0.75
			_shop_root.add_child(model)
			_marker("buy", item.pos + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), {"scrap": scrap, "shop": entry.kind}, _shop_root)
			var card := MeshKit.box(_shop_root, Vector3(0.5, 0.2, 0.02), Mats.obj("plain", Color(1, 0.97, 0.85)), item.pos + Vector3(0, 1.3, 0))
			card.rotation.y = item.yaw + PI
			for face: float in [-1.0, 1.0]:
				var label := MeshKit.text(card, "PHP %d" % scrap.price, Vector3(0, 0, face * 0.015), 0.0028, Color(0.75, 0.1, 0.1), Vector3(0, 0.0 if face > 0 else PI, 0))
				label.outline_size = 4


func _build_particles() -> void:
	_sawdust = _particles(Color(0.95, 0.85, 0.6), 0.03, 40)
	_paint_drops = _particles(Color.WHITE, 0.035, 24)
	_sparks = _particles(Color(1.0, 0.8, 0.3), 0.02, 30)
	_sparks.material_override = Mats.obj("plain", Color(1.0, 0.8, 0.3), 4.0)


func _particles(color: Color, size: float, amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	p.mesh = mesh
	p.material_override = Mats.obj("plain", color)
	p.amount = amount
	p.lifetime = 0.8
	p.emitting = false
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, -6, 0)
	add_child(p)
	return p


func refresh_cart() -> void:
	if _cart_model:
		_cart_model.queue_free()
	_cart_model = MeshKit.cart(shop.grid, shop.wheels_on, shop.wheel_level, shop.covered)
	cart.add_child(_cart_model)
	_deck = _cart_model.get_node("Deck")


func cart_part(slot_id: StringName) -> Node3D:
	return _cart_model.find_child(String(slot_id), true, false) as Node3D


func spawn_scraps() -> void:
	for child in _scrap_root.get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([shop.day, shop.seasons, shop.parade_day, 77])
	var spots := Array(town.scrap_spots)
	spots.shuffle()
	for i in mini(shop.scraps_per_day(), spots.size()):
		_add_pickup(Catalog.random_scrap(rng, shop.luck()), spots[i], rng.randf() * TAU)
	if shop.wheel_level == 0 and not shop.backpack.any(func(item: Dictionary) -> bool: return item.scrap == Catalog.WHEEL_UPGRADE):
		_add_pickup(Catalog.WHEEL_UPGRADE, Town.UPGRADE_SPOT, 0.3)
	_refresh_map_scraps()


func _add_pickup(data: ScrapDef, pos: Vector3, yaw: float, item := {}) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACT
	body.collision_mask = 0
	body.position = Vector3(pos.x, 0.0, pos.z)
	body.rotation.y = yaw
	body.set_meta("kind", "scrap")
	body.set_meta("scrap", data)
	body.set_meta("item", item)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, maxf(data.height_add, 0.4) + 0.3, 1.0)
	shape.shape = box
	shape.position.y = box.size.y / 2.0
	body.add_child(shape)
	body.add_child(MeshKit.scrap(data, item.get("state", SlotGrid.State.RAW), item.get("tint", Color.WHITE)))
	var sparkle := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.05
	sparkle.mesh = mesh
	sparkle.material_override = Mats.obj("plain", Color(1, 0.95, 0.6), 3.0)
	sparkle.amount = 3
	sparkle.lifetime = 1.4
	sparkle.direction = Vector3.UP
	sparkle.initial_velocity_min = 0.2
	sparkle.initial_velocity_max = 0.5
	sparkle.gravity = Vector3.ZERO
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 0.5
	sparkle.position.y = 0.4
	body.add_child(sparkle)
	_scrap_root.add_child(body)
	return body


func _refresh_map_scraps() -> void:
	if hud == null:
		return
	var points: PackedVector3Array = []
	for child in _scrap_root.get_children():
		if not child.is_queued_for_deletion() and child.get_meta("kind") == "scrap":
			points.append(child.position)
	hud.map.scraps = points
	hud.minimap.scraps = points


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var scale := 0.0025 * Settings.mouse_scale
		_look(-event.relative.x * scale, -event.relative.y * scale)
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_select(shop.selected - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_select(shop.selected + 1)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		if hud.controls.visible or hud.settings.visible or hud.confirm.visible:
			hud.show_pause(true)
			hud.controls.visible = false
			hud.settings.visible = false
			hud.confirm.visible = false
		else:
			_set_paused(not get_tree().paused)
		return
	if _busy or get_tree().paused:
		return
	if Keys.is_event(event, "use"):
		match aim.get("kind", ""):
			"scrap": pick_up(aim.node)
			"bed": go_to_sleep()
			"keeper": talk_to(aim.node.get_meta("shop"))
			"buy": buy(aim.node.get_meta("scrap"))
	elif Keys.is_event(event, "ride"):
		toggle_drive()
	elif Keys.is_event(event, "drop"):
		drop_item()
	elif Keys.is_event(event, "map"):
		hud.map.visible = not hud.map.visible
	elif Keys.is_event(event, "binds"):
		hud.binds.visible = not hud.binds.visible
	elif Keys.is_event(event, "skip"):
		try_skip()
	elif Keys.is_event(event, "unstuck"):
		unstuck()
	elif Keys.is_event(event, "jump") and driving:
		Sfx.play("horn", -4.0)
	elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		_select(event.physical_keycode - KEY_1)


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _select(index: int) -> void:
	if shop.backpack.is_empty():
		return
	shop.select(posmod(index, shop.backpack.size()))
	Sfx.play("click", -8.0)
	hud.update_hotbar(shop)


func _look(yaw: float, pitch: float) -> void:
	if driving:
		_chase_offset = clampf(_chase_offset + yaw, -2.6, 2.6)
		return
	player.rotation.y += yaw
	_pitch = clampf(_pitch + pitch, -1.45, 1.4)
	head.rotation.x = _pitch


## Points the camera at a world position (used by tests and cutscenes).
func aim_at(point: Vector3) -> void:
	var from := head.global_position
	var flat := Vector3(point.x - from.x, 0, point.z - from.z)
	player.rotation.y = atan2(-flat.x, -flat.z)
	_pitch = atan2(point.y - from.y, flat.length())
	head.rotation.x = _pitch


# --- Aiming ---

func _update_aim() -> void:
	aim = {}
	if driving:
		return
	var from := camera.global_position
	var to := from - camera.global_basis.z * REACH
	var query := PhysicsRayQueryParameters3D.create(from, to, LAYER_WORLD | LAYER_INTERACT, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var node: Node = hit.collider
	if node == cart or node.get_parent() == cart:
		aim = {"kind": "cart", "node": cart, "point": hit.position}
		var dir := (to - from).normalized()
		aim.slot = _slot_on_ray(from, dir)
		aim.filled = _slot_on_ray(from, dir, true)
	elif node.has_meta("kind"):
		aim = {"kind": node.get_meta("kind"), "node": node, "point": hit.position}


## The mount point closest to the crosshair line.
func _slot_on_ray(from: Vector3, dir: Vector3, filled_only := false) -> SlotDef:
	var best: SlotDef = null
	var best_d := INF
	for slot in shop.grid.chassis.slots:
		if filled_only and shop.grid.placement(slot.id).is_empty():
			continue
		var p := cart.to_global(MeshKit.mount_point(slot, shop.wheels_on) + Vector3(0, 0.3, 0)) - from
		var along := p.dot(dir)
		if along < 0.0:
			continue
		var d := (p - dir * along).length_squared() + along * 0.002
		if d < best_d:
			best = slot
			best_d = d
	return best


## Works out the prompt and what holding a key would do right now.
## Returns { text, warn, key, time, action, anim }.
func context() -> Dictionary:
	var item := shop.held()
	var use := Keys.hint("use")
	match aim.get("kind", ""):
		"scrap":
			var data: ScrapDef = aim.node.get_meta("scrap")
			if shop.is_full():
				return {"text": "Backpack full! (%d/%d)  Drill parts onto your cart, sell junk, or drop one with %s" % [shop.backpack.size(), Workshop.BACKPACK_SIZE, Keys.hint("drop")], "warn": true}
			var worth := "  (sells for PHP %d)" % data.sell_value if Catalog.is_recyclable(data) else ""
			return {"text": "%s Pick up %s%s\n%s" % [use, data.display_name, worth, data.blurb]}
		"buy":
			var data: ScrapDef = aim.node.get_meta("scrap")
			var problem := shop.buy_problem(data)
			return {"text": "%s Buy %s for PHP %d\n%s%s" % [use, data.display_name, data.price, data.blurb, "\n" + problem if problem != "" else ""], "warn": problem != ""}
		"keeper":
			if aim.node.get_meta("shop") == "junk":
				var value := shop.recyclables_value()
				if value > 0:
					return {"text": "%s Sell your bote, bakal and plastik to Mang Berto for PHP %d" % [use, value]}
				return {"text": "Mang Berto buys bote (P6), bakal (P14) and plastik (P4).\nThe rack has better parts for sale."}
			return {"text": "%s Talk to the shopkeeper" % use}
		"bench":
			if not item.is_empty() and item.state == SlotGrid.State.RAW and not shop.is_upgrade(item) and not shop.is_recyclable(item):
				return {"text": "[Hold %s] Saw %s to shape (+25%% hype)" % [Keys.key_name("use"), item.scrap.display_name], "key": Keys.key("use"), "time": SAW_TIME, "action": _finish_saw, "anim": "saw"}
			if shop.repair_needed():
				return {"text": "[Hold %s] Repair your cart (condition %d%%)" % [Keys.key_name("use"), roundi(shop.condition)], "key": Keys.key("use"), "time": REPAIR_TIME, "action": _finish_repair, "anim": "drill"}
			if item.is_empty():
				return {"text": "Saw bench. Bring a raw scrap here to cut it to shape."}
			if shop.is_recyclable(item):
				return {"text": "Sell bote, bakal and plastik at the junk shop."}
			return {"text": "%s doesn't need sawing." % item.scrap.display_name}
		"paint":
			var paint_name: String = aim.node.get_meta("paint")
			if item.is_empty() or shop.is_upgrade(item) or shop.is_recyclable(item):
				return {"text": "Paint: %s. Bring a cut part here." % paint_name}
			if item.state == SlotGrid.State.RAW:
				return {"text": "Saw %s at the bench before painting it." % item.scrap.display_name, "warn": true}
			return {"text": "[Hold %s] Paint %s %s (+50%% hype, lights it up)" % [Keys.key_name("use"), item.scrap.display_name, paint_name], "key": Keys.key("use"), "time": PAINT_TIME,
				"action": _finish_paint.bind(aim.node.get_meta("color")), "anim": "paint"}
		"bed":
			var text := "%s Sleep until tomorrow (Day %d)" % [use, mini(shop.day + 1, shop.parade_day)]
			if shop.parade_ready():
				text += "\n%s Skip to parade day" % Keys.hint("skip")
			return {"text": text}
		"cart":
			return _cart_context(item)
	return {}


func _cart_context(item: Dictionary) -> Dictionary:
	var lines: PackedStringArray = []
	var result := {}
	if shop.is_upgrade(item):
		var shell: bool = item.scrap == Catalog.SHELL_UPGRADE
		if (shell and shop.covered) or (not shell and shop.wheel_level > 0):
			return {"text": "Already fitted."}
		return {"text": "[Hold %s] Fit the %s" % [Keys.key_name("use"), item.scrap.display_name], "key": Keys.key("use"), "time": WHEEL_TIME * 1.5, "action": _finish_upgrade, "anim": "drill"}
	if not item.is_empty():
		var slot: SlotDef = aim.slot
		var problem := shop.placement_problem(slot)
		if problem == "":
			result = {"key": Keys.key("use"), "time": DRILL_TIME, "action": _finish_attach.bind(slot.id), "anim": "drill"}
			lines.append("[Hold %s] Drill %s onto %s" % [Keys.key_name("use"), item.scrap.display_name, String(slot.id).capitalize()])
		else:
			lines.append("%s: %s" % [String(slot.id).capitalize(), problem])
			result.warn = true
	var filled: SlotDef = aim.get("filled")
	if filled and Keys.held("unscrew"):
		result = {"key": Keys.key("unscrew"), "time": UNSCREW_TIME, "action": _finish_unscrew.bind(filled.id), "anim": "unscrew"}
	elif filled:
		lines.append("[Hold %s] Unscrew %s" % [Keys.key_name("unscrew"), shop.grid.placement(filled.id).scrap.display_name])
	if Keys.held("wheels"):
		result = {"key": Keys.key("wheels"), "time": WHEEL_TIME, "action": _finish_wheels, "anim": "drill"}
	lines.append("[Hold %s] %s the wheels   %s Ride" % [Keys.key_name("wheels"), "Take off" if shop.wheels_on else "Put back", Keys.hint("ride")])
	result.text = "\n".join(lines)
	return result


# --- Actions ---

func pick_up(node: Node3D) -> void:
	var data: ScrapDef = node.get_meta("scrap")
	if shop.is_full():
		hud.flash_warning("Backpack full! (%d/%d)" % [shop.backpack.size(), Workshop.BACKPACK_SIZE])
		Sfx.play("error")
		return
	var item: Dictionary = node.get_meta("item")
	shop.pick_up(data, item.get("state", SlotGrid.State.RAW), item.get("tint", Color.WHITE))
	Sfx.play("pickup")
	node.set_meta("kind", "taken")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "global_position", camera.global_position - camera.global_basis.z * 0.5 + Vector3(0, -0.4, 0), 0.25)
	tween.tween_property(node, "scale", Vector3.ONE * 0.2, 0.25)
	tween.chain().tween_callback(node.queue_free)
	tween.chain().tween_callback(_refresh_map_scraps)
	hud.update_hotbar(shop)
	hud.say("Got %s! (%d/%d)" % [data.display_name, shop.backpack.size(), Workshop.BACKPACK_SIZE], 2.0)


func buy(scrap: ScrapDef) -> void:
	var problem := shop.buy_problem(scrap)
	if problem != "":
		hud.flash_warning(problem)
		Sfx.play("error")
		return
	shop.buy(scrap)
	Sfx.play("cash")
	hud.update_hotbar(shop)
	hud.say("Bought %s for PHP %d. Salamat po!" % [scrap.display_name, scrap.price], 3.0)


func talk_to(kind: String) -> void:
	if kind == "junk":
		var earned := shop.sell_recyclables()
		if earned > 0:
			Sfx.play("cash")
			hud.update_hotbar(shop)
			hud.say("Mang Berto: \"Salamat! Here's PHP %d.\" You now have PHP %d." % [earned, shop.money], 4.0)
		else:
			hud.say("Mang Berto: \"Bring me bote, bakal at plastik and I'll pay cash. Or buy something nice from the rack!\"", 5.0)
		return
	var lines := {
		"supply": "\"LED lights, speakers, solar panels, and a body shell to turn your cart into a real float!\"",
		"flowers": "\"Fresh from Dangwa! Judges love a floral karosa.\"",
	}
	hud.say("Shopkeeper: %s  You have PHP %d." % [lines.get(kind, "\"Magandang araw!\""), shop.money], 5.0)
	Sfx.play("click")


func drop_item() -> void:
	var item := shop.drop_held()
	if item.is_empty():
		return
	var spot := player.global_position - player.global_basis.z * 1.2
	var body := _add_pickup(item.scrap, spot, player.rotation.y, item)
	body.scale = Vector3.ONE * 0.3
	create_tween().tween_property(body, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("thud", -6.0)
	hud.update_hotbar(shop)
	_refresh_map_scraps()


func _finish_saw() -> void:
	shop.trim()
	Sfx.play("thud", -4.0, 1.4)
	if _bench_item:
		var chip := MeshKit.box(self, Vector3(0.25, 0.12, 0.2), Mats.obj("wood", Color(0.8, 0.62, 0.4)), _bench_item.global_position + Vector3(0, 0.15, 0.6))
		var tween := create_tween()
		tween.tween_property(chip, "position", chip.position + Vector3(0.2, -0.95, 0.4), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(chip, "rotation", Vector3(1.5, 0.4, 2.0), 0.45)
		tween.tween_interval(2.0)
		tween.tween_callback(chip.queue_free)
	hud.say("Cut to shape! Paint it for even more hype.", 3.0)


func _finish_paint(tint: Color) -> void:
	shop.paint(tint)
	Sfx.play("pickup", -6.0, 0.7)
	hud.say("Painted %s! It glows at night now." % Catalog.paint_name(tint).to_lower(), 3.0)


func _finish_repair() -> void:
	shop.repair()
	Sfx.play("screw", -2.0)
	hud.say("Cart repaired! Condition back to 100%.", 3.0)


func _finish_attach(slot_id: StringName) -> void:
	var part_name: String = shop.held().scrap.display_name
	if not shop.attach(slot_id):
		return
	refresh_cart()
	var part := cart_part(slot_id)
	if part:
		var rest: Vector3 = part.position
		part.position = rest + Vector3(0, 0.35, 0)
		part.scale = Vector3.ONE * 0.7
		var tween := create_tween().set_parallel(true)
		tween.tween_property(part, "position", rest, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(part, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for i in 4:
			get_tree().create_timer(0.08 * i).timeout.connect(Sfx.play.bind("screw", -4.0, 1.0 + i * 0.1))
	_roll_speed += 25.0
	hud.say("%s screwed onto the cart! (%d parts)" % [part_name, shop.part_count()], 3.0)
	if shop.parade_ready() and not shop.is_parade_day():
		hud.say("Your karosa is parade-ready! Keep decorating, or press %s to skip to parade day." % Keys.key_name("skip"), 6.0)


func _finish_unscrew(slot_id: StringName) -> void:
	if shop.is_full():
		hud.flash_warning("Backpack full! Make room before unscrewing.")
		Sfx.play("error")
		return
	shop.detach(slot_id)
	refresh_cart()
	Sfx.play("screw", -2.0, 0.8)
	hud.update_hotbar(shop)
	hud.say("Unscrewed. It's back in your backpack.", 2.5)


func _finish_wheels() -> void:
	shop.wheels_on = not shop.wheels_on
	refresh_cart()
	Sfx.play("thud")
	hud.say("Wheels %s." % ("back on. Ready to roll" if shop.wheels_on else "off. The cart rests on hollow blocks and can't move"), 3.0)


func _finish_upgrade() -> void:
	var item_name: String = shop.held().scrap.display_name
	if shop.fit_upgrade():
		refresh_cart()
		Sfx.play("fanfare", -6.0)
		hud.say("%s fitted!" % item_name, 4.0)


## Knocks the highest part off the cart onto the road as a pickup.
func _knock_off_prop() -> void:
	var slots := shop.grid.chassis.slots.filter(func(s: SlotDef) -> bool: return not shop.grid.placement(s.id).is_empty())
	if slots.is_empty():
		return
	slots.sort_custom(func(a: SlotDef, b: SlotDef) -> bool: return a.local_pos.y > b.local_pos.y)
	var slot: SlotDef = slots[0]
	var placed: Dictionary = shop.grid.placement(slot.id).duplicate()
	var from := cart.to_global(MeshKit.mount_point(slot, true))
	shop.grid.remove(slot.id)
	refresh_cart()
	var land := from + cart.global_basis.x * (2.0 if randf() < 0.5 else -2.0) + cart.global_basis.z * 1.5
	var body := _add_pickup(placed.scrap, land, randf() * TAU, placed)
	body.global_position = from
	var tween := create_tween().set_parallel(true)
	tween.tween_property(body, "global_position", Vector3(land.x, 0, land.z), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(body, "rotation", Vector3(0, randf() * TAU, 0), 0.55)
	Sfx.play("thud", 0.0, 1.3)
	hud.flash_warning("Your %s fell off! Pick it up and drill it back on." % placed.scrap.display_name)
	_refresh_map_scraps()


func toggle_drive() -> void:
	if driving:
		dismount()
		return
	if player.global_position.distance_to(cart.global_position) > 4.0:
		return
	if not shop.wheels_on:
		hud.flash_warning("The cart can't move without its wheels. Hold %s to put them back." % Keys.key_name("wheels"))
		Sfx.play("error")
		return
	driving = true
	_cart_speed = 0.0
	_chase_yaw = cart.rotation.y
	_chase_offset = 0.0
	player.velocity = Vector3.ZERO
	# The rider doesn't collide while seated.
	player.collision_layer = 0
	player.collision_mask = 0
	chase.current = true
	view.visible = false
	hud.crosshair.visible = false
	hud.say("Riding the cart. %s/%s drive and brake, %s/%s steer, %s honk, %s to get off." % [Keys.key_name("forward"), Keys.key_name("back"),
		Keys.key_name("left"), Keys.key_name("right"), Keys.key_name("jump"), Keys.key_name("ride")], 4.0)


## Gets off the cart and stands on clear ground beside it.
func dismount() -> void:
	if not driving:
		return
	driving = false
	_cart_speed = 0.0
	var basis := cart.global_basis
	var spot := Vector3.INF
	for offset: Vector3 in [basis.x * 2.0, -basis.x * 2.0, basis.z * 3.4, -basis.z * 3.4, basis.x * 2.0 + basis.z * 2.2, -basis.x * 2.0 + basis.z * 2.2]:
		var p := cart.global_position + offset
		if is_clear(p):
			spot = p
			break
	if spot == Vector3.INF:
		spot = find_clear_spot(cart.global_position, 14.0)
	_stand_at(spot, cart.rotation.y)
	player.collision_layer = LAYER_WORLD
	player.collision_mask = LAYER_WORLD
	camera.current = true
	view.visible = true
	hud.crosshair.visible = true


func _stand_at(p: Vector3, yaw: float) -> void:
	player.global_position = Vector3(p.x, 0.02, p.z)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0, yaw, 0)
	_pitch = 0.0
	head.rotation = Vector3.ZERO
	head.position = Vector3(0, 1.62, 0)
	camera.transform = Transform3D.IDENTITY


## True if a standing player fits at p without touching anything solid.
func is_clear(p: Vector3) -> bool:
	if absf(p.x) > Town.EXTENT + 15.0 or absf(p.z) > Town.EXTENT + 15.0:
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis(), Vector3(p.x, 0.95, p.z))
	query.collision_mask = LAYER_WORLD
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Nearest clear spot on rings around `centre`, or the player's start.
func find_clear_spot(centre: Vector3, radius: float) -> Vector3:
	var r := 1.5
	while r <= radius:
		for i in 16:
			var a := TAU * i / 16.0
			var p := centre + Vector3(cos(a), 0, sin(a)) * r
			if is_clear(p):
				return p
		r += 1.5
	return Town.PLAYER_START


## Moves the player to the nearest clear spot. Pressing it again within a
## few seconds sends them home instead.
func unstuck() -> void:
	if driving:
		dismount()
	var now := Time.get_ticks_msec() / 1000.0
	var spot: Vector3
	if now - _last_unstuck < 6.0:
		spot = Town.PLAYER_START
		hud.say("Sent home to your yard.", 3.0)
	else:
		var here := player.global_position
		spot = find_clear_spot(here + Vector3(0.01, 0, 0), 20.0) if is_clear(here) else find_clear_spot(here, 20.0)
		hud.say("Unstuck! Press %s again to go straight home." % Keys.key_name("unstuck"), 4.0)
	_last_unstuck = now
	_stand_at(spot, player.rotation.y)


## Wipes everything and starts again on Day 1. Singleplayer only.
func restart() -> void:
	RunState.new_game(RunState.chosen_days)
	get_tree().paused = false
	Sfx.loop("chatter", false)
	Sfx.loop("crickets", false)
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func go_to_sleep(passed_out := false) -> void:
	if _busy:
		return
	_busy = true
	dismount()
	Sfx.loop("saw", false)
	shop.sleep(passed_out)
	if shop.is_parade_day():
		_parade_day()
		return
	var card := "Day %d\n%s" % [shop.day, _countdown_text()]
	if passed_out:
		card = "You passed out on the way home...\n" + card + "\n(You slept in. It's already 9:00.)"
	hud.fade_through(func() -> void:
		_stand_at(Town.WAKE_SPOT, PI / 2.0)
		spawn_scraps()
		_warned_late = false
		_busy = false, card, 2.4)
	Sfx.play("drum", -4.0)


func try_skip() -> void:
	if shop.is_parade_day():
		return
	if not shop.parade_ready():
		hud.flash_warning("To skip to parade day you need wheels on and at least %d parts on the cart (you have %d)." % [Workshop.MIN_PARTS, shop.part_count()])
		Sfx.play("error")
		return
	shop.skip_to_parade()
	_busy = true
	_parade_day()


func _parade_day() -> void:
	_busy = true
	dismount()
	if shop.parade_ready():
		RunState.grid = shop.grid
		hud.fade_through(func() -> void:
			Sfx.loop("chatter", false)
			Sfx.loop("crickets", false)
			get_tree().change_scene_to_file("res://scenes/parade/parade_run.tscn"), "It's parade day!\nFiesta ng Barangay Karosa", 2.2)
		return
	hud.fade_through(func() -> void:
		shop.new_season()
		_stand_at(Town.WAKE_SPOT, PI / 2.0)
		spawn_scraps()
		_busy = false,
		"Parade day came, but your karosa wasn't ready.\n(It needs wheels and at least %d parts.)\n\nAnother fiesta is coming. Try again!" % Workshop.MIN_PARTS, 3.5)


# --- Frame update ---

func _physics_process(delta: float) -> void:
	var look := Vector2(float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT)),
		float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN)))
	if look != Vector2.ZERO:
		_look(look.x * 2.2 * delta, look.y * 1.6 * delta)
	if not _busy:
		_update_clock(delta)
	if driving:
		_drive(delta)
	else:
		_walk(delta)
		_cart_speed = move_toward(_cart_speed, 0.0, BRAKE * delta)
	_update_cart_body(delta)
	_update_people()
	_update_aim()
	var ctx := {} if _busy or driving else context()
	_work_on(ctx, delta)
	_update_ghost()
	_update_view_model(ctx, delta)
	hud.set_prompt("" if driving else ctx.get("text", ""), ctx.get("warn", false))
	_update_hud()


func _update_clock(delta: float) -> void:
	if shop.advance(delta):
		go_to_sleep(true)
		return
	sky.apply(shop.hour)
	if shop.hour >= Workshop.WARNING_HOUR and not _warned_late:
		_warned_late = true
		hud.say("It's getting late! Head home to bed before 22:00 or you'll pass out on the street.", 6.0)
		Sfx.play("error", -8.0)
	var night := sky.is_night()
	if night != _cricket_on:
		_cricket_on = night
		Sfx.loop("crickets", night, -16.0)


func _walk(delta: float) -> void:
	var input := Vector2(Keys.axis("left", "right"), Keys.axis("forward", "back"))
	if _busy or hud.menu_open():
		input = Vector2.ZERO
	var speed := RUN_SPEED if Keys.held("run") else WALK_SPEED
	var dir := (player.global_basis * Vector3(input.x, 0, input.y)).limit_length(1.0)
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	if player.is_on_floor():
		player.velocity.y = 0.0
		if Keys.held("jump") and not _busy:
			player.velocity.y = JUMP
	else:
		player.velocity.y = maxf(player.velocity.y - GRAVITY * delta, -20.0)
	player.move_and_slide()
	if player.global_position.y < -5.0 or player.global_position.y > 12.0:
		_stand_at(Town.PLAYER_START, player.rotation.y)
	var moving := dir.length() > 0.1 and player.is_on_floor()
	_bob += delta * (speed * 2.2 if moving else 0.0)
	head.position.y = 1.62 + (sin(_bob) * 0.05 if moving else 0.0)
	_step_time -= delta
	if moving and _step_time <= 0.0:
		_step_time = 0.42 if speed == WALK_SPEED else 0.3
		Sfx.play("step", -14.0, randf_range(0.9, 1.1))


## Bicycle-model steering: the front wheels turn, the cart follows them.
func _drive(delta: float) -> void:
	var throttle := Keys.axis("back", "forward")
	var steer_in := Keys.axis("right", "left")
	if hud.menu_open():
		throttle = 0.0
		steer_in = 0.0
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var load_factor := 180.0 / maxf(stats.total_mass, 180.0)
	var top := (7.0 if shop.wheel_level == 0 else 9.0) * (0.6 + 0.4 * load_factor) * (0.5 + 0.5 * shop.condition / 100.0)
	if throttle > 0.0:
		_cart_speed += ACCEL * load_factor * throttle * delta * (1.0 - clampf(_cart_speed / top, 0.0, 1.0))
	elif throttle < 0.0:
		_cart_speed += (BRAKE if _cart_speed > 0.2 else ACCEL * 0.6) * throttle * delta
		_cart_speed = maxf(_cart_speed, -2.5)
	var resist := 0.35 + 0.02 * _cart_speed * _cart_speed
	_cart_speed = move_toward(_cart_speed, 0.0, resist * delta)
	var max_steer := MAX_STEER / (1.0 + absf(_cart_speed) * 0.09)
	_steer = move_toward(_steer, steer_in * max_steer, 2.2 * delta)
	var yaw_rate := _cart_speed * tan(_steer) / WHEELBASE
	cart.rotation.y += yaw_rate * delta
	cart.velocity = -cart.global_basis.z * _cart_speed
	var before := absf(_cart_speed)
	cart.move_and_slide()
	cart.position.y = 0.0
	if cart.get_slide_collision_count() > 0 and before > 2.5:
		_crash(before)
	_check_bumps()
	# The deck leans out of the turn a little, then settles.
	var target := clampf(-_cart_speed * yaw_rate * 2.5 * clampf(stats.com.y, 0.5, 1.5), -MAX_ROLL, MAX_ROLL)
	_roll_speed += (target - _roll) * 30.0 * delta
	player.global_position = cart.global_position + Vector3(0, 0.3, 0)
	# Chase camera outside the cart; the mouse swings it around.
	_chase_yaw = lerp_angle(_chase_yaw, cart.rotation.y, 2.5 * delta)
	_chase_offset = move_toward(_chase_offset, 0.0, 0.4 * delta)
	var back := Vector3(0, 3.4, 7.5).rotated(Vector3.UP, _chase_yaw + _chase_offset)
	chase.global_position = cart.global_position + back
	chase.look_at(cart.global_position + Vector3(0, 1.4, 0))


func _crash(speed: float) -> void:
	var damage := speed * 2.5
	shop.damage(damage)
	_roll_speed += signf(randf() - 0.5) * speed * 6.0
	_cart_speed = -signf(_cart_speed) * minf(speed * 0.25, 1.5)
	Sfx.play("crash", 0.0)
	hud.flash_damage(0.25 + speed * 0.03)
	hud.say("Crash! Cart condition %d%%" % roundi(shop.condition), 2.5)
	if speed > 5.0:
		_knock_off_prop()


## Potholes, manholes and rough patches jolt the cart through its wheels.
func _check_bumps() -> void:
	var speed := absf(_cart_speed)
	if speed < 0.5:
		return
	var wheels: Array[Vector3] = []
	for x: float in [-MeshKit.WHEEL_X, MeshKit.WHEEL_X]:
		for z: float in [-MeshKit.WHEEL_Z, MeshKit.WHEEL_Z]:
			wheels.append(cart.to_global(Vector3(x, 0, z)))
	var now := Time.get_ticks_msec() / 1000.0
	var on_rough := false
	for i in town.bumps.size():
		var bump: Dictionary = town.bumps[i]
		var centre: Vector3 = bump.pos
		if centre.distance_squared_to(cart.global_position) > 64.0:
			continue
		for w in wheels:
			var d := Vector2(w.x - centre.x, w.z - centre.z)
			var inside: bool = d.length() < bump.r
			if bump.kind == "rough":
				var ext: Vector2 = bump.extent
				inside = absf(d.x) < ext.x and absf(d.y) < ext.y
				if inside:
					on_rough = true
				continue
			if not inside or now - _bump_cooldown.get(i, -10.0) < 1.2:
				continue
			_bump_cooldown[i] = now
			var side := signf(cart.to_local(w).x)
			if bump.kind == "pothole":
				_roll_speed += side * (20.0 + speed * 8.0)
				_cart_speed *= 0.85
				shop.damage(1.0 + speed * 0.8)
				Sfx.play("thud", 0.0)
				hud.flash_damage(0.15 + speed * 0.02)
				if speed > 4.5 and randf() < 0.6:
					_knock_off_prop()
				else:
					hud.say("Lubak! Pothole. Cart condition %d%%" % roundi(shop.condition), 2.0)
			else:
				_roll_speed += side * 6.0
				Sfx.play("rattle", -6.0)
			break
	if on_rough:
		_rough_time -= get_physics_process_delta_time()
		_roll_speed += randf_range(-1, 1) * speed * 1.5
		_cart_speed = move_toward(_cart_speed, 0.0, 0.8 * get_physics_process_delta_time())
		if _rough_time <= 0.0:
			_rough_time = 0.18
			Sfx.play("rattle", -10.0, randf_range(0.8, 1.2))
			shop.damage(0.05 * speed)


func _update_cart_body(delta: float) -> void:
	# Spring that pulls the deck tilt back to level.
	_roll_speed += (-40.0 * _roll - 7.0 * _roll_speed) * delta
	_roll = clampf(_roll + _roll_speed * delta, -MAX_ROLL * 1.6, MAX_ROLL * 1.6)
	if _deck:
		_deck.rotation.z = deg_to_rad(_roll)
	var radius := MeshKit.wheel_radius(shop.wheel_level)
	for wheel in get_tree().get_nodes_in_group("wheel"):
		if _cart_model and _cart_model.is_ancestor_of(wheel):
			wheel.rotation.x -= _cart_speed * delta / radius
	for steer in get_tree().get_nodes_in_group("steer"):
		if _cart_model and _cart_model.is_ancestor_of(steer):
			steer.rotation.y = _steer
	for fan in get_tree().get_nodes_in_group("spin"):
		fan.rotation.z += delta * 8.0


## People fall over when the cart hits them; chickens scatter. Also sets
## the volume of the crowd chatter.
func _update_people() -> void:
	var speed := absf(_cart_speed)
	var nearest := INF
	for node in _people:
		var d := node.global_position.distance_to(player.global_position)
		if node is Person:
			nearest = minf(nearest, d)
		if speed < 1.2:
			continue
		var local := cart.to_local(node.global_position)
		if node is Person and absf(local.x) < 1.5 and absf(local.z) < 2.6 and node.knock_down(cart.global_position, speed * 0.3):
			Sfx.play("oof", 0.0, randf_range(0.85, 1.2))
			Sfx.play("thud", -4.0)
			_cart_speed *= 0.7
			shop.damage(1.5)
			hud.say("Aray! Watch where you're driving!", 2.5)
		elif node is Critter and local.length() < 4.5:
			node.scare(cart.global_position)
	_chatter_timer -= get_physics_process_delta_time()
	if _chatter_timer <= 0.0:
		_chatter_timer = 0.4
		Sfx.set_loop_volume("chatter", lerpf(-12.0, -60.0, clampf((nearest - 2.0) / 14.0, 0.0, 1.0)))


# --- Holding a key: saw, paint, drill, repair ---

func _work_on(ctx: Dictionary, delta: float) -> void:
	var key: int = ctx.get("key", 0)
	var holding := key != 0 and Input.is_physical_key_pressed(key) and not hud.menu_open()
	var anim: String = ctx.get("anim", "") if holding else ""
	if anim != _work_key:
		_work = 0.0
		_work_key = anim
		_set_work_effects(anim)
	if not holding:
		hud.set_progress(0.0)
		return
	_work += delta
	hud.set_progress(_work / float(ctx.time))
	if _work >= float(ctx.time):
		_work = 0.0
		_work_key = ""
		_set_work_effects("")
		ctx.action.call()
		hud.update_hotbar(shop)
		hud.set_progress(0.0)


func _set_work_effects(anim: String) -> void:
	Sfx.loop("saw", anim == "saw", -4.0)
	Sfx.loop("brush", anim == "paint", -6.0)
	Sfx.loop("drill", anim == "drill" or anim == "unscrew", -8.0)
	_sawdust.emitting = anim == "saw"
	_paint_drops.emitting = anim == "paint"
	_sparks.emitting = anim == "drill" or anim == "unscrew"
	if _bench_item:
		_bench_item.queue_free()
		_bench_item = null
	var item := shop.held()
	if anim == "saw" and not item.is_empty():
		_bench_item = MeshKit.scrap(item.scrap, item.state, item.tint)
		_bench_item.position = Town.BENCH + Vector3(0, 0.92, 0)
		_bench_item.rotation = Vector3(0, PI / 2.0, 0)
		_bench_item.scale = Vector3.ONE * 0.8
		add_child(_bench_item)
		_sawdust.global_position = Town.BENCH + Vector3(0.0, 1.0, 0.7)
	if anim == "paint":
		_paint_drops.global_position = camera.global_position - camera.global_basis.z * 0.7 + Vector3(0, -0.35, 0)
		_paint_drops.material_override = Mats.obj("plain", aim.node.get_meta("color") if aim.get("kind") == "paint" else Color.WHITE)
	if (anim == "drill" or anim == "unscrew") and aim.has("point"):
		_sparks.global_position = aim.point


## The held item and tools in front of the camera.
func _update_view_model(ctx: Dictionary, delta: float) -> void:
	var item := shop.held()
	var tool_name := _work_key
	if tool_name == "" and aim.get("kind") == "cart" and ctx.has("key"):
		tool_name = "drill_ready"
	var key := "%s|%s|%s|%s|%s" % [item.get("scrap", ""), item.get("state", -1), item.get("tint", ""), tool_name, driving]
	if key != _view_key:
		_view_key = key
		for node: Node3D in [_view_item, _view_tool]:
			if node:
				node.queue_free()
		_view_item = null
		_view_tool = null
		view.visible = not driving
		if not item.is_empty() and tool_name != "saw":
			_view_item = MeshKit.scrap(item.scrap, item.state, item.tint)
			_view_item.scale = Vector3.ONE * (0.35 if tool_name == "" else 0.25)
			_view_item.position = Vector3(0.3, -0.5, -0.75) if tool_name == "" else Vector3(-0.35, -0.5, -0.7)
			_view_item.rotation.y = 0.5
			view.add_child(_view_item)
		match tool_name:
			"saw": _view_tool = MeshKit.saw()
			"paint": _view_tool = MeshKit.brush()
			"drill", "unscrew", "drill_ready": _view_tool = MeshKit.drill()
		if _view_tool:
			_view_tool.position = Vector3(0.28, -0.3, -0.55)
			view.add_child(_view_tool)
		view.get_node("HandL").visible = _view_item != null and _view_tool != null
	var t := Time.get_ticks_msec() / 1000.0
	view.position = Vector3(sin(_bob * 0.5) * 0.01, absf(cos(_bob * 0.5)) * -0.01, 0)
	head.rotation.z = 0.0
	if _view_tool:
		match _work_key:
			"saw":
				_view_tool.position = Vector3(0.18, -0.38, -0.6 + sin(t * 9.0) * 0.16)
				_view_tool.rotation = Vector3(-0.35, 0.1, 0)
				head.rotation.z = sin(t * 9.0) * 0.004
			"paint":
				_view_tool.position = Vector3(0.22 + sin(t * 6.0) * 0.1, -0.28 + cos(t * 6.0) * 0.06, -0.6)
				_view_tool.rotation = Vector3(-0.6, 0, sin(t * 6.0) * 0.4)
			"drill", "unscrew":
				_view_tool.position = Vector3(0.25, -0.28, -0.5 + sin(t * 40.0) * 0.005)
				_view_tool.get_node("Bit").rotation.y += delta * (40.0 if _work_key == "drill" else -40.0)
				head.rotation.z = sin(t * 50.0) * 0.003
			_:
				_view_tool.position = Vector3(0.28, -0.32, -0.55)
	if _view_item and _work_key == "paint":
		_view_item.rotation.y += delta * 0.8


## Shows where the held scrap would go on the cart.
func _update_ghost() -> void:
	var item := shop.held()
	var wanted: bool = aim.get("kind") == "cart" and not item.is_empty() and not shop.is_upgrade(item) and not shop.is_recyclable(item) and not driving
	var key := ""
	if wanted:
		var slot: SlotDef = aim.slot
		key = "%s|%s|%s" % [item.scrap.id, slot.id, shop.placement_problem(slot) == ""]
	if key == _ghost_key:
		return
	_ghost_key = key
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	for marker in _slot_markers.get_children():
		marker.queue_free()
	if not wanted:
		return
	var slot: SlotDef = aim.slot
	var ok := shop.placement_problem(slot) == ""
	_ghost = MeshKit.scrap(item.scrap)
	_apply_material(_ghost, Mats.ghost(ok))
	_ghost.position = MeshKit.mount_point(slot, shop.wheels_on)
	_ghost.rotation.y = MeshKit.SOCKET_YAW[slot.socket]
	cart.add_child(_ghost)
	for other in shop.grid.chassis.slots:
		if shop.placement_problem(other) == "":
			var ring := MeshKit.ring(_slot_markers, 0.22, 0.17, Mats.ghost(true), Vector3.ZERO)
			ring.global_position = cart.to_global(MeshKit.mount_point(other, shop.wheels_on) + Vector3(0, 0.04, 0))


func _apply_material(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is Label3D:
		node.visible = false
	for child in node.get_children():
		_apply_material(child, mat)


func _update_hud() -> void:
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var h := int(shop.hour)
	var m := int(fmod(shop.hour, 1.0) * 60.0) / 10 * 10
	var period := "Night" if sky.is_night() else "Evening" if h >= 17 else "Afternoon" if h >= 12 else "Morning"
	hud.clock.text = "Day %d of %d   %02d:%02d  (%s)" % [shop.day, shop.parade_day, h, m, period]
	hud.money.text = "PHP %d" % shop.money
	var goal := ""
	if shop.part_count() < Workshop.MIN_PARTS:
		goal = "Drill %d parts onto your cart (%d/%d)" % [Workshop.MIN_PARTS, shop.part_count(), Workshop.MIN_PARTS]
	elif not shop.wheels_on:
		goal = "Put the wheels back on your cart (hold %s)" % Keys.key_name("wheels")
	else:
		goal = "Ready for the parade! Decorate more, or press %s to skip" % Keys.key_name("skip")
	hud.objective.text = "%s\n%s" % [_countdown_text(), goal]
	var combos: PackedStringArray = []
	for synergy in Catalog.SYNERGIES:
		if synergy.id in stats.active_synergies:
			combos.append(synergy.display_name)
	hud.stats.text = "Your Karosa%s\nParts %d/%d   Mass %.0f kg\nHeight %.1f m%s   Hype %d\nWheels: %s%s" % [
		"  (float shell)" if shop.covered else "", shop.part_count(), shop.grid.chassis.slots.size(), stats.total_mass, stats.height,
		"  TOO TALL!" if stats.over_clearance else "", stats.hype,
		("bicycle" if shop.wheel_level == 0 else "tricycle") if shop.wheels_on else "OFF",
		"\nCombos: " + ", ".join(combos) if combos else ""]
	hud.set_condition(shop.condition)
	for map: Hud.TownMap in [hud.minimap, hud.map]:
		if map.visible:
			map.player_pos = cart.global_position if driving else player.global_position
			map.player_yaw = cart.rotation.y if driving else player.rotation.y
			map.cart_pos = cart.global_position
			map.queue_redraw()
