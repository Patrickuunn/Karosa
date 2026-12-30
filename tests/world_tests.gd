extends SceneTree
## Plays the story loop in first person: menu, new game, scavenge, saw,
## paint, drill, ride and dismount, potholes, shops, unstuck, curfew,
## parade, next fiesta and restart.
## Run: godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

var _failures := 0


func _init() -> void:
	RunState.reset()
	Settings.load_once()
	Keys.reset()
	change_scene_to_file("res://scenes/menu/main_menu.tscn")
	await _frames(10)
	var labels := {}
	for button: Button in current_scene.find_children("*", "Button", true, false):
		labels[button.text.get_slice(" ", 0)] = button
	_check(labels.Multiplayer.disabled and labels.Soapbox.disabled, "menu: multiplayer and derby are locked")
	labels.Singleplayer.pressed.emit()
	await _frames(3)
	var new_game: Control = current_scene.find_child("NewGame", true, false)
	_check(new_game.visible, "singleplayer asks for the deadline")
	new_game.find_child("Days", true, false).value = 2
	new_game.find_child("Start", true, false).pressed.emit()
	await _frames(10)
	var world := current_scene
	var shop: Workshop = world.shop
	_check(world.name == "World" and shop.parade_day == 2, "starts a 2-day fiesta")

	var pickups: Array = world._scrap_root.get_children()
	_check(pickups.size() >= 30, "short deadline spawns plenty of scrap (%d)" % pickups.size())
	var light := pickups.filter(func(n: Node) -> bool:
		var d: ScrapDef = n.get_meta("scrap")
		return d.mass <= 12.0 and not "upgrade" in d.tags and not Catalog.is_recyclable(d))
	for i in 6:
		await _look_at(world, light[i].global_position + Vector3(0, 0.3, 0), Vector3(1.6, 0, 0.4))
		_tap(KEY_E)
		await _frames(20)
	_check(shop.backpack.size() == Workshop.BACKPACK_SIZE, "picks up scrap in first person")
	_check("Backpack full" in world.hud.prompt.text, "backpack-full prompt appears")
	_tap(KEY_Q)
	_tap(KEY_Q)
	await _frames(5)
	_check(shop.backpack.size() == 3, "Q drops items")

	await _look_at(world, Town.BENCH + Vector3(0, 0.95, 0), Vector3(-1.8, 0, 0))
	await _hold(KEY_E, int(world.SAW_TIME * 60) + 10)
	_check(shop.held().state == SlotGrid.State.TRIMMED, "holding E at the bench saws")
	var bucket: Dictionary = world.town.paint_buckets[1]
	await _look_at(world, bucket.pos, Vector3(-1.6, 0, 0))
	await _hold(KEY_E, int(world.PAINT_TIME * 60) + 10)
	_check(shop.held().state == SlotGrid.State.PAINTED_LIT and shop.held().tint == bucket.color, "holding E at a bucket paints that colour")

	for slot_id: StringName in [&"deck_mid_left", &"deck_mid_right", &"front"]:
		var slot := shop.grid.find_slot(slot_id)
		var point: Vector3 = world.cart.to_global(MeshKit.mount_point(slot, true) + Vector3(0, 0.3, 0))
		var stand := Vector3(0, 0, -3.6) if slot_id == &"front" else Vector3(-2.6 if slot.local_pos.x <= 0.0 else 2.6, 0, slot.local_pos.z - 0.8)
		await _look_at(world, point, stand, world.cart.global_position)
		_check(world.aim.get("kind") == "cart" and world.aim.slot.id == slot_id, "aiming picks the %s spot" % slot_id)
		await _hold(KEY_E, int(world.DRILL_TIME * 60) + 10)
	_check(shop.part_count() == 3 and shop.backpack.is_empty(), "drills parts onto the chosen spots")
	var front_part: Node3D = world.cart_part(&"front")
	_check(front_part != null and absf(front_part.global_position.y - 0.75) < 0.05, "front part sits on its bracket at deck height")

	# Ride, turn hard so the deck leans, then dismount: the old bug.
	_tap(KEY_G)
	await _frames(3)
	_check(world.driving and world.chase.current, "riding uses the outside camera")
	var start: Vector3 = world.cart.global_position
	_send(KEY_W, true)
	await _frames(70)
	_send(KEY_A, true)
	await _frames(70)
	_send(KEY_W, false)
	_send(KEY_A, false)
	_check(world.cart.global_position.distance_to(start) > 4.0, "drives the cart")
	_check(absf(world._roll) > 0.3 and absf(world._roll) <= world.MAX_ROLL * 1.6, "deck leans a little in the turn (%.1f deg)" % world._roll)
	var spin := 0.0
	for wheel in world.get_tree().get_nodes_in_group("wheel"):
		if world._cart_model.is_ancestor_of(wheel):
			spin = maxf(spin, absf(wheel.rotation.x))
	_check(spin > 0.5, "wheels roll")
	_tap(KEY_G)
	await _frames(20)
	_check(not world.driving and world.camera.current, "dismount returns to first person")
	_check(world.camera.transform.is_equal_approx(Transform3D.IDENTITY), "first-person camera is back in the head")
	_check(world.player.is_on_floor() and world.player.global_position.y < 0.2, "player stands on the ground after dismounting")
	_check(world.is_clear(world.player.global_position), "player is not inside anything")
	_check(world.player.global_position.distance_to(world.cart.global_position) < 4.5, "player is beside the cart")
	await _look_at(world, world.cart.to_global(Vector3(0, 1.0, 0)), Vector3(-2.8, 0, 0), world.cart.global_position)
	_check(world.aim.get("kind") == "cart" and world.context().has("text"), "can interact again after dismounting")

	# Potholes hurt the cart.
	var hole: Dictionary = {}
	for bump in world.town.bumps:
		if bump.kind == "pothole" and absf(bump.pos.z) < 1.0 and bump.pos.x > 20.0 and bump.pos.x < 90.0:
			hole = bump
			break
	_check(not hole.is_empty(), "found a pothole on Del Pilar St.")
	world.cart.global_position = hole.pos + Vector3(8.0, 0, -MeshKit.WHEEL_X)
	world.cart.rotation = Vector3(0, PI / 2.0, 0)
	world.player.global_position = world.cart.global_position + Vector3(0, 0, 2.5)
	await _frames(2)
	_tap(KEY_G)
	await _frames(2)
	var before := shop.condition
	await _hold(KEY_W, 150)
	_check(shop.condition < before, "hitting a pothole damages the cart (%.0f%%)" % shop.condition)
	# People get knocked over.
	var victim := Person.create(RandomNumberGenerator.new(), Person.Mood.IDLE)
	world.add_child(victim)
	world._people.append(victim)
	victim.place(world.cart.global_position - world.cart.global_basis.z * 4.0, 0.0)
	await _hold(KEY_W, 90)
	_check(victim.down > 0.0, "the cart knocks a person over")
	_tap(KEY_G)
	await _frames(10)
	_check(not world.driving and world.player.is_on_floor(), "dismount on the street")

	# Unstuck from inside a wall.
	world.player.global_position = Town.HOUSE + Vector3(0, 0.02, 3.4)
	await _frames(2)
	_check(not world.is_clear(world.player.global_position), "player is stuck in the wall")
	_tap(KEY_U)
	await _frames(5)
	_check(world.is_clear(world.player.global_position), "U unsticks the player")

	# Sell recyclables to Mang Berto, then buy from his rack.
	world._add_pickup(load("res://data/scraps/bakal.tres"), world.player.global_position + Vector3(1.0, 0, 0), 0.0)
	await _look_at(world, world.player.global_position + Vector3(1.0, 0.3, 0), Vector3(1.6, 0, 0.4))
	_tap(KEY_E)
	await _frames(5)
	var junk: Dictionary = world.town.shops.filter(func(e: Dictionary) -> bool: return e.kind == "junk")[0]
	var facing := Vector3(-sin(junk.keeper_yaw), 0, -cos(junk.keeper_yaw))
	await _look_at(world, junk.keeper + Vector3(0, 1.0, 0), facing * 2.0)
	_check(world.aim.get("kind") == "keeper", "aims at Mang Berto")
	var cash := shop.money
	_tap(KEY_E)
	await _frames(3)
	_check(shop.money == cash + 14 and not shop.backpack.any(func(i: Dictionary) -> bool: return shop.is_recyclable(i)), "sold bakal for PHP 14")
	var mirror: Dictionary = junk.items.filter(func(i: Dictionary) -> bool: return i.scrap.id == &"jeep_mirrors")[0]
	await _look_at(world, mirror.pos + Vector3(0, 0.45, 0), facing * 1.8)
	_check(world.aim.get("kind") == "buy", "aims at an item on the rack")
	cash = shop.money
	_tap(KEY_E)
	await _frames(3)
	_check(shop.money == cash - 30 and shop.held().scrap.id == &"jeep_mirrors", "bought jeepney mirrors for PHP 30")

	shop.hour = Workshop.CURFEW_HOUR - 0.001
	await _frames(240)
	_check(shop.day == 2, "curfew: pass out and wake on the next day")
	await _frames(400)
	_check(current_scene.name == "ParadeRun", "day 2 of 2 is parade day")
	if current_scene.name != "ParadeRun":
		_done()
		return
	var parade := current_scene
	var parade_script := load("res://tests/parade_tests.gd")
	while not parade.sim.finished:
		var c: Array = parade_script.autopilot(parade.sim, "skilled")
		parade.drive(1.0 / 60.0, c[0], c[1], c[2], c[3])
	_check(not parade.sim.wiped_out, "a careful driver finishes the parade")
	cash = shop.money
	await _frames(240)
	_check(parade._results.visible and shop.money > cash, "results pay prize money (PHP %d)" % parade._prize)
	for button: Button in parade.find_children("*", "Button", true, false):
		if button.text.begins_with("Next fiesta"):
			button.pressed.emit()
	await _frames(10)
	world = current_scene
	_check(world.name == "World" and shop.day == 1 and shop.part_count() == 3, "next fiesta keeps the float")

	# Restart asks first, then wipes everything.
	_tap(KEY_ESCAPE)
	await _frames(3)
	world.hud.pause.find_child("Restart", true, false).pressed.emit()
	await _frames(2)
	_check(world.hud.confirm.visible, "restart asks for confirmation")
	world.hud.confirm.find_child("CancelRestart", true, false).pressed.emit()
	await _frames(2)
	_check(not world.hud.confirm.visible and RunState.workshop.part_count() == 3, "cancel keeps everything")
	world.hud.pause.find_child("Restart", true, false).pressed.emit()
	world.hud.confirm.find_child("ConfirmRestart", true, false).pressed.emit()
	await _frames(10)
	var fresh: Workshop = RunState.workshop
	_check(current_scene.name == "World" and fresh.part_count() == 0 and fresh.money == Workshop.START_MONEY and fresh.day == 1, "restart starts over on Day 1")
	_check(not paused, "game is unpaused after restart")
	_done()


func _done() -> void:
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


## Stands at `offset` from `around` (default: the target) and looks at target.
func _look_at(world: Node, target: Vector3, offset: Vector3, around := Vector3.INF) -> void:
	var base := target if around == Vector3.INF else around
	world.player.global_position = Vector3(base.x + offset.x, 0.02, base.z + offset.z)
	world.player.velocity = Vector3.ZERO
	await _frames(2)
	world.aim_at(target)
	await _frames(2)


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
