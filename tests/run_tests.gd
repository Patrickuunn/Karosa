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
	_check(chassis.slots.size() == 12, "starter has 12 mount points")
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

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
