extends SceneTree
## Run: godot --headless --script res://tests/run_tests.gd

var _failures := 0


func _init() -> void:
	var chassis: ChassisDef = load("res://data/chassis/starter.tres")
	var drum: ScrapDef = load("res://data/scraps/tin_drum.tres")
	var flower: ScrapDef = load("res://data/scraps/paper_flower.tres")
	var garden: SynergyDef = load("res://data/synergies/flower_garden.tres")
	var grid := SlotGrid.new(chassis)

	var empty := StatCalculator.calculate(grid)
	_check(chassis.slots.size() == 8, "starter has 8 slots")
	_check(empty.total_mass == 120.0 and empty.com.is_equal_approx(chassis.base_com), "empty chassis stats")

	_check(not grid.place(&"roof", drum), "rejects scrap over the slot mass cap")
	_check(not grid.place(&"nope", drum), "rejects unknown slot")

	_check(grid.place(&"side_left", drum), "places drum")
	var one := StatCalculator.calculate(grid)
	var expected := (chassis.base_com * 120.0 + Vector3(-0.9, 1.0, 0) * 18.0) / 138.0
	_check(one.com.is_equal_approx(expected), "weighted CoM")
	_check(is_equal_approx(one.height, 1.6), "height includes height_add")
	_check(one.tip_angle_deg < empty.tip_angle_deg, "off-center load lowers tip angle")

	grid.remove(&"side_left")
	for slot_id: StringName in [&"roof", &"front", &"tail"]:
		grid.place(slot_id, flower, SlotGrid.State.PAINTED_LIT)
	var lit := StatCalculator.calculate(grid, [garden])
	_check(lit.hype == 60, "state multiplier plus synergy bonus")
	_check(lit.active_synergies == [&"flower_garden"], "synergy active")
	_check(not lit.over_clearance, "flower roof fits clearance")

	var arch: ScrapDef = load("res://data/scraps/bamboo_arch.tres")
	grid.place(&"roof", arch)
	_check(StatCalculator.calculate(grid).over_clearance, "arch on roof exceeds clearance")

	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
