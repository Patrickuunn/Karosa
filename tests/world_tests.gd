extends SceneTree
## Plays the story loop in first person: menu, new game, scavenge, saw,
## paint, drill, ride and dismount, potholes, shops, unstuck, curfew,
## parade, next fiesta and restart.
## Run: godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

var _failures := 0


func _init() -> void:
	SaveGame.base = "user://test_world_save"
	for n in SaveGame.MAX_SLOTS:
		SaveGame.erase(n)
	SaveGame.use_slot(0)
	Sfx.music_enabled = false
	# Other karosas on the streets are tested on their own (run_tests).
	Traffic.enabled = false
	RunState.reset()
	Settings.load_once()
	Keys.reset()
	change_scene_to_file("res://scenes/menu/main_menu.tscn")
	await _frames(10)
	var labels := {}
	for button: Button in current_scene.find_children("*", "Button", true, false):
		labels[button.text.get_slice(" ", 0)] = button
	_check(not labels.Multiplayer.disabled and labels.Soapbox.disabled and labels.Grand.disabled, "menu: multiplayer opens; the derby and Grand Prix are locked")
	_check(current_scene.find_child("Continue", true, false) == null, "no Continue button without a save")
	labels.Singleplayer.pressed.emit()
	await _frames(3)
	var new_game: Control = current_scene.find_child("NewGame", true, false)
	_check(new_game.visible, "singleplayer asks for the deadline")
	new_game.find_child("Days", true, false).value = 3
	new_game.find_child("Tutorial", true, false).button_pressed = false
	new_game.find_child("Story", true, false).button_pressed = false
	new_game.find_child("Start", true, false).pressed.emit()
	await _frames(10)
	var world := current_scene
	var shop: Workshop = world.shop
	_check(world.name == "World" and shop.parade_day == 3, "starts a 3-day fiesta")
	_check(SaveGame.slot == 0 and SaveGame.exists(0), "the first new game is the default save")
	_check(world._wake_camera != null and world._wake_camera.current and world._busy, "a new game starts with you waking up in bed")
	await _frames(400)
	_check(not world._busy and world.camera.current and world.player.global_position.distance_to(Town.WAKE_SPOT) < 0.5, "then you stand up beside the bed")
	await _frames(5)
	_check(world.cart.global_position.y > 0.05, "parked cart sits on the yard pad, not sunk into it (y %.2f)" % world.cart.global_position.y)
	var litter: Array = world._scrap_root.get_children().filter(func(n: Node) -> bool: return Catalog.is_recyclable(n.get_meta("scrap")))
	_check(litter.size() >= 60, "plenty of single bottles, cans and karton lying around (%d)" % litter.size())
	var bottle: Node3D = litter[0]
	await _look_at(world, bottle.global_position + Vector3(0, 0.15, 0), Vector3(1.4, 0, 0.3))
	_tap(KEY_E)
	await _frames(5)
	_check(shop.sack.size() == 1 and shop.backpack.is_empty(), "bottles go in the sako, not the backpack")
	# People are solid.
	var blocker := Person.create(RandomNumberGenerator.new(), Person.Mood.IDLE)
	world.add_child(blocker)
	blocker.place(Vector3(28, 0.0, 14.5), 0.0)
	world.player.global_position = Vector3(28, 0.05, 17.5)
	world.player.rotation.y = 0.0
	await _frames(3)
	await _hold(KEY_W, 60)
	_check(world.player.global_position.z > 15.0, "you can't walk through people (stopped at z %.1f)" % world.player.global_position.z)
	blocker.queue_free()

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
	_check(front_part != null and absf(front_part.global_position.y - world.cart.global_position.y - 0.75) < 0.05, "front part sits on its bracket at deck height")

	# Ride, turn hard so the deck leans, then dismount: the old bug.
	_tap(KEY_G)
	await _frames(3)
	_check(world.driving and world.chase.current, "riding uses the outside camera")
	var start: Vector3 = world.cart.global_position
	_send(KEY_W, true)
	await _frames(70)
	_send(KEY_A, true)
	await _frames(70)
	_check(world._driver.visible, "you can see yourself sitting in the cart")
	_check(world._steering_spin.rotation.z > 0.3, "the steering wheel turns left with the front wheels (%.2f)" % world._steering_spin.rotation.z)
	_check(absf(world._crank.rotation.x) > 1.0, "the pedals turn while rolling")
	var hand: Vector3 = world._driver.get_node("Torso/ArmL/Forearm").to_global(Vector3(0, -0.27, 0))
	var rim: Vector3 = world._steering_spin.global_position
	_check(hand.distance_to(rim) < 0.3, "the left hand is on the steering wheel (%.2f m)" % hand.distance_to(rim))
	var crank_before: float = world._crank.rotation.x
	_tap(KEY_C)
	await _frames(3)
	var seat_eye: Vector3 = world._driver.get_node("Torso").to_global(Vector3(0, 0.8, 0.02))
	_check(world.ride_view == 1 and world.chase.global_position.distance_to(seat_eye) < 0.05, "C: first person from the driver's seat")
	_tap(KEY_C)
	await _frames(3)
	_check(world.ride_view == 0 and world.chase.global_position.distance_to(world.cart.global_position) > 4.0, "C again: back behind the cart")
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
	_check(not world._driver.visible, "the rider is hidden once you get off")
	_check(crank_before != 0.0, "pedals moved during the ride")
	# Unscrew a part: it comes back into the backpack with its name showing.
	var front_slot := shop.grid.find_slot(&"front")
	await _look_at(world, world.cart.to_global(MeshKit.aim_point(front_slot, true)), world.cart.global_basis * Vector3(0, 0, -3.6), world.cart.global_position)
	var front_name: String = shop.grid.placement(&"front").scrap.display_name
	await _hold(KEY_R, int(world.UNSCREW_TIME * 60) + 10)
	await _frames(2)
	var slot_texts: PackedStringArray = []
	for label: Label in world.hud.hotbar.find_children("*", "Label", true, false):
		slot_texts.append(label.text)
	_check(shop.held().get("scrap") != null and front_name in "\n".join(slot_texts), "an unscrewed part shows in the backpack (%s)" % front_name)
	_check(world._view_item != null, "and you hold it in your hand")
	_tap(KEY_B)
	await _frames(3)
	_check(shop.bare_hands() and shop.backpack.size() == 1 and world._view_item == null, "B puts it away: bare hands, item still in the backpack")
	_tap(KEY_1)
	await _frames(3)
	await _look_at(world, world.cart.to_global(MeshKit.aim_point(front_slot, true)), world.cart.global_basis * Vector3(0, 0, -3.6), world.cart.global_position)
	await _hold(KEY_E, int(world.DRILL_TIME * 60) + 10)
	_check(shop.part_count() == 3, "drilled it back on")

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

	# No horn until you fit one.
	_check(shop.horn == &"", "the cart starts with no horn")
	# Mang Dado vulcanizes a puncture, then refuses to over-inflate.
	shop.punctured = [false, false, false, false]
	shop.tires = [1.0, 1.0, 1.0, 1.0]
	shop.puncture(0)
	shop.tires[0] = 0.0
	shop.money = 200
	world.cart.global_position = Town.VULCANIZER + Vector3(4.0, 0, 3.0)
	await _look_at(world, Town.VULCANIZER + Vector3(0, 0.9, 0), Vector3(0, 0, 2.0))
	_check(world.aim.get("kind") == "vulcanize", "aims at the vulcanizador")
	_tap(KEY_E)
	await _frames(3)
	_check(shop.punctures() == 0 and shop.tire_psi(0) == shop.rated_psi() and shop.money == 200 - shop.patch_price(), "vulcanized the flat for PHP %d" % shop.patch_price())
	var paid := shop.money
	shop.tires = [1.0, 1.0, 1.0, 1.0]
	_tap(KEY_E)
	await _frames(3)
	_check(shop.money == paid and shop.tires.all(func(t: float) -> bool: return t <= 1.0) and "burst" in world.hud.prompt.text, "full tires: no charge, no extra air")
	# A flood slows you down and sinks the cart to half a wheel.
	world.weather.flood = Weather.FLOOD_DEPTH
	world.player.global_position = Vector3(0, 0.05, 30)
	world.player.rotation.y = 0.0
	await _frames(5)
	_check(world.weather.get_node("FloodWater").visible, "flood water covers the streets")
	var z0: float = world.player.global_position.z
	await _hold(KEY_W, 60)
	var wading: float = z0 - world.player.global_position.z
	world.weather.flood = 0.0
	world.player.global_position = Vector3(0, 0.05, 30)
	await _frames(3)
	await _hold(KEY_W, 60)
	_check(wading < (30.0 - world.player.global_position.z) * 0.7, "wading through the flood is slower (%.1f m vs %.1f m)" % [wading, 30.0 - world.player.global_position.z])
	# A storm: rain falls, the sky goes grey, and the streets start to flood.
	world.weather.set_plan({"kind": Weather.Kind.STORM, "start": shop.hour - 1.0, "end": shop.hour + 3.0})
	world.weather.rain = 1.0
	await _frames(30)
	_check(world.weather._heavy_drops.emitting and world.sky.overcast > 0.8, "storm: heavy rain and a grey sky")
	world.weather.step(0.1, shop.hour, 0.6)
	_check(world.weather.flood > 0.1, "storm water starts flooding the streets (%.2f m)" % world.weather.flood)
	world.weather.set_plan({"kind": Weather.Kind.CLEAR})
	world.weather.stop_sounds()
	# Saving keeps where you are.
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	await _frames(2)
	_check(world.save_game() and SaveGame.exists(), "the game saves")
	var saved_money := shop.money
	var saved_parts := shop.part_count()
	RunState.workshop = null
	_check(RunState.load_saved() and RunState.workshop.money == saved_money and RunState.workshop.part_count() == saved_parts, "the save loads back")
	_check(absf(float(RunState.world_state.player[0]) + 30.0) < 0.1, "the save remembers where you were")
	RunState.world_state = {}
	shop = RunState.workshop
	world.shop = shop

	# Permit at the barangay hall.
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	await _look_at(world, Town.PERMIT_DESK + Vector3(0, 0.9, 0), Vector3(0, 0, -1.8))
	_check(world.aim.get("kind") == "permit", "aims at the permit window")
	_check("karosa permit" in world.context().get("text", ""), "it's called a karosa permit")
	_tap(KEY_E)
	await _frames(3)
	_check(shop.permit_wait > 100.0 and shop.permit_wait <= 180.0, "request filed, 2 to 3 minutes")
	shop.permit_wait = 0.2
	await _frames(30)
	_check(shop.permit_ready(), "the permit becomes ready")
	await _look_at(world, Town.PERMIT_DESK + Vector3(0, 0.9, 0), Vector3(0, 0, -1.8))
	_tap(KEY_E)
	await _frames(3)
	_check(world.popups.permit != null, "the paper form pops up")
	var sign_button: Button = world.popups.permit.find_child("Sign", true, false)
	_check(sign_button.disabled, "can't sign without a name")
	world.popups.name_field.text = "Patrick"
	world.popups.name_field.text_changed.emit("Patrick")
	sign_button.pressed.emit()
	await _frames(3)
	_check(shop.licensed and world._cart_model.find_child("Sofa", true, false) != null, "signed: new plate and a rice-sack sofa")
	# Pick up a passenger and drop them off.
	shop.hour = 10.0
	world.weather.flood = 0.0
	world.cart.global_position = Vector3(0, 0, 30)
	world.cart.rotation = Vector3.ZERO
	world.player.global_position = Vector3(2.5, 0.1, 30)
	await _frames(3)
	_tap(KEY_G)
	await _frames(3)
	world.passengers.call_passenger()
	_check(world.passengers.waiting != null, "a passenger calls for a ride")
	await _frames(40)
	_check(world.passengers.route.size() > 1 and world.hud.compass_label.text.begins_with("Passenger") and world.hud.minimap.job != Vector3.INF, "the route to them is highlighted")
	world.cart.global_position = world.passengers.waiting.position + Vector3(2.0, -0.1, 0)
	world._cart_speed = 0.0
	await _frames(5)
	_check(world.passengers.riding != null and world.passengers.riding.global_position.distance_to(world.cart.global_position) < 3.0, "they sit on the back of the cart")
	var fare: int = world.passengers.fare
	var had := shop.money
	world.cart.global_position = world.passengers.destination + Vector3(2.0, -0.1, 0)
	world._cart_speed = 0.0
	await _frames(5)
	_check(world.passengers.riding == null and shop.money == had + fare and fare >= 70, "dropped off for PHP %d" % fare)
	# Potholes: a near miss does nothing.
	var pit: Dictionary = world.town.bumps.filter(func(x: Dictionary) -> bool: return x.kind == "pothole")[0]
	var offset := MeshKit.wheel_offset(shop.wheel_level, shop.chassis_level)
	shop.condition = 100.0
	world.cart.rotation = Vector3.ZERO
	world.cart.global_position = Vector3(pit.pos.x - offset.x - pit.r * 0.9, 0, pit.pos.z + offset.y)
	world._cart_speed = 3.0
	world._check_bumps()
	_check(shop.condition == 100.0, "a tire just beside a pothole is safe")
	world.cart.global_position = Vector3(pit.pos.x - offset.x, 0, pit.pos.z + offset.y)
	world._cart_speed = 3.0
	world._check_bumps()
	_check(shop.condition < 100.0, "a tire in the hole gets the damage")
	var gravel: Dictionary = world.town.bumps.filter(func(x: Dictionary) -> bool: return x.kind == "rough")[0]
	shop.condition = 100.0
	world.cart.global_position = Vector3(gravel.pos.x - offset.x, 0, gravel.pos.z - offset.y)
	world._rough_time = 0.0
	world._cart_speed = 3.0
	world._check_bumps()
	_check(shop.condition == 100.0, "rough road at normal speed is only noise")
	world._rough_time = 0.0
	world._cart_speed = 8.0
	world._check_bumps()
	_check(shop.condition < 100.0, "speeding over rough road wears the cart")
	# A dangerous flood throws you off the cart.
	world.cart.global_position = Vector3(0, 0, 30)
	world._cart_speed = 0.0
	world.weather.flood = 1.3
	await _frames(5)
	_check(not world.driving and "DANGER" in world.hud.message.text, "deep water forces you off the cart")
	await _look_at(world, world.cart.global_position + Vector3(0, 1.0, 0), Vector3(-2.8, 0, 0), world.cart.global_position)
	_tap(KEY_G)
	await _frames(3)
	_check(not world.driving, "and you can't ride in it")
	world.weather.flood = 0.3
	world.weather.step(0.1, shop.hour, 1.0)
	_check(world.weather.flood > 0.15 and world.weather.mud > 0.9, "the water lingers and the roads are muddy")
	world.weather.flood = 0.0
	world.weather.step(0.1, shop.hour, 5.0)
	_check(world.weather.mud > 0.5 and world.weather.get_children().any(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.visible), "mud stays after the water has gone")
	# The junk hills.
	var found: Array = world._scrap_root.get_children().filter(func(n: Node) -> bool: return n.get_meta("daily", 0) >= world.HILL_INDEX)
	_check(found.size() >= 30 and found.any(func(n: Node3D) -> bool: return n.position.y > 1.0), "scrap scattered up the junk hills (%d)" % found.size())
	world.player.global_position = Vector3(33, 0.1, -25.0)
	world.player.rotation.y = 0.0
	await _frames(3)
	var top := 0.0
	_send(KEY_W, true)
	for i in 160:
		await physics_frame
		top = maxf(top, world.player.global_position.y)
	_send(KEY_W, false)
	_check(top > 2.5, "you can climb the hill (%.1f m)" % top)
	# First person shows the steering wheel.
	_check(world._steering_spin.global_position.y > world.cart.global_position.y + 1.4, "the steering wheel sits high enough to see")

	world._guide_on = false
	# Unstuck from inside a wall.
	world.player.global_position = Town.HOUSE + Vector3(0, 0.02, 3.4)
	await _frames(2)
	_check(not world.is_clear(world.player.global_position), "player is stuck in the wall")
	world.cart.global_position = Vector3(0, 0, 30)
	_tap(KEY_U)
	await _frames(5)
	_check(world.is_clear(world.player.global_position), "U unsticks the player")
	_check(world.cart.global_position.distance_to(world.player.global_position) < 12.0 and world.cart_fits(world.cart.global_position, world.cart.rotation.y),
		"and brings the far-away karosa to a clear spot beside you")
	world.cart.global_position = Town.CART_HOME
	world.cart.rotation = Vector3.ZERO

	# Sell recyclables to Mang Berto, then buy from his rack.
	var metal: StaticBody3D = world._add_pickup(load("res://data/scraps/bakal.tres"), world.player.global_position + Vector3(1.0, 0, 0), 0.0)
	metal.set_meta("kg", 2.0)
	metal.set_meta("condition", 1.0)
	shop.sack.clear()
	await _look_at(world, metal.global_position + Vector3(0, 0.2, 0), Vector3(1.6, 0, 0.4))
	_tap(KEY_E)
	await _frames(5)
	var junk: Dictionary = world.town.shops.filter(func(e: Dictionary) -> bool: return e.kind == "junk")[0]
	var facing := Vector3(-sin(junk.keeper_yaw), 0, -cos(junk.keeper_yaw))
	await _look_at(world, junk.keeper + Vector3(0, 1.0, 0), facing * 2.0)
	_check(world.aim.get("kind") == "keeper", "aims at Mang Berto")
	var cash := shop.money
	_tap(KEY_E)
	await _frames(3)
	_check(world.popups.selling != null and shop.money == cash, "selling asks you to confirm first")
	world.popups.selling.find_child("Sell", true, false).pressed.emit()
	await _frames(3)
	_check(shop.money == cash + 28 and shop.sack.is_empty(), "sold 2 kg of bakal for PHP 28")
	var cheapest: Dictionary = junk.items[0]
	for i: Dictionary in junk.items:
		if i.scrap.price < cheapest.scrap.price:
			cheapest = i
	shop.money = maxi(shop.money, cheapest.scrap.price)
	await _look_at(world, cheapest.pos + Vector3(0, 0.45, 0), facing * 1.8)
	_check(world.aim.get("kind") == "buy", "aims at an item on the rack")
	cash = shop.money
	_tap(KEY_E)
	await _frames(3)
	_check(shop.money == cash - cheapest.scrap.price and shop.held().scrap == cheapest.scrap, "bought %s for PHP %d" % [cheapest.scrap.display_name, cheapest.scrap.price])
	_check(world.stock_left("junk", cheapest.scrap) == cheapest.left - 1, "the shop has one fewer (%d left)" % world.stock_left("junk", cheapest.scrap))
	# Buy it out: it's sold out until tomorrow.
	while world.stock_left("junk", cheapest.scrap) > 0:
		world._sold["junk"][String(cheapest.scrap.id)] += 1
	world._restock()
	await _frames(2)
	_check(not junk.items.any(func(i: Dictionary) -> bool: return i.scrap == cheapest.scrap), "sold-out items leave the shelf")
	# The scrap pile at the back: get a sack, fill it, pay by the kilo.
	shop.money = 500
	shop.sack.clear()
	shop.has_pile_sack = false
	await _look_at(world, junk.keeper + Vector3(0, 1.0, 0), facing * 2.0)
	_tap(KEY_E)
	await _frames(3)
	if world.popups.selling != null:
		world.popups.selling.find_child("Sack", true, false).pressed.emit()
		await _frames(3)
	_check(shop.has_pile_sack, "Mang Berto lends you a sack for the scrap pile")
	var pile: Array = world._scrap_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("pile") and n.get_meta("kind") == "scrap")
	_check(pile.size() >= 6, "scrap on the pile (%d pieces)" % pile.size())
	var piece: Node3D = pile[0]
	var piece_kg: float = piece.get_meta("kg")
	var piece_dir := (piece.global_position - Vector3(junk.keeper.x, 0, junk.keeper.z)).normalized()
	await _look_at(world, piece.global_position + Vector3(0, 0.3, 0), -piece_dir * 1.4)
	_tap(KEY_E)
	await _frames(10)
	_check(shop.pile_sack.size() == 1 and is_equal_approx(shop.pile_weight(), piece_kg), "scrap goes in the sack by weight (%.1f kg)" % piece_kg)
	var before_drops: int = world._dropped_root.get_child_count()
	cash = shop.money
	await _look_at(world, junk.keeper + Vector3(0, 1.0, 0), facing * 2.0)
	_tap(KEY_E)
	await _frames(5)
	_check(shop.money == cash - ceili(piece_kg * Catalog.PILE_PRICE_PER_KG) and shop.pile_sack.is_empty(), "paid PHP %d at P%d a kilo" % [cash - shop.money, Catalog.PILE_PRICE_PER_KG])
	var delivered: Node3D = world._dropped_root.get_children().back()
	_check(world._dropped_root.get_child_count() == before_drops + 1 and delivered.global_position.distance_to(Town.CART_HOME) < 8.0, "the scrap is delivered next to your cart")
	# Walking out without paying: Mang Berto takes it back.
	pile = world._scrap_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("pile") and n.get_meta("kind") == "scrap")
	piece = pile[0]
	piece_dir = (piece.global_position - Vector3(junk.keeper.x, 0, junk.keeper.z)).normalized()
	await _look_at(world, piece.global_position + Vector3(0, 0.3, 0), -piece_dir * 1.4)
	_tap(KEY_E)
	await _frames(10)
	var pile_count: int = world._scrap_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("pile") and n.get_meta("kind") == "scrap").size()
	world.player.global_position = Vector3(40, 0.15, 5.5)
	await _frames(15)
	var pile_after: int = world._scrap_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("pile") and n.get_meta("kind") == "scrap").size()
	_check(shop.pile_sack.is_empty() and pile_after == pile_count + 1, "leave without paying and the scrap goes back on the pile")
	# A walker you block says excuse me.
	var walker := Person.create(RandomNumberGenerator.new(), Person.Mood.WALK)
	world.add_child(walker)
	walker.place(world.player.global_position + Vector3(0, 0, 1.0), 0.0)
	walker.blocked.connect(world._on_person_blocked)
	walker.path = PackedVector3Array([world.player.global_position + Vector3(0, 0, -5), world.player.global_position + Vector3(0, 0, -6)])
	world.player.velocity = Vector3.ZERO
	await _frames(20)
	_check(walker.find_children("*", "Label3D", false, false).any(func(l: Label3D) -> bool: return "xcuse" in l.text or "Makikiraan" in l.text), "a blocked walker says \"Excuse me po!\"")
	walker.queue_free()

	await _new_jobs(world, shop)

	await _batch_three(world, shop)
	await _batch_four(world, shop)

	# Flashlight, brownout and the arrow home.
	_tap(KEY_T)
	await _frames(30)
	_check(world._torch.visible and shop.flashlight_charge < 100.0, "T turns on the flashlight and drains the battery")
	_check(world._hand_light.visible and world._torch.get_parent().get_parent() == world._hand_light, "you hold the flashlight in your hand and the beam comes from it")
	world.cart.global_position = world.player.global_position + Vector3(2.5, 0, 0)
	world.cart.rotation = Vector3.ZERO
	await _frames(2)
	_tap(KEY_G)
	await _frames(3)
	var lamp: Node3D = world._cart_model.find_child("Lamp", true, false)
	_check(world.driving and lamp.visible and not world._hand_light.visible and world._cart_torch.global_position.distance_to(lamp.global_position) < 0.3,
		"riding: the flashlight is clipped to the steering column")
	_tap(KEY_G)
	await _frames(5)
	_check(not lamp.visible and world._hand_light.visible, "off the cart: back in your hand")
	_tap(KEY_T)
	await _frames(2)
	_check(not world._hand_light.visible, "T again puts it away")
	world.brownout = Vector2(20.0, 23.0)
	shop.hour = 20.5
	await _frames(40)
	_check(world.sky.brownout and world.town.lamps.all(func(l: OmniLight3D) -> bool: return not l.visible), "brownout: every street lamp is dark")
	# (A passenger waving you down would take over the arrow.)
	world.passengers.clear()
	_tap(KEY_H)
	await _frames(3)
	_check(world.hud.compass.visible and world.hud.compass_label.text.begins_with("Home"), "H shows an arrow home (%s, %s)" % [world.hud.compass_label.text, world.hud.compass.visible])
	_check(world.hud.minimap.time_name == "Night" and world.hud.minimap.time_tint.b > world.hud.minimap.time_tint.r, "the map turns night-blue")
	_check(world.sky.env.ambient_light_energy < 0.2, "nights are dark (ambient %.2f)" % world.sky.env.ambient_light_energy)
	# A night scare.
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	world.scares.force = "white_lady"
	await _frames(5)
	_check(world.scares.active != null and world.scares.active.global_position.distance_to(world.player.global_position) < 2.5, "a White Lady jumps out in front of you")
	await _frames(90)
	_check(world.scares.active == null, "and vanishes")
	for kind: String in ["kapre", "manananggal"]:
		world.scares.force = kind
		await _frames(3)
		_check(world.scares.active != null and world.scares.active.name.to_lower() == kind, "a %s appears" % kind)
		await _frames(190)
	# Curfew: the tanod catches you on the street.
	world.force_tanod = 1
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	await _frames(3)
	shop.hour = Workshop.CURFEW_HOUR - 0.001
	await _frames(400)
	_check(shop.day == 2 and shop.tanod_strikes == 1 and "warning" in world.hud.title.text, "caught by the tanod the first time: a warning")
	_check(world.player.global_position.distance_to(Town.TANOD_WAKE) < 6.0, "you wake up at the tanod outpost")
	_check(not world.get_children().any(func(n: Node) -> bool: return n is Person and n != world._tanod_station and n.find_child("Torch", true, false) != null and n.is_inside_tree() and not n.is_queued_for_deletion() and n.get_parent() == world), "the tanod leaves after the scene")
	# Parade day with a flat tire: it stays flat for the parade.
	shop.tires[0] = 0.0
	shop.punctured[0] = true
	# Passing out on the street with no tanod around: parade day comes.
	world.force_tanod = 0
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	await _frames(3)
	shop.hour = Workshop.CURFEW_HOUR - 0.001
	await _frames(400)
	_check(current_scene.name == "ParadeRun", "day 3 of 3 is parade day")
	if current_scene.name != "ParadeRun":
		_done()
		return
	var parade := current_scene
	_check(parade.sim.tires[0] < ParadeSim.FLAT_AT and parade.sim.flats() >= 1 and parade.sim.tire_factor() < 1.0 and parade.sim.punctured[0], "the flat tire comes to the parade and slows you (%s %s)" % [str(parade.sim.tires), str(parade.sim.punctured)])
	_check(parade.town.route_variant == parade.twist.route and is_equal_approx(parade.sky.hour, parade.twist.hour) and
		(parade.twist.weather == "clear") == (parade.weather == null) and parade.crowd.umbrellas == (parade.twist.weather != "clear"),
		"this fiesta's parade: %s, %s, %s" % [parade.twist.route_name, parade.twist.time_name, parade.twist.weather])
	parade._view = 1
	parade._state = "countdown"
	parade._clock = 0.0
	await _frames(3)
	var seat: Vector3 = parade._driver.get_node("Torso").to_global(Vector3(0, 0.8, 0.02))
	_check(parade.camera.global_position.distance_to(seat) < 0.05 and parade._driver.visible and not parade._driver.get_node("Torso/Head").visible,
		"parade first person: the same seat view as riding, with you at the wheel")
	parade._view = 0
	var parade_script := load("res://tests/parade_tests.gd")
	while not parade.sim.finished:
		var c: Array = parade_script.autopilot(parade.sim, "skilled")
		parade.drive(1.0 / 60.0, c[0], c[1], c[2], c[3])
	_check(not parade.sim.wiped_out, "a careful driver finishes the parade")
	cash = shop.money
	await _frames(240)
	_check(parade._results.visible and shop.money > cash, "results pay prize money (PHP %d)" % parade._prize)
	_check(shop.is_flat(0) and shop.punctured[0], "the flat tire is still flat after the parade")
	for button: Button in parade.find_children("*", "Button", true, false):
		if button.text.begins_with("Next fiesta"):
			button.pressed.emit()
	await _frames(10)
	world = current_scene
	_check(world.name == "World" and shop.day == 1 and shop.part_count() == 3, "next fiesta keeps the float")

	# Esc pauses and unpauses.
	_tap(KEY_ESCAPE)
	await _frames(3)
	_check(paused and world.hud.pause.visible, "Esc pauses")
	_tap(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not world.hud.pause.visible, "Esc again resumes")
	# A painted part keeps its paint when dropped and picked up again.
	shop.backpack.clear()
	shop.pick_up(load("res://data/scraps/chrome_horse.tres"), SlotGrid.State.PAINTED_LIT, Color.RED)
	world.player.global_position = Vector3(28, 0.1, 18)
	await _frames(3)
	_tap(KEY_Q)
	await _frames(20)
	var dropped: Node3D = world._dropped_root.get_children().back()
	await _look_at(world, dropped.global_position + Vector3(0, 0.3, 0), Vector3(1.6, 0, 0.4))
	_tap(KEY_E)
	await _frames(10)
	_check(shop.backpack.size() == 1 and shop.held().state == SlotGrid.State.PAINTED_LIT and shop.held().tint == Color.RED, "dropped shop parts keep their paint")
	await _menu_tests()
	world = current_scene
	shop = RunState.workshop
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


## Out of bounds, unstuck with the cart, music, the new jobs and goals.
func _new_jobs(world: Node, shop: Workshop) -> void:
	shop.hour = 10.0
	world.weather.flood = 0.0
	world.passengers.clear()
	world._guide_on = false
	# The provincial road is part of the map: getting off there keeps you by the cart.
	var ring: Vector2 = Town.ring_path[40]
	world.cart.global_position = Vector3(ring.x, 0, ring.y)
	world.cart.rotation = Vector3.ZERO
	world.player.global_position = world.cart.global_position + Vector3(0, 0.1, 3.0)
	await _frames(3)
	_tap(KEY_G)
	await _frames(3)
	_check(world.driving, "ride out on the provincial road")
	_tap(KEY_G)
	await _frames(5)
	_check(not world.driving and world.player.global_position.distance_to(world.cart.global_position) < 6.0 and world.player.global_position.distance_to(Town.PLAYER_START) > 50.0,
		"getting off on the provincial road leaves you beside the cart, not at home")
	world.player.global_position = Vector3(Town.OUTER + 25.0, 1.0, 10.0)
	await _frames(5)
	_check(world.in_bounds(world.player.global_position, 1.0), "nobody gets past the edge of the map")
	# Unstuck far from the cart brings it; twice sends you both home.
	world.player.global_position = Vector3(-30, 0.15, 5.5)
	world._last_unstuck = -100.0
	await _frames(3)
	_tap(KEY_U)
	await _frames(3)
	_check(world.cart.global_position.distance_to(world.player.global_position) < 12.0, "unstuck brings your karosa from the provincial road")
	_tap(KEY_U)
	await _frames(3)
	_check(world.player.global_position.distance_to(Town.PLAYER_START) < 1.0 and world.cart.global_position.distance_to(Town.CART_HOME) < 0.5, "unstuck twice: you and your karosa go home")
	world._last_unstuck = -100.0
	# The music goes quiet in the pause menu and during fades.
	_tap(KEY_ESCAPE)
	await _frames(2)
	_check(Sfx.music_held(), "music is off while paused")
	_tap(KEY_ESCAPE)
	await _frames(2)
	_check(not Sfx.music_held(), "and back on when you resume")
	world.hud.fade_through(func() -> void: pass, "", 0.2)
	await _frames(2)
	var during := Sfx.music_held()
	await _frames(150)
	_check(during and not Sfx.music_held(), "music is off during a fade to black")
	# The basket and the flower boxes.
	_check(world._cart_model.find_child("Basket", true, false) != null, "a big basket sits behind the driver's seat")
	shop.grid.place(&"planter_left_front", load("res://data/scraps/sunflowers.tres"), SlotGrid.State.PAINTED_LIT, Color.WHITE)
	world.refresh_cart()
	_check(world.cart_part(&"planter_left_front") != null, "flowers grow in the flower boxes on the sides")
	shop.grid.remove(&"planter_left_front")
	world.refresh_cart()
	# A delivery from Aling Pacing's depot.
	shop.money = 300
	world.cart.global_position = Town.DEPOT_KEEPER + Vector3(-6.0, 0, 0)
	world.cart.rotation = Vector3.ZERO
	await _look_at(world, Town.DEPOT_KEEPER + Vector3(0, 1.3, 0), Vector3(-2.2, 0, 0))
	_check(world.aim.get("kind") == "depot", "aims at Aling Pacing at the depot")
	_tap(KEY_E)
	await _frames(3)
	var job: Dictionary = world.deliveries.job
	var cargo: Node = world._cart_model.find_child("Cargo", true, false)
	_check(world.deliveries.active() and cargo.get_child_count() == job.count, "she loads %d %s into the basket" % [job.get("count", 0), job.get("kind", "")])
	var tries := 0
	while job.fallen == 0 and tries < 60:
		world.deliveries.jostle(1.0)
		tries += 1
	await _frames(2)
	_check(job.fallen == 1 and job.aboard == job.count - 1, "a big jolt throws one out of the basket")
	world.cart.global_position = job.pos + Vector3(0, 0, 0)
	world.cart.global_position = world.find_clear_spot(job.pos, 6.0)
	world.player.global_position = world.cart.global_position + Vector3(0, 0.1, 2.8)
	await _frames(2)
	var had := shop.money
	_tap(KEY_G)
	world._cart_speed = 0.0
	await _frames(5)
	_check(not world.deliveries.active() and shop.money > had, "delivered to %s for PHP %d (no bonus, one fell)" % [job.store, shop.money - had])
	_tap(KEY_G)
	await _frames(3)
	# The requests board.
	var board := Requests.today(shop.day, shop.seasons)
	var req: Dictionary = board[0]
	match req.kind:
		"recycle": shop.add_to_sack(Catalog.find(req.id), float(req.kg) + 0.5, 1.0)
		"find": shop.backpack.clear(); shop.pick_up(Catalog.find(req.id))
		_: shop.backpack.clear(); shop.pick_up(Catalog.find(&"bilao"), SlotGrid.State.PAINTED_LIT, req.tint)
	await _look_at(world, Town.REQUESTS_BOARD + Vector3(0, 1.6, 0), Vector3(0, 0, -2.2))
	_check(world.aim.get("kind") == "board", "aims at the requests board")
	_tap(KEY_E)
	await _frames(3)
	_check(world.popups.form != null and world.popups.form.name == "Board", "the board shows today's requests")
	had = shop.money
	var give: Button = world.popups.form.find_child("Give0", true, false)
	_check(not give.disabled, "you can hand over what %s asked for" % req.who)
	give.pressed.emit()
	await _frames(3)
	_check(shop.money == had + int(req.reward) and 0 in shop.requests_done, "request done: PHP %d" % req.reward)
	# Flood rescue: you can say no, or help.
	world.weather.flood = 0.4
	world.rescue._offer_in = 0.0
	await _frames(3)
	_check(world.popups.form != null and world.popups.form.name == "Rescue", "a stranded neighbour asks for help in the flood")
	world.popups.form.find_child("Decline", true, false).pressed.emit()
	await _frames(3)
	_check(not world.rescue.active() and world.rescue._offer_in > 60.0, "declining is fine")
	world.rescue._offer_in = 0.0
	await _frames(3)
	if world.popups.form and world.popups.form.name == "Rescue":
		world.popups.form.find_child("Accept", true, false).pressed.emit()
	await _frames(3)
	_check(world.rescue.waiting != null, "accepted: your neighbour waits for you")
	if world.rescue.waiting:
		world.cart.global_position = world.find_clear_spot(world.rescue.waiting.position + Vector3(2.5, 0, 0), 5.0)
		world.player.global_position = world.cart.global_position + Vector3(0, 0.1, 2.8)
		await _frames(2)
		_tap(KEY_G)
		world._cart_speed = 0.0
		await _frames(5)
		_check(world.rescue.riding != null, "they climb onto your karosa")
		had = shop.money
		var fare: int = world.rescue.fare
		world.cart.global_position = Town.EVAC + Vector3(0, -0.12, -3.0)
		world._cart_speed = 0.0
		await _frames(5)
		_check(world.rescue.riding == null and shop.money == had + fare, "safe at the evacuation centre: PHP %d" % fare)
		_tap(KEY_G)
		await _frames(3)
	world.weather.flood = 0.0
	# Repair side jobs at the stall.
	shop.hour = 10.0
	world.repairs.clear()
	world.repairs._arrive_in = 9999.0
	world.repairs.left_today = 5
	for i in 3:
		world.repairs.arrive()
	_check(world.repairs.queue.size() == 3, "neighbours line up with broken chairs and fans")
	await _look_at(world, Town.REPAIR_STALL + Vector3(0, 0.9, 0), Vector3(0, 0, 1.6))
	_check(world.aim.get("kind") == "stall", "aims at your repair stall")
	had = shop.money
	var pay: int = world.repairs.queue[0].pay
	await _hold(KEY_E, int(Repairs.FIX_TIME * 60) + 15)
	_check(shop.money == had + pay and world.repairs.queue.size() == 2, "fixed one for PHP %d, the next steps up (got %d, queue %d)" % [pay, shop.money - had, world.repairs.queue.size()])
	# The night market.
	world.market.force = 1
	shop.backpack.clear()
	shop.pick_up(load("res://data/scraps/paper_flower.tres"), SlotGrid.State.PAINTED_LIT, Color.RED)
	await _look_at(world, Town.MARKET_TABLE + Vector3(0, 0.9, 0), Vector3(0, 0, 2.2))
	await _frames(3)
	_check(world.aim.get("kind") == "market" and world.market.open, "the night market is open on fiesta nights")
	had = shop.money
	_tap(KEY_E)
	await _frames(3)
	_check(shop.money > had and shop.backpack.is_empty(), "sold your painted flowers for PHP %d" % (shop.money - had))
	world.market.force = -1
	await _frames(2)
	# Savings: the bigger garage.
	shop.money = 1600
	await _look_at(world, Town.SAVINGS_BOARD + Vector3(0, 1.5, 0), Vector3(0, 0, -2.0))
	_check(world.aim.get("kind") == "savings", "aims at the savings board")
	_tap(KEY_E)
	await _frames(3)
	_check(world.popups.form != null and world.popups.form.name == "Goals", "the savings board shows your goals")
	world.popups.form.find_child("Buy_garage", true, false).pressed.emit()
	await _frames(3)
	_check(shop.garage and world._garage != null and world.tool_speed() < 1.0, "bought the bigger garage")
	# Gears from the tire shop.
	shop.money = 500
	shop.backpack.clear()
	var wheels: Dictionary = world.town.shops.filter(func(e: Dictionary) -> bool: return e.kind == "wheels")[0]
	var spot: Dictionary = wheels.gear_spots[0]
	await _look_at(world, spot.pos + Vector3(0, 0.3, 0), Vector3(-1.3, 0, 0))
	_check(world.aim.get("kind") == "buy" and world.aim.node.get_meta("scrap").id == &"gear_36", "aims at the gear rack")
	_tap(KEY_E)
	await _frames(3)
	_check(shop.held().get("scrap") == Catalog.find(&"gear_36"), "bought 36T x 18T gears")
	world.cart.global_position = Vector3(54, 0, 1.5)
	world.cart.rotation = Vector3.ZERO
	await _look_at(world, world.cart.to_global(Vector3(0, 1.0, 0)), Vector3(-2.8, 0, 0), world.cart.global_position)
	await _hold(KEY_E, int(world.WHEEL_TIME * 1.5 * world.tool_speed() * 60) + 20)
	_check(shop.gear == 1, "gears fitted on the cart")
	world.cart.global_position = Town.CART_HOME
	world.cart.rotation = Vector3.ZERO
	shop.backpack.clear()


## Main menu: the derby unlock, codes, a second save with the tutorial,
## deleting it, a derby race, then back to the default save.
func _menu_tests() -> void:
	var world := current_scene
	world.hud.pause.find_child("Main", true, false).pressed.emit()
	await _frames(10)
	var menu := current_scene
	_check(menu.name != "World" and not Sfx.music_held(), "back at the main menu")
	var derby: Button = menu.find_child("Derby", true, false)
	_check(derby != null and not derby.disabled, "the Soapbox Derby opens: the default save has a parade-ready karosa")
	# Codes.
	menu.find_child("Codes", true, false).pressed.emit()
	await _frames(3)
	var field: LineEdit = menu.find_child("CodeField", true, false)
	var result: Label = menu.find_child("CodeResult", true, false)
	field.text = "abc123"
	menu.find_child("Redeem", true, false).pressed.emit()
	_check(result.text.begins_with("Wrong code"), "a random code: wrong code")
	var before := int(SaveGame.read(0).shop.money)
	field.text = "KarosaSaDavao"
	menu.find_child("Redeem", true, false).pressed.emit()
	_check(result.text.begins_with("Code accepted") and int(SaveGame.read(0).shop.money) == before + 500, "KarosaSaDavao gives PHP 500")
	field.text = "KarosaSaDavao"
	menu.find_child("Redeem", true, false).pressed.emit()
	_check("already used" in result.text, "and only once")
	menu.find_child("CodesBack", true, false).pressed.emit()
	await _frames(2)
	# A second save, with the tutorial.
	menu.find_child("Singleplayer", true, false).pressed.emit()
	await _frames(3)
	var delete_default: Button = menu.find_child("Delete0", true, false)
	_check(menu.find_child("Continue", true, false) != null and delete_default.disabled, "the default save is listed and can't be deleted")
	menu.find_child("Tutorial", true, false).button_pressed = true
	(menu.find_child("Map", true, false) as OptionButton).select(1)
	menu.find_child("Start", true, false).pressed.emit()
	await _frames(10)
	world = current_scene
	_check(world.name == "World" and SaveGame.slot == 1 and SaveGame.exists(0) and SaveGame.exists(1), "a new game goes in a second save, the default stays")
	var signs := world.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
	_check(Maps.current == "baguio" and RunState.workshop.map_id == "baguio" and signs.has("Session Rd.") and signs.has("BAGUYO CITY HALL"), "the second save is on the Baguio map: Session Road and the city hall")
	# The family story plays first.
	await _frames(5)
	_check(world.story != null and world.story.camera.current and world._busy, "a new game opens with the family story")
	world.story.next_page()
	await _frames(2)
	_check(world.story != null and world.story.index == 1, "next: the second card")
	_tap(KEY_BACKSPACE)
	await _frames(3)
	_check(world.story == null and not RunState.workshop.story_pending, "Backspace skips the story; you wake up in bed")
	await _frames(400)
	_check(world.tutorial != null and world.tutorial.index == 0, "the tutorial starts after waking up")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await _frames(2)
	_check(world.tutorial != null and world.tutorial.index == 1, "left-click: next card")
	_tap(KEY_BACKSPACE)
	await _frames(3)
	_check(world.tutorial == null and not world._busy and world.camera.current, "Backspace skips the rest of the tutorial")
	world.hud.pause.find_child("Main", true, false).pressed.emit()
	await _frames(10)
	menu = current_scene
	menu.find_child("Singleplayer", true, false).pressed.emit()
	await _frames(3)
	menu.find_child("Delete1", true, false).pressed.emit()
	await _frames(2)
	menu.find_child("ConfirmDelete", true, false).pressed.emit()
	await _frames(3)
	_check(not SaveGame.exists(1) and SaveGame.exists(0) and menu.find_child("Delete1", true, false) == null, "the extra save is deleted")
	menu.find_child("Back", true, false).pressed.emit()
	await _frames(2)
	# A derby race: sign the entry form with the default save's karosa.
	var before_derby := SaveGame.read(0).duplicate(true)
	menu.find_child("Derby", true, false).pressed.emit()
	await _frames(10)
	var race := current_scene
	_check(race.name == "DerbyRun" and race.contract != null and race.find_child("Pick0", true, false) != null, "the derby opens with the entry form and a karosa to pick")
	var sign_button: Button = race.find_child("Sign", true, false)
	_check(sign_button.disabled, "you have to sign before racing")
	var signature: LineEdit = race.find_child("Signature", true, false)
	signature.text = "Juan"
	signature.text_changed.emit("Juan")
	_check(not sign_button.disabled, "signed: the button opens")
	sign_button.pressed.emit()
	await _frames(5)
	_check(race.slot == 0 and race.shop.part_count() >= Workshop.MIN_PARTS and race._state == "intro", "the default save's karosa races; the rivals' runs play first")
	await _frames(30)
	race.skip_intro()
	await _frames(3)
	_check(race._state == "countdown" and race._crew.size() == 3, "skipped: your crew lines up to push")
	var guard := 0
	while not race.sim.finished and guard < 20000:
		var c: Array = DerbySim.autopilot(race.sim)
		race.race(1.0 / 60.0, c[0], c[1], c[2])
		guard += 1
	await _frames(480)
	_check(race._celebration != null, "the finish has its celebration (confetti, the crew%s)" % (", a trophy and fireworks" if race.place() == 1 else ""))
	_check(race._results.visible and Settings.derby_best > 0.0, "derby results with your time (%.1f s)" % race.sim.total_time())
	var after: Dictionary = SaveGame.read(0).shop
	_check(float(after.condition) <= float(before_derby.shop.condition), "the karosa's condition goes home with it (%d%%)" % roundi(float(after.condition)))
	# A wreck, with a copy of the karosa in another save: it breaks into pieces.
	SaveGame.write(SaveGame.read(0), 2)
	race.find_child("Race", true, false).pressed.emit()
	await _frames(10)
	race = current_scene
	_check(race.find_child("Pick2", true, false) != null, "the entry form lists every save with a ready karosa")
	race.sign_contract(2)
	await _frames(3)
	race.skip_intro()
	await _frames(3)
	race.race(1.0 / 60.0, 1.0, 0.0, 0.0)
	var parts_before: int = race.shop.part_count()
	race.sim.wrecked = true
	race.sim.finished = true
	race.race(1.0 / 60.0, 0.0, 0.0, 0.0)
	await _frames(220)
	var wrecked: Dictionary = SaveGame.read(2).shop
	_check(race._state == "breakdown" and race._results.visible, "the karosa breaks apart: the breakdown sheet")
	_check(wrecked.wreck.size() >= parts_before and not bool(wrecked.wheels_on) and bool(wrecked.bent_axle) and SaveGame.read(0).shop.placed.size() >= Workshop.MIN_PARTS,
		"every part waits at that save's carport; the other save is untouched")
	SaveGame.delete_slot(2)
	race.find_child("Main", true, false).pressed.emit()
	await _frames(10)
	menu = current_scene
	# The Karosa Grand Prix on the Davao map, one lap against one rival.
	var money_before := int(SaveGame.read(0).shop.money)
	menu.find_child("Race", true, false).pressed.emit()
	await _frames(10)
	var gp := current_scene
	_check(gp.name == "RaceRun" and gp.find_child("RaceForm", true, false) != null, "the Grand Prix opens with its entry form")
	gp.begin(0, 1, "davao", 1, 77)
	await _frames(5)
	_check(gp.sim != null and gp.sim.racers.size() == 2 and Maps.current == "davao" and gp.town != null, "racing the default save's karosa through Davao")
	gp._view = 1
	gp.race(1.0 / 60.0, [1.0, 0.0, 0.5])
	var head: Node3D = gp.rigs[0].find_child("Driver", true, false).get_node("Torso/Head")
	_check(not head.visible and gp.camera.global_position.distance_to(gp.rigs[0].global_position) < 2.5, "Grand Prix first person: from the seat, your own head hidden")
	gp._view = 0
	gp.race(1.0 / 60.0, [1.0, 0.0, 0.0])
	_check(head.visible, "chase view: your rider is whole again")
	var steps := 0
	while not gp.sim.racers[0].finished and steps < 60 * 400:
		gp.race(1.0 / 60.0, gp.sim.autopilot(0))
		steps += 1
	await _frames(420)
	_check(gp._results.visible and gp.sim.racers[0].finished, "finished the lap: results (place %d, %s)" % [gp.sim.place_of(0), gp.sim.weather_name()])
	_check(int(SaveGame.read(0).shop.money) == money_before + gp._prize, "the prize (PHP %d) goes into the save" % gp._prize)
	gp._state = "race"
	gp.toggle_pause()
	_check(paused and gp._pause.visible, "Esc pauses the Grand Prix")
	gp.toggle_pause()
	_check(not paused and not gp._pause.visible, "and resumes it")
	gp._state = "results"
	gp.find_child("Main", true, false).pressed.emit()
	await _frames(10)
	Maps.use("karosa")
	menu = current_scene
	# Pretend two derby parts came loose: they wait by the carport.
	var saved := SaveGame.read(0)
	saved.shop.wreck = [{"id": "plywood", "state": 1, "tint": "ffffffff"}, {"id": "shattered_glass", "state": 0, "tint": "ffffffff"}]
	SaveGame.write(saved, 0)
	menu.find_child("Singleplayer", true, false).pressed.emit()
	await _frames(3)
	menu.find_child("Continue", true, false).pressed.emit()
	await _frames(10)
	_check(current_scene.name == "World" and SaveGame.slot == 0 and RunState.workshop.money >= 500, "continue the default save, with the code money")
	var by_carport: Array = current_scene._dropped_root.get_children().filter(func(n: Node) -> bool:
		return n.get_meta("scrap", null) is ScrapDef and (n as Node3D).global_position.distance_to(Town.CART_HOME) < 12.0)
	_check(RunState.workshop.wreck.is_empty() and by_carport.size() >= 2, "parts from the derby wait by the carport (%d)" % by_carport.size())


## The ukay-ukay, graphics levels, solid chickens and touch controls.
func _batch_four(world: Node, shop: Workshop) -> void:
	# Touch: buttons press the same keys as the keyboard; the stick walks.
	var touch := TouchControls.instance if TouchControls.instance else TouchControls.new()
	if touch.get_parent() == null:
		root.add_child(touch)
		await _frames(2)
	Settings.touch = true
	touch.refresh()
	touch._press("flashlight", 3, true)
	await _frames(2)
	touch._press("flashlight", 3, false)
	await _frames(2)
	_check(touch.visible and world._torch_on, "touch: the Light button works the flashlight")
	world.toggle_flashlight()
	var start_at: Vector3 = world.player.global_position
	touch._stick_touch = 9
	touch._stick_centre = Vector2(100, 500)
	touch._move_stick(Vector2(100, 400))
	await _frames(30)
	touch._stick_touch = -1
	touch._move_stick(touch._stick_centre)
	await _frames(2)
	_check(world.player.global_position.distance_to(start_at) > 0.5 and not Input.is_physical_key_pressed(KEY_W), "touch: the joystick walks, and lets go")
	TouchControls.look = Vector2(0.4, 0.0)
	var yaw_before: float = world.player.rotation.y
	await _frames(2)
	_check(absf(world.player.rotation.y - yaw_before) > 0.2, "touch: dragging on the right looks around")
	touch._set_editing(true)
	touch._selected = "use"
	touch._resize(0.3)
	_check(absf(float(Settings.touch_layout.use[2]) - 1.3) < 0.01 and touch._edit_bar.visible, "the layout editor resizes a button")
	# Photo mode: K freezes the game, a free camera, Enter saves a picture.
	var photo := PhotoMode.instance if PhotoMode.instance else PhotoMode.new()
	if photo.get_parent() == null:
		root.add_child(photo)
		await _frames(2)
	photo.enter()
	await _frames(2)
	_check(photo.active and paused and photo.camera.current and not world.hud.visible, "photo mode: frozen, free camera, HUD hidden")
	await photo.take_photo()
	# (Headless tests have no picture to save, so only the file name is checked.)
	_check(PhotoMode.last_photo.begins_with("user://photos/karosa_"), "a photo is taken (%s)" % PhotoMode.last_photo)
	photo.leave()
	await _frames(2)
	_check(not photo.active and not paused and world.hud.visible, "leaving photo mode: back to the game")
	touch._reset_layout()
	touch._set_editing(false)
	Settings.touch = false
	touch.refresh()
	_check(not touch.visible, "touch controls hide on keyboard and mouse")
	shop.money += 500
	var rack := Catalog.stock("clothes", shop.day + shop.seasons * 10)
	var piece: ScrapDef = rack[0]
	world.buy(piece, "clothes")
	await _frames(3)
	_check(shop.outfit[Wardrobe.ITEMS[String(piece.id)].slot] == String(piece.id) and world.stock_left("clothes", piece) >= 0, "bought %s at the ukay-ukay and put it on" % piece.display_name)
	world.talk_to("clothes")
	await _frames(2)
	_check(world.popups.form != null and world.popups.form.name == "Wardrobe", "Aling Mercy's wardrobe opens")
	world.popups.wear_chosen.emit("cap_red")
	world.popups.close()
	await _frames(2)
	_check(shop.outfit.hat == "cap_red", "change clothes from the wardrobe")
	_check(world.town.shops.any(func(e: Dictionary) -> bool: return e.kind == "clothes"), "the ukay-ukay is on the map")
	# Graphics: Medium and High add the post-process pass; Low removes it.
	for level in [2, 1, 0]:
		Settings.graphics = level
		Graphics.apply(world.sky)
		await _frames(2)
		_check((world.sky.get_node_or_null("PostFX") != null) == (level > 0), "%s graphics%s" % [Graphics.NAMES[level], " with the shader pass" if level > 0 else ": the original look"])
	# Chickens never stand inside the cart.
	var chickens := world.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Critter and not n.is_dog)
	if not chickens.is_empty():
		var hen: Critter = chickens[0]
		world.cart.global_position = hen.global_position + Vector3(0.2, 0, 0)
		await _frames(4)
		var local: Vector3 = world.cart.to_local(hen.global_position)
		var half: Vector2 = world.cart.get_meta("half")
		_check(absf(local.x) >= half.x or absf(local.z) >= half.y, "a chicken hops out from under the cart")
	world.park_cart_at_home()


## Folding the panels, the square minimap, the shelf at home and horns.
func _batch_three(world: Node, shop: Workshop) -> void:
	await _frames(2)
	var square: Vector2 = world.hud.minimap.size
	_check(absf(square.x - square.y) < 1.0, "the minimap is square (%.0f x %.0f)" % [square.x, square.y])
	var was: bool = world.hud.is_compact()
	_tap(KEY_TAB)
	await _frames(3)
	_check(world.hud.is_compact() != was and world.hud._info_right.visible == was and world.hud.minimap.visible, "Tab folds the info panels; the minimap stays")
	_check(absf(world.hud.minimap.size.x - world.hud.minimap.size.y) < 1.0, "still square when folded")
	_tap(KEY_TAB)
	await _frames(3)
	_check(world.hud.is_compact() == was, "Tab again opens them")
	# The storage shelf.
	shop.backpack.clear()
	shop.pick_up(load("res://data/scraps/paper_flower.tres"))
	shop.pick_up(Catalog.find(&"chrome_horse"))
	await _look_at(world, Town.STORAGE + Vector3(0, 1.0, 0), Vector3(1.8, 0, 0))
	_check(world.aim.get("kind") == "storage", "aims at the storage shelf in the house")
	_tap(KEY_E)
	await _frames(3)
	_check(world.popups.form != null and world.popups.form.name == "Storage", "the shelf form opens")
	world.popups.form.find_child("Store1", true, false).pressed.emit()
	await _frames(3)
	_check(shop.storage.size() == 1 and shop.backpack.size() == 1 and world._shelf_root.get_child_count() == 1, "a part goes on the shelf, and you can see it there")
	world.popups.form.find_child("Take0", true, false).pressed.emit()
	await _frames(3)
	_check(shop.storage.is_empty() and shop.backpack.size() == 2, "and comes back")
	world.popups.close()
	await _frames(2)
	shop.backpack.clear()
	# Horns.
	shop.horn = &"electric_horn"
	shop.cart_battery = false
	world.refresh_cart()
	world.cart.global_position = Town.CART_HOME
	world.cart.rotation = Vector3.ZERO
	world.player.global_position = Town.CART_HOME + Vector3(-2.5, 0.1, 0)
	await _frames(2)
	_tap(KEY_G)
	await _frames(3)
	_tap(KEY_SPACE)
	await _frames(2)
	_check("needs power" in world.hud.message.text, "an electric horn without a battery says so")
	shop.horn = &"torotot"
	world.refresh_cart()
	world.hud.message.text = ""
	_tap(KEY_SPACE)
	await _frames(2)
	_check(world._cart_model.find_child("Torotot", true, false) != null and not "needs power" in world.hud.message.text, "the torotot toots, tied to the steering wheel")
	_tap(KEY_G)
	await _frames(3)
	shop.horn = &""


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
