extends SceneTree
## Checks the barangay map: nothing blocks the parade, buildings don't
## overlap, and the home yard is reachable.
## Run: godot --headless --script res://tests/layout_tests.gd

var _failures := 0


func _init() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var town := Town.build(holder, true)
	var solids: Array[Rect2] = town.b.solids
	var blocked := 0
	var s := 0.0
	while s < town.route.length:
		for x: float in [-4.2, -2.0, 0.0, 2.0, 4.2]:
			var p := town.route.point(s, x)
			if town.b.is_blocked(Vector2(p.x, p.z), 0.0):
				blocked += 1
		s += 1.0
	_check(blocked == 0, "nothing solid on the parade route (%d hits)" % blocked)
	var overlaps := 0
	for i in solids.size():
		for j in range(i + 1, solids.size()):
			if solids[i].get_area() > 6.0 and solids[j].get_area() > 6.0 and not solids[i].size.is_equal_approx(solids[j].size):
				if solids[i].intersection(solids[j]).get_area() > 1.5:
					overlaps += 1
	_check(overlaps == 0, "buildings do not overlap (%d pairs)" % overlaps)
	for spot: Array in [[Town.PLAYER_START, "player start"], [Town.CART_HOME, "cart parking"], [Town.UPGRADE_SPOT, "wheel upgrade"],
			[Vector3(30.5, 0, 23.5), "front door"], [Vector3(31.5, 0, 6.0), "yard gate"], [Town.WAKE_SPOT, "beside the bed"]]:
		_check(not town.b.is_blocked(Vector2(spot[0].x, spot[0].z), 0.3), "%s is walkable" % spot[1])
	_check(town.scrap_spots.size() >= 40, "at least 40 scrap spots (%d)" % town.scrap_spots.size())
	_check(town.scrap_spots.size() > 0 and Array(town.scrap_spots).all(func(p: Vector3) -> bool: return not town.b.is_blocked(Vector2(p.x, p.z), 0.4)), "scrap spots are clear")
	_check(town.lamps.size() >= 30, "street lamps along every street (%d)" % town.lamps.size())
	_check(town.paint_buckets.size() == Catalog.PAINTS.size(), "a bucket for every paint")
	_check(town.judges.size() == 3, "three judges' stands")
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
