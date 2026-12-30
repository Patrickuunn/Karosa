extends Node3D
## The neighbourhood: walk, scavenge, craft, drive, sleep, and join the parade.

const WALK_SPEED := 6.0
const DRIVE_SPEED := 9.0
const BENCH_POS := Vector3(-7, 0, 0)
const PAINT_POS := Vector3(-7, 0, 4)
const BED_POS := Vector3(-3, 0, -9)
const CART_HOME := Vector3(2, 0, 0)
const REACH := 2.2
const WORK_TIME := 1.5

var shop: Workshop
var player := CharacterBody3D.new()
var cart := CharacterBody3D.new()
var driving := false
var _cart_model: Node3D
var _legs: Array[MeshInstance3D] = []
var _camera := Camera3D.new()
var _camera_yaw := 0.0
var _sun := DirectionalLight3D.new()
var _sky := Environment.new()
var _scraps: Array[Node3D] = []
var _status := Label.new()
var _prompt := Label.new()
var _message := Label.new()
var _message_time := 0.0
var _work := 0.0
var _walk_time := 0.0
var _cutscene := -1.0


func _ready() -> void:
	shop = RunState.ensure()
	_build_world()
	_build_player()
	_build_cart()
	_build_hud()
	spawn_scraps()
	say("The parade is on Day %d. Find scrap around the barangay and build your float!" % Workshop.PARADE_DAY)
	if shop.is_parade_day():
		start_cutscene()


func say(text: String) -> void:
	_message.text = text
	_message_time = 5.0


# --- Scene building ---

func _solid(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	MeshKit.box(body, size, color, Vector3.ZERO)
	_add_shape(body, size, Vector3.ZERO)


func _add_shape(body: CollisionObject3D, size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	body.add_child(shape)


func _sign(pos: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 96
	label.outline_size = 24
	add_child(label)


func _build_world() -> void:
	add_child(_camera)
	_sun.rotation_degrees = Vector3(-55, 30, 0)
	_sun.shadow_enabled = true
	add_child(_sun)
	_sky.background_mode = Environment.BG_COLOR
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var environment := WorldEnvironment.new()
	environment.environment = _sky
	add_child(environment)

	_solid(Vector3(0, -0.5, 0), Vector3(100, 1, 100), Color("7dab55"))
	MeshKit.box(self, Vector3(8, 0.02, 100), Color("8d8578"), Vector3(12, 0.01, 0))
	MeshKit.box(self, Vector3(100, 0.02, 7), Color("8d8578"), Vector3(0, 0.02, 24))
	for edge: Array in [[Vector3(0, 1, -50), Vector3(100, 2, 1)], [Vector3(0, 1, 50), Vector3(100, 2, 1)],
			[Vector3(-50, 1, 0), Vector3(1, 2, 100)], [Vector3(50, 1, 0), Vector3(1, 2, 100)]]:
		_solid(edge[0], edge[1], Color("5e8a42"))

	# Your house: open at the front, with the bed inside.
	_solid(Vector3(-3, 1.5, -12), Vector3(8, 3, 0.3), Color("d9b382"))
	for x: float in [-7.0, 1.0]:
		_solid(Vector3(x, 1.5, -10), Vector3(0.3, 3, 4), Color("d9b382"))
	MeshKit.box(self, Vector3(9, 0.3, 3), Color("b5432f"), Vector3(-3, 3.3, -11))
	MeshKit.box(self, Vector3(1.6, 0.5, 2.6), Color("4a7bd1"), BED_POS + Vector3(0, 0.25, 0))
	MeshKit.box(self, Vector3(1.3, 0.2, 0.6), Color.WHITE, BED_POS + Vector3(0, 0.6, -0.9))
	_sign(BED_POS + Vector3(0, 2, 0), "Bed")

	_solid(BENCH_POS + Vector3(0, 0.45, 0), Vector3(2, 0.9, 1), Color("9c6b3f"))
	MeshKit.box(self, Vector3(0.9, 0.05, 0.25), Color("cfd6dc"), BENCH_POS + Vector3(0, 0.95, 0))
	_sign(BENCH_POS + Vector3(0, 2, 0), "Saw bench")
	for i in 3:
		MeshKit.tube(self, 0.3, 0.6, [Color("e53935"), Color("fdd835"), Color("1e88e5")][i], PAINT_POS + Vector3(i * 0.7 - 0.7, 0.3, 0))
	_sign(PAINT_POS + Vector3(0, 2, 0), "Paint")

	# Neighbours, palm trees and fiesta bunting.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for pos: Vector3 in [Vector3(24, 0, -20), Vector3(24, 0, -4), Vector3(24, 0, 12), Vector3(-24, 0, -20),
			Vector3(-26, 0, 8), Vector3(-10, 0, 36), Vector3(26, 0, 36), Vector3(-30, 0, 34)]:
		var color := Color.from_hsv(rng.randf(), 0.45, 0.95)
		_solid(pos + Vector3(0, 1.75, 0), Vector3(6, 3.5, 6), color)
		MeshKit.box(self, Vector3(7, 0.5, 7), color.darkened(0.45), pos + Vector3(0, 3.7, 0))
	for i in 24:
		var pos := Vector3(rng.randf_range(30, 46) * (1 if i % 2 else -1), 0, rng.randf_range(-45, 45))
		MeshKit.tube(self, 0.25, 4, Color("8b6a45"), pos + Vector3(0, 2, 0))
		for leaf in 5:
			var frond := MeshKit.box(self, Vector3(2.2, 0.08, 0.5), Color("3f9b4a"), pos + Vector3(0, 4, 0))
			frond.rotation = Vector3(0, TAU * leaf / 5.0, 0.3)
	for i in 40:
		var flag := MeshKit.box(self, Vector3(0.05, 0.5, 0.5), Color.from_hsv(i * 0.17 - floorf(i * 0.17), 0.8, 1), Vector3(12, 4.5 + sin(i) * 0.1, -30 + i * 1.4))
		flag.rotation.x = PI / 4
	_sign(Vector3(12, 6, 24), "Fiesta Parade Route")


func _build_player() -> void:
	player.position = Vector3(-1, 0, 3)
	add_child(player)
	_add_shape(player, Vector3(0.7, 1.7, 0.7), Vector3(0, 0.85, 0))
	MeshKit.box(player, Vector3(0.7, 0.8, 0.4), Color("1e88e5"), Vector3(0, 1.1, 0))
	MeshKit.ball(player, 0.3, Color("c68a5e"), Vector3(0, 1.8, 0))
	MeshKit.tube(player, 0.45, 0.15, Color("d8b86a"), Vector3(0, 2.05, 0))  # salakot
	for x: float in [-0.18, 0.18]:
		_legs.append(MeshKit.box(player, Vector3(0.22, 0.7, 0.22), Color("3b3b55"), Vector3(x, 0.35, 0)))


func _build_cart() -> void:
	cart.position = CART_HOME
	add_child(cart)
	cart.add_collision_exception_with(player)  # the rider must not block it
	_add_shape(cart, Vector3(2.2, 1.0, 3.8), Vector3(0, 0.6, 0))
	refresh_cart()


func refresh_cart() -> void:
	if _cart_model:
		_cart_model.queue_free()
	_cart_model = MeshKit.cart(shop.grid, shop.wheels_on)
	cart.add_child(_cart_model)


func spawn_scraps() -> void:
	for node in _scraps:
		node.queue_free()
	_scraps.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 18:
		# Two of every kind, placed at random in open areas.
		var data: ScrapDef = Catalog.SCRAPS[i % Catalog.SCRAPS.size()]
		var area: Rect2 = [Rect2(-20, 6, 26, 14), Rect2(2, -30, 7, 24), Rect2(-20, -40, 36, 22)][i % 3]
		var node := MeshKit.scrap(data)
		node.position = Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		node.set_meta("scrap", data)
		add_child(node)
		_scraps.append(node)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_status.position = Vector2(16, 12)
	layer.add_child(_status)
	for entry: Array in [[_message, Control.PRESET_CENTER_TOP, 12.0], [_prompt, Control.PRESET_CENTER_BOTTOM, -70.0]]:
		var label: Label = entry[0]
		label.set_anchors_and_offsets_preset(entry[1])
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.offset_top = entry[2]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layer.add_child(label)
	for label: Label in [_status, _message, _prompt]:
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_color_override("font_outline_color", Color.BLACK)


# --- Interaction ---

func near(pos: Vector3, reach := REACH) -> bool:
	return Vector2(player.position.x - pos.x, player.position.z - pos.z).length() <= reach


func nearest_scrap() -> Node3D:
	for node in _scraps:
		if near(node.position, 1.6):
			return node
	return null


## The slot on the cart closest to the player, among the given ones.
func nearest_slot(slots: Array[SlotDef]) -> SlotDef:
	var best: SlotDef = null
	var best_distance := INF
	for slot in slots:
		var distance := player.position.distance_squared_to(cart.to_global(Vector3(slot.local_pos.x, 0, slot.local_pos.z)))
		if distance < best_distance:
			best = slot
			best_distance = distance
	return best


func _filled_slots() -> Array[SlotDef]:
	return shop.grid.chassis.slots.filter(func(s: SlotDef) -> bool: return not shop.grid.placement(s.id).is_empty())


## What holding E would do right now: [prompt, action, takes_time].
func context() -> Array:
	var scrap := nearest_scrap()
	if scrap:
		var data: ScrapDef = scrap.get_meta("scrap")
		return ["E: pick up %s" % data.display_name, _pick_up.bind(scrap), false]
	var held := shop.held()
	if near(cart.position, 3.6) and not held.is_empty():
		var slot := nearest_slot(shop.open_slots())
		if slot:
			return ["Hold E: screw %s onto %s (hand drill)" % [held.scrap.display_name, String(slot.id).capitalize()], _attach.bind(slot.id), true]
	if near(BENCH_POS) and not held.is_empty() and held.state == SlotGrid.State.RAW:
		return ["Hold E: saw %s to shape" % held.scrap.display_name, shop.trim, true]
	if near(PAINT_POS) and not held.is_empty() and held.state == SlotGrid.State.TRIMMED:
		return ["Hold E: paint and light %s" % held.scrap.display_name, shop.paint, true]
	if near(BED_POS):
		return ["E: sleep until tomorrow", sleep, false]
	return []


func _pick_up(node: Node3D) -> void:
	if not shop.pick_up(node.get_meta("scrap")):
		say("Your backpack is full. Attach something to the cart first.")
		return
	_scraps.erase(node)
	node.queue_free()


func _attach(slot_id: StringName) -> void:
	if shop.attach(slot_id):
		refresh_cart()


func unscrew() -> void:
	var slot := nearest_slot(_filled_slots())
	if near(cart.position, 3.6) and slot and shop.detach(slot.id):
		refresh_cart()
		say("Unscrewed. It is back in your backpack.")


func toggle_wheels() -> void:
	if near(cart.position, 3.6):
		shop.wheels_on = not shop.wheels_on
		refresh_cart()


func toggle_drive() -> void:
	if driving:
		driving = false
		player.position = cart.position + cart.basis.x * 2.0
		player.visible = true
	elif near(cart.position, 3.6):
		if not shop.wheels_on:
			say("The cart cannot move without its wheels.")
			return
		driving = true
		player.visible = false


func sleep() -> void:
	shop.sleep()
	driving = false
	player.visible = true
	player.position = BED_POS + Vector3(0, 0, 2)
	spawn_scraps()
	if shop.is_parade_day():
		start_cutscene()
	else:
		say("Day %d. New scrap has turned up around the barangay." % shop.day)


func try_skip() -> void:
	if shop.skip_to_parade():
		start_cutscene()
	else:
		say("To skip to the parade you need wheels and at least %d parts on the cart." % Workshop.MIN_PARTS)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_camera_yaw -= event.relative.x * 0.008
	if not event is InputEventKey or not event.pressed or event.echo or _cutscene >= 0.0:
		return
	match event.physical_keycode:
		KEY_E:
			var action := context()
			if action and not action[2]:
				action[1].call()
		KEY_F: toggle_wheels()
		KEY_G: toggle_drive()
		KEY_R: unscrew()
		KEY_P: try_skip()
		KEY_1, KEY_2, KEY_3, KEY_4:
			shop.selected = event.physical_keycode - KEY_1


# --- Frame updates ---

func _key(key: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(key) else 0.0


func _physics_process(delta: float) -> void:
	_message_time -= delta
	_message.visible = _message_time > 0.0 or _cutscene >= 0.0
	if _cutscene >= 0.0:
		_run_cutscene(delta)
		return
	if shop.advance(delta):
		say("It is late. You doze off and wake up in bed.")
		sleep()
		return
	_camera_yaw += (_key(KEY_Q) - _key(KEY_C)) * 2.0 * delta
	var input := Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_S) - _key(KEY_W))
	if driving:
		_drive(delta, input)
	else:
		_walk(delta, input)
	_work_on_held(delta)
	_update_camera()
	_update_light()
	_update_hud()


func _walk(delta: float, input: Vector2) -> void:
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, _camera_yaw).limit_length(1.0)
	player.velocity = direction * WALK_SPEED
	player.move_and_slide()
	player.position.y = 0.0
	if direction.length() > 0.1:
		player.rotation.y = atan2(-direction.x, -direction.z)
		_walk_time += delta * 10.0
	else:
		_walk_time = 0.0
	for i in _legs.size():
		_legs[i].rotation.x = sin(_walk_time) * (0.6 if i else -0.6)


func _drive(delta: float, input: Vector2) -> void:
	var throttle := -input.y
	var load_factor := 1.0 / (1.0 + shop.part_count() * 0.05)
	cart.rotation.y -= input.x * 1.6 * delta * signf(throttle)
	cart.velocity = -cart.basis.z * throttle * DRIVE_SPEED * load_factor
	cart.move_and_slide()
	cart.position.y = 0.0
	player.position = cart.position
	_camera_yaw = lerp_angle(_camera_yaw, cart.rotation.y, 3.0 * delta)


func _work_on_held(delta: float) -> void:
	var action := context()
	if driving or action.is_empty() or not action[2] or not Input.is_physical_key_pressed(KEY_E):
		_work = 0.0
		return
	_work += delta
	_cart_model.position.x = sin(_work * 60.0) * 0.03  # drill shake
	if _work >= WORK_TIME:
		_work = 0.0
		action[1].call()


func _update_camera() -> void:
	var target := (cart.position if driving else player.position) + Vector3(0, 1.2, 0)
	var back := Vector3(0, 4.5, 9.0 if driving else 7.0).rotated(Vector3.UP, _camera_yaw)
	_camera.look_at_from_position(target + back, target)


func _update_light() -> void:
	var daylight := clampf(minf(shop.hour - 5.0, 20.0 - shop.hour) / 2.0, 0.0, 1.0)
	_sun.light_energy = 0.1 + daylight
	_sky.background_color = Color("141a3a").lerp(Color("87c9f0"), daylight)
	_sky.ambient_light_color = Color("30344f").lerp(Color("8c8c8c"), daylight)


func _update_hud() -> void:
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var bag: PackedStringArray = []
	for i in shop.backpack.size():
		var item := shop.backpack[i]
		bag.append("%s%d %s (%s)" % [">" if i == shop.selected else " ", i + 1, item.scrap.display_name,
			["raw", "cut", "painted"][item.state]])
	_status.text = "Day %d of %d   %02d:%02d\nFloat: %d parts, %.0f kg, hype %d\nBackpack:\n%s\n\nWASD move | Q/C or right-drag: camera\nE use | R unscrew | F wheels\nG drive | 1-4 pick item | P skip to parade" % [
		shop.day, Workshop.PARADE_DAY, int(shop.hour), int(fmod(shop.hour, 1.0) * 60),
		shop.part_count(), stats.total_mass, stats.hype, "\n".join(bag) if bag else "  (empty)"]
	var action := context()
	_prompt.text = "" if action.is_empty() or driving else action[0]
	if _work > 0.0:
		_prompt.text += "  %d%%" % int(100.0 * _work / WORK_TIME)


# --- Parade day ---

func start_cutscene() -> void:
	_cutscene = 0.0
	driving = false
	player.visible = false
	cart.position = Vector3(12, 0, 10)
	cart.rotation.y = PI
	refresh_cart()
	_status.visible = false
	_prompt.visible = false


func _run_cutscene(delta: float) -> void:
	_cutscene += delta
	var angle := _cutscene * 0.5
	_camera.look_at_from_position(cart.position + Vector3(sin(angle) * 8.0, 4.0, cos(angle) * 8.0), cart.position + Vector3(0, 1.2, 0))
	_sun.light_energy = 1.1
	_sky.background_color = Color("87c9f0")
	_sky.ambient_light_color = Color("8c8c8c")
	if not shop.parade_ready():
		_message.text = "Parade day! Your float is not ready, so there is no parade this year.\nStarting a new season. Your cart and parts are kept."
		if _cutscene > 6.0:
			shop.new_season()
			get_tree().reload_current_scene()
		return
	var lines := ["It is parade day!", "The barangay lines the street...", "The judges take their seats."]
	for judge: String in _judge_lines():
		lines.append(judge)
	_message.text = lines[mini(int(_cutscene / 2.0), lines.size() - 1)]
	if _cutscene > 2.0 * lines.size() + 1.0 or (_cutscene > 0.5 and Input.is_physical_key_pressed(KEY_ENTER)):
		_cutscene = -1.0
		get_tree().change_scene_to_file("res://scenes/parade/parade_run.tscn")


func _judge_lines() -> Array:
	var scores := JudgeScore.rate(shop.grid)
	return scores.keys().map(func(k: String) -> String: return "Judge of %s: %d / 10" % [k, scores[k]])
