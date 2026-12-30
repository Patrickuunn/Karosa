extends SceneTree
## Run: godot --headless --script res://tests/parade_tests.gd
## Simulated drivers check that the parade is winnable and losable.

var _failures := 0


func _init() -> void:
	var light := {"roof_front": "paper_flower", "front": "capiz_lantern", "tail": "banana_leaf"}
	var tall := {"roof_front": "tarpaulin", "roof_rear": "old_umbrella", "deck_front_left": "bamboo_arch", "deck_front_right": "bamboo_arch",
		"deck_rear_left": "sawali_panel", "deck_rear_right": "plywood"}
	var lopsided := {"side_left": "tin_drum", "deck_front_left": "scrap_tire", "deck_rear_left": "plywood"}
	var results := {}
	for build: Array in [["empty", {}], ["light", light], ["tall", tall], ["lopsided", lopsided]]:
		var good := _play(build[1], "skilled")
		var idle := _play(build[1], "idle")
		var careless := _play(build[1], "careless")
		var sloppy := _play(build[1], "sloppy")
		print("  sloppy: score %d int %.0f holes %d lost %d wipe %s" % [sloppy.final_score(), sloppy.integrity, sloppy.potholes_hit, sloppy.lost_slots.size(), sloppy.wiped_out])
		results[build[0]] = [good, idle, careless, sloppy]
		print("%s: skilled %d (int %.0f, holes %d, %.0fs, wipe %s) | careless %d (int %.0f, holes %d, wipe %s at %.0fs) | idle %d | tip %.0f" % [
			build[0], good.final_score(), good.integrity, good.potholes_hit, good.elapsed, good.wiped_out,
			careless.final_score(), careless.integrity, careless.potholes_hit, careless.wiped_out, careless.elapsed, idle.final_score(), good.tip_limit])
		_check(good.finished and not good.wiped_out and good.s >= good.finish_s, "%s: skilled driver finishes" % build[0])
		_check(good.final_score() > idle.final_score(), "%s: skill beats idling" % build[0])
		_check(good.final_score() > careless.final_score(), "%s: skill beats careless driving" % build[0])
		_check(careless.potholes_hit > good.potholes_hit, "%s: careless drivers hit more potholes" % build[0])
		_check(good.elapsed > 60.0 and good.elapsed < 110.0, "%s: parade takes 60-110 s" % build[0])
	_check(results.tall[2].wiped_out, "careless driving wipes out a tall float")
	_check(results.light[0].final_score() > results.empty[0].final_score(), "decorating pays off")
	_check(not results.light[3].wiped_out, "a sloppy driver can still finish with a light float")
	_check(results.tall[3].wiped_out or results.tall[3].integrity < results.light[3].integrity, "tall floats suffer more from sloppy driving")

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _play(build: Dictionary, driver: String) -> ParadeSim:
	var grid := SlotGrid.new(load("res://data/chassis/starter.tres"))
	for slot_id: String in build:
		if not grid.place(StringName(slot_id), load("res://data/scraps/%s.tres" % build[slot_id])):
			_check(false, "test build places %s on %s" % [build[slot_id], slot_id])
	var sim := ParadeSim.new(grid, StatCalculator.calculate(grid, Catalog.SYNERGIES), Town.parade_layout())
	while not sim.finished:
		var c := autopilot(sim, driver)
		sim.step(1.0 / 60.0, c[0], c[1], c[2], c[3])
	return sim


## [throttle, steer, perform, balance] for a simulated driver.
static func autopilot(sim: ParadeSim, driver: String) -> Array:
	if driver == "idle":
		return [0.0, 0.0, false, 0.0]
	var curv: float = sim.route.sample(sim.s).curv
	var target_x := 0.0
	if driver == "skilled":
		for hole in sim.potholes:
			var ahead: float = hole.s - sim.s
			if ahead > -1.5 and ahead < 18.0:
				var side := signf(hole.x) if hole.x != 0.0 else 1.0
				target_x = clampf(hole.x - side * (ParadeSim.WHEEL_X + hole.r + 0.5), -3.0, 3.0)
				break
	var want_heading := clampf((target_x - sim.x) * 0.3, -0.35, 0.35)
	var steer := clampf(curv / ParadeSim.STEER_RATE + (want_heading - sim.heading) * 3.0, -1.0, 1.0)
	if driver == "careless":
		return [1.0, steer, false, 0.0]
	var want_speed := sim.lead_speed + (sim.gap() - 8.0) * 0.5
	if sim.corner_ahead(10.0) > 0.0 and driver == "skilled":
		want_speed = minf(want_speed, 3.2)
	var throttle := clampf((want_speed - sim.speed) * 1.5, -1.0, 1.0)
	var balance := clampf(-sim.lean * 0.08 - sim.lean_speed * 0.03, -1.0, 1.0)
	if driver == "sloppy":
		return [throttle, steer, sim.in_judge_zone(), 0.0]
	return [throttle, steer, sim.in_judge_zone() and absf(sim.lean) < 6.0, balance]


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
