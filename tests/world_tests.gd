extends SceneTree
## Plays the story loop in first person: menu, scavenge, saw, paint, drill,
## ride, curfew, parade and back home.
## Run: godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

var _failures := 0


func _init() -> void:
	RunState.reset()
	change_scene_to_file("res://scenes/menu/main_menu.tscn")
	await _frames(10)
	var labels := {}
	for button: Button in current_scene.find_children("*", "Button", true, false):
		labels[button.text.get_slice(" ", 0)] = button
	_check(labels.has("Singleplayer") and not labels.Singleplayer.disabled, "menu: singleplayer is open")
	_check(labels.Multiplayer.disabled and labels.Soapbox.disabled, "menu: multiplayer and derby are locked")
	labels.Singleplayer.pressed.emit()
	await _frames(10)
	var world := current_scene
	_check(world.name == "World", "singleplayer opens the barangay")
	var shop: Workshop = world.shop

	# Pick up five scraps, then try a sixth.
	var pickups: Array = world._scrap_root.get_children()
	_check(pickups.size() >= 20, "plenty of scrap around (%d)" % pickups.size())
	var light := pickups.filter(func(n: Node) -> bool: return n.get_meta("scrap").mass <= 12.0 and not "upgrade" in n.get_meta("scrap").tags)
	for i in 6:
		await _look_and_tap(world, light[i].global_position + Vector3(0, 0.3, 0), KEY_E)
		await _frames(20)
	_check(shop.backpack.size() == Workshop.BACKPACK_SIZE, "picks up scrap in first person")
	_check("Backpack full" in world.hud.prompt.text, "backpack-full prompt appears")
	_tap(KEY_Q)
	_tap(KEY_Q)
	await _frames(5)
	_check(shop.backpack.size() == 3, "Q drops items")

	# Saw, then paint, at the workshop.
	await _look_at(world, Town.BENCH + Vector3(0, 0.95, 0), Vector3(-1.8, 0, 0))
	await _hold(KEY_E, int(world.SAW_TIME * 60) + 10)
	_check(shop.held().state == SlotGrid.State.TRIMMED, "holding E at the bench saws")
	var bucket: Dictionary = world.town.paint_buckets[1]
	await _look_at(world, bucket.pos, Vector3(-1.6, 0, 0))
	await _hold(KEY_E, int(world.PAINT_TIME * 60) + 10)
	_check(shop.held().state == SlotGrid.State.PAINTED_LIT and shop.held().tint == bucket.color, "holding E at a bucket paints that colour")

	# Drill all three onto chosen spots on the cart.
	for slot_id: StringName in [&"deck_mid_left", &"deck_mid_right", &"front"]:
		var slot := shop.grid.find_slot(slot_id)
		var point: Vector3 = world.cart.to_global(MeshKit.mount_point(slot, true) + Vector3(0, 0.3, 0))
		var stand := Vector3(0, 0, -3.4) if slot_id == &"front" else Vector3(-2.6 if slot.local_pos.x <= 0.0 else 2.6, 0, slot.local_pos.z - 0.8)
		await _look_at(world, point, stand, world.cart.global_position)
		_check(world.aim.get("kind") == "cart" and world.aim.slot.id == slot_id, "aiming picks the %s spot" % slot_id)
		_check(world._ghost != null, "ghost preview shows where it goes")
		await _hold(KEY_E, int(world.DRILL_TIME * 60) + 10)
	_check(shop.part_count() == 3 and shop.backpack.is_empty(), "drills parts onto the chosen spots")
	_check(shop.grid.placement(&"deck_mid_left").state == SlotGrid.State.PAINTED_LIT, "painted part keeps its paint")

	await _look_at(world, world.cart.to_global(MeshKit.mount_point(shop.grid.find_slot(&"front"), true) + Vector3(0, 0.3, 0)), Vector3(0, 0, -4.0), world.cart.global_position)
	await _hold(KEY_R, int(world.UNSCREW_TIME * 60) + 10)
	_check(shop.part_count() == 2 and shop.backpack.size() == 1, "hold R unscrews the part you aim at")
	await _hold(KEY_E, int(world.DRILL_TIME * 60) + 10)
	_check(shop.part_count() == 3, "reattaches it")

	await _hold(KEY_F, int(world.WHEEL_TIME * 60) + 10)
	_check(not shop.wheels_on, "hold F takes the wheels off")
	_tap(KEY_G)
	await _frames(3)
	_check(not world.driving, "no riding without wheels")
	await _hold(KEY_F, int(world.WHEEL_TIME * 60) + 10)
	_tap(KEY_G)
	await _frames(3)
	var start: Vector3 = world.cart.global_position
	await _hold(KEY_W, 90)
	_check(world.driving and world.cart.global_position.distance_to(start) > 3.0, "rides the cart in third person")
	_tap(KEY_G)
	await _frames(3)
	_check(not world.driving and world.camera.current, "gets off and returns to first person")

	shop.hour = Workshop.CURFEW_HOUR - 0.001
	await _frames(240)
	_check(shop.day == 2 and is_equal_approx(shop.hour, Workshop.LATE_WAKE_HOUR) or shop.day == 2 and shop.hour < 10.0, "curfew: pass out and wake at 9:00 on day 2")

	_tap(KEY_P)
	await _frames(300)
	_check(current_scene.name == "ParadeRun", "P skips to the parade")
	if current_scene.name != "ParadeRun":
		print("FAILED: %d" % _failures)
		quit(1)
		return
	var parade := current_scene
	var parade_script := load("res://tests/parade_tests.gd")
	while not parade.sim.finished:
		var c: Array = parade_script.autopilot(parade.sim, "skilled")
		parade.drive(1.0 / 60.0, c[0], c[1], c[2], c[3])
	_check(not parade.sim.wiped_out, "a careful driver finishes the parade")
	await _frames(240)
	_check(parade._results.visible, "results screen appears")
	_check(parade._judges.all(func(j: Dictionary) -> bool: return j.shown), "every judge stand showed score cards")
	for button: Button in parade.find_children("*", "Button", true, false):
		if button.text.begins_with("Back to the barangay"):
			button.pressed.emit()
	await _frames(10)
	_check(current_scene.name == "World" and shop.day == 1 and shop.part_count() == 3, "back home for a new fiesta with the float kept")

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


## Stands at `offset` from `around` (default: the target) and looks at target.
func _look_at(world: Node, target: Vector3, offset: Vector3, around := Vector3.INF) -> void:
	var base := target if around == Vector3.INF else around
	world.player.global_position = Vector3(base.x + offset.x, 0.0, base.z + offset.z)
	world.player.velocity = Vector3.ZERO
	await _frames(2)
	world.aim_at(target)
	await _frames(2)


func _look_and_tap(world: Node, target: Vector3, key: Key) -> void:
	await _look_at(world, target, Vector3(1.6, 0, 0.4))
	_tap(key)


func _send(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_send(key, true)
	_send(key, false)


func _hold(key: Key, frames: int) -> void:
	_send(key, true)
	await _frames(frames)
	_send(key, false)
	await _frames(3)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
