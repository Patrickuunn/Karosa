extends Node3D
## Free roam in first person: scavenge, saw, paint, drill parts onto the
## cart, ride it around, and get ready before parade day.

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
const SCRAPS_PER_DAY := 34
const LAYER_WORLD := 1
const LAYER_INTERACT := 2

var shop: Workshop
var town: Town
var sky: DayNight
var hud: Hud
var player := CharacterBody3D.new()
var head := Node3D.new()
var camera := Camera3D.new()
var view := Node3D.new()
var cart := CharacterBody3D.new()
var driving := false
var mouse_sensitivity := 0.0025 * RunState.mouse_scale
var _pitch := 0.0
var _cart_model: Node3D
var _cart_sway := 0.0
var _cart_sway_speed := 0.0
var _cart_speed := 0.0
var _chase_yaw := 0.0
var _scrap_root := Node3D.new()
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
## What the player is looking at: { kind, node, point, slot }.
var aim := {}


func _ready() -> void:
	Sfx.setup(self)
	shop = RunState.ensure()
	town = Town.build(self)
	sky = DayNight.new()
	sky.lamps = town.lamps
	add_child(sky)
	_build_player()
	_build_cart()
	_build_stations()
	add_child(_scrap_root)
	add_child(_slot_markers)
	_build_particles()
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.resumed.connect(_set_paused.bind(false))
	hud.quit_to_menu.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn"))
	sky.focus = player
	spawn_scraps()
	hud.update_hotbar(shop)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if shop.is_parade_day():
		_parade_day()
	else:
		hud.fade.modulate.a = 1.0
		hud.fade_through(func() -> void: pass, "Day %d - Barangay Karosa\n%s" % [shop.day, _countdown_text()], 1.8)
		hud.say("Build a karosa for the fiesta! Scrap is scattered all over the barangay.", 7.0)


func _countdown_text() -> String:
	var left := shop.days_left()
	return "The fiesta parade is today!" if left <= 0 else "The fiesta parade is in %d day%s" % [left, "" if left == 1 else "s"]


func _build_player() -> void:
	player.name = "Player"
	player.collision_layer = LAYER_WORLD
	player.collision_mask = LAYER_WORLD
	player.position = Town.PLAYER_START
	player.rotation.y = PI * 0.8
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
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.0, 4.2)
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


## Invisible boxes the crosshair can hit to use the workshop.
func _marker(kind: String, pos: Vector3, size: Vector3, data := {}) -> StaticBody3D:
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
	add_child(body)
	return body


func _build_stations() -> void:
	_marker("bench", Town.BENCH + Vector3(0, 0.55, 0), Vector3(1.3, 1.1, 2.4))
	_marker("bed", Town.BED + Vector3(0, 0.45, 0), Vector3(1.8, 1.0, 2.5))
	for bucket: Dictionary in town.paint_buckets:
		_marker("paint", bucket.pos, Vector3(0.55, 0.7, 0.55), {"paint": bucket.name, "color": bucket.color})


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
	_cart_model = MeshKit.cart(shop.grid, shop.wheels_on, shop.wheel_level)
	cart.add_child(_cart_model)


func spawn_scraps() -> void:
	for child in _scrap_root.get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([shop.day, shop.seasons, 77])
	var spots := Array(town.scrap_spots)
	spots.shuffle()
	for i in mini(SCRAPS_PER_DAY, spots.size()):
		_add_pickup(Catalog.random_scrap(rng), spots[i], rng.randf() * TAU)
	if shop.wheel_level == 0 and not shop.backpack.any(func(item: Dictionary) -> bool: return shop.is_upgrade(item)):
		_add_pickup(Catalog.WHEEL_UPGRADE, Town.UPGRADE_SPOT, 0.3)
	_refresh_map_scraps()


func _add_pickup(data: ScrapDef, pos: Vector3, yaw: float, item := {}) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACT
	body.collision_mask = 0
	body.position = pos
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
		if not child.is_queued_for_deletion():
			points.append(child.position)
	hud.map.scraps = points


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(-event.relative.x * mouse_sensitivity, -event.relative.y * mouse_sensitivity)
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
		_set_paused(true)
		return
	if _busy or get_tree().paused:
		return
	match event.physical_keycode:
		KEY_E:
			if aim.get("kind") == "scrap":
				pick_up(aim.node)
			elif aim.get("kind") == "bed":
				go_to_sleep()
		KEY_G: toggle_drive()
		KEY_Q: drop_item()
		KEY_M:
			hud.map.visible = not hud.map.visible
		KEY_H:
			hud.help.visible = not hud.help.visible
		KEY_P: try_skip()
		KEY_SPACE:
			if driving:
				Sfx.play("horn", -4.0)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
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
		_chase_yaw += yaw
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


func _key(key: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(key) else 0.0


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


## Works out the prompt and what holding E, R or F would do right now.
## Returns { text, warn, key, time, action, anim }.
func context() -> Dictionary:
	var item := shop.held()
	match aim.get("kind", ""):
		"scrap":
			var data: ScrapDef = aim.node.get_meta("scrap")
			if shop.is_full():
				return {"text": "Backpack full! (%d/%d)  Drill parts onto your cart or drop one with Q" % [shop.backpack.size(), Workshop.BACKPACK_SIZE], "warn": true}
			return {"text": "[E] Pick up %s\n%s" % [data.display_name, data.blurb]}
		"bench":
			if item.is_empty():
				return {"text": "Saw bench. Bring a raw scrap here to cut it to shape."}
			if shop.is_upgrade(item):
				return {"text": "No need to saw the wheels."}
			if item.state != SlotGrid.State.RAW:
				return {"text": "%s is already cut. Paint it or drill it onto the cart." % item.scrap.display_name}
			return {"text": "[Hold E] Saw %s to shape (+25%% hype)" % item.scrap.display_name, "key": KEY_E, "time": SAW_TIME, "action": _finish_saw, "anim": "saw"}
		"paint":
			var paint_name: String = aim.node.get_meta("paint")
			if item.is_empty() or shop.is_upgrade(item):
				return {"text": "Paint: %s. Bring a cut part here." % paint_name}
			if item.state == SlotGrid.State.RAW:
				return {"text": "Saw %s at the bench before painting it." % item.scrap.display_name, "warn": true}
			return {"text": "[Hold E] Paint %s %s (+50%% hype, lights it up)" % [item.scrap.display_name, paint_name], "key": KEY_E, "time": PAINT_TIME,
				"action": _finish_paint.bind(aim.node.get_meta("color")), "anim": "paint"}
		"bed":
			var text := "[E] Sleep until tomorrow (Day %d)" % mini(shop.day + 1, Workshop.PARADE_DAY)
			if shop.parade_ready():
				text += "\n[P] Skip to parade day"
			return {"text": text}
		"cart":
			return _cart_context(item)
	if item.is_empty():
		return {}
	return {"text": ""}


func _cart_context(item: Dictionary) -> Dictionary:
	var lines: PackedStringArray = []
	var result := {}
	if shop.is_upgrade(item):
		if shop.wheel_level > 0:
			return {"text": "Tricycle wheels are already fitted."}
		return {"text": "[Hold E] Fit the tricycle wheels (faster, steadier)", "key": KEY_E, "time": WHEEL_TIME * 1.5, "action": _finish_upgrade, "anim": "drill"}
	if not item.is_empty():
		var slot: SlotDef = aim.slot
		var problem := shop.placement_problem(slot)
		if problem == "":
			result = {"key": KEY_E, "time": DRILL_TIME, "action": _finish_attach.bind(slot.id), "anim": "drill"}
			lines.append("[Hold E] Drill %s onto %s" % [item.scrap.display_name, String(slot.id).capitalize()])
		else:
			lines.append("%s: %s" % [String(slot.id).capitalize(), problem])
			result.warn = true
	var filled: SlotDef = aim.get("filled")
	if filled and Input.is_physical_key_pressed(KEY_R):
		result = {"key": KEY_R, "time": UNSCREW_TIME, "action": _finish_unscrew.bind(filled.id), "anim": "unscrew"}
	elif filled:
		lines.append("[Hold R] Unscrew %s" % shop.grid.placement(filled.id).scrap.display_name)
	if Input.is_physical_key_pressed(KEY_F):
		result = {"key": KEY_F, "time": WHEEL_TIME, "action": _finish_wheels, "anim": "drill"}
	lines.append("[Hold F] %s the wheels   [G] Ride" % ("Take off" if shop.wheels_on else "Put back"))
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
	shop.pick_up(data)
	if not item.is_empty():
		shop.held().state = item.state
		shop.held().tint = item.tint
	Sfx.play("pickup")
	# Fly the scrap into your hands.
	node.set_meta("kind", "taken")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "global_position", camera.global_position - camera.global_basis.z * 0.5 + Vector3(0, -0.4, 0), 0.25)
	tween.tween_property(node, "scale", Vector3.ONE * 0.2, 0.25)
	tween.chain().tween_callback(node.queue_free)
	tween.chain().tween_callback(_refresh_map_scraps)
	hud.update_hotbar(shop)
	hud.say("Got %s! (%d/%d)" % [data.display_name, shop.backpack.size(), Workshop.BACKPACK_SIZE], 2.0)


func drop_item() -> void:
	var item := shop.drop_held()
	if item.is_empty():
		return
	var spot := player.global_position - player.global_basis.z * 1.2
	var body := _add_pickup(item.scrap, Vector3(spot.x, 0, spot.z), player.rotation.y, item)
	body.scale = Vector3.ONE * 0.3
	create_tween().tween_property(body, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("thud", -6.0)
	hud.update_hotbar(shop)
	_refresh_map_scraps()


func _finish_saw() -> void:
	shop.trim()
	Sfx.play("thud", -4.0, 1.4)
	if _bench_item:
		# The offcut drops off the end of the bench.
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


func _finish_attach(slot_id: StringName) -> void:
	var part_name: String = shop.held().scrap.display_name
	if not shop.attach(slot_id):
		return
	refresh_cart()
	var part := _cart_model.get_node_or_null(NodePath(String(slot_id)))
	if part:
		var rest: Vector3 = part.position
		part.position = rest + Vector3(0, 0.35, 0)
		part.scale = Vector3.ONE * 0.7
		var tween := create_tween().set_parallel(true)
		tween.tween_property(part, "position", rest, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(part, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for i in 4:
			get_tree().create_timer(0.08 * i).timeout.connect(Sfx.play.bind("screw", -4.0, 1.0 + i * 0.1))
	_cart_sway_speed += 2.5
	hud.say("%s screwed onto the cart! (%d parts)" % [part_name, shop.part_count()], 3.0)
	if shop.parade_ready() and not shop.is_parade_day():
		hud.say("Your karosa is parade-ready! Keep decorating, or press P at any time to skip to parade day.", 6.0)


func _finish_unscrew(slot_id: StringName) -> void:
	if shop.is_full():
		hud.flash_warning("Backpack full! Make room before unscrewing.")
		Sfx.play("error")
		return
	shop.detach(slot_id)
	refresh_cart()
	Sfx.play("screw", -2.0, 0.8)
	hud.say("Unscrewed. It's back in your backpack.", 2.5)


func _finish_wheels() -> void:
	shop.wheels_on = not shop.wheels_on
	refresh_cart()
	Sfx.play("thud")
	_cart_sway_speed += 3.0
	hud.say("Wheels %s." % ("back on. Ready to roll" if shop.wheels_on else "off. The cart rests on hollow blocks and can't move"), 3.0)


func _finish_upgrade() -> void:
	if shop.upgrade_wheels():
		refresh_cart()
		Sfx.play("fanfare", -6.0)
		hud.say("Tricycle wheels fitted! Faster and steadier in the parade.", 4.0)


func toggle_drive() -> void:
	if driving:
		driving = false
		player.global_position = cart.global_position + cart.global_basis.x * 2.0
		player.rotation.y = cart.rotation.y
		camera.current = true
		hud.crosshair.visible = true
		return
	if player.global_position.distance_to(cart.global_position) > 4.0:
		return
	if not shop.wheels_on:
		hud.flash_warning("The cart can't move without its wheels. Hold F to put them back.")
		Sfx.play("error")
		return
	driving = true
	_chase_yaw = cart.rotation.y
	hud.crosshair.visible = false
	hud.say("Riding the cart. W/S drive, A/D steer, Space horn, G to get off.", 4.0)


func go_to_sleep(passed_out := false) -> void:
	if _busy:
		return
	_busy = true
	if driving:
		toggle_drive()
	Sfx.loop("saw", false)
	var card := ""
	shop.sleep(passed_out)
	if shop.is_parade_day():
		_parade_day()
		return
	card = "Day %d\n%s" % [shop.day, _countdown_text()]
	if passed_out:
		card = "You passed out on the way home...\n" + card + "\n(You slept in. It's already 9:00.)"
	hud.fade_through(func() -> void:
		player.global_position = Town.WAKE_SPOT
		player.velocity = Vector3.ZERO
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
	if shop.parade_ready():
		RunState.grid = shop.grid
		hud.fade_through(func() -> void:
			get_tree().change_scene_to_file("res://scenes/parade/parade_run.tscn"), "It's parade day!\nFiesta ng Barangay Karosa", 2.2)
		return
	hud.fade_through(func() -> void:
		shop.new_season()
		player.global_position = Town.WAKE_SPOT
		spawn_scraps()
		_busy = false,
		"Parade day came, but your karosa wasn't ready.\n(It needs wheels and at least %d parts.)\n\nThe barangay holds another fiesta soon. Try again!" % Workshop.MIN_PARTS, 3.5)


# --- Frame update ---

func _physics_process(delta: float) -> void:
	var look := Vector2(_key(KEY_LEFT) - _key(KEY_RIGHT), _key(KEY_UP) - _key(KEY_DOWN))
	if look != Vector2.ZERO:
		_look(look.x * 2.2 * delta, look.y * 1.6 * delta)
	if not _busy:
		_update_clock(delta)
	if driving:
		_drive(delta)
	else:
		_walk(delta)
	_update_cart_idle(delta)
	_update_aim()
	var ctx := {} if _busy else context()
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
	var input := Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_S) - _key(KEY_W))
	if _busy:
		input = Vector2.ZERO
	var speed := RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
	var dir := (player.global_basis * Vector3(input.x, 0, input.y)).limit_length(1.0)
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	if player.is_on_floor():
		if Input.is_physical_key_pressed(KEY_SPACE) and not _busy:
			player.velocity.y = JUMP
	else:
		player.velocity.y -= GRAVITY * delta
	player.move_and_slide()
	if player.global_position.y < -5.0:
		player.global_position = Town.PLAYER_START
	var moving := dir.length() > 0.1 and player.is_on_floor()
	_bob += delta * (speed * 2.2 if moving else 0.0)
	head.position.y = 1.62 + (sin(_bob) * 0.05 if moving else 0.0)
	_step_time -= delta
	if moving and _step_time <= 0.0:
		_step_time = 0.42 if speed == WALK_SPEED else 0.3
		Sfx.play("step", -14.0, randf_range(0.9, 1.1))


func _drive(delta: float) -> void:
	var throttle := _key(KEY_W) - _key(KEY_S)
	var steer := _key(KEY_A) - _key(KEY_D)
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var top := (7.5 if shop.wheel_level == 0 else 9.5) * 180.0 / maxf(stats.total_mass, 180.0) + 2.0
	_cart_speed = move_toward(_cart_speed, throttle * top, (6.0 if throttle != 0.0 else 4.0) * delta)
	var turn := steer * 1.4 * clampf(absf(_cart_speed) / 3.0, 0.0, 1.0) * signf(_cart_speed)
	cart.rotation.y += turn * delta
	cart.velocity = -cart.global_basis.z * _cart_speed + Vector3(0, -2.0, 0)
	cart.move_and_slide()
	if cart.get_slide_collision_count() > 0 and absf(_cart_speed) > 3.0:
		_cart_speed *= 0.4
		_cart_sway_speed += 4.0 * signf(steer + 0.01)
		Sfx.play("thud", -2.0)
	cart.position.y = 0.0
	_cart_sway_speed += turn * _cart_speed * 0.9 * delta * 10.0 * clampf(stats.com.y, 0.5, 2.0)
	player.global_position = cart.global_position + Vector3(0, 0.3, 0)
	for wheel in get_tree().get_nodes_in_group("wheel"):
		if _cart_model.is_ancestor_of(wheel):
			wheel.rotation.x -= _cart_speed * delta / 0.45
	# Chase camera, outside the cart.
	_chase_yaw = lerp_angle(_chase_yaw, cart.rotation.y, 2.5 * delta)
	var back := Vector3(0, 3.4, 7.5).rotated(Vector3.UP, _chase_yaw)
	camera.global_position = cart.global_position + back
	camera.look_at(cart.global_position + Vector3(0, 1.4, 0))


func _update_cart_idle(delta: float) -> void:
	# A spring keeps the float swaying a little after bumps and turns.
	_cart_sway_speed += (-18.0 * _cart_sway - 3.5 * _cart_sway_speed) * delta
	_cart_sway += _cart_sway_speed * delta
	if _cart_model:
		_cart_model.rotation.z = _cart_sway * 0.06
	for fan in get_tree().get_nodes_in_group("spin"):
		fan.rotation.z += delta * 8.0


# --- Holding E: saw, paint and drill ---

func _work_on(ctx: Dictionary, delta: float) -> void:
	var key: int = ctx.get("key", 0)
	var holding := key != 0 and Input.is_physical_key_pressed(key)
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
		# The scrap goes onto the bench while you cut it.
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
				head.rotation.z = 0.0
	else:
		head.rotation.z = 0.0
	if _view_item and _work_key == "paint":
		_view_item.rotation.y += delta * 0.8


## Shows where the held scrap would go on the cart.
func _update_ghost() -> void:
	var item := shop.held()
	var wanted: bool = aim.get("kind") == "cart" and not item.is_empty() and not shop.is_upgrade(item) and not driving
	var key := ""
	if wanted:
		var slot: SlotDef = aim.slot
		var ok := shop.placement_problem(slot) == ""
		key = "%s|%s|%s" % [item.scrap.id, slot.id, ok]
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
	# Small rings on every free spot that can take this item.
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
	hud.clock.text = "Day %d of %d   %02d:%02d  (%s)" % [shop.day, Workshop.PARADE_DAY, h, m, period]
	var goal := ""
	if shop.part_count() < Workshop.MIN_PARTS:
		goal = "Find scrap and drill %d parts onto your cart (%d/%d)" % [Workshop.MIN_PARTS, shop.part_count(), Workshop.MIN_PARTS]
	elif not shop.wheels_on:
		goal = "Put the wheels back on your cart (hold F)"
	else:
		goal = "Ready for the parade! Decorate more, or press P to skip"
	hud.objective.text = "%s\n%s" % [_countdown_text(), goal]
	var synergy_names: PackedStringArray = []
	for synergy in Catalog.SYNERGIES:
		if synergy.id in stats.active_synergies:
			synergy_names.append(synergy.display_name)
	hud.stats.text = "Your Karosa\nParts %d/%d   Mass %.0f kg\nHeight %.1f m%s\nHype %d   Stability %.0f deg\nWheels: %s%s" % [
		shop.part_count(), shop.grid.chassis.slots.size(), stats.total_mass, stats.height,
		"  TOO TALL!" if stats.over_clearance else "", stats.hype, stats.tip_angle_deg,
		("bicycle" if shop.wheel_level == 0 else "tricycle") if shop.wheels_on else "OFF",
		"\nCombos: " + ", ".join(synergy_names) if synergy_names else ""]
	if hud.map.visible:
		hud.map.player_pos = player.global_position
		hud.map.player_yaw = player.rotation.y
		hud.map.cart_pos = cart.global_position
		hud.map.queue_redraw()
