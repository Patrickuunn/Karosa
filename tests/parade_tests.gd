extends SceneTree
## Run: godot --headless --script res://tests/parade_tests.gd
## Simulated players check that the parade is winnable and losable.

var _failures := 0


func _init() -> void:
	var light := {"roof": "paper_flower", "front": "capiz_lantern", "tail": "banana_leaf"}
	var heavy := {
		"roof": "bamboo_arch", "front": "bamboo_arch", "tail": "bamboo_arch",
		"deck_front": "bamboo_arch", "deck_middle": "bamboo_arch", "deck_rear": "bamboo_arch",
	}
	var lopsided := {"side_left": "tin_drum", "deck_front": "scrap_tire"}
	for build: Array in [["empty", {}], ["light", light], ["tall", heavy], ["lopsided", lopsided]]:
		var good := _play(build[1], true)
		var idle := _play(build[1], false)
		print("%s: skilled %d (integrity %.0f, wipeout %s) | idle %d (integrity %.0f, wipeout %s at %.0fs) | tip %.0f" % [
			build[0], good.final_score(), good.integrity, good.wiped_out,
			idle.final_score(), idle.integrity, idle.wiped_out, idle.elapsed, idle.tip_limit])
		_check(good.finished and not good.wiped_out, "%s: skilled player finishes" % build[0])
		_check(good.final_score() > idle.final_score(), "%s: skill beats idling" % build[0])
	_check(_play(heavy, false).integrity < _play(light, false).integrity
		or _play(heavy, false).wiped_out, "tall build is riskier")
	_check(_play(heavy, false).wiped_out, "doing nothing wipes out a tall float")
	_check(_play(light, true).final_score() > _play({}, true).final_score(), "decorating pays off")

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _play(build: Dictionary, skilled: bool) -> ParadeSim:
	var grid := SlotGrid.new(load("res://data/chassis/starter.tres"))
	for slot_id: String in build:
		_check_placed(grid.place(StringName(slot_id), load("res://data/scraps/%s.tres" % build[slot_id])), slot_id)
	var sim := ParadeSim.new(grid, StatCalculator.calculate(grid))
	while not sim.finished:
		var throttle := 0.0
		var balance := 0.0
		if skilled:
			throttle = clampf((sim.gap - 10.0) * 0.5 + sim.lead_speed() - sim.speed, -1.0, 1.0)
			balance = clampf(-sim.lean * 0.3 - sim.lean_speed * 0.1, -1.0, 1.0)
		sim.step(1.0 / 60.0, throttle, balance, skilled and sim.in_judge_zone() and absf(sim.lean) < 6.0)
	return sim


func _check_placed(ok: bool, slot_id: String) -> void:
	if not ok:
		_check(false, "test build places " + slot_id)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
