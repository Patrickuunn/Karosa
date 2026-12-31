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
## Per wheel set (bicycle, tricycle, motorcycle, car): top speed in m/s,
## how much bumps hurt, and the chance a pothole punctures a tire.
const TOP_SPEED := [7.0, 9.0, 10.0, 11.0]
const BUMP_HARM := [1.0, 0.85, 0.7, 0.55]
const PUNCTURE_RISK := [0.3, 0.2, 0.12, 0.06]
## A tire only feels a pothole if it lands in the hole (share of its radius).
const POTHOLE_HIT := 0.75
## Rough road only hurts above this speed, in m/s.
const ROUGH_SAFE_SPEED := 4.5
## Water over the electrics, in metres.
const SOAK_DEPTH := 0.3
## Pickup numbers for the junk hills.
const HILL_INDEX := 9000
## Real seconds between autosaves.
const AUTOSAVE_EVERY := 60.0
## Chain sprocket sizes: the crank turns 0.73 times per wheel turn.
const GEAR := 0.08 / 0.11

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
var _dropped_root := Node3D.new()
var _shop_root := Node3D.new()
## Today's goods on the shop shelves, rebuilt every morning.
var _stock_root := Node3D.new()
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
var _last_unstuck := -100.0
## The last place you stood on solid ground inside the map.
var _last_safe := Town.PLAYER_START
var _safe_in := 0.0
var _edge_warned := -100.0
var _murmur_timer := 3.0
var _guide_on := false
var _torch := SpotLight3D.new()
var _cart_torch := SpotLight3D.new()
var _torch_on := false
## The karosa's own headlight (needs a Karosa Battery).
var _head_beam := SpotLight3D.new()
var headlight_on := false
var _braking := false
var _in_canal := false
## The flashlight in your left hand while it's on.
var _hand_light: Node3D
var _hand_light_was := false
## Tonight's brownout, as hours (start, end). Zero length means none.
var brownout := Vector2.ZERO
## -1 = random, 0 = never, 1 = always. Tests set this.
var force_tanod := -1
var _tanod_station: Person
## What the player is looking at: { kind, node, point, slot }.
var aim := {}
var weather := Weather.new()
## Daily pickups already taken today, so loading a save doesn't bring them back.
var _taken: Array[int] = []
var _autosave_in := AUTOSAVE_EVERY
var _horn_hint_shown := false
## Moving parts of the cart, found again after every rebuild.
var _steering_spin: Node3D
var _crank: Node3D
var _driver: Node3D
var _chain: Node3D
var _chain_path := PackedVector3Array()
var _chain_lengths: Array[float] = []
var _tire_mounts: Array[Node3D] = []
var _rear_angle := 0.0
var _chain_phase := 0.0
var _thump_in := 0.0
## How many of each item each shop has sold today: { kind: { id: count } }.
var _sold := {}
var scares := Scares.new()
var passengers := Passengers.new()
var deliveries := Deliveries.new()
var rescue := Rescue.new()
var repairs := Repairs.new()
var market := NightMarket.new()
var popups := Popups.new()
var traffic := Traffic.new()
## Multiplayer: other players' avatars by peer id.
var _avatars := {}
var _net_applying := false
var _clock_share := 0.0
## The first-day tour while it plays.
var tutorial: Tutorial
## Roof and tool wall over the parking spot, once you buy the bigger garage.
var _garage: Node3D
## The camera for waking up in bed on a new game.
var _wake_camera: Camera3D
var _wake_tween: Tween
## Small models of what's on the storage shelf.
var _shelf_root := Node3D.new()
var _popup_was_open := false
var _soaked := false
var _deep_warned := false
var _talk_in := 4.0
var _excused := {}
## Riding camera: 0 behind the cart, 1 first person from the seat.
var ride_view := 0
var _chase_pitch := 0.0
## Daily pickup numbers: street scrap and litter count up from 0, the junk
## pile from PILE_INDEX.
const PILE_INDEX := 5000


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	shop = RunState.ensure()
	Maps.use(shop.map_id)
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
	add_child(_dropped_root)
	add_child(_shop_root)
	add_child(_slot_markers)
	add_child(_stock_root)
	_build_shops()
	_build_particles()
	_build_torches()
	Person.blockers = [player]
	var station_rng := RandomNumberGenerator.new()
	_tanod_station = Person.create_tanod(station_rng)
	_tanod_station.mood = Person.Mood.SIT
	_tanod_station.place(Town.TANOD_OUTPOST + Vector3(-0.8, 0.0, 2.9), 0.0)
	add_child(_tanod_station)
	_people.append(_tanod_station)
	var clerk := Person.create(station_rng, Person.Mood.TALK)
	clerk.place(Town.PERMIT_DESK + Vector3(0.3, 0, 0.75), 0.0)
	add_child(clerk)
	_people.append(clerk)
	_marker("permit", Town.PERMIT_DESK + Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 0.9))
	_marker("registry", Town.REGISTRY + Vector3(0, 0.8, 0), Vector3(1.2, 1.6, 0.8))
	var pacing := Person.create(station_rng, Person.Mood.TALK)
	pacing.place(Town.DEPOT_KEEPER, PI / 2.0)
	add_child(pacing)
	_people.append(pacing)
	_marker("depot", Town.DEPOT_KEEPER + Vector3(0, 1.0, 0), Vector3(1.0, 2.0, 1.0))
	_marker("board", Town.REQUESTS_BOARD + Vector3(0, 1.6, 0), Vector3(2.6, 1.6, 0.5))
	_marker("stall", Town.REPAIR_STALL + Vector3(0, 0.9, 0), Vector3(1.9, 1.2, 0.8))
	_marker("market", Town.MARKET_TABLE + Vector3(0, 0.7, 0), Vector3(3.3, 1.0, 1.0))
	_marker("savings", Town.SAVINGS_BOARD + Vector3(0, 1.5, 0), Vector3(1.6, 1.3, 0.4))
	_marker("storage", Town.STORAGE + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 2.2))
	add_child(_shelf_root)
	hud = Hud.new()
	add_child(hud)
	add_child(popups)
	hud.popups = popups
	popups.signed.connect(_on_permit_signed)
	popups.wear_chosen.connect(func(id: String) -> void:
		if shop.wear(id):
			refresh_cart()
			Sfx.play("pickup", -6.0)
			hud.say("You put on the %s." % Wardrobe.ITEMS[id].name, 2.5)
			Net.send_outfit(shop.outfit))
	popups.registered.connect(func(karosa: String, team: String) -> void:
		if shop.register_names(karosa, team):
			Sfx.play("fanfare", -6.0)
			refresh_cart()
			hud.say("Registered! Your karosa is \"%s\" of team %s. The names are permanent." % [shop.karosa_name, shop.team_name], 6.0)
			save_game())
	popups.sell_confirmed.connect(_on_sell_confirmed)
	popups.sack_requested.connect(_lend_sack)
	popups.request_done.connect(_on_request_done)
	popups.goal_bought.connect(_on_goal_bought)
	popups.goal_chosen.connect(func(id: String) -> void:
		shop.goal = id
		hud.say("Now saving for the %s (PHP %d)." % [Workshop.GOALS[id].name, shop.goal_price(id)], 3.5))
	passengers.world = self
	add_child(passengers)
	for system: Node3D in [deliveries, rescue, repairs, market]:
		system.set("world", self)
		add_child(system)
	traffic.world = self
	add_child(traffic)
	Critter.carts = [cart]
	if Net.on():
		Net.instance.world = self
		Net.instance.roster_changed.connect(_refresh_avatars)
		hud.players_pressed.connect(func() -> void: popups.show_players(Net.instance))
		popups.give_chosen.connect(func(id: int, amount: int) -> void:
			if Net.instance.give_money(id, amount):
				Sfx.play("cash")
				hud.say("You gave PHP %d to %s." % [amount, Net.instance.players[id].name], 3.0)
			else:
				hud.flash_warning("You can't give that much (you have PHP %d)." % shop.money))
	Critter.carts.append_array(traffic.bodies())
	popups.rescue_answered.connect(rescue.answer)
	popups.storage_store.connect(func(i: int) -> void:
		if shop.store(i):
			Sfx.play("thud", -10.0, 1.3)
		_after_storage())
	popups.storage_take.connect(func(i: int) -> void:
		if shop.take(i):
			Sfx.play("pickup", -6.0)
		_after_storage())
	popups.storage_upgrade.connect(func() -> void:
		var cost := shop.storage_upgrade_cost()
		if shop.upgrade_storage():
			Sfx.play("cash")
			hud.say("A bigger shelf for PHP %d: %d slots now." % [cost, shop.storage_slots()], 4.0)
		_after_storage())
	hud.resumed.connect(_set_paused.bind(false))
	hud.quit_to_menu.connect(func() -> void:
		save_game()
		if Net.on():
			Net.instance.leave()
		get_tree().paused = false
		_stop_loops()
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn"))
	hud.quit_game.connect(func() -> void:
		save_game()
		get_tree().quit())
	hud.save_pressed.connect(func() -> void:
		if save_game():
			hud.say("Game saved. It also saves by itself every minute and every morning.", 3.0)
			Sfx.play("cash", -10.0, 1.4))
	hud.unstuck_pressed.connect(func() -> void:
		_set_paused(false)
		unstuck())
	hud.restart_confirmed.connect(restart)
	hud.escape_pressed.connect(_on_escape)
	var places := [[Town.HOUSE, "Home", Color(1, 0.85, 0.3), Vector2(8, 14)], [Vector3(-35, 0, -36), "Plaza", Color(0.6, 0.85, 1), Vector2(8, 5)],
		[Vector3(58, 0, -12), "Vulcanizing", Color(0.9, 0.7, 0.5), Vector2(4, 16)], [Vector3(-12, 0, -53), "Karinderya", Color(1, 0.6, 0.6), Vector2(8, 5)],
		[Vector3(-12, 0, -15), "Tindahan", Color(1, 0.6, 0.6), Vector2(8, 5)], [Town.TANOD_WAKE, "Tanod", Color(0.5, 0.7, 1.0), Vector2(8, 5)],
		[Town.PERMIT_DESK, "Brgy. Hall", Color(0.95, 0.95, 1.0), Vector2(-20, -10)],
		[Town.DEPOT_KEEPER, "Deliveries", Color(1.0, 0.75, 0.3), Vector2(8, 5)], [Town.MARKET_TABLE, "Night Market", Color(0.85, 0.6, 1.0), Vector2(-30, -10)]]
	var labels := {"junk": ["Junk Shop", Vector2(-30, -9)], "supply": ["Fiesta Supply", Vector2(6, 15)], "flowers": ["Flower Shop", Vector2(-60, -9)],
		"wheels": ["Tire Shop", Vector2(8, 14)], "clothes": ["Ukay-Ukay", Vector2(8, -6)]}
	for entry: Dictionary in town.shops:
		places.append([entry.keeper, labels[entry.kind][0], Color(0.5, 1.0, 0.5), labels[entry.kind][1]])
	hud.minimap.places = places
	hud.map.places = places
	sky.focus = player
	weather.sky = sky
	weather.focus = player
	add_child(weather)
	scares.world = self
	add_child(scares)
	for node in _people:
		if node is Person:
			node.blocked.connect(_on_person_blocked)
	hud.update_hotbar(shop)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_plan_brownout()
	weather.set_plan(Weather.plan(shop.day, shop.seasons, shop.parade_day))
	var resumed := _restore(RunState.world_state)
	Sfx.music("night" if DayNight.daylight(shop.hour) < 0.5 else "day")
	RunState.world_state = {}
	_restock()
	repairs.new_day(shop.day, shop.seasons)
	_build_garage()
	_refresh_shelf()
	# Scrap is placed once the physics world is ready, so it can sit on the ground.
	_spawn_when_ready.call_deferred()
	if shop.is_parade_day():
		_parade_day()
	else:
		hud.fade.modulate.a = 1.0
		hud.fade_through(func() -> void: pass, "Day %d\n%s\n%s" % [shop.day, Maps.info().name, _countdown_text()], 1.8)
		if resumed:
			hud.say("Welcome back! Your game was loaded where you left off.", 5.0)
			if shop.tutorial_pending:
				# You left during the tour: it picks up again.
				_busy = true
				_start_tutorial()
		elif shop.fresh_start and shop.story_pending:
			play_story()
		elif shop.fresh_start:
			_wake_in_bed()
		else:
			hud.say("Build a karosa for the fiesta! Find scrap, or sell bote, bakal and plastik at the junk shop for pesos.", 7.0)
		if _morning_news() != "":
			get_tree().create_timer(7.5).timeout.connect(func() -> void: hud.say(_morning_news(), 8.0))


func _notification(what: int) -> void:
	# Closing the window saves first.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and shop != null and not shop.is_parade_day():
		save_game()


# --- Saving ---

## Saves the game: the workshop plus where everything is. Returns true on success.
func save_game() -> bool:
	if shop.is_parade_day():
		return RunState.save()
	var dropped: Array = []
	for body in _dropped_root.get_children():
		if body.is_queued_for_deletion() or body.get_meta("kind", "") != "scrap":
			continue
		var data: ScrapDef = body.get_meta("scrap")
		var item: Dictionary = body.get_meta("item", {})
		dropped.append({"id": String(data.id), "state": int(item.get("state", 0)), "tint": item.get("tint", Color.WHITE).to_html(),
			"x": body.position.x, "z": body.position.z, "yaw": body.rotation.y})
	var p := player.global_position
	var c := cart.global_position
	return RunState.save({
		"player": [p.x, p.y, p.z, player.rotation.y], "cart": [c.x, c.y, c.z, cart.rotation.y],
		"dropped": dropped, "taken": _taken.filter(func(i: int) -> bool: return not shop.pile_sack.any(func(item: Dictionary) -> bool: return item.daily == i)),
		"weather": weather.to_dict(), "brownout": [brownout.x, brownout.y], "sold": _sold, "soaked": _soaked,
	})


## Puts the player, cart, dropped items and weather back where they were.
func _restore(state: Dictionary) -> bool:
	if state.is_empty():
		return false
	var p: Array = state.get("player", [])
	if p.size() == 4:
		_stand_at(Vector3(p[0], p[1], p[2]), p[3])
	var c: Array = state.get("cart", [])
	if c.size() == 4:
		cart.global_position = Vector3(c[0], c[1], c[2])
		cart.rotation.y = c[3]
	for entry: Dictionary in state.get("dropped", []):
		var data := Catalog.find(StringName(entry.get("id", "")))
		if data:
			var item := {"scrap": data, "state": int(entry.get("state", 0)), "tint": Color.html(entry.get("tint", "ffffffff"))}
			_add_pickup(data, Vector3(entry.get("x", 0.0), 0, entry.get("z", 0.0)), entry.get("yaw", 0.0), item, _dropped_root)
	for index in state.get("taken", []):
		_taken.append(int(index))
	var w: Dictionary = state.get("weather", {})
	if not w.is_empty():
		weather.set_plan(w)
		weather.rain = float(w.get("rain", 0.0))
		weather.flood = float(w.get("flood", 0.0))
		weather.mud = float(w.get("mud", 0.0))
	_soaked = bool(state.get("soaked", false))
	_sold = state.get("sold", {})
	var b: Array = state.get("brownout", [])
	if b.size() == 2:
		brownout = Vector2(b[0], b[1])
	return true


func _stop_loops() -> void:
	weather.stop_sounds()
	Sfx.stop_music()
	Sfx.loop("crickets", false)


func _spawn_when_ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	spawn_scraps()
	_lay_out_wreck()
	# An old save may have left the cart or you outside the map or inside
	# a wall: put them somewhere sensible.
	if not in_bounds(cart.global_position, 2.0) or not cart_fits(cart.global_position, cart.rotation.y, -0.3):
		if not driving:
			park_cart_at_home()
	if not driving and not is_clear(player.global_position) and player.global_position.distance_to(Town.WAKE_SPOT) > 1.0:
		_stand_at(find_clear_spot(player.global_position, 12.0), player.rotation.y)


func _build_torches() -> void:
	for torch: SpotLight3D in [_torch, _cart_torch, _head_beam]:
		torch.spot_range = 22.0
		torch.spot_angle = 26.0
		torch.light_energy = 3.0
		torch.light_color = Color(1.0, 0.95, 0.85)
		torch.shadow_enabled = false
		torch.visible = false
	# On foot the beam comes from the flashlight in your left hand.
	_hand_light = MeshKit.flashlight()
	_hand_light.name = "HandLight"
	_hand_light.position = Vector3(-0.24, -0.27, -0.46)
	_hand_light.rotation = Vector3(0.06, -0.06, 0)
	_hand_light.visible = false
	var grip := MeshKit.hand()
	grip.position = Vector3(0, -0.035, 0.05)
	grip.scale = Vector3(1.0, 1.0, 0.7)
	_hand_light.add_child(grip)
	view.add_child(_hand_light)
	_hand_light.get_node("Beam").add_child(_torch)
	# Riding, it's clipped to the steering column (see `_update_torch`).
	cart.add_child(_cart_torch)
	_cart_torch.position = Vector3(0, 1.1, -2.2)
	_cart_torch.rotation.x = -0.15
	_head_beam.spot_range = 30.0
	_head_beam.spot_angle = 32.0
	_head_beam.light_energy = 4.0
	cart.add_child(_head_beam)


## Height of the ground (road, sidewalk, yard pad) under a point.
func ground_y(p: Vector3) -> float:
	return Town.surface_height(Vector2(p.x, p.z))


func _countdown_text() -> String:
	var left := shop.days_left()
	return "The fiesta parade is today!" if left <= 0 else "The parade is in %d day%s" % [left, "" if left == 1 else "s"]


func _build_player() -> void:
	player.name = "Player"
	player.collision_layer = LAYER_WORLD
	player.collision_mask = LAYER_WORLD | Person.LAYER_PEOPLE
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
	var shape := CollisionShape3D.new()
	shape.name = "Solid"
	var box := BoxShape3D.new()
	# The box starts 25 cm up so the wheels can roll over curbs.
	box.size = Vector3(2.3, 0.9, 4.3)
	shape.shape = box
	shape.position.y = 0.7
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


## Shopkeepers, and the vulcanizador who fixes your tires.
func _build_shops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for entry: Dictionary in town.shops:
		var keeper := Person.create(rng, Person.Mood.TALK)
		keeper.place(entry.keeper, entry.keeper_yaw)
		_shop_root.add_child(keeper)
		_people.append(keeper)
		_marker("keeper", entry.keeper + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9), {"shop": entry.kind, "name": entry.name}, _shop_root)
	_marker("vulcanize", Town.VULCANIZER + Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 1.0), {}, _shop_root)


## Puts today's goods on the shelves, each with a price card. The junk shop
## and the flower shop change their stock every morning.
func _restock() -> void:
	for child in _stock_root.get_children():
		child.queue_free()
	var day_seed := shop.day + shop.seasons * 10
	for entry: Dictionary in town.shops:
		var goods := Catalog.stock(entry.kind, day_seed)
		var spots: Array = entry.spots
		entry.items = []
		for i in goods.size():
			var spot: Dictionary = spots[roundi(i * (spots.size() - 1) / maxf(goods.size() - 1, 1.0))]
			var scrap: ScrapDef = goods[i]
			var left := stock_left(entry.kind, scrap)
			if left <= 0:
				# Sold out until tomorrow.
				var empty := MeshKit.box(_stock_root, Vector3(0.66, 0.2, 0.02), Mats.obj("plain", Color(0.25, 0.25, 0.28)), spot.pos + Vector3(0, 1.0, 0))
				empty.rotation.y = spot.yaw + PI
				for face: float in [-1.0, 1.0]:
					MeshKit.text(empty, "SOLD OUT", Vector3(0, 0, face * 0.015), 0.0018, Color(1, 0.85, 0.3), Vector3(0, 0.0 if face > 0 else PI, 0))
				continue
			entry.items.append({"scrap": scrap, "pos": spot.pos, "yaw": spot.yaw, "left": left})
			var model := MeshKit.scrap(scrap, SlotGrid.State.PAINTED_LIT if entry.kind != "junk" else SlotGrid.State.TRIMMED)
			model.position = spot.pos
			model.rotation.y = spot.yaw
			model.scale = Vector3.ONE * 0.75
			_stock_root.add_child(model)
			_marker("buy", spot.pos + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7), {"scrap": scrap, "shop": entry.kind}, _stock_root)
			var card := MeshKit.box(_stock_root, Vector3(0.66, 0.2, 0.02), Mats.obj("plain", Color(1, 0.97, 0.85)), spot.pos + Vector3(0, 1.0, 0))
			card.rotation.y = spot.yaw + PI
			for face: float in [-1.0, 1.0]:
				var label := MeshKit.text(card, "PHP %d  (%d left)" % [scrap.price, left], Vector3(0, 0, face * 0.015), 0.0016, Color(0.75, 0.1, 0.1), Vector3(0, 0.0 if face > 0 else PI, 0))
				label.outline_size = 4
		# The tire shop's gear and brake racks always have one of each.
		var rack_spots: Array = entry.get("gear_spots", []) + entry.get("brake_spots", [])
		var rack: Array[ScrapDef] = Catalog.GEAR_RACK.slice(0, entry.get("gear_spots", []).size())
		rack.append_array(Catalog.BRAKE_RACK.slice(0, entry.get("brake_spots", []).size()))
		for k in mini(rack_spots.size(), rack.size()):
			var gear_item: ScrapDef = rack[k]
			var spot: Dictionary = rack_spots[k]
			var model := MeshKit.scrap(gear_item, SlotGrid.State.PAINTED_LIT)
			model.position = spot.pos
			model.rotation.y = spot.yaw
			_stock_root.add_child(model)
			var fitted := shop.gear >= Catalog.gear_level_of(gear_item) if "gear" in gear_item.tags else shop.brake == Workshop.brake_level_of(gear_item.id)
			var have := fitted or stock_left(entry.kind, gear_item) <= 0
			if not have:
				_marker("buy", spot.pos + Vector3(0, 0.3, 0), Vector3(0.45, 0.6, 0.45), {"scrap": gear_item, "shop": entry.kind}, _stock_root)
			var tag := MeshKit.box(_stock_root, Vector3(0.44, 0.16, 0.02), Mats.obj("plain", Color(1, 0.97, 0.85)), spot.pos + Vector3(0, 0.62, 0))
			tag.rotation.y = spot.yaw + PI
			var words := "FITTED" if fitted else "SOLD OUT" if stock_left(entry.kind, gear_item) <= 0 else "PHP %d" % gear_item.price
			for face: float in [-1.0, 1.0]:
				var tag_label := MeshKit.text(tag, words, Vector3(0, 0, face * 0.015), 0.0016, Color(0.75, 0.1, 0.1), Vector3(0, 0.0 if face > 0 else PI, 0))
				tag_label.outline_size = 4


## How many of an item a shop still has today.
func stock_left(kind: String, scrap: ScrapDef) -> int:
	var sold: int = _sold.get(kind, {}).get(String(scrap.id), 0)
	return Catalog.stock_count(kind, scrap, shop.day + shop.seasons * 10) - sold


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
	_cart_model = MeshKit.cart(shop.grid, shop.wheels_on, shop.wheel_level, shop.covered, shop.cart_look())
	cart.add_child(_cart_model)
	# The shell and an extended chassis make the cart bigger, so its boxes grow too.
	var s := MeshKit.chassis_scale(shop.size_code())
	var solid: BoxShape3D = cart.get_node("Solid").shape
	solid.size = Vector3(2.85 * s.x, 0.9, 5.0 * s.y) if shop.covered else Vector3(2.3 * s.x, 0.9, 4.3 * s.y)
	cart.set_meta("half", Vector2(solid.size.x / 2.0, solid.size.z / 2.0))
	var aim_box: BoxShape3D = cart.get_node("AimBox").get_child(0).shape
	aim_box.size = Vector3(3.0 * s.x, 3.0, 5.3 * s.y) if shop.covered else Vector3(2.6 * s.x, 3.0, 4.7 * s.y)
	_deck = _cart_model.get_node("Deck")
	var body := _deck.get_node("Body")
	_steering_spin = body.get_node("SteeringWheel/Spin")
	_crank = body.get_node("Crank")
	_driver = body.get_node("Driver")
	_driver.visible = driving
	_chain = body.get_node_or_null("Chain")
	_chain_path = _cart_model.get_meta("chain_path", PackedVector3Array())
	_chain_lengths.clear()
	var total := 0.0
	for i in _chain_path.size():
		_chain_lengths.append(total)
		total += _chain_path[i].distance_to(_chain_path[(i + 1) % _chain_path.size()])
	_chain_lengths.append(total)
	_tire_mounts.clear()
	for i in 4:
		var mount := _cart_model.find_child("Tire%d" % i, true, false) as Node3D
		if mount:
			_tire_mounts.append(mount)
	if deliveries and deliveries.world:
		deliveries._fill_basket()
	if Net.on() and not _net_applying:
		Net.instance.send_cart(shop)


func cart_part(slot_id: StringName) -> Node3D:
	return _cart_model.find_child(String(slot_id), true, false) as Node3D


func spawn_scraps() -> void:
	for child in _scrap_root.get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([shop.day, shop.seasons, shop.parade_day, 77])
	# The shuffle uses the seeded rng, so a reloaded day lays out the same.
	var spots := Array(town.scrap_spots)
	_shuffle(spots, rng)
	var index := 0
	for i in mini(shop.scraps_per_day(), spots.size()):
		var scrap := Catalog.random_scrap(rng, shop.luck())
		var yaw := rng.randf() * TAU
		if not index in _taken:
			_add_pickup(scrap, spots[i], yaw).set_meta("daily", index)
		index += 1
	var litter := Array(town.recycle_spots)
	_shuffle(litter, rng)
	for i in mini(shop.recyclables_per_day(), litter.size()):
		var scrap := Catalog.random_recyclable(rng)
		var kg := snappedf(rng.randf_range(scrap.weight_range.x, scrap.weight_range.y), 0.01)
		var quality := 1.0
		match String(scrap.id):
			"karton": quality = rng.randf_range(0.4, 1.0)
			"bakal": quality = rng.randf_range(0.6, 1.0)
			_: quality = rng.randf_range(0.85, 1.0)
		var at: Vector3 = litter[i] + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		var yaw := rng.randf() * TAU
		if not index in _taken:
			var body := _add_pickup(scrap, at, yaw)
			body.set_meta("kg", kg)
			body.set_meta("condition", quality)
			body.set_meta("daily", index)
		index += 1
	# The junk hills behind the yard: free for whoever climbs and searches.
	var hill_rng := RandomNumberGenerator.new()
	hill_rng.seed = hash([shop.day, shop.seasons, 91])
	for i in 48:
		var hill: Array = Town.JUNK_HILLS[hill_rng.randi() % Town.JUNK_HILLS.size()]
		var angle := hill_rng.randf() * TAU
		var spot: Vector3 = hill[0] + Vector3(cos(angle), 0, sin(angle)) * sqrt(hill_rng.randf()) * float(hill[1]) * 0.95
		var litter_piece := i >= 18
		var scrap := Catalog.random_recyclable(hill_rng) if litter_piece else Catalog.random_scrap(hill_rng, 1.6)
		var kg := snappedf(hill_rng.randf_range(scrap.weight_range.x, scrap.weight_range.y), 0.01)
		var yaw := hill_rng.randf() * TAU
		if HILL_INDEX + i in _taken:
			continue
		var body := _add_pickup(scrap, spot, yaw)
		body.set_meta("daily", HILL_INDEX + i)
		if litter_piece:
			body.set_meta("kg", kg)
			body.set_meta("condition", 0.8)
	# Mang Berto's scrap pile: pay by the kilo.
	var pile_rng := RandomNumberGenerator.new()
	pile_rng.seed = hash([shop.day, shop.seasons, 55])
	for i in town.pile_spots.size():
		var scrap := Catalog.random_scrap(pile_rng, 1.3)
		var kg := snappedf(scrap.mass * pile_rng.randf_range(0.9, 1.15), 0.1)
		var yaw := pile_rng.randf() * TAU
		if not PILE_INDEX + i in _taken:
			_spawn_pile_item(i, scrap, kg, yaw)
	if shop.wheel_level == 0 and not shop.backpack.any(func(item: Dictionary) -> bool: return item.scrap == Catalog.WHEEL_UPGRADE) and not -1 in _taken:
		_add_pickup(Catalog.WHEEL_UPGRADE, Town.UPGRADE_SPOT, 0.3).set_meta("daily", -1)
	_refresh_map_scraps()


func _spawn_pile_item(i: int, scrap: ScrapDef, kg: float, yaw: float) -> void:
	var body := _add_pickup(scrap, town.pile_spots[i], yaw)
	body.set_meta("daily", PILE_INDEX + i)
	body.set_meta("pile", true)
	body.set_meta("kg", maxf(kg, 0.5))
	for child in body.get_children():
		if child is CPUParticles3D:
			child.queue_free()


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = list[i]
		list[i] = list[j]
		list[j] = swap


## Items the player drops (or that fall off the cart) go in `parent` so
## they survive the night; daily scrap goes in _scrap_root.
func _add_pickup(data: ScrapDef, pos: Vector3, yaw: float, item := {}, parent: Node3D = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_INTERACT
	body.collision_mask = 0
	body.position = Vector3(pos.x, (ground_y(pos) if is_inside_tree() else 0.0) + Town.junk_hill_height(Vector2(pos.x, pos.z)), pos.z)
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
	var holder := parent if parent else _scrap_root
	if Catalog.is_recyclable(data):
		box.size = Vector3(0.6, 0.5, 0.6)
		shape.position.y = 0.25
		holder.add_child(body)
		return body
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
	holder.add_child(body)
	return body


func _refresh_map_scraps() -> void:
	if hud == null:
		return
	var points: PackedVector3Array = []
	for child in _scrap_root.get_children() + _dropped_root.get_children():
		if not child.is_queued_for_deletion() and child.get_meta("kind") == "scrap" and not Catalog.is_recyclable(child.get_meta("scrap")):
			points.append(child.position)
	hud.map.scraps = points
	hud.minimap.scraps = points


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look_scale := 0.0025 * Settings.mouse_scale
		_look(-event.relative.x * look_scale, -event.relative.y * look_scale)
	if event is InputEventMouseButton and event.pressed:
		if hud.menu_open():
			pass
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle(1)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if _busy or get_tree().paused or popups.is_open():
		return
	if Keys.is_event(event, "use"):
		match aim.get("kind", ""):
			"scrap": pick_up(aim.node)
			"bed":
				if Net.on():
					Net.instance.set_bed(true)
					hud.say("In bed. The day ends when everyone is in bed (%d/%d)." % [Net.instance.in_bed_count(), Net.instance.players.size()], 5.0)
				else:
					go_to_sleep()
			"keeper": talk_to(aim.node.get_meta("shop"))
			"buy": buy(aim.node.get_meta("scrap"), aim.node.get_meta("shop", ""))
			"vulcanize": vulcanize()
			"permit": use_permit()
			"registry":
				if shop.karosa_name == "":
					popups.show_registry()
			"depot": deliveries.use()
			"cargo": deliveries.pick_up(aim.node)
			"board": popups.show_board(Requests.today(shop.day, shop.seasons), shop)
			"savings": popups.show_goals(shop)
			"storage": popups.show_storage(shop)
			"market": market.sell()
	elif Keys.is_event(event, "ride"):
		toggle_drive()
	elif Keys.is_event(event, "drop"):
		drop_item()
	elif Keys.is_event(event, "hands"):
		_select(-1)
	elif Keys.is_event(event, "map"):
		hud.map.visible = not hud.map.visible
	elif Keys.is_event(event, "binds"):
		hud.binds.visible = not hud.binds.visible
	elif Keys.is_event(event, "skip"):
		try_skip()
	elif Keys.is_event(event, "unstuck"):
		unstuck()
	elif Keys.is_event(event, "flashlight"):
		toggle_flashlight()
	elif Keys.is_event(event, "panels"):
		hud.set_compact(not hud.is_compact())
		Settings.save()
		Sfx.play("click", -8.0)
	elif Keys.is_event(event, "guide"):
		_guide_on = not _guide_on
		hud.say("Arrow home %s." % ("on" if _guide_on else "off"), 2.0)
	elif Keys.is_event(event, "jump") and driving:
		honk()
	elif Keys.is_event(event, "camera") and driving:
		ride_view = 1 - ride_view
		_chase_offset = 0.0
		_chase_pitch = 0.0
		hud.say("First person: you're in the driver's seat." if ride_view == 1 else "Camera behind the cart. Hold right-click and move the mouse to look all around.", 2.5)
	elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		# Pressing the number of the item you hold puts it away.
		var index: int = event.physical_keycode - KEY_1
		_select(-1 if index == shop.selected else index)


func toggle_flashlight() -> void:
	# Riding a karosa with a headlight: T works the headlight instead.
	if driving and shop.headlight:
		if not headlight_on and not shop.headlight_ready():
			hud.flash_warning("The headlight needs a Karosa Battery." if not shop.cart_battery else "The karosa battery is flat. It charges at home overnight, or in the sun with a solar panel.")
			Sfx.play("error")
			return
		headlight_on = not headlight_on
		Sfx.play("click", -4.0, 0.7)
		return
	if not _torch_on and shop.flashlight_charge <= 0.0 and shop.batteries <= 0:
		hud.flash_warning("Your flashlight battery is dead. Buy batteries at Fiesta Supply.")
		Sfx.play("error")
		return
	_torch_on = not _torch_on
	Sfx.play("click", -4.0, 0.8)


## Esc: back out of a sub-menu, or toggle the pause menu. Ignored during
## fades and cutscenes so the game can't freeze mid-transition.
func _on_escape() -> void:
	if popups.is_open():
		popups.close()
	elif hud.controls.visible or hud.settings.visible or hud.confirm.visible:
		hud.controls.visible = false
		hud.settings.visible = false
		hud.confirm.visible = false
		hud.pause.visible = true
		hud.refresh_binds()
	elif get_tree().paused:
		_set_paused(false)
	elif not _busy:
		_set_paused(true)


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	hud.show_pause(on)
	Sfx.hold_music("pause", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


## Index -1 is bare hands: the item stays in the backpack.
func _select(index: int) -> void:
	if index >= shop.backpack.size() or index == shop.selected:
		return
	shop.select(index)
	Sfx.play("click", -8.0)
	hud.update_hotbar(shop)
	if index == -1:
		hud.say("Bare hands. Your things are still in the backpack (1-%d to take one out)." % Workshop.BACKPACK_SIZE, 2.5)


## Mouse wheel: through the backpack items, with bare hands at the end.
func _cycle(step: int) -> void:
	var count := shop.backpack.size() + 1
	var current := shop.selected if shop.selected >= 0 else shop.backpack.size()
	var next := posmod(current + step, count)
	_select(-1 if next == shop.backpack.size() else next)


## Space while riding. Only works once you've fitted a horn.
## Electric horns need a karosa battery; the torotot doesn't.
func honk() -> void:
	var problem := shop.horn_problem()
	if problem != "":
		if shop.horn != &"":
			Sfx.play("click", -6.0, 0.5)
		if not _horn_hint_shown or shop.horn != &"":
			_horn_hint_shown = true
			hud.say(problem, 4.0)
		return
	match shop.horn:
		&"electric_horn":
			Sfx.play("horn", -4.0)
		&"jeep_horn":
			Sfx.play("horn_old", -2.0)
		&"torotot":
			Sfx.play("torotot", -3.0, randf_range(0.95, 1.08))


func _look(yaw: float, pitch: float) -> void:
	if driving:
		# Right mouse button: free look all the way around.
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or ride_view == 1:
			_chase_offset = wrapf(_chase_offset + yaw, -PI, PI) if ride_view == 0 else clampf(_chase_offset + yaw, -2.0, 2.0)
			_chase_pitch = clampf(_chase_pitch + pitch, -0.6, 0.9)
		else:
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
		var p := cart.to_global(MeshKit.aim_point(slot, shop.wheels_on, shop.size_code())) - from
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
			if Catalog.is_recyclable(data):
				var kg: float = aim.node.get_meta("kg", data.weight_range.x)
				var cond: float = aim.node.get_meta("condition", 1.0)
				if _wet() and data.id == &"karton":
					cond *= 0.6
				var value := Workshop.recyclable_value(data, kg, cond)
				if shop.sack_weight() + kg > Workshop.SACK_CAPACITY:
					return {"text": "Your sako is full (%.1f/%.0f kg)! Sell it at the junk shop." % [shop.sack_weight(), Workshop.SACK_CAPACITY], "warn": true}
				var state := "" if cond > 0.95 else "  (%s, %d%%)" % ["wet" if _wet() and data.id == &"karton" else "worn" if cond > 0.7 else "damaged", roundi(cond * 100.0)]
				return {"text": "%s Put %s in your sako: %.2f kg, about PHP %.1f%s" % [use, data.display_name, kg, value, state]}
			if aim.node.has_meta("pile"):
				var kg: float = aim.node.get_meta("kg")
				var problem := shop.pile_problem(kg)
				if problem != "":
					return {"text": "%s, %.1f kg (PHP %d at P%d a kilo)\n%s" % [data.display_name, kg, ceili(kg * Catalog.PILE_PRICE_PER_KG), Catalog.PILE_PRICE_PER_KG, problem], "warn": true}
				return {"text": "%s Put %s in Mang Berto's sack: %.1f kg, PHP %d\nSack %.1f/%.0f kg. Pay at his booth before you leave the yard." % [use, data.display_name, kg,
					ceili(kg * Catalog.PILE_PRICE_PER_KG), shop.pile_weight(), Catalog.PILE_SACK_KG]}
			if shop.is_full():
				return {"text": "Backpack full! (%d/%d)  Drill parts onto your cart, sell junk, or drop one with %s" % [shop.backpack.size(), Workshop.BACKPACK_SIZE, Keys.hint("drop")], "warn": true}
			var worth := "  (sells for PHP %d)" % data.sell_value if Catalog.is_recyclable(data) else ""
			return {"text": "%s Pick up %s%s\n%s" % [use, data.display_name, worth, data.blurb]}
		"buy":
			var data: ScrapDef = aim.node.get_meta("scrap")
			var problem := shop.buy_problem(data)
			var left := stock_left(aim.node.get_meta("shop", ""), data)
			return {"text": "%s Buy %s for PHP %d  (%d left today)\n%s%s" % [use, data.display_name, data.price, left, data.blurb, "\n" + problem if problem != "" else ""], "warn": problem != ""}
		"vulcanize":
			return _vulcanize_context()
		"permit":
			return _permit_context()
		"registry":
			if shop.karosa_name != "":
				return {"text": "Karosa registry: \"%s\", team %s. Names are permanent." % [shop.karosa_name, shop.team_name]}
			return {"text": "%s Name your karosa and your team (free, but permanent)" % use}
		"depot":
			return deliveries.context()
		"cargo":
			return deliveries.cargo_context()
		"board":
			var open := Requests.today(shop.day, shop.seasons).size() - shop.requests_done.size()
			return {"text": "%s Read the requests board (%d open today)" % [use, open]}
		"stall":
			return repairs.context()
		"market":
			return market.context()
		"storage":
			return {"text": "%s Storage shelf: %d / %d slots used. Put spare parts away or take them out." % [use, shop.storage.size(), shop.storage_slots()]}
		"savings":
			var goal := shop.current_goal()
			if goal == "":
				return {"text": "Savings board: you bought the garage and the float chassis. Ang galing!"}
			return {"text": "%s Savings board: %s, PHP %d / %d" % [use, Workshop.GOALS[goal].name, mini(shop.money, shop.goal_price(goal)), shop.goal_price(goal)]}
		"keeper":
			if aim.node.get_meta("shop") == "supply" and shop.electric_repair_cost() > 0:
				return {"text": "%s Repair your water-damaged electrics for PHP %d" % [use, shop.electric_repair_cost()], "warn": shop.money < shop.electric_repair_cost()}
			if aim.node.get_meta("shop") == "junk":
				var value := shop.recyclables_value()
				if shop.pile_sack.is_empty() and _has_sellables():
					return {"text": "%s Sell to Mang Berto: your sako (PHP %d) or things from your backpack. You'll confirm first." % [use, value]}
				if not shop.pile_sack.is_empty():
					var cost := shop.pile_cost()
					return {"text": "%s Pay for the scrap in the sack: %.1f kg x P%d = PHP %d%s" % [use, shop.pile_weight(), Catalog.PILE_PRICE_PER_KG, cost,
						"\nNot enough money (you have PHP %d)." % shop.money if shop.money < cost else ""], "warn": shop.money < cost}
				if not shop.has_pile_sack:
					return {"text": "%s Ask Mang Berto for a sack for the scrap pile at the back (P%d a kilo)" % [use, Catalog.PILE_PRICE_PER_KG]}
				return {"text": "Mang Berto buys by the kilo: plastic P30, aluminum P120, tin P25,\nbakal P14, karton P8, glass P6. The rack has better parts for sale."}
			return {"text": "%s Talk to the shopkeeper" % use}
		"bench":
			if not item.is_empty() and item.state == SlotGrid.State.RAW and not shop.is_upgrade(item) and not shop.is_recyclable(item):
				return {"text": "[Hold %s] Saw %s to shape (+25%% hype)" % [Keys.key_name("use"), item.scrap.display_name], "key": Keys.key("use"), "time": SAW_TIME * tool_speed(), "action": _finish_saw, "anim": "saw"}
			if shop.repair_needed():
				if shop.money <= 0:
					return {"text": "Your cart needs repairs (condition %d%%), but nails and wood cost money." % roundi(shop.condition), "warn": true}
				return {"text": "[Hold %s] Repair your cart (condition %d%%) for PHP %d" % [Keys.key_name("use"), roundi(shop.condition), mini(shop.repair_cost(), shop.money)], "key": Keys.key("use"), "time": REPAIR_TIME * tool_speed(), "action": _finish_repair, "anim": "drill"}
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
			return {"text": "[Hold %s] Paint %s %s (+50%% hype, lights it up)" % [Keys.key_name("use"), item.scrap.display_name, paint_name], "key": Keys.key("use"), "time": PAINT_TIME * tool_speed(),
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
		var problem := shop.upgrade_problem(item)
		if problem != "":
			return {"text": problem, "warn": true}
		return {"text": "[Hold %s] Fit the %s" % [Keys.key_name("use"), item.scrap.display_name], "key": Keys.key("use"), "time": WHEEL_TIME * 1.5 * tool_speed(), "action": _finish_upgrade, "anim": "drill"}
	if not item.is_empty():
		var slot: SlotDef = aim.slot
		var problem := shop.placement_problem(slot)
		if problem == "":
			result = {"key": Keys.key("use"), "time": DRILL_TIME * tool_speed(), "action": _finish_attach.bind(slot.id), "anim": "drill"}
			lines.append("[Hold %s] Drill %s onto %s" % [Keys.key_name("use"), item.scrap.display_name, _slot_name(slot)])
		else:
			lines.append("%s: %s" % [_slot_name(slot), problem])
			result.warn = true
	elif not shop.wheels_on:
		# Bare hands, cart up on blocks: you can make the chassis bigger.
		var problem := shop.extend_problem()
		if problem == "":
			result = {"key": Keys.key("use"), "time": REPAIR_TIME * tool_speed(), "action": _finish_extend, "anim": "drill"}
			lines.append("[Hold %s] Lengthen the chassis for PHP %d (%d/%d)" % [Keys.key_name("use"), shop.chassis_cost(), shop.chassis_level + 1, Workshop.MAX_CHASSIS])
		else:
			lines.append(problem)
		if aim.get("filled") == null:
			var wide := shop.widen_problem()
			if wide == "":
				if Keys.held("unscrew"):
					result = {"key": Keys.key("unscrew"), "time": REPAIR_TIME * tool_speed(), "action": _finish_widen, "anim": "drill"}
				lines.append("[Hold %s] Widen the chassis for PHP %d (%d/%d)" % [Keys.key_name("unscrew"), shop.widen_cost(), shop.width_level + 1, Workshop.MAX_WIDTH])
			else:
				lines.append(wide)
	var filled: SlotDef = aim.get("filled")
	if filled and Keys.held("unscrew"):
		result = {"key": Keys.key("unscrew"), "time": UNSCREW_TIME * tool_speed(), "action": _finish_unscrew.bind(filled.id), "anim": "unscrew"}
	elif filled:
		lines.append("[Hold %s] Unscrew %s" % [Keys.key_name("unscrew"), shop.grid.placement(filled.id).scrap.display_name])
	if Keys.held("wheels"):
		result = {"key": Keys.key("wheels"), "time": WHEEL_TIME * tool_speed(), "action": _finish_wheels, "anim": "drill"}
	lines.append("[Hold %s] %s the wheels   %s Ride" % [Keys.key_name("wheels"), "Take off" if shop.wheels_on else "Put back", Keys.hint("ride")])
	if shop.wheels_on and shop.punctures() > 0:
		lines.append("Flat tire! Bring the cart to Mang Dado's vulcanizing shop.")
	result.text = "\n".join(lines)
	return result


## Sawing, painting, drilling and repairs go faster with the garage's tool wall.
func tool_speed() -> float:
	return 0.6 if shop.garage else 1.0


## "Deck Front Left", or "Left Wall (Front)" for panels.
static func _slot_name(slot: SlotDef) -> String:
	var names := {&"panel_left_front": "Left Wall (Front)", &"panel_left_rear": "Left Wall (Rear)", &"panel_right_front": "Right Wall (Front)",
		&"panel_right_rear": "Right Wall (Rear)", &"panel_front": "Front Wall", &"panel_rear": "Back Wall", &"panel_roof": "Roof",
		&"roof_corner_front_left": "Roof (Front Left Corner)", &"roof_corner_front_right": "Roof (Front Right Corner)",
		&"roof_corner_rear_left": "Roof (Rear Left Corner)", &"roof_corner_rear_right": "Roof (Rear Right Corner)",
		&"planter_left_front": "Flower Box (Left Front)", &"planter_left_rear": "Flower Box (Left Rear)",
		&"planter_right_front": "Flower Box (Right Front)", &"planter_right_rear": "Flower Box (Right Rear)"}
	return names.get(slot.id, String(slot.id).capitalize())


func _cart_near_vulcanizer() -> bool:
	return cart.global_position.distance_to(Town.VULCANIZER) < 10.0


func _vulcanize_context() -> Dictionary:
	var use := Keys.hint("use")
	if not _cart_near_vulcanizer():
		return {"text": "Mang Dado, vulcanizador: \"Bring your cart here and I'll patch and pump your tires.\"\n%s" % _tire_line()}
	if not shop.wheels_on:
		return {"text": "Mang Dado: \"Put the wheels back on first, iho.\"", "warn": true}
	if shop.punctures() > 0:
		var cost := shop.patch_cost()
		var text := "%s Vulcanize %d punctured tire%s: PHP %d (patch and air)\n%s" % [use, shop.punctures(), "" if shop.punctures() == 1 else "s", cost, _tire_line()]
		if shop.money < cost:
			text += "\nNot enough money (you have PHP %d)." % shop.money
		return {"text": text, "warn": shop.money < cost}
	if shop.low_tires() > 0:
		var cost := shop.air_cost()
		var text := "%s Pump %d tire%s to %d psi: PHP %d\n%s" % [use, shop.low_tires(), "" if shop.low_tires() == 1 else "s", shop.rated_psi(), cost, _tire_line()]
		if shop.money < cost:
			text += "\nNot enough money (you have PHP %d)." % shop.money
		return {"text": text, "warn": shop.money < cost}
	return {"text": "Mang Dado: \"Your tires are at %d psi, just right. Any more air and they could burst!\"" % shop.rated_psi()}


func _tire_line() -> String:
	var parts: PackedStringArray = []
	for i in 4:
		parts.append("%d%s" % [shop.tire_psi(i), " FLAT" if shop.is_flat(i) else ""])
	return "Tires (psi, front L/R, rear L/R): %s   right pressure %d" % [" / ".join(parts), shop.rated_psi()]


func _wet() -> bool:
	return weather.rain > 0.3 or weather.flood > 0.05


# --- Actions ---

func pick_up(node: Node3D) -> void:
	var data: ScrapDef = node.get_meta("scrap")
	if Catalog.is_recyclable(data):
		var kg: float = node.get_meta("kg", data.weight_range.x)
		var quality: float = node.get_meta("condition", 1.0)
		if _wet() and data.id == &"karton":
			quality *= 0.6
		if not shop.add_to_sack(data, kg, quality):
			hud.flash_warning("Your sako is full! (%.1f/%.0f kg) Sell it at the junk shop." % [shop.sack_weight(), Workshop.SACK_CAPACITY])
			Sfx.play("error")
			return
		Sfx.play("pickup", -6.0, 1.3)
		_mark_taken(node)
		node.set_meta("kind", "taken")
		var t := create_tween()
		t.tween_property(node, "scale", Vector3.ONE * 0.1, 0.15)
		t.tween_callback(node.queue_free)
		return
	if node.has_meta("pile"):
		var kg: float = node.get_meta("kg")
		if not shop.add_to_pile_sack(data, kg, node.get_meta("daily")):
			hud.flash_warning(shop.pile_problem(kg))
			Sfx.play("error")
			return
		Sfx.play("pickup", -4.0, 0.8)
		_mark_taken(node)
		node.set_meta("kind", "taken")
		var t := create_tween()
		t.tween_property(node, "scale", Vector3.ONE * 0.1, 0.2)
		t.tween_callback(node.queue_free)
		hud.say("%s in the sack (%.1f kg). Sack: %.1f kg, PHP %d." % [data.display_name, kg, shop.pile_weight(), shop.pile_cost()], 3.0)
		return
	if shop.is_full():
		hud.flash_warning("Backpack full! (%d/%d)" % [shop.backpack.size(), Workshop.BACKPACK_SIZE])
		Sfx.play("error")
		return
	var item: Dictionary = node.get_meta("item")
	shop.pick_up(data, item.get("state", SlotGrid.State.RAW), item.get("tint", Color.WHITE))
	Sfx.play("pickup")
	_mark_taken(node)
	node.set_meta("kind", "taken")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "global_position", camera.global_position - camera.global_basis.z * 0.5 + Vector3(0, -0.4, 0), 0.25)
	tween.tween_property(node, "scale", Vector3.ONE * 0.2, 0.25)
	tween.chain().tween_callback(node.queue_free)
	tween.chain().tween_callback(_refresh_map_scraps)
	hud.update_hotbar(shop)
	hud.say("Got %s! (%d/%d)" % [data.display_name, shop.backpack.size(), Workshop.BACKPACK_SIZE], 2.0)


func _mark_taken(node: Node) -> void:
	if node.has_meta("daily"):
		_taken.append(int(node.get_meta("daily")))
	if Net.on() and node is Node3D and node.has_meta("scrap"):
		Net.instance.send_taken(String((node.get_meta("scrap") as ScrapDef).id), (node as Node3D).global_position, int(node.get_meta("daily", -1)))


func buy(scrap: ScrapDef, kind := "") -> void:
	if kind != "" and stock_left(kind, scrap) <= 0:
		hud.flash_warning("Sold out! Come back tomorrow.")
		Sfx.play("error")
		return
	var problem := shop.buy_problem(scrap)
	if problem != "":
		hud.flash_warning(problem)
		Sfx.play("error")
		return
	shop.buy(scrap)
	Sfx.play("cash")
	hud.update_hotbar(shop)
	var left := -1
	if kind != "":
		if not _sold.has(kind):
			_sold[kind] = {}
		_sold[kind][String(scrap.id)] = _sold[kind].get(String(scrap.id), 0) + 1
		left = stock_left(kind, scrap)
		_restock()
	var stock_note := "" if left < 0 else ("  That was the last one!" if left == 0 else "  (%d left)" % left)
	if "clothes" in scrap.tags:
		refresh_cart()
		hud.say("Bought the %s for PHP %d and put it on. Looking good!%s Talk to Aling Mercy to change clothes." % [scrap.display_name, scrap.price, stock_note], 4.5)
	elif scrap == Catalog.BATTERY:
		hud.say("Bought a battery for PHP %d. You have %d spare and PHP %d left.%s" % [scrap.price, shop.batteries, shop.money, stock_note], 3.5)
	elif shop.is_upgrade(shop.held()):
		hud.say("Bought %s for PHP %d. Salamat po!%s\nHold %s on your cart to fit it. You have PHP %d left." % [scrap.display_name, scrap.price, stock_note, Keys.key_name("use"), shop.money], 4.5)
	else:
		hud.say("Bought %s for PHP %d. Salamat po!%s You have PHP %d left." % [scrap.display_name, scrap.price, stock_note, shop.money], 3.5)


func talk_to(kind: String) -> void:
	if kind == "junk":
		if not shop.pile_sack.is_empty():
			_pay_pile()
		elif _has_sellables():
			popups.show_selling(shop)
		elif not shop.has_pile_sack:
			_lend_sack()
		else:
			hud.say("Mang Berto: \"Bring me bote, bakal, plastik or any old thing and I'll pay cash. Or buy something from the rack, or the pile at the back!\"", 5.0)
		return
	if kind == "supply" and shop.electric_repair_cost() > 0:
		var cost := shop.electric_repair_cost()
		if shop.repair_electrics():
			Sfx.play("screw", -2.0)
			hud.say("Fiesta Supply dried and rewired your electrics for PHP %d. You have PHP %d left." % [cost, shop.money], 5.0)
		else:
			hud.flash_warning("The repair is PHP %d. You have PHP %d." % [cost, shop.money])
			Sfx.play("error")
		return
	if kind == "clothes":
		popups.show_wardrobe(shop)
		return
	var greetings := {
		"supply": "\"LED lights, speakers, solar panels, a horn, batteries for brownouts, and a body shell to turn your cart into a real float!\"",
		"flowers": "\"Fresh from Dangwa! New flowers every morning. Judges love a floral karosa.\"",
		"wheels": "\"Motorcycle and car tires, and mags to make them shine! Flat tire? Mang Dado's vulcanizing is across the street.\"",
	}
	hud.say("Shopkeeper: %s  You have PHP %d." % [greetings.get(kind, "\"Magandang araw!\""), shop.money], 5.0)
	Sfx.play("click")


func _has_sellables() -> bool:
	return shop.recyclables_value() > 0 or shop.backpack.any(func(item: Dictionary) -> bool: return not shop.is_recyclable(item))


func _lend_sack() -> void:
	shop.has_pile_sack = true
	Sfx.play("pickup", -6.0, 0.7)
	hud.say("Mang Berto hands you a sack: \"Pick what you like from the pile at the back. P%d a kilo, pay before you leave!\"" % Catalog.PILE_PRICE_PER_KG, 6.0)


func _on_sell_confirmed(indices: Array, recyclables: bool) -> void:
	var earned := shop.sell_items(indices, recyclables)
	hud.update_hotbar(shop)
	if earned > 0:
		Sfx.play("cash")
		hud.say("Mang Berto weighs it all and pays PHP %d. You now have PHP %d." % [earned, shop.money], 6.0)
	else:
		hud.say("Nothing was sold.", 2.5)


# --- Requests board and savings goals ---

func _on_request_done(index: int) -> void:
	var list := Requests.today(shop.day, shop.seasons)
	if index < 0 or index >= list.size():
		return
	var pesos := Requests.complete(list[index], index, shop)
	if pesos < 0:
		hud.flash_warning("You don't have what they asked for.")
		Sfx.play("error")
		return
	Sfx.play("cash")
	hud.update_hotbar(shop)
	hud.say("%s: \"Salamat!\" You got PHP %d. You now have PHP %d." % [list[index].who, pesos, shop.money], 5.0)


func _on_goal_bought(id: String) -> void:
	if not shop.buy_goal(id):
		hud.flash_warning(shop.goal_problem(id))
		Sfx.play("error")
		return
	Sfx.play("fanfare", -4.0)
	Sfx.play("cash")
	if id == "garage":
		_build_garage()
		hud.say("Your new garage is up! Tools work faster, bench repairs cost half, and tires keep their air overnight in here.", 7.0)
	else:
		refresh_cart()
		hud.say("Your karosa now has a roofed float chassis! Roof spots sit on the canopy, judges love it, and passengers pay more.", 7.0)
	save_game()


func _after_storage() -> void:
	hud.update_hotbar(shop)
	_refresh_shelf()
	popups.show_storage(shop)


## Puts a small model of each stored thing on the shelf boards.
func _refresh_shelf() -> void:
	for child in _shelf_root.get_children():
		child.queue_free()
	var per_board := 5
	for i in shop.storage.size():
		var item: Dictionary = shop.storage[i]
		var model := MeshKit.scrap(item.scrap, item.state, item.tint)
		var size := MeshKit.bounds(model)
		var biggest := maxf(size.size.y, maxf(size.size.x, size.size.z))
		model.scale = Vector3.ONE * minf(0.38 / maxf(biggest, 0.05), 1.0)
		var board := floori(float(i) / per_board)
		var along := -0.84 + (i % per_board) * 0.42
		model.position = Town.STORAGE + Vector3(0, 0.14 + board * 0.5, along)
		model.rotation.y = -PI / 2.0
		_shelf_root.add_child(model)


## True when the cart is parked under the garage roof.
func cart_in_garage() -> bool:
	return shop.garage and Vector2(cart.global_position.x - Town.CART_HOME.x, cart.global_position.z - Town.CART_HOME.z).length() < 2.0


## A yero roof on four posts over the parking spot, with a tool wall.
func _build_garage() -> void:
	if not shop.garage or _garage != null:
		return
	_garage = Node3D.new()
	_garage.name = "Garage"
	add_child(_garage)
	var steel := Mats.obj("metal", Color(0.45, 0.47, 0.5))
	var c := Town.CART_HOME
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	_garage.add_child(body)
	for x: float in [-2.6, 2.6]:
		for z: float in [-3.6, 3.6]:
			var at := c + Vector3(x, 2.0, z)
			MeshKit.box(_garage, Vector3(0.16, 4.0, 0.16), steel, at)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.2, 4.0, 0.2)
			shape.shape = box
			shape.position = at
			body.add_child(shape)
	var roof := Mats.obj("metal", Color(0.75, 0.78, 0.8))
	for k in 12:
		MeshKit.box(_garage, Vector3(0.5, 0.05, 8.0), roof, c + Vector3(-2.75 + k * 0.5, 4.05 + (k % 2) * 0.04, 0))
	MeshKit.box(_garage, Vector3(5.6, 0.12, 0.12), steel, c + Vector3(0, 3.95, -3.6))
	MeshKit.box(_garage, Vector3(5.6, 0.12, 0.12), steel, c + Vector3(0, 3.95, 3.6))
	# The tool wall: a pegboard with hammers, saws and wrenches, high up.
	var board := MeshKit.box(_garage, Vector3(4.6, 1.0, 0.05), Mats.obj("wood", Color(0.75, 0.6, 0.4)), c + Vector3(0, 2.6, 3.62))
	for k in 9:
		MeshKit.box(board, Vector3(0.06, 0.5, 0.04), Mats.obj("metal", Color(0.3 + 0.05 * (k % 3), 0.3, 0.32)), Vector3(-2.0 + k * 0.5, -0.05, -0.04))
	var plate := MeshKit.box(_garage, Vector3(1.8, 0.4, 0.05), Mats.obj("plain", Color(0.15, 0.3, 0.6)), c + Vector3(0, 3.6, -3.65))
	var words := MeshKit.text(plate, "GARAHE", Vector3(0, 0, -0.03), 0.004, Color(1, 0.9, 0.4), Vector3(0, PI, 0))
	words.outline_size = 6


## A new game starts with you waking up in bed: lying down, sitting up,
## then standing beside it. The tutorial follows if it was chosen.
## The family story, then you wake up in bed.
var story: Story


func play_story() -> void:
	shop.story_pending = false
	_busy = true
	hud.fade.modulate.a = 0.0
	story = Story.new()
	add_child(story)
	story.start(self)
	story.finished.connect(func() -> void:
		story = null
		camera.current = true
		_wake_in_bed())


func _wake_in_bed() -> void:
	shop.fresh_start = false
	_busy = true
	_stand_at(Town.WAKE_SPOT, PI / 2.0)
	_wake_camera = Camera3D.new()
	_wake_camera.fov = 75.0
	_wake_camera.near = 0.05
	add_child(_wake_camera)
	_wake_camera.global_position = Town.BED + Vector3(0, 0.85, 0.7)
	_wake_camera.look_at(Town.BED + Vector3(0, 3.0, 0.2), Vector3.FORWARD)
	_wake_camera.current = true
	var t := create_tween()
	_wake_tween = t
	t.tween_interval(2.6)
	t.tween_method(func(k: float) -> void:
		var eye := (Town.BED + Vector3(0, 0.85, 0.7)).lerp(Town.BED + Vector3(-0.7, 1.15, 0.3), k)
		_wake_camera.global_position = eye
		var look := (Town.BED + Vector3(0, 3.0, 0.2)).lerp(eye + Vector3(-3.0, -0.3, 0.0), k)
		_wake_camera.look_at(look, Vector3.FORWARD.lerp(Vector3.UP, k).normalized()), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_method(func(k: float) -> void:
		var eye := (Town.BED + Vector3(-0.7, 1.15, 0.3)).lerp(Town.WAKE_SPOT + Vector3(0, 1.62, 0), k)
		_wake_camera.global_position = eye
		_wake_camera.look_at(eye + Vector3(-3.0, -0.3 * (1.0 - k), 0.0)), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		Sfx.play("step", -10.0)
		if shop.tutorial_pending:
			_start_tutorial()
		else:
			_end_intro()
			hud.say("You wake up at home. Build a karosa for the fiesta! Find scrap, or sell bote, bakal and plastik at the junk shop for pesos.", 7.0))
	hud.say("Day 1. You wake up in your bed...", 4.0)


func _start_tutorial() -> void:
	_wake_tween = null
	if _wake_camera:
		_wake_camera.queue_free()
		_wake_camera = null
	tutorial = Tutorial.new()
	tutorial.world = self
	tutorial.steps = Tutorial.build_steps(shop.days_left())
	tutorial.finished.connect(func() -> void:
		tutorial = null
		shop.tutorial_pending = false
		_end_intro()
		hud.say("Tutorial done! Your karosa is in the yard. Press %s any time to see every key." % Keys.key_name("binds"), 6.0))
	add_child(tutorial)


## Back to first person after waking up or the tour.
func _end_intro() -> void:
	if _wake_camera:
		_wake_camera.queue_free()
		_wake_camera = null
	_stand_at(Town.WAKE_SPOT, PI / 2.0)
	camera.current = true
	_busy = false
	save_game()


## Skips waking up and the tutorial (tests use this).
func skip_intro() -> void:
	if tutorial:
		tutorial.finish()
	elif _wake_camera or shop.fresh_start:
		shop.fresh_start = false
		shop.tutorial_pending = false
		if _wake_tween and _wake_tween.is_valid():
			_wake_tween.kill()
		_end_intro()


# --- Barangay hall permit ---

func _permit_context() -> Dictionary:
	var use := Keys.hint("use")
	if shop.licensed:
		return {"text": "Your karosa permit is active. Plate %s, driver %s." % [shop.plate, shop.driver_name]}
	if shop.permit_ready():
		return {"text": "%s Claim your permit and sign it" % use}
	if shop.permit_wait > 0.0:
		return {"text": "Your request is being processed: about %s to go." % _clock_text(shop.permit_wait)}
	var fee := shop.permit_fee()
	var text := "%s File a request to carry passengers (karosa permit). Filing fee today: PHP %d.\nProcessing takes 2 to 3 minutes." % [use, fee]
	if shop.money < fee:
		return {"text": text + "\nNot enough money (you have PHP %d)." % shop.money, "warn": true}
	return {"text": text}


static func _clock_text(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]


func use_permit() -> void:
	if shop.permit_ready():
		popups.show_permit()
		return
	if shop.licensed or shop.permit_wait > 0.0:
		return
	var fee := shop.permit_fee()
	var problem := shop.permit_problem()
	if problem != "":
		hud.flash_warning(problem)
		Sfx.play("error")
	elif shop.file_permit(randf_range(Workshop.PERMIT_SECONDS.x, Workshop.PERMIT_SECONDS.y)):
		Sfx.play("cash", -6.0)
		hud.say("You paid the PHP %d filing fee. \"We'll process your request. Come back in a few minutes.\" You'll get a notice when it's ready." % fee, 5.0)


func _on_permit_signed(signature: String) -> void:
	if not shop.claim_permit(signature):
		return
	refresh_cart()
	Sfx.play("fanfare", -6.0)
	var text := "Permit claimed! New plate %s, and a rice-sack sofa is on the back of your karosa.\nRide around and passengers will wave you down." % shop.plate
	text += _drop_spill()
	hud.update_hotbar(shop)
	hud.say(text, 7.0)


## Things that came off the cart and didn't fit in the backpack go on the ground.
func _drop_spill() -> String:
	var text := ""
	for item in shop.spill:
		var spot := find_clear_spot(cart.global_position + cart.global_basis.x * 2.5, 6.0)
		_add_pickup(item.scrap, spot, randf() * TAU, item, _dropped_root)
		text += "\nYour %s is on the ground by the cart." % item.scrap.display_name
	shop.spill.clear()
	_refresh_map_scraps()
	return text


## Pays for the scrap pile sack. Mang Berto's helper wheels it to your yard.
func _pay_pile() -> void:
	var cost := shop.pile_cost()
	var kilos := shop.pile_weight()
	var bought := shop.pay_pile_sack()
	if bought.is_empty():
		hud.flash_warning("That's PHP %d for %.1f kg. You have PHP %d." % [cost, kilos, shop.money])
		Sfx.play("error")
		return
	Sfx.play("cash")
	for k in bought.size():
		var spot := Town.CART_HOME + Vector3(-3.0 - (k % 3) * 1.2, 0, -1.5 + floori(k / 3.0) * 1.3)
		if not is_clear(spot):
			spot = find_clear_spot(spot, 6.0)
		_add_pickup(bought[k].scrap, spot, randf() * TAU, {"scrap": bought[k].scrap, "state": SlotGrid.State.RAW, "tint": Color.WHITE}, _dropped_root)
	_refresh_map_scraps()
	hud.update_hotbar(shop)
	hud.say("Paid PHP %d for %.1f kg of scrap. Mang Berto's helper wheeled it to your yard, next to your cart.\nYou have PHP %d left." % [cost, kilos, shop.money], 6.0)


## Unpaid scrap goes back on the pile if you walk out of the junk yard.
func _check_pile_sack() -> void:
	if shop.pile_sack.is_empty():
		return
	var p := player.global_position
	if town.junk_yard.grow(1.0).has_point(Vector2(p.x, p.z)) and not _busy:
		return
	_return_pile()
	hud.flash_warning("Mang Berto: \"Hoy! Bayaran mo muna 'yan!\" He took his scrap back. Pay at his booth before leaving.")


func _return_pile() -> void:
	var pile_rng := RandomNumberGenerator.new()
	pile_rng.seed = hash([shop.day, shop.seasons, 55])
	for i in town.pile_spots.size():
		var scrap := Catalog.random_scrap(pile_rng, 1.3)
		var kg := snappedf(scrap.mass * pile_rng.randf_range(0.9, 1.15), 0.1)
		var yaw := pile_rng.randf() * TAU
		if shop.pile_sack.any(func(item: Dictionary) -> bool: return item.daily == PILE_INDEX + i):
			_taken.erase(PILE_INDEX + i)
			_spawn_pile_item(i, scrap, kg, yaw)
	shop.pile_sack.clear()


## Mang Dado patches punctures first, then pumps low tires to exactly the
## right pressure. He won't over-inflate.
func vulcanize() -> void:
	var ctx := _vulcanize_context()
	if not _cart_near_vulcanizer() or not shop.wheels_on:
		hud.say(ctx.text, 4.0)
		return
	if shop.punctures() > 0:
		var count := shop.punctures()
		var spent := shop.patch_tires()
		if spent < 0:
			hud.flash_warning("Patching costs PHP %d. You have PHP %d." % [shop.patch_cost(), shop.money])
			Sfx.play("error")
			return
		_tire_service("Mang Dado patched %d tire%s and filled %s to %d psi for PHP %d." % [count, "" if count == 1 else "s", "it" if count == 1 else "them", shop.rated_psi(), spent])
	elif shop.low_tires() > 0:
		var spent := shop.inflate_tires()
		if spent < 0:
			hud.flash_warning("Air costs PHP %d. You have PHP %d." % [shop.air_cost(), shop.money])
			Sfx.play("error")
			return
		_tire_service("Pumped to %d psi, not a pound more. PHP %d." % [shop.rated_psi(), spent])
	else:
		hud.say(ctx.text, 4.0)


func _tire_service(text: String) -> void:
	Sfx.play("hiss", -4.0)
	Sfx.play("cash", -8.0)
	refresh_cart()
	hud.update_hotbar(shop)
	hud.say("%s\nYou have PHP %d left." % [text, shop.money], 5.0)


func drop_item() -> void:
	if driving:
		return
	var item := shop.drop_held()
	if item.is_empty():
		return
	var spot := player.global_position - player.global_basis.z * 1.2
	var body := _add_pickup(item.scrap, spot, player.rotation.y, item, _dropped_root)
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
	var spent := shop.repair()
	Sfx.play("screw", -2.0)
	hud.say("Cart repaired for PHP %d. Condition %d%%." % [spent, roundi(shop.condition)], 3.0)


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
	var scrap: ScrapDef = shop.held().scrap
	if not shop.fit_upgrade():
		return
	refresh_cart()
	Sfx.play("fanfare", -6.0)
	var text := "%s fitted!" % scrap.display_name
	if "horn" in scrap.tags:
		text += " Press %s while riding to honk." % Keys.key_name("jump")
		if scrap.id in Workshop.ELECTRIC_HORNS and not shop.cart_battery:
			text += "\nIt needs a Karosa Battery (Fiesta Supply) before it will sound."
	elif "cart_battery" in scrap.tags:
		text = "Karosa Battery fitted under your seat.%s" % (" Your horn works now!" if shop.horn in Workshop.ELECTRIC_HORNS else " Electric horns will work.")
	elif Catalog.wheel_level_of(scrap) >= 0:
		text += " New %s tires at %d psi." % [Catalog.WHEEL_NAMES[shop.wheel_level], shop.rated_psi()]
	if "motor" in scrap.tags:
		text += " It runs off your solar panel: hold %s to feel the pull." % Keys.key_name("forward")
	elif "seal" in scrap.tags:
		text = "Electrics sealed. Floods may still get in."
	elif "gear" in scrap.tags:
		text = "%s fitted! Top speed +%d%%, but you push off a little slower." % [shop.gear_name(), roundi((shop.gear_top() - 1.0) * 100.0)]
		_restock()
	elif "brake" in scrap.tags:
		text = "%s fitted! Hold %s to brake harder than your knees ever could." % [scrap.display_name, Keys.key_name("back")]
		_restock()
	elif scrap.id == &"headlight":
		text += " Press %s while riding to switch it on.%s" % [Keys.key_name("flashlight"), "" if shop.cart_battery else "\nIt needs a Karosa Battery (Fiesta Supply)."]
	elif scrap.id == &"taillight":
		text += " They glow when you brake.%s" % ("" if shop.cart_battery else "\nThey need a Karosa Battery (Fiesta Supply).")
	# Parts it replaced that didn't fit in the backpack go on the ground.
	text += _drop_spill()
	hud.update_hotbar(shop)
	hud.say(text, 4.5)


func _finish_extend() -> void:
	var cost := shop.chassis_cost()
	if not shop.extend_chassis():
		return
	refresh_cart()
	Sfx.play("screw", -2.0)
	Sfx.play("thud", -4.0, 0.8)
	_roll_speed += 20.0
	hud.say("Chassis lengthened for PHP %d (%d/%d). Put the wheels back on to ride." % [cost, shop.chassis_level, Workshop.MAX_CHASSIS], 4.5)


func _finish_widen() -> void:
	var cost := shop.widen_cost()
	if not shop.widen_chassis():
		return
	refresh_cart()
	Sfx.play("screw", -2.0)
	Sfx.play("thud", -4.0, 0.8)
	_roll_speed += 20.0
	hud.say("Chassis widened for PHP %d (%d/%d). Put the wheels back on to ride." % [cost, shop.width_level, Workshop.MAX_WIDTH], 4.5)


## Knocks the highest part off the cart onto the road as a pickup.
func _knock_off_prop() -> void:
	# Walls and the roof are bolted on; only decorations fly off.
	var slots := shop.grid.chassis.slots.filter(func(s: SlotDef) -> bool: return s.socket != SlotDef.Socket.PANEL and not shop.grid.placement(s.id).is_empty())
	if slots.is_empty():
		return
	slots.sort_custom(func(a: SlotDef, b: SlotDef) -> bool: return a.local_pos.y > b.local_pos.y)
	var slot: SlotDef = slots[0]
	var placed: Dictionary = shop.grid.placement(slot.id).duplicate()
	var from := cart.to_global(MeshKit.mount_point(slot, true, shop.size_code()))
	shop.grid.remove(slot.id)
	refresh_cart()
	var land := from + cart.global_basis.x * (2.0 if randf() < 0.5 else -2.0) + cart.global_basis.z * 1.5
	if not is_clear(land):
		land = find_clear_spot(land, 5.0)
	var body := _add_pickup(placed.scrap, land, randf() * TAU, placed, _dropped_root)
	body.global_position = from
	var tween := create_tween().set_parallel(true)
	tween.tween_property(body, "global_position", Vector3(land.x, ground_y(land), land.z), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(body, "rotation", Vector3(0, randf() * TAU, 0), 0.55)
	Sfx.play("thud", 0.0, 1.3)
	hud.flash_warning("Your %s fell off! Pick it up and drill it back on." % placed.scrap.display_name)
	_refresh_map_scraps()


func toggle_drive() -> void:
	if driving:
		dismount()
		return
	# Multiplayer: someone else is driving, so you take a seat instead.
	if Net.on() and not Net.instance.can_drive():
		_toggle_seat()
		return
	if player.global_position.distance_to(cart.global_position) > 4.0:
		return
	if weather.depth_at(cart.global_position) > Weather.DANGER_DEPTH:
		hud.flash_warning("The flood is too deep to ride! Leave the cart and walk home.")
		Sfx.play("error")
		return
	if not shop.wheels_on:
		hud.flash_warning("The cart can't move without its wheels. Hold %s to put them back." % Keys.key_name("wheels"))
		Sfx.play("error")
		return
	driving = true
	if Net.on():
		Net.instance.ask_drive(true)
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
	if _driver:
		_driver.visible = true
	var honk_hint := "  %s honk." % Keys.key_name("jump") if shop.horn != &"" else ""
	hud.say("Riding the cart. %s/%s pedal forward and back, %s/%s steer, %s to get off.%s" % [Keys.key_name("forward"), Keys.key_name("back"),
		Keys.key_name("left"), Keys.key_name("right"), Keys.key_name("ride"), honk_hint], 4.0)


## Multiplayer: sit in a free seat on the karosa, or get up again.
func _toggle_seat() -> void:
	var net := Net.instance
	if net.my_seat() >= 0:
		net.ask_seat(false)
		player.collision_layer = 1
		player.collision_mask = 1
		_stand_at(find_clear_spot(cart.global_position + cart.global_basis.x * 2.0, 4.0), player.rotation.y)
		hud.say("You got off the karosa.", 2.0)
		return
	if player.global_position.distance_to(cart.global_position) > 4.0:
		return
	if net.seats.size() >= Net.SEATS.size():
		hud.flash_warning("Every seat on the karosa is taken.")
		return
	net.ask_seat(true)
	player.collision_layer = 0
	player.collision_mask = 0
	hud.say("%s is driving. You sit on the karosa. Press %s to get off." % [net.players.get(net.driver_id, {}).get("name", "Someone"), Keys.key_name("ride")], 4.0)


## Gets off the cart and stands on clear ground beside it.
func dismount() -> void:
	if driving and Net.on():
		Net.instance.ask_drive(false)
	if not driving:
		return
	driving = false
	_cart_speed = 0.0
	if _driver:
		_driver.visible = false
	var cart_basis := cart.global_basis
	var s := MeshKit.chassis_scale(shop.size_code())
	var side := 2.0 * s.x
	var ends := 3.4 * s.y
	var spot := Vector3.INF
	for offset: Vector3 in [cart_basis.x * side, -cart_basis.x * side, cart_basis.z * ends, -cart_basis.z * ends, cart_basis.x * side + cart_basis.z * 2.2, -cart_basis.x * side + cart_basis.z * 2.2]:
		var p := cart.global_position + offset
		if is_clear(p):
			spot = p
			break
	if spot == Vector3.INF:
		spot = find_clear_spot(cart.global_position, 14.0)
	_stand_at(spot, cart.rotation.y)
	player.collision_layer = LAYER_WORLD
	player.collision_mask = LAYER_WORLD | Person.LAYER_PEOPLE
	camera.current = true
	view.visible = true
	hud.crosshair.visible = true


func _stand_at(p: Vector3, yaw: float) -> void:
	player.global_position = Vector3(p.x, ground_y(p) + 0.02, p.z)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0, yaw, 0)
	_pitch = 0.0
	head.rotation = Vector3.ZERO
	head.position = Vector3(0, 1.62, 0)
	camera.transform = Transform3D.IDENTITY


## True inside the walls at the edge of the map (the provincial road and
## its fields count; only the very edge doesn't).
static func in_bounds(p: Vector3, margin := 3.0) -> bool:
	return absf(p.x) < Town.OUTER - margin and absf(p.z) < Town.OUTER - margin


## True if a standing player fits at p without touching anything solid.
func is_clear(p: Vector3) -> bool:
	if not in_bounds(p):
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis(), Vector3(p.x, 0.95, p.z))
	query.collision_mask = LAYER_WORLD | Person.LAYER_PEOPLE
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Nearest clear spot on rings around `centre`. If there is none, the
## nearest clear spot on a road, and only as a last resort your yard.
func find_clear_spot(centre: Vector3, radius: float) -> Vector3:
	var inside := Vector3(clampf(centre.x, -Town.OUTER + 6.0, Town.OUTER - 6.0), centre.y, clampf(centre.z, -Town.OUTER + 6.0, Town.OUTER - 6.0))
	var r := 1.5
	while r <= maxf(radius, 1.5):
		for i in 16:
			var a := TAU * i / 16.0
			var p := inside + Vector3(cos(a), 0, sin(a)) * r
			if is_clear(p):
				return p
		r += 1.5
	var road := _nearest_road_spot(inside)
	return road if road != Vector3.INF else Town.PLAYER_START


## Parts that came off in the Soapbox Derby are laid out by the carport,
## ready to pick up and drill back on.
func _lay_out_wreck() -> void:
	if shop.wreck.is_empty() or shop.is_parade_day():
		return
	var count := shop.wreck.size()
	for i in count:
		var item: Dictionary = shop.wreck[i]
		var spot := Vector3(35.5 + (i % 5) * 1.1, 0, 9.0 + floori(i / 5.0) * 1.2)
		if not is_clear(spot):
			spot = find_clear_spot(spot, 6.0)
		_add_pickup(item.scrap, Vector3(spot.x, ground_y(spot), spot.z), randf() * TAU, item, _dropped_root)
	shop.wreck.clear()
	_refresh_map_scraps()
	hud.say("Your karosa's parts from the Soapbox Derby are by the carport (%d pieces). Pick them up and rebuild it." % count, 7.0)


## The closest clear point on a street, the provincial road or a road
## leading out to it.
func _nearest_road_spot(p: Vector3) -> Vector3:
	var candidates: Array[Vector3] = []
	for c: float in Town.STREETS:
		candidates.append(Vector3(c, 0, clampf(p.z, -Town.EXTENT, Town.EXTENT)))
		candidates.append(Vector3(clampf(p.x, -Town.EXTENT, Town.EXTENT), 0, c))
	for q in Town.ring_path:
		candidates.append(Vector3(q.x, 0, q.y))
	for line in Town.connectors:
		var a := line[0]
		var c := line[1]
		var t := clampf((Vector2(p.x, p.z) - a).dot(c - a) / (c - a).length_squared(), 0.0, 1.0)
		var on := a.lerp(c, t)
		candidates.append(Vector3(on.x, 0, on.y))
	candidates.sort_custom(func(a: Vector3, c: Vector3) -> bool: return a.distance_squared_to(p) < c.distance_squared_to(p))
	for q in candidates.slice(0, 12):
		for offset: Vector3 in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(3.5, 0, 3.5)]:
			if is_clear(q + offset):
				return q + offset
	return Vector3.INF


## Moves the player to the nearest clear spot, and brings the karosa along
## if it's far away or stuck. Pressing it again within a few seconds sends
## you home instead, with the cart parked in the yard.
func unstuck() -> void:
	if _busy:
		return
	if driving:
		dismount()
	var now := Time.get_ticks_msec() / 1000.0
	var spot: Vector3
	var text := ""
	if now - _last_unstuck < 6.0:
		spot = Town.PLAYER_START
		text = "Sent home to your yard."
		if cart.global_position.distance_to(Town.CART_HOME) > 3.0:
			if park_cart_at_home():
				text = "Sent home to your yard. Your karosa is parked in its spot."
	else:
		var here := player.global_position
		spot = find_clear_spot(here + Vector3(0.01, 0, 0), 20.0) if is_clear(here) else find_clear_spot(here, 20.0)
		text = "Unstuck! Press %s again to go straight home." % Keys.key_name("unstuck")
		if cart_lost(spot):
			if bring_cart_to(spot, player.rotation.y):
				text = "Unstuck! Your karosa was brought to you.\nPress %s again to go straight home." % Keys.key_name("unstuck")
			else:
				text = "Unstuck! There's no room for your karosa here. Try again on an open street, or press %s again to go home." % Keys.key_name("unstuck")
	_last_unstuck = now
	_stand_at(spot, player.rotation.y)
	hud.say(text, 5.0)


## True when the cart is far from `near`, out of bounds or stuck in
## something solid.
func cart_lost(near: Vector3) -> bool:
	var c := cart.global_position
	return Vector2(c.x - near.x, c.z - near.z).length() > 12.0 or not in_bounds(c, 2.0) or not cart_fits(c, cart.rotation.y)


## True if the cart's body fits at p (facing yaw) without touching walls.
func cart_fits(p: Vector3, yaw: float, margin := 0.2) -> bool:
	if not in_bounds(p, 4.0):
		return false
	var solid: BoxShape3D = cart.get_node("Solid").shape
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = solid.size + Vector3(margin, -0.1, margin)
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, ground_y(p) + 0.75, p.z))
	query.collision_mask = LAYER_WORLD
	query.exclude = [cart.get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Moves the cart to a clear spot beside `near`, facing `yaw` (or across
## it if that's the only way it fits). Not into deep water. Returns true
## if it was moved.
func bring_cart_to(near: Vector3, yaw: float) -> bool:
	var s := MeshKit.chassis_scale(shop.size_code())
	var best := Vector3.INF
	var best_yaw := yaw
	for r: float in [3.0 * s.x, 4.5 * s.x, 6.0 * s.y, 8.0 * s.y, 11.0]:
		for i in 12:
			var a := TAU * i / 12.0
			var p := near + Vector3(cos(a), 0, sin(a)) * r
			if weather.depth_at(p) > Weather.DANGER_DEPTH:
				continue
			for turn: float in [0.0, PI / 2.0]:
				if cart_fits(p, yaw + turn):
					best = p
					best_yaw = yaw + turn
					break
			if best != Vector3.INF:
				break
		if best != Vector3.INF:
			break
	if best == Vector3.INF:
		return false
	_place_cart(best, best_yaw)
	Sfx.play("thud", -6.0, 0.8)
	return true


## Parks the cart on its pad in the yard.
func park_cart_at_home() -> bool:
	if not cart_fits(Town.CART_HOME, 0.0):
		return bring_cart_to(Town.CART_HOME, 0.0)
	_place_cart(Town.CART_HOME, 0.0)
	return true


func _place_cart(p: Vector3, yaw: float) -> void:
	cart.global_position = Vector3(p.x, ground_y(p), p.z)
	cart.rotation = Vector3(0, yaw, 0)
	cart.velocity = Vector3.ZERO
	_cart_speed = 0.0
	_steer = 0.0
	_roll = 0.0
	_roll_speed = 0.0
	_chase_yaw = yaw
	_bump_cooldown.clear()


## Wipes everything and starts again on Day 1. Singleplayer only.
func restart() -> void:
	RunState.new_game(RunState.chosen_days)
	RunState.save()
	get_tree().paused = false
	_stop_loops()
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


## Brownouts hit some nights, at a random hour for a random time.
func _plan_brownout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	brownout = Vector2.ZERO
	if rng.randf() < 0.45:
		var start := rng.randf_range(18.5, 21.0)
		# Some are short blinks, some last for hours.
		var hours := rng.randf_range(2.5, 6.0) if rng.randf() < 0.45 else rng.randf_range(0.4, 1.2)
		brownout = Vector2(start, start + hours)


func _home_yard() -> bool:
	var p := player.global_position
	return Rect2(17.5, 7.5, 25.0, 23.5).has_point(Vector2(p.x, p.z))


## 22:00 and you're not in bed. At home you just doze off. On the street
## you pass out, and some nights a tanod finds you first.
func curfew() -> void:
	if _busy:
		return
	if shop.no_curfew():
		_sunrise()
		return
	if _home_yard():
		go_to_sleep()
		return
	var caught := force_tanod == 1 or (force_tanod == -1 and randf() < 0.5)
	if caught:
		_tanod_scene()
	else:
		go_to_sleep(true, "street")


## You stayed up all night on a fiesta night: straight into a dizzy new day.
func _sunrise() -> void:
	_busy = true
	shop.all_nighter()
	if shop.is_parade_day():
		_parade_day()
		return
	_new_morning(false)
	_busy = false
	hud.say("The sun is up and you never slept. Your head is spinning... it will pass once you sleep.", 7.0)


## A tanod walks up with a flashlight and takes you to the outpost.
func _tanod_scene() -> void:
	_busy = true
	dismount()
	var rng := RandomNumberGenerator.new()
	var tanod := Person.create_tanod(rng)
	tanod.mood = Person.Mood.WALK
	var ahead := -player.global_basis.z
	var from := player.global_position + ahead * 7.0
	if not is_clear(from):
		from = find_clear_spot(player.global_position + ahead * 5.0, 8.0)
	tanod.place(Vector3(from.x, player.global_position.y, from.z), atan2(ahead.x, ahead.z))
	tanod.path = PackedVector3Array([player.global_position + ahead * 1.2])
	tanod.marching = true
	add_child(tanod)
	var light := SpotLight3D.new()
	light.spot_range = 12.0
	light.spot_angle = 22.0
	light.light_energy = 4.0
	tanod.find_child("Torch", true, false).add_child(light)
	light.rotation.x = PI / 2.0
	Sfx.play("whistle", 0.0)
	hud.say("TANOD: \"Hoy! Curfew na! Bawal na sa labas. Sumama ka sa barangay.\"", 5.0)
	var walk := create_tween()
	walk.tween_property(tanod, "global_position", player.global_position + ahead * 1.2, 2.4)
	walk.parallel().tween_method(func(_v: float) -> void:
		aim_at(tanod.global_position + Vector3(0, 1.5, 0)), 0.0, 1.0, 2.4)
	walk.tween_interval(1.0)
	walk.tween_callback(func() -> void:
		go_to_sleep(true, "tanod")
		get_tree().create_timer(1.0).timeout.connect(tanod.queue_free))


## Goes to the next day. how: "bed", "street" (passed out) or "tanod".
func go_to_sleep(passed_out := false, how := "bed") -> void:
	if _busy and how == "bed":
		return
	_busy = true
	dismount()
	Sfx.loop("saw", false)
	var where := player.global_position
	shop.sleep(passed_out, cart_in_garage())
	var lost_line := ""
	match how:
		"street":
			var theft := shop.street_theft(randf())
			if theft.what != "":
				lost_line = " Someone took %s." % theft.what if theft.all else " Someone took %s, but left the rest." % theft.what
		"tanod":
			var fine := shop.tanod_penalty()
			if fine.fine == 0:
				lost_line = " A warning this time. Next time it's a PHP %d fine." % shop.next_tanod_fine()
			else:
				lost_line = " Fine: PHP %d (caught %d times this fiesta)." % [fine.paid, fine.strike]
				if fine.kept != "":
					lost_line += " You couldn't pay it all, so they kept %s." % fine.kept
				lost_line += " Next time: PHP %d." % shop.next_tanod_fine()
	_torch_on = false
	if shop.is_parade_day():
		_parade_day()
		return
	var card := "Day %d\n%s" % [shop.day, _countdown_text()]
	var wake := Town.WAKE_SPOT
	match how:
		"street":
			card = "You passed out on the street...\n" + card + "\n(It's 9:00.%s)" % lost_line
			wake = _nearest_sidewalk(where)
		"tanod":
			card = "The tanod took you to the outpost.\n" + card + "\n(It's 9:00.%s)" % lost_line
			wake = Town.TANOD_WAKE
	hud.fade_through(func() -> void:
		_stand_at(wake if is_clear(wake) else find_clear_spot(wake, 10.0), PI / 2.0)
		_new_morning()
		_busy = false, card, 2.6)
	Sfx.play("drum", -4.0)


## A new day: fresh scrap and shop stock, new weather, and an autosave.
func _new_morning(slept := true) -> void:
	passengers.clear()
	deliveries.new_day()
	rescue.clear()
	repairs.new_day(shop.day, shop.seasons)
	popups.close()
	if slept:
		weather.overnight()
	_taken.clear()
	_sold.clear()
	shop.pile_sack.clear()
	hud.update_hotbar(shop)
	spawn_scraps()
	_restock()
	_plan_brownout()
	weather.set_plan(Weather.plan(shop.day, shop.seasons, shop.parade_day), true)
	sky.brownout = false
	_warned_late = false
	refresh_cart()
	save_game()
	_autosave_in = AUTOSAVE_EVERY
	if _morning_news() != "":
		get_tree().create_timer(3.5).timeout.connect(func() -> void: hud.say(_morning_news(), 8.0))


## Weather warnings and no-curfew fiesta nights.
func _morning_news() -> String:
	var lines: PackedStringArray = []
	if weather.forecast() != "":
		lines.append(weather.forecast())
	if shop.no_curfew():
		lines.append("FIESTA NIGHT: no curfew tonight! Stay out until sunrise if you like, but skip sleep and you'll be dizzy all of tomorrow.")
	return "\n".join(lines)


## The closest spot on a sidewalk to where you passed out.
func _nearest_sidewalk(p: Vector3) -> Vector3:
	var best := Town.PLAYER_START
	var best_d := INF
	for c: float in Town.STREETS:
		for side: float in [-1.0, 1.0]:
			var off := c + side * (Town.ROAD_HALF + Town.WALK / 2.0)
			for q: Vector3 in [Vector3(off, 0, clampf(p.z, -95.0, 95.0)), Vector3(clampf(p.x, -95.0, 95.0), 0, off)]:
				var d := q.distance_squared_to(Vector3(p.x, 0, p.z))
				if d < best_d:
					best_d = d
					best = q
	return best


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
			get_tree().paused = false
			_stop_loops()
			RunState.save()
			get_tree().change_scene_to_file("res://scenes/parade/parade_run.tscn"), "It's parade day!\n%s" % Maps.info().festival, 2.2)
		return
	hud.fade_through(func() -> void:
		shop.new_season()
		_stand_at(Town.WAKE_SPOT, PI / 2.0)
		_new_morning()
		_busy = false,
		"Parade day came, but your karosa wasn't ready.\n(It needs wheels and at least %d parts.)\n\nAnother fiesta is coming. Try again!" % Workshop.MIN_PARTS, 3.5)


# --- Frame update ---

func _physics_process(delta: float) -> void:
	var look := Vector2(float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT)),
		float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN)))
	if look != Vector2.ZERO:
		_look(look.x * 2.2 * delta, look.y * 1.6 * delta)
	# Touch: the drag area on the right looks around (or swings the ride camera).
	var swipe := TouchControls.take_look()
	if swipe != Vector2.ZERO:
		_look(-swipe.x, -swipe.y)
	if not _busy:
		_update_clock(delta)
		_autosave_in -= delta
		if _autosave_in <= 0.0:
			_autosave_in = AUTOSAVE_EVERY
			save_game()
	weather.step(delta, shop.hour, 0.0 if _busy or shop.is_parade_day() else delta / Workshop.SECONDS_PER_HOUR)
	scares.step(delta)
	_update_voices(delta)
	_check_pile_sack()
	_update_flood()
	if not _busy:
		passengers.step(delta)
		deliveries.step(delta)
		rescue.step(delta)
		repairs.step(delta)
		market.step(delta)
		if shop.tick_permit(delta):
			Sfx.play("fanfare", -10.0)
			hud.say("NOTICE: your karosa permit is ready. Claim it at the barangay hall window.", 7.0)
	if shop.leak(delta):
		hud.flash_warning("Your tire is flat! Mang Dado at the vulcanizing shop can patch it.")
		refresh_cart()
	if driving:
		_drive(delta)
	else:
		_walk(delta)
		_cart_speed = move_toward(_cart_speed, 0.0, BRAKE * delta)
	_update_cart_body(delta)
	_update_people()
	_update_torch(delta)
	_update_aim()
	var ctx := {} if _busy or driving else context()
	_work_on(ctx, delta)
	_update_ghost()
	_update_view_model(ctx, delta)
	_update_dizziness()
	if popups.is_open() != _popup_was_open:
		_popup_was_open = popups.is_open()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _popup_was_open else Input.MOUSE_MODE_CAPTURED
	hud.set_prompt("" if driving else ctx.get("text", ""), ctx.get("warn", false))
	_net_step(delta)
	_update_hud()


func _update_clock(delta: float) -> void:
	if shop.advance(delta):
		curfew()
		return
	var out := brownout.y > brownout.x and shop.hour >= brownout.x and shop.hour < brownout.y
	if out != sky.brownout:
		sky.brownout = out
		if out:
			Sfx.play("thud", -2.0, 0.5)
			hud.say("BROWNOUT! The whole barangay went dark. Press %s for your flashlight." % Keys.key_name("flashlight"), 6.0)
		else:
			hud.say("The power is back!", 3.0)
	sky.apply(shop.hour)
	if shop.hour >= Workshop.WARNING_HOUR and not _warned_late and not shop.no_curfew():
		_warned_late = true
		var fine := shop.next_tanod_fine()
		hud.say("It's 9 PM! Curfew is at 10. Get home to bed, or you'll pass out on the street and could be robbed.\nIf the tanod catches you: %s" % ("a warning the first time." if fine == 0 else "a PHP %d fine." % fine), 8.0)
		Sfx.play("whistle", -10.0)
	var night := sky.is_night()
	if night != _cricket_on:
		_cricket_on = night
		Sfx.loop("crickets", night, -16.0)
		Sfx.music("night" if night else "day")


func _walk(delta: float) -> void:
	var input := Vector2(Keys.axis("left", "right"), Keys.axis("forward", "back"))
	if _busy or hud.menu_open():
		input = Vector2.ZERO
	var speed := RUN_SPEED if Keys.held("run") else WALK_SPEED
	# Wading through a flood is slow.
	var depth := weather.depth_at(player.global_position)
	speed *= lerpf(1.0, 0.5, clampf(depth / Weather.FLOOD_DEPTH, 0.0, 1.0))
	speed *= lerpf(1.0, 0.7, clampf((depth - Weather.FLOOD_DEPTH) / (Weather.MAX_DEPTH - Weather.FLOOD_DEPTH), 0.0, 1.0))
	if shop.dizzy:
		input = input.rotated(sin(Time.get_ticks_msec() / 700.0) * 0.35)
	# Stepping into an open canal: wet feet and slow going.
	if player.is_on_floor() and in_canal(player.global_position):
		speed *= 0.45
		if not _in_canal:
			_in_canal = true
			Sfx.play("splash", -2.0, 0.9)
			hud.say("Splash! You stepped into an open kanal. Mind the missing grates.", 2.5)
	elif _in_canal and not in_canal(player.global_position):
		_in_canal = false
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
	_keep_in_bounds(player)
	if player.global_position.y < -5.0 or player.global_position.y > 12.0:
		# Fell through something: back to the last place you stood safely.
		_stand_at(find_clear_spot(_last_safe, 12.0), player.rotation.y)
	elif player.is_on_floor():
		_safe_in -= delta
		if _safe_in <= 0.0:
			_safe_in = 0.5
			if in_bounds(player.global_position, 4.0) and player.global_position.y < 6.0:
				_last_safe = player.global_position
	var moving := dir.length() > 0.1 and player.is_on_floor()
	_bob += delta * (speed * 2.2 if moving else 0.0)
	head.position.y = 1.62 + (sin(_bob) * 0.05 if moving else 0.0)
	_step_time -= delta
	if moving and _step_time <= 0.0:
		_step_time = 0.42 if not Keys.held("run") else 0.3
		if depth > 0.04 or weather.rain > 0.4:
			Sfx.play("splash", -8.0 if depth > 0.04 else -16.0, randf_range(0.85, 1.15))
		else:
			Sfx.play("step", -14.0, randf_range(0.9, 1.1))


## A wheel dropped into an open canal: a hard jolt, a stop, maybe a flat
## or a part flying off, and the cart hops back onto the road.
func _into_canal(bump: Dictionary, wheel_index: int, speed: float) -> void:
	var harm := 2.0 + speed * 1.6
	shop.damage(harm)
	Sfx.play("splash", 0.0, 0.8)
	Sfx.play("thud", 0.0, 0.7)
	hud.flash_damage(0.3 + speed * 0.03)
	passengers.rattle(0.2)
	deliveries.jostle(0.5 + speed * 0.12)
	var side := signf(cart.to_local(bump.pos).x)
	_roll_speed += side * (40.0 + speed * 10.0)
	_cart_speed *= 0.15
	# Back up onto the road, away from the canal.
	var centre := Vector3(bump.pos.x, cart.global_position.y, bump.pos.z)
	var away := cart.global_position - centre
	away = Vector3(away.x, 0, 0) if bump.extent.x < bump.extent.y else Vector3(0, 0, away.z)
	if away.length() < 0.1:
		away = -cart.global_basis.x * side
	var target := cart.global_position + away.normalized() * 1.0
	if cart_fits(target, cart.rotation.y, -0.2):
		cart.global_position = target
	var text := "Your wheel dropped into an open kanal! Cart condition %d%%" % roundi(shop.condition)
	if speed > 2.5 and randf() < 0.45:
		_puncture(wheel_index)
	elif speed > 4.0 and randf() < 0.5:
		_knock_off_prop()
	else:
		hud.say(text + ("  The rain hides them: watch the curb." if weather.rain > 0.3 else ""), 3.0)


## True when a point is over an open canal.
func in_canal(p: Vector3) -> bool:
	for bump: Dictionary in town.bumps:
		if bump.kind == "canal":
			var half: Vector2 = bump.extent
			if absf(p.x - bump.pos.x) < half.x and absf(p.z - bump.pos.z) < half.y:
				return true
	return false


## Bicycle-model steering: the front wheels turn, the cart follows them.
func _drive(delta: float) -> void:
	var throttle := Keys.axis("back", "forward")
	var steer_in := Keys.axis("right", "left")
	if hud.menu_open():
		throttle = 0.0
		steer_in = 0.0
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var load_factor := 180.0 / maxf(stats.total_mass + deliveries.cargo_mass(), 180.0)
	var top: float = TOP_SPEED[shop.wheel_level] * (0.6 + 0.4 * load_factor) * (0.5 + 0.5 * shop.condition / 100.0) * shop.tire_factor() * shop.gear_top()
	# Flood water drags at the wheels: knee-deep is a crawl.
	var boost := 1.0
	if shop.motor_power():
		boost = 2.2
		top += 1.5 * shop.tire_factor()
	var depth := weather.depth_at(cart.global_position)
	var wade := clampf(depth / Weather.FLOOD_DEPTH, 0.0, 1.0)
	top *= lerpf(1.0, 0.3, wade)
	if wade > 0.1 and absf(_cart_speed) > top:
		_cart_speed = move_toward(_cart_speed, signf(_cart_speed) * top, 4.0 * delta)
	if shop.bent_axle:
		top *= 0.85
	if throttle > 0.0:
		_cart_speed += ACCEL * boost * shop.gear_pull() * load_factor * throttle * delta * (1.0 - clampf(_cart_speed / top, 0.0, 1.0))
	_braking = throttle < 0.0 and _cart_speed > 0.2
	if throttle < 0.0:
		# On flat streets you drag your feet too, so even knees stop you.
		_cart_speed += (shop.brake_decel() + 1.5 if _cart_speed > 0.2 else ACCEL * 0.6) * throttle * delta
		_cart_speed = maxf(_cart_speed, -2.5)
	var resist := 0.35 + 0.02 * _cart_speed * _cart_speed
	_cart_speed = move_toward(_cart_speed, 0.0, resist * delta)
	var max_steer := MAX_STEER / (1.0 + absf(_cart_speed) * 0.09)
	# A soft tire on one side drags the cart toward it.
	var pull := shop.tire_pull() * 0.25 if absf(_cart_speed) > 0.5 else 0.0
	# A bent axle pulls to the right.
	if shop.bent_axle and absf(_cart_speed) > 0.5:
		pull -= 0.07
	_steer = move_toward(_steer, clampf(steer_in * max_steer + pull, -MAX_STEER, MAX_STEER), 2.2 * delta)
	var yaw_rate := _cart_speed * tan(_steer) / (WHEELBASE * MeshKit.chassis_scale(shop.size_code()).y)
	cart.rotation.y += yaw_rate * delta
	# Taking a corner fast flings things out of the basket.
	var side_g := absf(_cart_speed * yaw_rate)
	if side_g > 3.2:
		deliveries.jostle((side_g - 3.2) * delta * 0.8)
	cart.velocity = -cart.global_basis.z * _cart_speed
	var before := absf(_cart_speed)
	cart.move_and_slide()
	_keep_in_bounds(cart)
	if cart.get_slide_collision_count() > 0 and before > 2.5:
		_crash(before)
	_check_bumps()
	_check_flat_ride(delta)
	if wade > 0.05 and absf(_cart_speed) > 1.0 and randf() < delta * absf(_cart_speed) * 0.6:
		Sfx.play("splash", -6.0, randf_range(0.7, 1.0))
	# The deck leans out of the turn a little, then settles.
	var target := clampf(-_cart_speed * yaw_rate * 2.5 * clampf(stats.com.y, 0.5, 1.5), -MAX_ROLL, MAX_ROLL)
	_roll_speed += (target - _roll) * 30.0 * delta
	player.global_position = cart.global_position + Vector3(0, 0.3, 0)
	_update_ride_camera(delta)


## Behind the cart (the mouse swings it, right-click looks all around), or
## first person from the driver's seat.
func _update_ride_camera(delta: float) -> void:
	_chase_yaw = lerp_angle(_chase_yaw, cart.rotation.y, 2.5 * delta)
	var free_look := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if _driver:
		(_driver.get_node("Torso/Head") as Node3D).visible = ride_view == 0
	chase.fov = 82.0 if ride_view == 1 else 70.0
	if ride_view == 1 and _driver:
		var eye: Vector3 = (_driver.get_node("Torso") as Node3D).to_global(Vector3(0, 0.8, 0.02))
		chase.global_position = eye
		if not free_look:
			_chase_offset = move_toward(_chase_offset, 0.0, 0.8 * delta)
			_chase_pitch = move_toward(_chase_pitch, 0.0, 0.8 * delta)
		var look := (-cart.global_basis.z).rotated(Vector3.UP, _chase_offset)
		look = look.rotated(look.cross(Vector3.UP).normalized(), _chase_pitch - 0.3)
		chase.look_at(eye + look * 10.0)
		return
	if not free_look:
		_chase_offset = move_toward(_chase_offset, 0.0, 0.4 * delta)
		_chase_pitch = move_toward(_chase_pitch, 0.0, 0.6 * delta)
	var back := Vector3(0, 3.4, 7.5).rotated(Vector3.RIGHT, -_chase_pitch * 0.6).rotated(Vector3.UP, _chase_yaw + _chase_offset)
	back.y = maxf(back.y, 0.8)
	chase.global_position = cart.global_position + back
	chase.look_at(cart.global_position + Vector3(0, 1.4, 0))


## The fields end at a fence line (invisible walls at the map edge).
## Nothing gets past it, even at speed, and you're told why.
func _keep_in_bounds(body: CharacterBody3D) -> void:
	var p := body.global_position
	var limit := Town.OUTER - 1.6
	var clamped := Vector3(clampf(p.x, -limit, limit), p.y, clampf(p.z, -limit, limit))
	if clamped != p:
		body.global_position = clamped
		if body == cart:
			_cart_speed *= 0.3
	var now := Time.get_ticks_msec() / 1000.0
	if not in_bounds(p, 8.0) and now - _edge_warned > 8.0:
		_edge_warned = now
		hud.say("This is the edge of %s. Turn back toward the provincial road." % Maps.info().name, 3.5)


func _update_torch(delta: float) -> void:
	var lit := shop.use_headlight(delta, headlight_on and driving, DayNight.daylight(shop.hour))
	if headlight_on and not lit:
		headlight_on = false
		hud.flash_warning("The karosa battery ran out. The headlight is off.")
	var head_lamp := _cart_model.find_child("Headlight", true, false) as Node3D if _cart_model else null
	_head_beam.visible = headlight_on and driving and head_lamp != null
	if _head_beam.visible:
		_head_beam.global_transform = head_lamp.global_transform.rotated_local(Vector3.RIGHT, -0.12)
	var tails := _cart_model.find_child("Taillights", true, false) as Node3D if _cart_model else null
	if tails and shop.cart_battery:
		var glow: StandardMaterial3D = tails.get_meta("glow")
		glow.emission_energy_multiplier = 3.0 if _braking and driving else 0.9 if headlight_on and driving else 0.2
	if _torch_on and not shop.use_flashlight(delta):
		_torch_on = false
		hud.flash_warning("Flashlight battery is dead! Buy batteries at Fiesta Supply.")
	var in_hand := _torch_on and not driving
	_torch.visible = in_hand
	_cart_torch.visible = _torch_on and driving
	if in_hand != _hand_light_was:
		_hand_light_was = in_hand
		_hand_light.visible = in_hand
		MeshKit.light_flashlight(_hand_light, in_hand)
		if in_hand:
			# Bring it up into view.
			_hand_light.position = Vector3(-0.24, -0.42, -0.4)
			create_tween().tween_property(_hand_light, "position", Vector3(-0.24, -0.27, -0.46), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lamp := _cart_model.find_child("Lamp", true, false) as Node3D if _cart_model else null
	if lamp:
		var on := _torch_on and driving
		if lamp.visible != on:
			lamp.visible = on
			MeshKit.light_flashlight(lamp, on)
		if on:
			# The beam shines from the clipped-on flashlight's lens.
			var beam: Node3D = lamp.get_node("Beam")
			_cart_torch.global_transform = beam.global_transform


func _crash(speed: float) -> void:
	var damage := speed * 2.5
	shop.damage(damage)
	_roll_speed += signf(randf() - 0.5) * speed * 6.0
	_cart_speed = -signf(_cart_speed) * minf(speed * 0.25, 1.5)
	Sfx.play("crash", 0.0)
	hud.flash_damage(0.25 + speed * 0.03)
	passengers.rattle(0.15)
	deliveries.jostle(0.4 + speed * 0.1)
	hud.say("Crash! Cart condition %d%%" % roundi(shop.condition), 2.5)
	if speed > 4.0 and randf() < PUNCTURE_RISK[shop.wheel_level]:
		_puncture(randi() % 4)
	if speed > 5.0:
		_knock_off_prop()


func _puncture(i: int) -> void:
	if not shop.puncture(i):
		return
	Sfx.play("pop", 0.0)
	hud.flash_warning("Pssssh! Your %s tire got a puncture. Mang Dado at the vulcanizing shop can patch it." % Workshop.TIRE_NAMES[i])


## A flat tire thumps on every turn of the wheel and shakes the deck.
func _check_flat_ride(delta: float) -> void:
	var flats := 0
	for i in 4:
		if shop.is_flat(i):
			flats += 1
	if flats == 0 or absf(_cart_speed) < 0.8:
		return
	_thump_in -= delta
	if _thump_in <= 0.0:
		_thump_in = TAU * MeshKit.wheel_radius(shop.wheel_level) / absf(_cart_speed)
		Sfx.play("thud", -12.0, 1.4)
		_roll_speed += randf_range(-1.0, 1.0) * 6.0 * flats
		shop.damage(0.08 * flats)


## Potholes, manholes and rough patches jolt the cart through its wheels.
func _check_bumps() -> void:
	var speed := absf(_cart_speed)
	if speed < 0.5:
		return
	# Wheels in tire order: front left, front right, rear left, rear right.
	var at := MeshKit.wheel_offset(shop.wheel_level, shop.size_code())
	var wheels: Array[Vector3] = []
	for z: float in [-at.y, at.y]:
		for x: float in [-at.x, at.x]:
			wheels.append(cart.to_global(Vector3(x, 0, z)))
	var harm: float = BUMP_HARM[shop.wheel_level]
	var now := Time.get_ticks_msec() / 1000.0
	var on_rough := false
	for i in town.bumps.size():
		var bump: Dictionary = town.bumps[i]
		var centre: Vector3 = bump.pos
		if centre.distance_squared_to(cart.global_position) > 64.0:
			continue
		for wheel_index in wheels.size():
			var w := wheels[wheel_index]
			var d := Vector2(w.x - centre.x, w.z - centre.z)
			var inside: bool = d.length() < bump.r * POTHOLE_HIT
			if bump.kind == "canal":
				var half: Vector2 = bump.extent
				if absf(d.x) < half.x and absf(d.y) < half.y and now - _bump_cooldown.get(i * 4, -10.0) > 2.0:
					_bump_cooldown[i * 4] = now
					_into_canal(bump, wheel_index, speed)
					return
				continue
			if bump.kind == "rough":
				var ext: Vector2 = bump.extent
				inside = absf(d.x) < ext.x and absf(d.y) < ext.y
				if inside:
					on_rough = true
				continue
			# Each tire has its own timer, and only the tire in the hole counts.
			var hit_key := i * 4 + wheel_index
			if not inside or now - _bump_cooldown.get(hit_key, -10.0) < 1.2:
				continue
			_bump_cooldown[hit_key] = now
			var side := signf(cart.to_local(w).x)
			if bump.kind == "pothole":
				passengers.rattle()
				deliveries.jostle(0.25 + speed * 0.08)
				_roll_speed += side * (20.0 + speed * 8.0) * harm
				_cart_speed *= 0.85
				shop.damage((1.0 + speed * 0.8) * harm)
				Sfx.play("thud", 0.0)
				hud.flash_damage(0.15 + speed * 0.02)
				if speed > 2.5 and randf() < PUNCTURE_RISK[shop.wheel_level] * clampf(speed / 4.0, 0.3, 1.5):
					_puncture(wheel_index)
				elif speed > 4.5 and randf() < 0.6:
					_knock_off_prop()
				else:
					hud.say("Lubak! Pothole. Cart condition %d%%" % roundi(shop.condition), 2.0)
			else:
				_roll_speed += side * 6.0
				Sfx.play("rattle", -6.0)
	if on_rough:
		# Slow over rough road is only noise. Speeding over it wears the cart.
		var speeding := speed > ROUGH_SAFE_SPEED
		_rough_time -= get_physics_process_delta_time()
		_roll_speed += randf_range(-1, 1) * speed * (1.5 if speeding else 0.25)
		if speeding:
			_cart_speed = move_toward(_cart_speed, 0.0, 0.8 * get_physics_process_delta_time())
		if _rough_time <= 0.0:
			_rough_time = 0.18
			Sfx.play("rattle", -10.0, randf_range(0.8, 1.2))
			if speeding:
				shop.damage(0.12 * (speed - ROUGH_SAFE_SPEED + 1.0) * harm)
				deliveries.jostle(0.05)


func _update_cart_body(delta: float) -> void:
	# Keep the wheels on whatever the cart stands on (road, yard pad, sidewalk).
	var ground := ground_y(cart.global_position)
	if absf(ground - cart.position.y) > 0.06 and absf(_cart_speed) > 0.8:
		# Up or down a curb: a jolt and a rattle.
		_roll_speed += randf_range(-1.0, 1.0) * 12.0
		Sfx.play("rattle", -6.0)
		shop.damage(0.3)
		deliveries.jostle(0.12)
	cart.position.y = lerpf(cart.position.y, ground, 0.5)
	# Spring that pulls the deck tilt back to level.
	_roll_speed += (-40.0 * _roll - 7.0 * _roll_speed) * delta
	_roll = clampf(_roll + _roll_speed * delta, -MAX_ROLL * 1.6, MAX_ROLL * 1.6)
	if _deck:
		_deck.rotation.z = deg_to_rad(_roll)
	var radius := MeshKit.wheel_radius(shop.wheel_level)
	var turn := _cart_speed * delta / radius
	_rear_angle -= turn
	for wheel in get_tree().get_nodes_in_group("wheel"):
		if _cart_model and _cart_model.is_ancestor_of(wheel):
			wheel.rotation.x -= turn
	for steer in get_tree().get_nodes_in_group("steer"):
		if _cart_model and _cart_model.is_ancestor_of(steer):
			steer.rotation.y = _steer
	for fan in get_tree().get_nodes_in_group("spin"):
		fan.rotation.z += delta * 8.0
	for i in _tire_mounts.size():
		MeshKit.squash_tire(_tire_mounts[i], shop.tires[i])
	# The steering wheel turns with the front wheels (3 turns per wheel
	# angle, like a real steering box), and the fixed-gear pedals turn with
	# the rear axle: forward when rolling forward, backward in reverse.
	if _steering_spin:
		_steering_spin.rotation.z = _steer * 3.0
	if _crank:
		_crank.rotation.x = _rear_angle * shop.crank_ratio()
	_move_chain(turn * 0.08)
	_pose_driver()


## Slides the chain links around their loop by `distance` metres.
func _move_chain(distance: float) -> void:
	if _chain == null or _chain_path.size() < 2:
		return
	var total: float = _chain_lengths.back()
	# The top run moves toward the front when the cart rolls forward.
	_chain_phase = fposmod(_chain_phase - distance, total)
	var links := _chain.get_child_count()
	var seg := 0
	for k in links:
		var d := fposmod(_chain_phase + total * k / links, total)
		while seg > 0 and _chain_lengths[seg] > d:
			seg -= 1
		while _chain_lengths[seg + 1] < d:
			seg += 1
		var a := _chain_path[seg]
		var b := _chain_path[(seg + 1) % _chain_path.size()]
		var t := (d - _chain_lengths[seg]) / maxf(_chain_lengths[seg + 1] - _chain_lengths[seg], 0.0001)
		var link: Node3D = _chain.get_child(k)
		link.position = a.lerp(b, t)
		if a.distance_squared_to(b) > 0.000001:
			link.basis = Basis.looking_at(b - a, Vector3.RIGHT)


## Bends the rider's arms to the steering wheel and legs to the pedals.
func _pose_driver() -> void:
	if _driver and _driver.visible:
		MeshKit.pose_driver(_deck, _driver, _crank, _steering_spin, _steer)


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
		if node is Person and absf(local.x) < 1.6 and absf(local.z) < 2.7 and node.knock_down(cart.global_position, speed * 0.3):
			Sfx.play("aww", 0.0, randf_range(0.85, 1.2))
			Sfx.play("thud", -4.0)
			_cart_speed *= 0.7
			shop.damage(1.5)
			deliveries.jostle(0.2)
			hud.say("Aray! Watch where you're driving!", 2.5)
		elif node is Critter and local.length() < 4.5:
			node.scare(cart.global_position)
	# Now and then, soft murmuring when you're close to people.
	_murmur_timer -= get_physics_process_delta_time()
	if _murmur_timer <= 0.0:
		_murmur_timer = randf_range(5.0, 11.0)
		if nearest < 7.0:
			Sfx.play("murmur", lerpf(-16.0, -26.0, nearest / 7.0), randf_range(0.9, 1.1))


# --- Flood and dizziness ---

func _update_flood() -> void:
	var depth := weather.depth_at(cart.global_position)
	if depth > SOAK_DEPTH and not _soaked:
		_soaked = true
		var broke := shop.soak_electrics()
		if not broke.is_empty():
			Sfx.play("pop", 0.0, 0.7)
			hud.flash_warning("Flood water got in! Your %s stopped working. Fiesta Supply can repair it." % " and ".join(broke))
	elif depth < 0.1:
		_soaked = false
	var deep := weather.flood > Weather.DANGER_DEPTH
	if not deep:
		_deep_warned = false
		return
	if depth > Weather.DANGER_DEPTH and driving:
		dismount()
		shop.damage(10.0)
		_deep_warned = false
	if not _deep_warned and not driving:
		_deep_warned = true
		_guide_on = true
		var had_passenger := passengers.riding != null
		passengers.clear()
		Sfx.play("whistle", -4.0)
		hud.say("DANGER! The flood is too deep. Leave the cart%s and walk home. Follow the arrow." % (": your passenger is wading home too" if had_passenger else ""), 8.0)


## After a night without sleep the world sways and your feet wander.
func _update_dizziness() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	hud.dizzy = 1.0 if shop.dizzy else 0.0
	if not shop.dizzy:
		camera.fov = 75.0
		return
	head.rotation.z += sin(t * 1.3) * 0.07
	camera.fov = 75.0 + sin(t * 2.1) * 6.0
	if driving:
		chase.rotate_object_local(Vector3.FORWARD, sin(t * 1.3) * 0.06)


# --- Voices ---

## Now and then someone nearby chats as they go by.
func _update_voices(delta: float) -> void:
	_talk_in -= delta
	if _talk_in > 0.0:
		return
	_talk_in = randf_range(2.5, 6.0)
	var near: Array[Person] = []
	for node in _people:
		if node is Person and node.down <= 0.0 and node.is_inside_tree() and node.global_position.distance_to(player.global_position) < 22.0:
			near.append(node)
	if near.is_empty():
		return
	var speaker: Person = near[randi() % near.size()]
	var voice := absi(speaker.get_instance_id()) % 4
	Sfx.play_at("talk%d" % voice, speaker.global_position + Vector3(0, 1.6, 0), -12.0, randf_range(0.94, 1.06))


## A walker you're blocking says "Excuse me po!" with a speech bubble.
func _on_person_blocked(person: Person) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var id := person.get_instance_id()
	if now - float(_excused.get(id, -100.0)) < 6.0 or person.global_position.distance_to(player.global_position) > 2.5:
		return
	_excused[id] = now
	Sfx.play_at("excuse", person.global_position + Vector3(0, 1.6, 0), -2.0, 0.7 + float(absi(id) % 5) * 0.1)
	var bubble := Label3D.new()
	bubble.text = ["Excuse me po!", "Makikiraan po!", "Excuse me!"][absi(id) % 3]
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font = Fonts.body()
	bubble.font_size = 48
	bubble.pixel_size = 0.004
	bubble.outline_size = 12
	bubble.modulate = Color(1, 0.97, 0.85)
	bubble.position = Vector3(0, 2.25, 0)
	bubble.no_depth_test = true
	person.add_child(bubble)
	var fade := create_tween()
	fade.tween_interval(1.6)
	fade.tween_property(bubble, "modulate:a", 0.0, 0.5)
	fade.tween_callback(bubble.queue_free)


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
			# Shrink big things to fit your hand, and hold them low at the
			# bottom corner so tall items don't block the view.
			var size := MeshKit.bounds(_view_item)
			var biggest := maxf(size.size.y, maxf(size.size.x, size.size.z))
			var fit := (0.3 if tool_name == "" else 0.2) / maxf(biggest, 0.05)
			_view_item.rotation.y = 0.5
			_view_item.scale = Vector3.ONE * fit
			var hold := Vector3(0.34, -0.5, -0.72) if tool_name == "" else Vector3(-0.4, -0.56, -0.7)
			var grip := Vector3(size.get_center().x, size.position.y, size.get_center().z)
			_view_item.position = hold - _view_item.basis * grip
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
		var aimed: SlotDef = aim.slot
		key = "%s|%s|%s|%s" % [item.scrap.id, aimed.id, shop.placement_problem(aimed) == "", shop.size_code()]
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
	_ghost = MeshKit.part(slot, {"scrap": item.scrap}, shop.wheels_on, shop.size_code())
	_apply_material(_ghost, Mats.ghost(ok))
	cart.add_child(_ghost)
	for other in shop.grid.chassis.slots:
		if shop.placement_problem(other) == "":
			var ring := MeshKit.ring(_slot_markers, 0.22, 0.17, Mats.ghost(true), Vector3.ZERO)
			var at := MeshKit.aim_point(other, shop.wheels_on, shop.size_code()) if other.socket == SlotDef.Socket.PANEL else MeshKit.mount_point(other, shop.wheels_on, shop.size_code()) + Vector3(0, 0.04, 0)
			ring.global_position = cart.to_global(at)
			if other.socket == SlotDef.Socket.PANEL and other.local_pos.y < 1.5:
				ring.rotation = Vector3(PI / 2.0, 0, 0) if absf(other.local_pos.x) < 0.5 else Vector3(0, 0, PI / 2.0)
				ring.rotation.y += cart.rotation.y


func _apply_material(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is Label3D:
		node.visible = false
	for child in node.get_children():
		_apply_material(child, mat)


## The job the arrow and the map line point to: a rescue first, then a
## delivery, then a passenger. Null when there's none.
func _active_job() -> Node3D:
	for worker: Node3D in [rescue, deliveries, passengers]:
		if worker.target() != Vector3.INF:
			return worker
	return null


func _update_hud() -> void:
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	var h := int(shop.hour) % 24
	var m := floori(fmod(shop.hour, 1.0) * 6.0) * 10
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
	if shop.no_curfew():
		hud.objective.text += "\nFiesta night: no curfew!"
	if shop.permit_wait > 0.0:
		hud.objective.text += "\nPermit processing: %s" % _clock_text(shop.permit_wait)
	elif shop.permit_ready():
		hud.objective.text += "\nPermit ready at the barangay hall!"
	if passengers.riding:
		hud.objective.text += "\nPassenger aboard: fare PHP %d" % passengers.fare
	if deliveries.active():
		hud.objective.text += "\nDelivery: %s for %s%s" % [Deliveries._goods(deliveries.job.kind, deliveries.job.aboard), deliveries.job.place,
			"  (ice melting!)" if deliveries.freshness() < 0.99 else ""]
	if rescue.active():
		hud.objective.text += "\nFlood rescue: %s (PHP %d)" % ["take them to the barangay hall" if rescue.riding else "pick up your neighbour", rescue.fare]
	if not repairs.queue.is_empty():
		hud.objective.text += "\n%d waiting at your repair stall" % repairs.queue.size()
	if market.open:
		hud.objective.text += "\nThe night market is open!"
	var saving := shop.current_goal()
	if saving != "":
		hud.objective.text += "\nSaving for: %s  PHP %d / %d" % [Workshop.GOALS[saving].name, mini(shop.money, shop.goal_price(saving)), shop.goal_price(saving)]
	var combos: PackedStringArray = []
	for synergy in Catalog.SYNERGIES:
		if synergy.id in stats.active_synergies:
			combos.append(synergy.display_name)
	var decorations := 0
	var walls := 0
	var wall_slots := 0
	for slot in shop.grid.chassis.slots:
		var filled := not shop.grid.placement(slot.id).is_empty()
		if slot.socket == SlotDef.Socket.PANEL:
			wall_slots += 1
			walls += int(filled)
		else:
			decorations += int(filled)
	var wheel_name: String = Catalog.WHEEL_NAMES[shop.wheel_level]
	if shop.rims != &"":
		wheel_name += " (%s)" % Catalog.find(shop.rims).display_name.get_slice(" (", 0)
	var tire_text := "Tires %s psi%s" % [" ".join(PackedStringArray([0, 1, 2, 3].map(func(i: int) -> String: return str(shop.tire_psi(i))))),
		"  FLAT!" if shop.punctures() > 0 or [0, 1, 2, 3].any(shop.is_flat) else ""]
	hud.stats.text = "Your Karosa%s\nParts %d/%d   Walls %d/%d   Mass %.0f kg\nHeight %.1f m%s   Hype %d\nWheels: %s%s\n%s%s%s" % [
		"  (float shell)" if shop.covered else "", decorations, shop.grid.chassis.slots.size() - wall_slots, walls, wall_slots, stats.total_mass, stats.height,
		"  TOO TALL!" if stats.over_clearance else "", stats.hype,
		wheel_name if shop.wheels_on else "OFF", "   Horn" if shop.horn != &"" else "", tire_text,
		"\nChassis longer %d/%d, wider %d/%d" % [shop.chassis_level, Workshop.MAX_CHASSIS, shop.width_level, Workshop.MAX_WIDTH] if shop.size_code() > 0 else "",
		"\nCombos: " + ", ".join(combos) if combos else ""]
	if shop.motor != &"":
		hud.stats.text += "\nE-bike motor: %s" % ("BROKEN" if shop.motor_broken else "solar BROKEN" if shop.solar_broken else "on" if shop.motor_power() else "needs a solar panel")
	if shop.licensed:
		hud.stats.text += "\nKarosa permit, plate %s" % shop.plate
	if shop.gear > 0:
		hud.stats.text += "\n%s" % shop.gear_name()
	if shop.float_chassis:
		hud.stats.text += "\nRoofed float chassis"
	hud.stats.text += "\nBrakes: %s" % shop.brake_name()
	if shop.headlight:
		hud.stats.text += "\nHeadlight: %s" % ("needs a Karosa Battery" if not shop.cart_battery else "%d%% battery%s" % [roundi(shop.cart_charge), ", ON" if headlight_on else ""])
	if shop.bent_axle:
		hud.stats.text += "\nBENT AXLE: straighten it at the saw bench"
	if shop.karosa_name != "":
		hud.stats.text = hud.stats.text.replace("Your Karosa", "\"%s\" (%s)" % [shop.karosa_name, shop.team_name])
	hud.set_condition(shop.condition)
	var sky_line := ""
	if weather.flood > 0.03:
		sky_line = "\nFLOOD! Water %d cm deep" % roundi(weather.flood * 100.0)
	elif weather.rain > 0.05:
		sky_line = "\n%s" % ("Storm: heavy rain and wind" if weather.kind == Weather.Kind.STORM else "Raining")
	hud.carry.text = "Sako %.1f/%.0f kg (about PHP %d)\nFlashlight %d%%%s  (%d spare)%s" % [shop.sack_weight(), Workshop.SACK_CAPACITY, shop.recyclables_value(),
		roundi(shop.flashlight_charge), " ON" if _torch_on else "", shop.batteries, sky_line]
	var me := cart.global_position if driving else player.global_position
	var to_home := Town.HOUSE - me
	var facing := cart.rotation.y if driving else player.rotation.y
	var worker := _active_job()
	var job: Vector3 = worker.target() if worker else Vector3.INF
	if job != Vector3.INF:
		# The arrow follows the streets to the passenger, store or drop-off.
		var to_next: Vector3 = worker.next_point(me) - me
		var goal_name: String = ("Drop-off" if passengers.riding else "Passenger") if worker == passengers else worker.label()
		hud.set_home_arrow(true, wrapf(atan2(to_next.x, -to_next.z) + facing, -PI, PI), Vector2(job.x - me.x, job.z - me.z).length(), goal_name)
	else:
		hud.set_home_arrow(_guide_on, wrapf(atan2(to_home.x, -to_home.z) + facing, -PI, PI), Vector2(to_home.x, to_home.z).length())
	var tint: Array = DayNight.map_tint(shop.hour)
	for map: Hud.TownMap in [hud.minimap, hud.map]:
		map.route = worker.route if worker else PackedVector3Array()
		map.job = job
		map.time_tint = tint[0]
		map.time_name = tint[1]
		if map.visible:
			map.player_pos = cart.global_position if driving else player.global_position
			map.player_yaw = cart.rotation.y if driving else player.rotation.y
			map.cart_pos = cart.global_position
			map.queue_redraw()


# --- Multiplayer ---

func _net_step(delta: float) -> void:
	if not Net.on():
		return
	var net := Net.instance
	net.tick(delta, player.global_position, player.rotation.y, driving)
	if net.hosting:
		_clock_share -= delta
		if _clock_share <= 0.0:
			_clock_share = 2.0
			net.share_clock(shop.hour, shop.day)
	# Someone else drives: the karosa follows them.
	var other_driver := net.driver_id != 0 and net.driver_id != net.me()
	if other_driver and not driving and not net.cart_pose.is_empty():
		var k := clampf(10.0 * delta, 0.0, 1.0)
		cart.global_position = cart.global_position.lerp(net.cart_pose.pos, k)
		cart.rotation.y = lerp_angle(cart.rotation.y, net.cart_pose.yaw, k)
		_cart_speed = net.cart_pose.speed
		_steer = net.cart_pose.steer
	if _driver:
		_driver.visible = driving or other_driver
	# In a seat: ride along, looking out from the seat.
	var seat := net.my_seat()
	if seat >= 0:
		player.velocity = Vector3.ZERO
		player.global_position = cart.to_global(Net.SEATS[seat] + Vector3(0, MeshKit.deck_height(shop.wheels_on) - 1.0, 0))
	# Up from bed: not sleeping any more.
	var me: Dictionary = net.players.get(net.me(), {})
	if me.get("in_bed", false) and player.global_position.distance_to(Town.BED) > 3.5:
		net.set_bed(false)
	_update_avatars(delta)


func _refresh_avatars() -> void:
	if not Net.on():
		return
	for id: int in _avatars.keys():
		if not Net.instance.players.has(id):
			net_player_left(id)


func _update_avatars(delta: float) -> void:
	var net := Net.instance
	for id: int in net.players:
		if id == net.me():
			continue
		var info: Dictionary = net.players[id]
		if not _avatars.has(id):
			var rng := RandomNumberGenerator.new()
			rng.seed = id
			var fresh := Person.create(rng, Person.Mood.WALK, false, info.outfit)
			fresh.name = "Player%d" % id
			var tag := MeshKit.text(fresh, info.name, Vector3(0, 2.25, 0), 0.006, Color(1, 0.95, 0.5))
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.outline_size = 8
			add_child(fresh)
			_avatars[id] = fresh
		var avatar: Person = _avatars[id]
		avatar.visible = not info.get("driving", false)
		var seat: int = info.get("seat", -1)
		if seat >= 0:
			avatar.mood = Person.Mood.SIT
			avatar.global_position = cart.to_global(Net.SEATS[seat] + Vector3(0, MeshKit.deck_height(shop.wheels_on) - 0.45, 0))
			avatar.rotation.y = cart.rotation.y
			continue
		var target: Vector3 = info.get("pos", avatar.global_position)
		var moving := avatar.global_position.distance_to(target) > 0.05
		avatar.mood = Person.Mood.WALK
		avatar.marching = moving
		avatar.global_position = avatar.global_position.lerp(Vector3(target.x, target.y - 0.0, target.z), clampf(12.0 * delta, 0.0, 1.0))
		avatar.rotation.y = lerp_angle(avatar.rotation.y, float(info.get("yaw", 0.0)), clampf(10.0 * delta, 0.0, 1.0))


func net_player_left(id: int) -> void:
	if _avatars.has(id):
		(_avatars[id] as Node).queue_free()
		_avatars.erase(id)
		hud.say("A player left the game.", 3.0)


func net_outfit(id: int) -> void:
	net_player_left(id)


func net_cart_changed(data: Dictionary) -> void:
	_net_applying = true
	Net.apply_cart(shop, data)
	refresh_cart()
	_net_applying = false


func net_message(text: String) -> void:
	Sfx.play("cash")
	hud.say(text, 4.0)


## Another player picked something up: it's gone here too.
func net_taken(id: String, pos: Vector3, daily: int) -> void:
	for root: Node in [_scrap_root, _dropped_root]:
		for node in root.get_children():
			if not node is Node3D or not node.has_meta("scrap"):
				continue
			var same_daily := daily >= 0 and int(node.get_meta("daily", -2)) == daily
			var same_spot := String((node.get_meta("scrap") as ScrapDef).id) == id and (node as Node3D).global_position.distance_to(pos) < 0.8
			if same_daily or same_spot:
				if node.has_meta("daily"):
					_taken.append(int(node.get_meta("daily")))
				node.queue_free()
				_refresh_map_scraps.call_deferred()
				return
