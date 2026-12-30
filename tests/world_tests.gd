extends SceneTree
## Plays the story loop in first person: menu, new game, scavenge, saw,
## paint, drill, ride and dismount, potholes, shops, unstuck, curfew,
## parade, next fiesta and restart.
## Run: godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

var _failures := 0


func _init() -> void:
	SaveGame.path = "user://test_world_save.json"
	SaveGame.erase()
	Sfx.music_enabled = false
	RunState.reset()
	Settings.load_once()
	Keys.reset()
	change_scene_to_file("res://scenes/menu/main_menu.tscn")
	await _frames(10)
	var labels := {}
	for button: Button in current_scene.find_children("*", "Button", true, false):
		labels[button.text.get_slice(" ", 0)] = button
	_check(labels.Multiplayer.disabled and labels.Soapbox.disabled, "menu: multiplayer and derby are locked")
	_check(current_scene.find_child("Continue", true, false) == null, "no Continue button without a save")
	labels.Singleplayer.pressed.emit()
	await _frames(3)
	var new_game: Control = current_scene.find_child("NewGame", true, false)
	_check(new_game.visible, "singleplayer asks for the deadline")
	new_game.find_child("Days", true, false).value = 3
	new_game.find_child("Start", true, false).pressed.emit()
	await _frames(10)
	var world := current_scene
	var shop: Workshop = world.shop
	_check(world.name == "World" and shop.parade_day == 3, "starts a 3-day fiesta")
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
	_tap(KEY_U)
	await _frames(5)
	_check(world.is_clear(world.player.global_position), "U unsticks the player")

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

	# Flashlight, brownout and the arrow home.
	_tap(KEY_T)
	await _frames(30)
	_check(world._torch.visible and shop.flashlight_charge < 100.0, "T turns on the flashlight and drains the battery")
	_tap(KEY_T)
	world.brownout = Vector2(20.0, 23.0)
	shop.hour = 20.5
	await _frames(40)
	_check(world.sky.brownout and world.town.lamps.all(func(l: OmniLight3D) -> bool: return not l.visible), "brownout: every street lamp is dark")
	_tap(KEY_H)
	await _frames(3)
	_check(world.hud.compass.visible and world.hud.compass_label.text.begins_with("Home"), "H shows an arrow home")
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
	_check(shop.day == 2 and shop.backpack.is_empty(), "caught by the tanod: next day, items confiscated")
	_check(world.player.global_position.distance_to(Town.TANOD_WAKE) < 6.0, "you wake up at the tanod outpost")
	_check(not world.get_children().any(func(n: Node) -> bool: return n is Person and n != world._tanod_station and n.find_child("Torch", true, false) != null and n.is_inside_tree() and not n.is_queued_for_deletion() and n.get_parent() == world), "the tanod leaves after the scene")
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
