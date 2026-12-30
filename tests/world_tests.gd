extends SceneTree
## Plays the story loop: scavenge, craft, attach, drive, parade, and return.
## Loads classes at run time so autoload order does not matter.

var _failures := 0


func _init() -> void:
	change_scene_to_file("res://scenes/world/world.tscn")
	await _frames(5)
	var world := current_scene
	var shop: Workshop = world.shop

	for i in 3:
		var scrap: Node3D = world._scraps[1]  # paper flower, drum, ...
		world.player.position = scrap.position
		_tap(KEY_E)
		await _frames(2)
	_check(shop.backpack.size() == 3, "picks up scrap with E")

	world.player.position = world.BENCH_POS + Vector3(0, 0, 1.2)
	await _hold(KEY_E, 110)
	_check(shop.held().state == SlotGrid.State.TRIMMED, "holding E at the bench saws")
	world.player.position = world.PAINT_POS + Vector3(0, 0, 1.0)
	await _hold(KEY_E, 110)
	_check(shop.held().state == SlotGrid.State.PAINTED_LIT, "holding E at the paint paints")

	world.try_skip()
	_check(not shop.is_parade_day(), "cannot skip with an empty cart")
	for i in 3:
		world.player.position = world.cart.position + Vector3(-2.0, 0, i - 1.0)
		await _frames(2)
		await _hold(KEY_E, 110)
	_check(shop.part_count() == 3 and shop.backpack.is_empty(), "drills three parts onto the cart")

	_tap(KEY_R)
	await _frames(2)
	_check(shop.part_count() == 2 and shop.backpack.size() == 1, "R unscrews a part")
	await _hold(KEY_E, 110)
	_check(shop.part_count() == 3, "reattaches it")

	_tap(KEY_F)
	await _frames(2)
	_tap(KEY_G)
	await _frames(2)
	_check(not world.driving, "no driving without wheels")
	_tap(KEY_F)
	_tap(KEY_G)
	await _frames(2)
	var start: Vector3 = world.cart.position
	await _hold(KEY_W, 60)
	_check(world.driving and world.cart.position.distance_to(start) > 4.0, "drives the cart")
	_tap(KEY_G)

	shop.hour = Workshop.CURFEW_HOUR - 0.001
	await _frames(3)
	_check(shop.day == 2 and shop.hour < 7.0, "curfew forces sleep")

	_tap(KEY_P)
	await _frames(3)
	_check(shop.is_parade_day(), "P skips to the parade when ready")
	await _hold(KEY_ENTER, 60)
	await _frames(5)
	_check(current_scene.name == "ParadeRun", "cutscene leads to the parade")
	while not current_scene.sim.finished:
		await physics_frame
	await _frames(3)
	for button in current_scene.find_children("*", "Button", true, false):
		if button.text == "Back home":
			button.pressed.emit()
	await _frames(5)
	_check(current_scene.name == "World" and shop.day == 1 and shop.part_count() == 3, "returns home with the float kept")

	shop.day = Workshop.PARADE_DAY - 1
	shop.wheels_on = false
	current_scene.sleep()
	await _frames(400)
	_check(shop.day == 1, "an unready float starts a new season")

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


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
	await _frames(2)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
