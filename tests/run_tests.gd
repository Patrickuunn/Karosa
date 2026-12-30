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
	_check(chassis.slots.size() == 24, "starter has 15 decoration spots, 7 wall and roof spots and 2 mirror mounts")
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
	_check(not big.extend_chassis() and big.extend_problem().contains("won't fit the streets"), "and no more, so it fits the streets")
	_check(MeshKit.chassis_scale(Workshop.MAX_CHASSIS).x * 2.3 < 3.2, "the biggest cart is under 3.2 m wide (a street is 9 m)")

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
	_check(cab.file_permit(150.0) and not cab.file_permit(150.0) and not cab.claim_permit("Pat"), "a permit is filed once and takes time")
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

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
