extends SceneTree
## Run: godot --headless --script res://tests/run_tests.gd

var _failures := 0


func _init() -> void:
	var chassis: ChassisDef = load("res://data/chassis/starter.tres")
	var drum: ScrapDef = load("res://data/scraps/tin_drum.tres")
	var flower: ScrapDef = load("res://data/scraps/paper_flower.tres")
	var tarp: ScrapDef = load("res://data/scraps/tarpaulin.tres")
	var arch: ScrapDef = load("res://data/scraps/bamboo_arch.tres")
	var wheels: ScrapDef = load("res://data/scraps/tricycle_wheels.tres")
	var garden: SynergyDef = load("res://data/synergies/flower_garden.tres")
	var grid := SlotGrid.new(chassis)

	var empty := StatCalculator.calculate(grid)
	_check(chassis.slots.size() == 32, "starter has 19 decoration spots, 7 wall and roof spots, 2 mirror mounts and 4 flower boxes")
	_check(empty.total_mass == 120.0 and empty.com.is_equal_approx(chassis.base_com), "empty chassis stats")
	_check(not grid.place(&"roof_front", drum), "rejects scrap over the slot mass cap")
	_check(not grid.place(&"roof_front", arch), "roof only takes light items")
	_check(not grid.place(&"deck_mid_left", wheels), "upgrades are not decorations")
	_check(not grid.place(&"nope", drum), "rejects unknown slot")
	for slot in chassis.slots:
		var under_wheel := absf(absf(slot.local_pos.z) - 1.4) < 0.3 and absf(slot.local_pos.x) > 0.9 and slot.local_pos.y < 1.0
		_check(not under_wheel, "%s is clear of the wheels" % slot.id)

	_check(grid.place(&"side_left", drum), "places drum")
	var one := StatCalculator.calculate(grid)
	var slot := grid.find_slot(&"side_left")
	var expected := (chassis.base_com * 120.0 + (slot.local_pos + drum.com_offset) * 18.0) / 138.0
	_check(one.com.is_equal_approx(expected), "weighted CoM")
	_check(is_equal_approx(one.height, slot.local_pos.y + drum.height_add), "height includes height_add")
	_check(one.tip_angle_deg < empty.tip_angle_deg, "off-center load lowers tip angle")

	grid.remove(&"side_left")
	for slot_id: StringName in [&"roof_front", &"front", &"tail"]:
		grid.place(slot_id, flower, SlotGrid.State.PAINTED_LIT, Color.RED)
	var lit := StatCalculator.calculate(grid, [garden])
	_check(lit.hype == 60, "state multiplier plus synergy bonus")
	_check(lit.active_synergies == [&"flower_garden"], "synergy active")
	_check(not lit.over_clearance, "flower roof fits clearance")
	_check(grid.placement(&"front").tint == Color.RED, "paint colour is stored")
	grid.place(&"roof_rear", tarp)
	_check(StatCalculator.calculate(grid).over_clearance, "tarpaulin on the roof is too tall for the derby")

	var shop := Workshop.new(SlotGrid.new(chassis))
	for i in Workshop.BACKPACK_SIZE:
		shop.pick_up(flower)
	_check(shop.is_full() and not shop.pick_up(flower), "backpack has a limit")
	_check(not shop.paint(Color.RED), "must saw before painting")
	_check(shop.trim() and shop.paint(Color.BLUE) and shop.held().tint == Color.BLUE, "saw then paint")
	_check(shop.attach(&"roof_front") and shop.part_count() == 1, "attach held item")
	shop.drop_held()
	shop.pick_up(wheels)
	_check(shop.fit_upgrade() and shop.wheel_level == 1, "tricycle wheel upgrade")
	_check(JudgeScore.rate(shop.grid).Craftsmanship == 10, "fully finished parts max craftsmanship")

	var bote: ScrapDef = load("res://data/scraps/plastik.tres")
	var bakal: ScrapDef = load("res://data/scraps/bakal.tres")
	var karton: ScrapDef = load("res://data/scraps/karton.tres")
	var orchids: ScrapDef = load("res://data/scraps/orchids.tres")
	var shell: ScrapDef = load("res://data/scraps/float_shell.tres")
	var money := Workshop.new(SlotGrid.new(chassis))
	money.pick_up(bote)
	money.pick_up(bakal)
	money.pick_up(flower)
	money.select(0)
	_check(money.placement_problem(chassis.slots[4]).begins_with("Sell"), "recyclables can't go on the cart")
	_check(not money.trim(), "recyclables can't be sawn")
	money.backpack.clear()
	money.pick_up(flower)
	_check(money.add_to_sack(bakal, 2.0, 1.0) and money.add_to_sack(karton, 1.0, 0.5), "recyclables go in the sako")
	_check(is_equal_approx(money.sack_weight(), 3.0), "sako tracks weight")
	_check(money.recyclables_value() == 32, "priced by kilo and condition (2 kg bakal P28 + worn karton P4)")
	_check(not money.add_to_sack(bakal, Workshop.SACK_CAPACITY, 1.0), "the sako has a weight limit")
	_check(money.sell_recyclables() == 32 and money.money == Workshop.START_MONEY + 32 and money.sack.is_empty() and money.backpack.size() == 1, "selling the sako pays and empties it")
	for i in 30:
		money.add_to_sack(bote, 0.06, 1.0)
	_check(money.recyclables_value() >= 50 and money.recyclables_value() <= 60, "30 plastic bottles pay about PHP 54")
	money.lose_items()
	_check(money.sack.is_empty() and money.backpack.is_empty(), "losing items empties backpack and sako")
	money.pick_up(flower)
	var batteries := money.batteries
	money.money = Workshop.START_MONEY + 32
	_check(money.buy_problem(orchids).begins_with("Not enough"), "can't buy without money")
	money.money = 500
	_check(money.buy(orchids) and money.money == 380 and money.held().state == SlotGrid.State.PAINTED_LIT, "bought flowers are ready to use")
	money.buy(shell)
	_check(money.fit_upgrade() and money.covered, "body shell encloses the cart")
	_check(money.buy_problem(shell) != "", "only one body shell")
	money.covered = false
	money.money = 1000
	money.buy(shell)
	_check(money.buy_problem(shell) != "", "can't buy a second shell while one is in the backpack")
	money.covered = true
	_check(Workshop.prize(1, 30) > Workshop.prize(3, 30), "1st place pays more than 3rd")
	money.money = 100
	_check(money.buy(Catalog.BATTERY) and money.batteries == batteries + 1 and money.money == 75, "batteries go to the flashlight, not the backpack")
	money.flashlight_charge = 0.1
	money.batteries = 1
	_check(money.use_flashlight(1.0) and money.batteries == 0 and money.flashlight_charge > 99.0, "a spare battery swaps in when one runs out")
	money.flashlight_charge = 0.1
	_check(not money.use_flashlight(1.0), "no light without batteries")
	var rng2 := RandomNumberGenerator.new()
	var recycled := 0
	for i in 200:
		if Catalog.is_recyclable(Catalog.random_scrap(rng2, 1.0)):
			recycled += 1
	_check(recycled == 0, "decorations and recyclables spawn separately")
	_check(Workshop.new(null, 2).scraps_per_day() > Workshop.new(null, 7).scraps_per_day(), "short deadlines spawn more scrap")
	_check(Workshop.new(null, 2).luck() > Workshop.new(null, 7).luck(), "short deadlines find rarer scrap")
	_check(Workshop.new(null, 1).parade_day == 2 and Workshop.new(null, 99).parade_day == 7, "deadline is 2 to 7 days")
	money.damage(30.0)
	_check(money.repair_needed() and is_equal_approx(money.condition, 70.0), "cart condition wears down")
	money.money = 100
	_check(money.repair() == 15 and money.money == 85 and not money.repair_needed(), "repairing 30% damage costs PHP 15")
	money.damage(50.0)
	money.money = 10
	money.repair()
	_check(is_equal_approx(money.condition, 70.0) and money.money == 0, "with little money you repair what you can afford")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var shop_only := 0
	for i in 300:
		if Catalog.random_scrap(rng, 1.6).shop != &"":
			shop_only += 1
	_check(shop_only == 0, "shop items never spawn on the street")

	Keys.reset()
	_check(Keys.key("ride") == KEY_G, "ride is G by default")
	_check(Keys.conflict("ride", KEY_E) == "use", "a used key is refused")
	_check(Keys.conflict("perform", KEY_SPACE) == "", "perform may share Space with jump")
	Keys.bindings["ride"] = KEY_K
	_check(Keys.conflict("ride", KEY_G) == "" and Keys.key("ride") == KEY_K, "rebinding frees the old key")
	Keys.reset()
	JudgeScore.rate(money.grid, true)
	_check(JudgeScore.rate(money.grid, true).has("Floral"), "a floral judge scores flowers")

	var layout := Town.parade_layout()
	var route: Route = layout.route
	_check(route.point(0.0).is_equal_approx(Vector3(98, 0, 0)), "route starts east of home")
	_check(route.sample(route.nearest_s(Vector3(0, 0, -35))).curv == 0.0, "straight along Rizal St.")
	_check(route.point(layout.finish_s).distance_to(Vector3(-22, 0, 0)) < 1.0, "finish at the plaza")
	var turn := route.sample(Town.PARADE_START_S + 68.0 - 9.0 + 7.0)
	_check(turn.curv > 0.0, "first corner turns right")
	_check(layout.potholes.size() >= 6, "route has potholes")

	# Walls and roofs.
	var walls := Workshop.new(SlotGrid.new(chassis))
	var plywood: ScrapDef = load("res://data/scraps/plywood.tres")
	var yero: ScrapDef = load("res://data/scraps/rusty_yero.tres")
	walls.pick_up(drum)
	_check(walls.placement_problem(walls.grid.find_slot(&"panel_left_front")).begins_with("Walls and roofs"), "a drum can't be a wall")
	walls.backpack.clear()
	walls.pick_up(plywood)
	_check(walls.attach(&"panel_left_front"), "plywood makes a wall")
	walls.pick_up(yero)
	_check(walls.attach(&"panel_roof"), "a yero sheet makes a roof")
	var walled := StatCalculator.calculate(walls.grid)
	_check(walled.height < 2.5 and not walled.over_clearance, "a flat roof doesn't count as a tall prop (%.2f m)" % walled.height)
	walls.pick_up(plywood)
	_check(walls.attach(&"deck_rear_left"), "panels can still go on the deck as props")

	# Bare hands.
	var hands := Workshop.new(SlotGrid.new(chassis))
	hands.pick_up(flower)
	hands.pick_up(drum)
	hands.select(-1)
	_check(hands.bare_hands() and hands.backpack.size() == 2 and hands.drop_held().is_empty(), "bare hands keep both items in the backpack")
	hands.select(1)
	_check(hands.held().scrap == drum, "take an item back out")
	_check(hands.attach(&"side_left") and hands.detach(&"side_left") and hands.held().scrap == drum and hands.held().has("state"), "an unscrewed part comes back whole")

	# Wheels, rims and horns.
	var garage := Workshop.new(SlotGrid.new(chassis))
	garage.money = 5000
	var moto: ScrapDef = load("res://data/scraps/moto_wheels.tres")
	var car: ScrapDef = load("res://data/scraps/car_wheels.tres")
	var mags: ScrapDef = load("res://data/scraps/moto_mags.tres")
	var chrome: ScrapDef = load("res://data/scraps/car_chrome.tres")
	var horn: ScrapDef = load("res://data/scraps/electric_horn.tres")
	_check(car.price > moto.price and chrome.price > mags.price, "car wheels and car rims cost more than motorcycle ones")
	garage.buy(chrome)
	_check(garage.upgrade_problem(garage.held()).begins_with("These rims only fit car"), "car rims need car wheels")
	garage.drop_held()
	garage.buy(moto)
	_check(garage.fit_upgrade() and garage.wheel_level == 2, "motorcycle wheels fitted")
	garage.buy(mags)
	_check(garage.fit_upgrade() and garage.rims == &"moto_mags", "mags fit motorcycle wheels")
	garage.buy(car)
	_check(garage.fit_upgrade() and garage.wheel_level == 3 and garage.rims == &"", "car wheels replace the motorcycle set")
	_check(garage.backpack.any(func(i: Dictionary) -> bool: return i.scrap == moto) and garage.backpack.any(func(i: Dictionary) -> bool: return i.scrap == mags),
		"the old wheels and rims go back in the backpack")
	_check(garage.buy_problem(car) != "", "can't buy the wheels you already have")
	garage.buy(horn)
	_check(garage.horn == &"" and garage.fit_upgrade() and garage.horn == &"electric_horn", "the horn only works once fitted")

	# Tires: punctures, patching and never over-inflating.
	var tires := Workshop.new(SlotGrid.new(chassis))
	tires.money = 200
	tires.tires[1] = 0.6
	tires.puncture(2)
	for i in 30:
		tires.leak(1.0)
	_check(tires.is_flat(2) and not tires.is_flat(1), "a punctured tire goes flat")
	_check(tires.tire_factor() < 0.95, "soft tires slow the cart")
	_check(tires.patch_tires() == 30 and tires.punctures() == 0 and tires.tire_psi(2) == tires.rated_psi(), "vulcanizing patches and fills the tire")
	_check(tires.inflate_tires() == Workshop.AIR_COST and tires.tire_psi(1) == tires.rated_psi(), "pumping fills low tires")
	_check(tires.inflate_tires() == -1 and tires.tires.all(func(p: float) -> bool: return p <= 1.0), "full tires get no more air: no over-inflation")
	tires.sleep()
	_check(tires.low_tires() == 4 and tires.tires.all(func(p: float) -> bool: return p > 0.9), "tires lose a little air overnight")

	# Chassis extension.
	var big := Workshop.new(SlotGrid.new(chassis))
	big.money = 1000
	_check(big.extend_problem().begins_with("Take the wheels off"), "the chassis only extends with the wheels off")
	big.wheels_on = false
	_check(big.extend_chassis() and big.extend_chassis() and big.chassis_level == 2 and big.money == 770, "extend twice for PHP 80 and 150")
	_check(big.extend_chassis() and big.chassis_level == 3 and big.money == 470, "a third, longer step for PHP 300")
	_check(not big.extend_chassis() and big.extend_problem().contains("as long as it goes"), "and no longer, so it takes the corners")
	_check(big.widen_chassis() and big.widen_chassis() and big.width_level == 2 and big.money == 20, "widen twice for PHP 150 and 300")
	_check(not big.widen_chassis() and big.widen_problem().contains("won't fit the streets"), "and no wider, so it fits the streets")
	var widest := MeshKit.chassis_scale(big.size_code())
	_check(widest.x * 2.3 < 3.2 and widest.y * 4.3 < 6.0, "the biggest cart is under 3.2 m wide and 6 m long (%.1f x %.1f)" % [widest.x * 2.3, widest.y * 4.3])
	_check(MeshKit.chassis_scale(12).is_equal_approx(Vector2(1.15, 1.24)), "size code: length 2, width 1")
	var old_save := Workshop.from_dict({"chassis_level": 2}, chassis)
	_check(old_save.width_level == 2 and old_save.size_code() == 22, "older saves keep their wider, longer chassis")

	# Brakes, glass and the headlight.
	var rig := Workshop.new(SlotGrid.new(chassis))
	rig.money = 5000
	_check(rig.brake == 0 and rig.brake_name().contains("knees"), "a new karosa brakes with your knees (fixed gear)")
	var car_brake := Catalog.find(&"brake_car")
	_check(rig.buy_problem(car_brake).contains("car wheels"), "car brakes need car wheels")
	var disc := Catalog.find(&"brake_hydro_disc")
	_check(rig.buy(disc), "buy hydraulic disc brakes")
	rig.select(rig.backpack.size() - 1)
	_check(rig.fit_upgrade() and rig.brake == 3 and rig.brake_decel() > Workshop.BRAKES[0].decel, "fitted: they stop harder than your knees")
	for id: StringName in [&"headlight", &"taillight", &"windshield"]:
		var glass := Catalog.find(id)
		rig.money += glass.price
		rig.buy(glass)
		rig.select(rig.backpack.size() - 1)
		rig.fit_upgrade()
	_check(rig.headlight and rig.taillight and rig.windshield and not rig.headlight_ready(), "glass fitted; the headlight needs a battery")
	rig.cart_battery = true
	_check(rig.headlight_ready() and not rig.use_headlight(500.0, true, 0.0), "with a battery it shines until the charge runs out")
	rig.sleep()
	_check(rig.cart_charge == 100.0, "the battery charges at home overnight")
	var lit_cart := MeshKit.cart(rig.grid, true, 0, false, rig.cart_look())
	_check(lit_cart.find_child("Headlight", true, false) != null and lit_cart.find_child("Taillights", true, false) != null and lit_cart.find_child("Windshield", true, false) != null
		and lit_cart.find_child("Rotor", true, false) != null, "the model shows the headlight, taillights, windshield and brake rotors")
	lit_cart.free()

	# Derby damage goes to the save: loose parts and a wreck.
	var crash := Workshop.new(SlotGrid.new(chassis))
	crash.grid.place(&"front", flower, SlotGrid.State.TRIMMED)
	crash.grid.place(&"panel_left_front", Catalog.find(&"plywood"), SlotGrid.State.TRIMMED)
	crash.grid.place(&"tail", Catalog.find(&"chrome_mirror"), SlotGrid.State.TRIMMED)
	crash.windshield = true
	var shake_rng := RandomNumberGenerator.new()
	_check(crash.shake_loose(1, shake_rng).size() == 1 and crash.wreck.size() == 1 and crash.part_count() == 2, "a hard landing shakes one part loose")
	crash.wreck_karosa()
	_check(crash.part_count() == 0 and not crash.wheels_on and crash.bent_axle and not crash.windshield, "a wreck: every part off, wheels off, axle bent")
	var shards := crash.wreck.filter(func(item: Dictionary) -> bool: return item.scrap.id in [&"broken_mirror", &"shattered_glass"]).size()
	_check(crash.wreck.size() == 4 and shards >= 2, "everything waits at the shelter, the glass shattered (%d pieces)" % crash.wreck.size())
	var crash_copy := Workshop.from_dict(JSON.parse_string(JSON.stringify(crash.to_dict())), chassis)
	_check(crash_copy.wreck.size() == 4 and crash_copy.bent_axle, "the wreck is saved")
	_check(crash.repair_cost() >= Workshop.AXLE_COST, "straightening the axle costs extra")
	_check(crash.register_names("Bituin", "Team Araw") and not crash.register_names("Other", "Name") and crash.karosa_name == "Bituin", "karosa and team names are permanent")

	# Saving and loading.
	garage.grid.place(&"front", flower, SlotGrid.State.PAINTED_LIT, Color.RED)
	garage.select(-1)
	garage.chassis_level = 1
	garage.add_to_sack(bakal, 1.5, 0.8)
	var copy := Workshop.from_dict(JSON.parse_string(JSON.stringify(garage.to_dict())), chassis)
	_check(copy.money == garage.money and copy.wheel_level == 3 and copy.horn == &"electric_horn" and copy.chassis_level == 1, "save keeps money, wheels, horn and chassis")
	_check(copy.grid.placement(&"front").scrap == flower and copy.grid.placement(&"front").tint.is_equal_approx(Color.RED), "save keeps parts and paint")
	_check(copy.backpack.size() == garage.backpack.size() and copy.selected == -1 and is_equal_approx(copy.sack_weight(), 1.5), "save keeps the backpack and sako")
	SaveGame.path = "user://test_save.json"
	RunState.workshop = garage
	_check(RunState.save({"player": [1, 0, 2, 0.5]}) and RunState.load_saved() and RunState.workshop.money == garage.money and RunState.world_state.player[2] == 2, "save file round trip")
	SaveGame.erase()
	_check(not SaveGame.exists(), "save can be deleted")
	RunState.reset()

	# Shops change their stock.
	var junk_days := {}
	var flower_days := {}
	for day in 6:
		junk_days[str(Catalog.stock("junk", day))] = true
		flower_days[str(Catalog.stock("flowers", day))] = true
	_check(junk_days.size() > 1 and flower_days.size() > 1, "junk and flower shop stock changes day to day")
	_check(Catalog.stock("junk", 3) == Catalog.stock("junk", 3), "the same day always has the same stock")
	_check(Catalog.SHOPS.flowers.size() >= 10 and Catalog.stock("flowers", 0).size() == Catalog.SHOP_SLOTS.flowers, "a dozen kinds of flowers, six on the shelf")
	_check(Catalog.SHOPS.supply.has(horn) and Catalog.SHOPS.junk.has(load("res://data/scraps/jeep_horn.tres")), "horns at Fiesta Supply and sometimes at the junk shop")

	# Weather.
	var kinds := {}
	for day in 60:
		kinds[Weather.plan(day, 0, 7).kind] = true
	_check(kinds.size() == 3, "days can be clear, rainy or stormy")
	_check(Weather.FLOOD_DEPTH >= MeshKit.wheel_radius(0) * 0.9, "a full flood reaches half a wheel (%.2f m)" % Weather.FLOOD_DEPTH)

	# Every shop restocks daily, a few of each item.
	var supply_days := {}
	var always_batteries := true
	for day in 8:
		var goods := Catalog.stock("supply", day)
		supply_days[str(goods)] = true
		always_batteries = always_batteries and Catalog.BATTERY in goods
	_check(supply_days.size() > 1 and always_batteries, "Fiesta Supply changes daily but always has batteries")
	_check(Catalog.stock("wheels", 1).size() == Catalog.SHOP_SLOTS.wheels, "the tire shop shows %d items a day" % Catalog.SHOP_SLOTS.wheels)
	var counts := {}
	for day in 10:
		counts[Catalog.stock_count("junk", horn, day)] = true
	_check(counts.size() > 1 and counts.keys().all(func(n: int) -> bool: return n >= 1 and n <= 4), "stock per item is random, 1 to 4")
	_check(Catalog.stock_count("supply", shell, 3) == 1, "only one body shell a day")
	var day_song := Sfx.render_music("day")
	_check(day_song.data.size() / 2.0 / Sfx.RATE > 30.0 and day_song.loop_mode == AudioStreamWAV.LOOP_FORWARD, "the background song is over 30 s and loops")

	# Patch price grows with the wheel size.
	var prices := []
	for level in 4:
		var w := Workshop.new(SlotGrid.new(chassis))
		w.wheel_level = level
		prices.append(w.patch_price())
	_check(prices == [30, 35, 45, 60], "patching: PHP 30 bicycle, 35 tricycle, 45 motorcycle, 60 car")

	# Permit and sofa.
	var cab := Workshop.new(SlotGrid.new(chassis))
	cab.grid.place(&"deck_rear_left", flower)
	var fees := {}
	for d in range(1, 8):
		cab.day = d
		fees[cab.permit_fee()] = true
	cab.day = 1
	_check(fees.keys().all(func(f: int) -> bool: return f >= 100 and f <= 200 and f % 10 == 0) and fees.size() > 1, "the permit fee is PHP 100 to 200 and changes by day")
	_check(not cab.file_permit(150.0) and cab.permit_problem().begins_with("The filing fee"), "no permit without the fee (you start with PHP %d)" % Workshop.START_MONEY)
	cab.money = 500
	var fee := cab.permit_fee()
	_check(cab.file_permit(150.0) and cab.money == 500 - fee and not cab.file_permit(150.0) and not cab.claim_permit("Pat"), "a permit is filed once, costs PHP %d and takes time" % fee)
	cab.tick_permit(149.0)
	_check(not cab.permit_ready(), "not ready before the time is up")
	_check(cab.tick_permit(2.0) and cab.permit_ready() and not cab.claim_permit("  "), "ready, but it needs a signature")
	_check(cab.claim_permit("Patrick") and cab.licensed and cab.plate.begins_with("BK-"), "signing gives a new plate")
	_check(cab.grid.placement(&"deck_rear_left").is_empty() and cab.backpack.size() == 1, "the sofa moves rear decorations to the backpack")
	_check(cab.placement_problem(cab.grid.find_slot(&"deck_rear_left")) == "The passenger sofa is here.", "nothing goes where the sofa is")
	_check(cab.placement_problem(cab.grid.find_slot(&"side_left")) == "", "decorations still go beside the sofa")

	# Mirrors and the electric drive.
	var ride := Workshop.new(SlotGrid.new(chassis))
	ride.money = 5000
	var mirror: ScrapDef = load("res://data/scraps/cracked_mirror.tres")
	var motor: ScrapDef = load("res://data/scraps/ebike_motor.tres")
	var motor_wp: ScrapDef = load("res://data/scraps/ebike_motor_wp.tres")
	var solar: ScrapDef = load("res://data/scraps/solar_panel.tres")
	ride.pick_up(flower)
	_check(ride.placement_problem(ride.grid.find_slot(&"mirror_left")) == "Only a side mirror goes here.", "mirror mounts take only mirrors")
	ride.backpack.clear()
	ride.pick_up(mirror)
	_check(ride.attach(&"mirror_left") and mirror in Catalog.STREET, "a cracked mirror from the street fits the mount")
	ride.pick_up(motor)
	_check(ride.upgrade_problem(ride.held()).begins_with("Mount a solar panel"), "the motor needs a solar panel first")
	ride.backpack.clear()
	ride.pick_up(solar)
	ride.attach(&"side_left")
	ride.pick_up(motor)
	_check(ride.fit_upgrade() and ride.motor_power(), "motor plus solar panel gives power")
	_check(motor.price >= 800 and motor_wp.price > motor.price, "motors are costly, waterproof costs more")
	_check(ride.soak_electrics(0.0).size() == 2 and not ride.motor_power(), "a flood can break an unprotected motor and panel")
	_check(ride.repair_electrics() and ride.motor_power() and ride.money == 5000 - 300, "Fiesta Supply repairs them")
	ride.sealed = true
	_check(ride.soak_electrics(0.5).is_empty() and ride.soak_electrics(0.1).size() == 2, "a seal helps but does not guarantee")
	ride.motor_broken = false
	ride.solar_broken = false
	ride.motor = &"ebike_motor_wp"
	ride.grid.place(&"side_left", load("res://data/scraps/solar_panel_wp.tres"))
	_check(ride.soak_electrics(0.0).is_empty(), "waterproof versions never break")
	_check([&"wheel_racing", &"wheel_ship", &"wheel_chrome"].all(func(id: StringName) -> bool: return Catalog.SHOPS.wheels.has(Catalog.find(id))), "three steering wheel designs at the tire shop")

	# Selling old things.
	var seller := Workshop.new(SlotGrid.new(chassis))
	seller.pick_up(drum)
	seller.pick_up(flower)
	seller.add_to_sack(bakal, 2.0)
	var got := seller.sell_items([0], true)
	_check(got == Workshop.resale_value(drum) + 28 and seller.backpack.size() == 1 and seller.sack.is_empty(), "Mang Berto buys only what you tick")
	var no_profit := Catalog.STREET.all(func(x: ScrapDef) -> bool: return Workshop.resale_value(x) <= ceili(x.mass * 1.15 * Catalog.PILE_PRICE_PER_KG))
	_check(no_profit, "reselling the paid pile never makes money")

	# No-curfew nights.
	var quiet := 0
	for day in range(2, 402):
		quiet += int(Workshop.no_curfew_day(day, 0, 7))
	_check(quiet > 30 and quiet < 120 and not Workshop.no_curfew_day(1, 0, 7), "some nights have no curfew (%d of 400)" % quiet)
	var owl := Workshop.new(SlotGrid.new(chassis), 7)
	while not owl.no_curfew():
		owl.seasons += 1
		owl.day = 2
	owl.hour = 21.9
	_check(not owl.advance(60.0) and owl.hour > 22.0, "you can stay out past ten")
	_check(owl.advance(Workshop.SECONDS_PER_HOUR * 12.0) and owl.hour == Workshop.SUNRISE_HOUR, "until sunrise")
	owl.all_nighter()
	_check(owl.dizzy and owl.day == 3 and owl.hour == Workshop.WAKE_HOUR, "no sleep: a dizzy new day")
	owl.sleep()
	_check(not owl.dizzy, "sleep cures it")

	# Floods.
	var severe := 0
	var storms := 0
	var deepest := 0.0
	for day in 600:
		var plan := Weather.plan(day, 1, 7)
		deepest = maxf(deepest, plan.depth)
		if plan.kind == Weather.Kind.STORM:
			storms += 1
			severe += int(plan.depth > Weather.DANGER_DEPTH)
	_check(severe > 0 and severe < storms, "some storms are dangerous (%d of %d)" % [severe, storms])
	_check(deepest <= Weather.MAX_DEPTH and Weather.MAX_DEPTH < 1.45, "water never rises above neck level")
	var path := Passengers.street_route(Vector3(30, 0, 5), Vector3(-64, 0, -40))
	_check(path.size() >= 4 and Passengers._length(path) < 190.0, "routes follow the streets (%d m)" % roundi(Passengers._length(path)))

	_new_feature_tests(chassis)
	_batch_three_tests(chassis)
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)


func _new_feature_tests(chassis: ChassisDef) -> void:
	# Gears: bought and fitted one step at a time, faster but slower to start.
	var bike := Workshop.new(SlotGrid.new(chassis))
	bike.money = 2000
	var g36 := Catalog.find(&"gear_36")
	var g44 := Catalog.find(&"gear_44")
	_check(g36 != null and g44 != null and Catalog.gear_level_of(g44) == 2, "gear sets are in the catalog")
	_check(bike.buy_problem(g44) != "" and bike.buy_problem(g36) == "", "gears go on in order")
	bike.buy(g36)
	_check(bike.fit_upgrade() and bike.gear == 1 and bike.gear_top() > 1.0 and bike.gear_pull() < 1.0, "fitting 36T gears: faster top speed, slower push-off")
	_check(bike.crank_ratio() < Workshop.new(SlotGrid.new(chassis)).crank_ratio(), "bigger gears turn the pedals slower per wheel turn")
	_check(bike.buy_problem(g36) != "", "can't buy the same gears twice")
	var restored := Workshop.from_dict(bike.to_dict(), chassis)
	_check(restored.gear == 1, "gears are saved")
	# Flower boxes and roof corners.
	var garden := SlotGrid.new(chassis)
	var sun: ScrapDef = load("res://data/scraps/sunflowers.tres")
	var drum: ScrapDef = load("res://data/scraps/tin_drum.tres")
	_check(garden.place(&"planter_left_front", sun) and not garden.place(&"planter_right_front", drum), "flower boxes take flowers only")
	_check(garden.place(&"roof_corner_rear_left", sun), "light things stack on the roof corners")
	# Savings goals.
	var saver := Workshop.new(SlotGrid.new(chassis))
	saver.money = 1400
	_check(not saver.buy_goal("garage") and saver.current_goal() == "garage", "saving for the garage")
	saver.money = 1600
	var before := saver.repair_cost()
	saver.condition = 50.0
	var plain_cost := saver.repair_cost()
	_check(saver.buy_goal("garage") and saver.garage and saver.money == 100 and saver.current_goal() == "float", "garage bought, next goal is the float chassis")
	_check(saver.repair_cost() < plain_cost and before == 0, "garage repairs cost half")
	saver.tires = [1.0, 1.0, 1.0, 1.0]
	saver.sleep(false, true)
	_check(saver.tires.all(func(t: float) -> bool: return t == 1.0), "tires keep their air overnight in the garage")
	saver.money = 3000
	_check(saver.buy_goal("float") and saver.float_chassis and saver.current_goal() == "", "float chassis bought")
	_check(JudgeScore.rate(saver.grid, false, true).Spectacle >= 1, "judges like the float chassis")
	var kept := Workshop.from_dict(saver.to_dict(), chassis)
	_check(kept.garage and kept.float_chassis, "goals are saved")
	# Requests board.
	var board := Requests.today(2, 0)
	_check(board.size() == Requests.COUNT and board == Requests.today(2, 0) and board != Requests.today(3, 0), "three requests a day, the same after a reload")
	var asker := Workshop.new(SlotGrid.new(chassis))
	var recycle: Dictionary = {}
	for day in range(1, 30):
		for req: Dictionary in Requests.today(day, 0):
			if req.kind == "recycle" and recycle.is_empty():
				recycle = req
	_check(not recycle.is_empty(), "the board asks for recyclables")
	var scrap := Catalog.find(recycle.id)
	asker.add_to_sack(scrap, float(recycle.kg) * 0.6, 1.0)
	_check(not Requests.can_do(recycle, asker), "not enough kilos yet")
	asker.add_to_sack(scrap, float(recycle.kg) * 0.6, 1.0)
	var cash := asker.money
	_check(Requests.complete(recycle, 0, asker) == recycle.reward and asker.money == cash + recycle.reward and asker.sack.is_empty(), "handing over %.1f kg pays PHP %d" % [recycle.kg, recycle.reward])
	_check(Requests.complete(recycle, 0, asker) == -1, "a request is done once")
	asker.sleep()
	_check(asker.requests_done.is_empty(), "the board resets every morning")
	var find := {"kind": "find", "id": &"capiz_window", "reward": 80}
	asker.pick_up(Catalog.find(&"capiz_window"))
	_check(Requests.can_do(find, asker) and Requests.complete(find, 1, asker) == 80 and asker.backpack.is_empty(), "finding a capiz window")
	# Codes.
	_check(Codes.check("KarosaSaDavao").status == "ok" and Codes.check(" karosasadavao ").money == 500, "KarosaSaDavao is worth PHP 500, any capitals")
	_check(Codes.check("free money").status == "wrong" and Codes.check("").status == "empty", "random codes are wrong")
	var dated := {"OLDCODE": {"money": 100, "until": "2020-01-01"}}
	_check(Codes.check("oldcode", "2026-12-30", dated).status == "expired", "codes past their date have expired")
	_check(Codes.check("GONE", "", Codes.ACTIVE, ["GONE"] as Array[String]).status == "expired", "retired codes say expired")
	# Save slots.
	SaveGame.base = "user://test_unit_save"
	for n in SaveGame.MAX_SLOTS:
		SaveGame.erase(n)
	_check(SaveGame.free_slot() == 0 and not SaveGame.derby_ready(), "no saves: the first goes in the default slot, derby locked")
	var first := Workshop.new(SlotGrid.new(chassis))
	SaveGame.write({"shop": first.to_dict()}, 0)
	_check(SaveGame.free_slot() == 1 and not SaveGame.delete_slot(0) and SaveGame.exists(0), "the default save can't be deleted")
	for slot_id: StringName in [&"front", &"tail", &"side_left"]:
		first.grid.place(slot_id, flower_for_tests())
	SaveGame.write({"shop": first.to_dict()}, 0)
	_check(SaveGame.derby_ready(), "a parade-ready karosa in the default save unlocks the derby")
	SaveGame.write({"shop": first.to_dict()}, 1)
	_check(SaveGame.slots() == [0, 1] and SaveGame.delete_slot(1) and not SaveGame.exists(1), "extra saves can be deleted")
	for n in range(1, SaveGame.MAX_SLOTS):
		SaveGame.write({"shop": first.to_dict()}, n)
	_check(SaveGame.free_slot() == -1, "at most %d saves" % SaveGame.MAX_SLOTS)
	var redeemed := Codes.redeem("KarosaSaDavao", 0)
	var after: Dictionary = SaveGame.read(0).shop
	_check(redeemed.ok and int(after.money) == first.money + 500 and "KAROSASADAVAO" in after.redeemed, "a code adds PHP 500 to the save")
	_check(not Codes.redeem("KarosaSaDavao", 0).ok, "and works once per save")
	_check(not Codes.redeem("nope", 0).ok and Codes.redeem("nope", 0).text.begins_with("Wrong code"), "a wrong code says so")
	for n in SaveGame.MAX_SLOTS:
		SaveGame.erase(n)
	# Soapbox derby: heavier carts are faster, careful drivers beat careless ones.
	var times := {}
	for setup: Array in [["light", {"mass": 120.0, "height": 1.0}, 1.0], ["heavy", {"mass": 300.0, "height": 1.2, "wheel_level": 2}, 1.0],
			["careless", {"mass": 120.0, "height": 1.0}, 0.0], ["flat", {"mass": 120.0, "height": 1.0, "tires": [0.0, 1.0, 1.0, 1.0]}, 1.0]]:
		var race := DerbySim.new(setup[1])
		var guard := 0
		while not race.finished and guard < 30000:
			var c := DerbySim.autopilot(race, setup[2])
			race.step(1.0 / 60.0, c[0], c[1], c[2])
			guard += 1
		times[setup[0]] = race
	_check(times.light.finished and times.light.total_time() > 40.0 and times.light.total_time() < 90.0, "the derby takes 40-90 s (%.1f s)" % times.light.total_time())
	_check(times.heavy.total_time() < times.light.total_time(), "heavier karosas roll faster downhill")
	_check(times.careless.bales_hit > 0 and times.careless.total_time() > times.light.total_time(), "not braking for bends ends in the hay bales")
	_check(times.flat.total_time() > times.light.total_time(), "a flat tire slows you down")
	_check(DerbySim.rival_times().size() == 3, "three rival barangays")
	var course_a := DerbySim.new({}, 11)
	var course_b := DerbySim.new({}, 12)
	_check(course_a.route.length != course_b.route.length or course_a.features != course_b.features, "every derby draws a new course")
	var kinds := {}
	for f: Dictionary in course_a.features:
		kinds[f.kind] = true
	_check(kinds.has("ramp") and kinds.has("drop") and kinds.has("obstacle"), "courses have ramps, a drop and obstacles to swerve round")
	_check(times.light.jumps >= 2 and times.light.hardest_landing < DerbySim.BAD_LANDING, "braking before ramps lands softly (%.1f m/s)" % times.light.hardest_landing)
	# Full speed off a ramp: a hard landing; on a bent axle, a wreck.
	var wild := DerbySim.new({"mass": 200.0}, 11)
	var ramp: Dictionary = wild.features.filter(func(f: Dictionary) -> bool: return f.kind == "ramp")[0]
	wild.s = ramp.s - 3.0
	wild.speed = 17.0
	wild.y = wild.ground_at(wild.s)
	wild.vy = -wild.slope_at(wild.s) * wild.speed
	var steps := 0
	while steps < 600 and (wild.jumps == 0 or wild.airborne):
		wild.step(1.0 / 60.0, 0.0, 0.0, 0.0)
		steps += 1
	_check(wild.jumps == 1 and wild.hardest_landing >= DerbySim.BAD_LANDING and wild.parts_lost >= 1, "17 m/s off a ramp: a bad landing shakes a part loose (%.1f m/s)" % wild.hardest_landing)
	var bent := DerbySim.new({"mass": 200.0, "bent_axle": true}, 11)
	bent.s = ramp.s - 3.0
	bent.speed = 17.0
	bent.y = bent.ground_at(bent.s)
	bent.vy = -bent.slope_at(bent.s) * bent.speed
	steps = 0
	while steps < 600 and not bent.finished:
		bent.step(1.0 / 60.0, 0.0, 0.0, 0.0)
		steps += 1
	_check(bent.wrecked, "the same landing on a bent axle breaks the karosa apart")
	var stopper := DerbySim.new({"brake": 5}, 3)
	var knees := DerbySim.new({"brake": 0}, 3)
	for race_sim: DerbySim in [stopper, knees]:
		race_sim.s = 30.0
		race_sim.speed = 15.0
		race_sim.y = race_sim.ground_at(30.0)
		race_sim.vy = -race_sim.slope_at(30.0) * 15.0
		for k in 60:
			race_sim.step(1.0 / 60.0, 0.0, 1.0, 0.0)
	_check(stopper.speed < knees.speed - 2.0, "car brakes stop much harder than your knees (%.1f vs %.1f m/s)" % [stopper.speed, knees.speed])
	var names := RivalNames.pick(4, 5)
	_check(names.size() == 4 and not names.has("SAN ROQUE") and not names.has("KAROSA") and RivalNames.pick(4, 5) == names and RivalNames.pick(4, 6) != names,
		"rival barangays get made-up names, new each fiesta (%s)" % ", ".join(names))

	# Other karosas on the streets: right-hand lane, one at a time through crossings.
	var traffic := Traffic.new()
	traffic.setup()
	_check(traffic.cars.size() == Traffic.COUNT and traffic.nodes.size() == 21, "%d karosas on a street graph of 9 crossings and 12 street ends" % traffic.cars.size())
	var crossed := 0
	var overlap := false
	var min_gap := INF
	var last_to: Array[int] = []
	for car: Dictionary in traffic.cars:
		last_to.append(car.to)
	for k in 60 * 120:
		traffic.step(1.0 / 60.0)
		var inside := {}
		for car: Dictionary in traffic.cars:
			if car.state == "turn" and not traffic.nodes[car.to].end:
				if inside.has(car.to):
					overlap = true
				inside[car.to] = true
		for i in traffic.cars.size():
			if traffic.cars[i].to != last_to[i]:
				crossed += 1
				last_to[i] = traffic.cars[i].to
			for j in range(i + 1, traffic.cars.size()):
				min_gap = minf(min_gap, traffic.position_of(i).distance_to(traffic.position_of(j)))
	_check(crossed > 20 and not overlap, "two minutes: %d turns and crossings, never two karosas in a crossing at once" % crossed)
	_check(min_gap > 2.0, "they keep apart (closest %.1f m)" % min_gap)
	# Two arriving together: the one on the right goes first.
	var a_car: Dictionary = traffic.cars[0]
	var b_car: Dictionary = traffic.cars[1]
	for car: Dictionary in traffic.cars:
		car.state = "lane"
		car.to = 0
		car.from = 0
	traffic.busy[4] = -1
	a_car.state = "wait"
	a_car.from = 1
	a_car.to = 4
	a_car.arrived = 10.0
	b_car.state = "wait"
	b_car.from = 3
	b_car.to = 4
	b_car.arrived = 10.2
	var a_dir: Vector3 = (traffic.nodes[4].pos - traffic.nodes[1].pos).normalized()
	var b_dir: Vector3 = (traffic.nodes[4].pos - traffic.nodes[3].pos).normalized()
	var b_on_right := a_dir.cross(b_dir).y > 0.5
	_check(traffic._may_go(1) == b_on_right and traffic._may_go(0) != b_on_right, "arriving together, the karosa on the right has the right of way")
	# A jam: a karosa stuck behind another for long enough backs up and turns round.
	var jam := Traffic.new()
	jam.setup()
	for car: Dictionary in jam.cars:
		car.state = "lane"
	var stuck: Dictionary = jam.cars[0]
	var blocker: Dictionary = jam.cars[1]
	stuck.from = 0
	stuck.to = 1
	stuck.t = 0.3
	blocker.from = 0
	blocker.to = 1
	blocker.t = 0.36
	blocker.speed = 0.0
	for k in range(2, jam.cars.size()):
		jam.cars[k].from = 8
		jam.cars[k].to = 7
		jam.cars[k].t = 0.1 + k * 0.15
	var turned := false
	for k in 60 * 15:
		blocker.speed = 0.0
		blocker.t = 0.36
		jam._place(blocker, jam._lane_pos(blocker), Vector3(0, 0, 1))
		jam._drive(0, 1.0 / 60.0)
		jam._clock += 1.0 / 60.0
		if stuck.to == 0:
			turned = true
			break
	_check(turned, "stuck in a jam, a karosa backs up and turns round (now heading the other way)")
	_check(Traffic.HORNS.has("torotot") and jam.cars.any(func(c: Dictionary) -> bool: return c.horn == "torotot") or jam.cars.size() < 3, "karosas have their own horns, torotots too")
	jam.free()
	traffic.free()

	# Karosa Grand Prix: laps, places, hazards and weather.
	var gp := RaceSim.new(42, 2)
	gp.add_racer({"name": "YOU", "ai": true, "wheel_level": 2, "gear_top": 1.25, "brake": 3, "skill": 1.0})
	gp.add_racer({"name": "SLOW", "ai": true, "wheel_level": 0, "skill": 0.6})
	gp.add_racer({"name": "MID", "ai": true, "wheel_level": 1, "skill": 0.8})
	gp.started = true
	var ticks := 0
	while not gp.all_done() and ticks < 60 * 600:
		gp.step(1.0 / 60.0)
		ticks += 1
	var kinds_gp := {}
	for h: Dictionary in gp.hazards:
		kinds_gp[h.kind] = true
	_check(gp.all_done() and gp.racers.all(func(r: Dictionary) -> bool: return r.time > 30.0), "everyone finishes 2 laps of %s (%.0f s for the winner, %s)" % [gp.circuit_name(), gp.racers[gp.order()[0]].time, gp.weather_name()])
	var times_gp: Array = gp.racers.map(func(r: Dictionary) -> float: return r.time)
	_check(times_gp.max() < times_gp.min() * 1.15, "one class: everyone finishes within 15%% of the winner (%.0f-%.0f s)" % [times_gp.min(), times_gp.max()])
	_check(kinds_gp.has("pothole") and kinds_gp.size() >= 4, "the street has potholes, manholes, grates, plates or broken road (%s)" % ", ".join(kinds_gp.keys()))
	var weathers := {}
	for n in 12:
		weathers[RaceSim.new(n + 1, 1).weather] = true
	_check(weathers.size() >= 3, "race weather is random (%d kinds over 12 races)" % weathers.size())
	var wet_race := RaceSim.new(1, 1)
	wet_race.weather = 2
	var wet_i := wet_race.add_racer({"wheel_level": 1})
	var dry_race := RaceSim.new(1, 1)
	dry_race.weather = 0
	var dry_i := dry_race.add_racer({"wheel_level": 1})
	_check(wet_race.racers[wet_i].grip < dry_race.racers[dry_i].grip, "a storm makes the road slippery")

	# Clothes: the ukay-ukay rack changes daily; you wear what you buy.
	var dresser := Workshop.new(SlotGrid.new(chassis))
	dresser.money = 1000
	var rack_a := Wardrobe.stock(3)
	var rack_b := Wardrobe.stock(4)
	_check(rack_a.size() == Wardrobe.RACK and rack_a != rack_b and Catalog.stock("clothes", 3) == rack_a, "a new rack of clothes every morning")
	var jersey := Wardrobe.find(&"jersey_purple")
	_check(dresser.buy(jersey) and dresser.outfit.shirt == "jersey_purple" and dresser.backpack.is_empty() and dresser.money == 1000 - jersey.price, "clothes go on straight away, not in the backpack")
	_check(dresser.buy_problem(jersey) != "" and dresser.wear("sando_yellow") and dresser.outfit.shirt == "sando_yellow" and dresser.wear("jersey_purple"), "change back and forth into things you own")
	var dressed_copy := Workshop.from_dict(JSON.parse_string(JSON.stringify(dresser.to_dict())), chassis)
	_check(dressed_copy.outfit.shirt == "jersey_purple" and "jersey_purple" in dressed_copy.wardrobe, "outfit and wardrobe are saved")
	var rider := MeshKit.driver(dresser.outfit)
	_check(rider.find_child("Skull", true, false) != null and rider.get_node("Torso/Head") != null, "your rider wears your clothes, with the new rounded head")
	rider.free()
	var neighbour := Person.create(RandomNumberGenerator.new(), Person.Mood.IDLE, false, Wardrobe.random_outfit(RandomNumberGenerator.new()))
	_check(not neighbour.outfit_worn.is_empty() and neighbour.find_child("Skull", true, false) != null, "neighbours get outfits too")
	neighbour.free()

	# Maps: four to choose, each with its own streets and festival.
	_check(Maps.ORDER.size() == 4 and Maps.ORDER.all(func(id: String) -> bool: return Maps.info(id).streets_x.size() == 3 and Maps.info(id).routes.size() == Town.ROUTES.size()), "four maps, each with streets and parade routes")
	var map_save := Workshop.new(SlotGrid.new(chassis))
	map_save.map_id = "bacolod"
	_check(Workshop.from_dict(JSON.parse_string(JSON.stringify(map_save.to_dict())), chassis).map_id == "bacolod", "the save remembers its map")
	Maps.use("baguio")
	_check(Town.parade_layout(0).name == "Session Road Grand Float Parade", "Baguio's parade runs down Session Road")
	Maps.use("karosa")
	var shapes := {}
	var lengths := []
	for id: String in Maps.ORDER:
		Maps.use(id)
		shapes[str(Maps.ring())] = true
		lengths.append(DerbySim.course_points(5).size())
	Maps.use("baguio")
	var big := Town.OUTER
	Maps.use("karosa")
	_check(shapes.size() == 4 and big > 300.0 and Town.OUTER == 215.0, "each map has its own road shape; the festival maps are bigger (%.0f m)" % big)
	_check(lengths[1] != lengths[2] and lengths[2] != lengths[3], "each map's derby hill has its own shape (%s)" % str(lengths))
	Maps.use("davao")
	var ring_race := false
	for n in 30:
		var gp_try := RaceSim.new(n + 1, 3)
		if gp_try.circuit >= RaceSim.CIRCUITS.size():
			ring_race = gp_try.laps <= 2 and gp_try.circuit_name().contains("Provincial")
			break
	Maps.use("karosa")
	_check(ring_race, "the Grand Prix can race the festival map's provincial road")
	# Saves keep a backup and survive a broken file.
	var old_path := SaveGame.path
	SaveGame.path = "user://test_backup.json"
	SaveGame.write({"shop": {"money": 1}})
	SaveGame.write({"shop": {"money": 2}})
	var broken := FileAccess.open("user://test_backup.json", FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	_check(int(SaveGame.read().shop.money) == 1, "a broken save falls back to the backup")
	DirAccess.remove_absolute("user://test_backup.json")
	DirAccess.remove_absolute("user://test_backup.json.bak")
	SaveGame.path = old_path

	# Graphics: Low is the original; higher levels round things off.
	Settings.graphics = 0
	var low_sides := Graphics.sides(10)
	Settings.graphics = 2
	_check(low_sides == 10 and Graphics.sides(10) == 20 and Graphics.rain_scale() > 1.0, "High graphics: rounder parts and more rain")
	Settings.graphics = 0

	# Derby: going flat out shakes parts loose; every wheel can burst.
	var flat_out := DerbySim.new({"mass": 220.0}, 9)
	var shaken := 0
	for trial in 30:
		flat_out.s = 40.0
		flat_out.speed = 17.0
		flat_out.parts_lost = 0
		flat_out._shake_cooldown = 0.0
		flat_out.airborne = false
		flat_out.y = flat_out.ground_at(40.0)
		flat_out.vy = -flat_out.slope_at(40.0) * 17.0
		for k in 60:
			flat_out.speed = 17.0
			flat_out._roll(1.0 / 60.0, 0.0, 0.0, 0.0)
		shaken += flat_out.parts_lost
	_check(shaken >= 3, "flat out at 61 km/h, parts rattle loose now and then (%d in 30 s)" % shaken)
	var bursts := {}
	for seed_try in 40:
		var hard := DerbySim.new({}, seed_try + 100)
		hard.speed = 15.0
		hard._land(8.8)
		for i in 4:
			if hard.burst[i]:
				bursts[i] = true
	_check(bursts.size() == 4, "a hard landing can burst any of the four tires")
	var bumpy := DerbySim.new({}, 21)
	_check(bumpy.features.any(func(f: Dictionary) -> bool: return f.kind == "pothole") and bumpy.features.any(func(f: Dictionary) -> bool: return f.kind == "cracks"), "the derby hill has potholes and broken road")

	# Multiplayer: the shared karosa travels as a dictionary.
	var host_shop := Workshop.new(SlotGrid.new(chassis))
	host_shop.grid.place(&"front", Catalog.find(&"paper_flower"), SlotGrid.State.PAINTED_LIT, Color.RED)
	host_shop.wheel_level = 2
	host_shop.money = 900
	var guest_shop := Workshop.new(SlotGrid.new(chassis))
	guest_shop.money = 50
	Net.apply_cart(guest_shop, JSON.parse_string(JSON.stringify(Net.cart_dict(host_shop))))
	_check(guest_shop.grid.placement(&"front").scrap == Catalog.find(&"paper_flower") and guest_shop.wheel_level == 2 and guest_shop.money == 50, "the shared karosa arrives; your own money stays yours")
	# Parade with a flat tire: slower, pulls to one side, and it stays flat.
	var layout := Town.parade_layout()
	var grid := SlotGrid.new(chassis)
	var stats := StatCalculator.calculate(grid, Catalog.SYNERGIES)
	var good := ParadeSim.new(grid, stats, layout, 0, 100.0, false, {"tires": [1.0, 1.0, 1.0, 1.0], "punctured": [false, false, false, false]})
	var flat := ParadeSim.new(grid, stats, layout, 0, 100.0, false, {"tires": [0.0, 1.0, 1.0, 1.0], "punctured": [true, false, false, false]})
	var worn := ParadeSim.new(grid, stats, layout, 0, 40.0)
	_check(flat.max_speed() < good.max_speed() and worn.max_speed() < good.max_speed() and flat.flats() == 1, "a flat or a worn-out cart is slower in the parade")
	for i in 600:
		flat.step(1.0 / 60.0, 1.0, 0.0, false)
	_check(flat.x < -0.3 or flat.heading < -0.02, "the flat front-left tire pulls the float left")
	_check(flat.integrity < 100.0, "a flat tire wears the float down as it thumps")
	var gears := ParadeSim.new(grid, stats, layout, 0, 100.0, false, {"tires": [1.0, 1.0, 1.0, 1.0], "gear_top": 1.25})
	_check(gears.max_speed() > good.max_speed(), "faster gears help in the parade too")


func _batch_three_tests(chassis: ChassisDef) -> void:
	var flower := flower_for_tests()
	# Tanod: a warning, then fines that grow to a cap.
	var night := Workshop.new(SlotGrid.new(chassis))
	night.money = 2000
	var fines: Array[int] = []
	for i in 8:
		fines.append(int(night.tanod_penalty().paid))
	_check(fines == [0, 50, 100, 150, 200, 250, 250, 250], "tanod: a warning, then PHP 50 more each time, up to 250 (%s)" % str(fines))
	night.new_season()
	_check(night.tanod_strikes == 0, "a new fiesta starts with a clean record")
	var broke := Workshop.new(SlotGrid.new(chassis))
	broke.tanod_strikes = 3
	broke.money = 30
	broke.pick_up(Catalog.find(&"chrome_horse"))
	broke.pick_up(flower)
	var fine := broke.tanod_penalty()
	_check(fine.paid == 30 and broke.money == 0 and fine.kept == "Chrome Horse" and broke.backpack.size() == 1, "can't pay the full fine: they keep your most valuable thing")
	# Street theft: everything, or only the most valuable.
	var sleeper := Workshop.new(SlotGrid.new(chassis))
	sleeper.pick_up(flower)
	sleeper.pick_up(Catalog.find(&"chrome_horse"))
	var some := sleeper.street_theft(0.9)
	_check(not some.all and some.what == "Chrome Horse" and sleeper.backpack.size() == 1 and sleeper.backpack[0].scrap == flower, "sometimes a thief takes only the most valuable thing")
	var all := sleeper.street_theft(0.1)
	_check(all.all and sleeper.backpack.is_empty(), "other times everything")
	# The shelf at home.
	var home := Workshop.new(SlotGrid.new(chassis))
	for i in 5:
		home.pick_up(flower)
	_check(home.store(0) and home.storage.size() == 1 and home.backpack.size() == 4, "put a part on the shelf")
	for i in 3:
		home.store(0)
	home.pick_up(flower)
	home.pick_up(flower)
	home.pick_up(flower)
	_check(home.storage.size() == 4 and home.backpack.size() == 4, "4 on the shelf")
	home.store(0)
	home.store(0)
	_check(home.storage_full() and not home.store(0), "the shelf holds %d" % Workshop.STORAGE_SLOTS[0])
	home.money = 150
	_check(home.upgrade_storage() and home.storage_slots() == 10 and home.money == 0 and home.store(0), "a bigger shelf: 10 slots for PHP 150")
	_check(home.take(0) and home.storage.size() == 6, "take a part back")
	var kept := Workshop.from_dict(home.to_dict(), chassis)
	_check(kept.storage.size() == 6 and kept.storage_level == 1, "the shelf is saved")
	# Horns.
	var honker := Workshop.new(SlotGrid.new(chassis))
	honker.money = 500
	honker.buy(Catalog.find(&"torotot"))
	_check(honker.fit_upgrade() and honker.horn == &"torotot" and honker.horn_problem() == "", "a torotot works without a battery")
	honker.buy(Catalog.find(&"electric_horn"))
	honker.fit_upgrade()
	_check(honker.horn == &"electric_horn" and honker.horn_problem().begins_with("Your Electric Horn"), "an electric horn needs a battery")
	honker.buy(Catalog.find(&"cart_battery"))
	_check(honker.fit_upgrade() and honker.cart_battery and honker.horn_problem() == "", "with a karosa battery it sounds")
	_check(honker.buy_problem(Catalog.find(&"cart_battery")) != "", "one battery is enough")
	_check(Catalog.stock("supply", 3).has(Catalog.find(&"torotot")), "Fiesta Supply always has torotots")
	# Parade twists.
	var a := ParadeRun_twist(4, 3)
	_check(a == ParadeRun_twist(4, 3), "the same fiesta always gets the same route, time and weather")
	var seen := {}
	for season in 40:
		var t := ParadeRun_twist(season, 3)
		seen[t.route] = true
		seen[t.weather] = true
		seen[t.time_name] = true
	_check(seen.has(0) and seen.has(1) and seen.has(2) and seen.has("rain") and seen.has("flood") and seen.has("Night"), "routes, weather and times all come up")
	var grid := SlotGrid.new(chassis)
	var stats := StatCalculator.calculate(grid, Catalog.SYNERGIES)
	for v in Town.ROUTES.size():
		var flood := ParadeSim.new(grid, stats, Town.parade_layout(v), 0, 100.0, false, {"weather": "flood", "seed": 11, "motor": true})
		var dry := ParadeSim.new(grid, stats, Town.parade_layout(v), 0, 100.0, false, {"weather": "clear"})
		flood.breakdown_s = Town.PARADE_START_S + 40.0
		var parade_script := load("res://tests/parade_tests.gd")
		var stalled_seen := false
		while not flood.finished:
			var c: Array = parade_script.autopilot(flood, "skilled")
			flood.step(1.0 / 30.0, c[0], c[1], c[2], c[3])
			stalled_seen = stalled_seen or flood.parked
		while not dry.finished:
			var c: Array = parade_script.autopilot(dry, "skilled")
			dry.step(1.0 / 30.0, c[0], c[1], c[2], c[3])
		var name: String = Town.ROUTES[v].name
		_check(stalled_seen and not flood.wiped_out and flood.s >= flood.finish_s, "%s in a flood: a float stalls, you get past it and finish (%.0f s)" % [name, flood.elapsed])
		_check(flood.elapsed > dry.elapsed and flood.max_speed() < dry.max_speed(), "%s: the flood slows everyone (%.0f s vs %.0f s)" % [name, flood.elapsed, dry.elapsed])
		_check(flood.motor_drowned, "%s: a motor that isn't waterproof drowns" % name)
		_check(not dry.wiped_out and dry.elapsed > 55.0 and dry.elapsed < 115.0, "%s: a normal parade takes about a minute and a half (%.0f s)" % [name, dry.elapsed])
	var proud := MeshKit.rival_float(1, "TEST", 3, 3)
	var plain := MeshKit.rival_float(1, "TEST", 3, 0)
	_check(proud.find_children("*", "MeshInstance3D", true, false).size() > plain.find_children("*", "MeshInstance3D", true, false).size() + 20, "rivals build bigger floats after you win")
	proud.free()
	plain.free()


static func ParadeRun_twist(season: int, days: int) -> Dictionary:
	return load("res://scripts/parade/parade_run.gd").pick_twist(season, days)


func flower_for_tests() -> ScrapDef:
	return load("res://data/scraps/paper_flower.tres")
