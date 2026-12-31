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
	# Judges' stands and small buildings must not sit on top of each other.
	var stands := solids.filter(func(r: Rect2) -> bool: return r.size.is_equal_approx(Vector2(7.0, 3.0)) or r.size.is_equal_approx(Vector2(3.0, 7.0)))
	var outpost := Rect2(Town.TANOD_OUTPOST.x - 2.6, Town.TANOD_OUTPOST.z, 5.2, 3.6)
	_check(stands.size() == 3 and stands.all(func(r: Rect2) -> bool: return not r.intersects(outpost)), "judges' stands are clear of the tanod outpost")
	for spot: Array in [[Town.PLAYER_START, "player start"], [Town.CART_HOME, "cart parking"], [Town.UPGRADE_SPOT, "wheel upgrade"],
			[Vector3(30.5, 0, 23.5), "front door"], [Vector3(31.5, 0, 6.0), "yard gate"], [Town.WAKE_SPOT, "beside the bed"]]:
		_check(not town.b.is_blocked(Vector2(spot[0].x, spot[0].z), 0.3), "%s is walkable" % spot[1])
	_check(town.scrap_spots.size() >= 40, "at least 40 scrap spots (%d)" % town.scrap_spots.size())
	_check(town.scrap_spots.size() > 0 and Array(town.scrap_spots).all(func(p: Vector3) -> bool: return not town.b.is_blocked(Vector2(p.x, p.z), 0.4)), "scrap spots are clear")
	_check(town.lamps.size() >= 30, "street lamps along every street (%d)" % town.lamps.size())
	_check(town.paint_buckets.size() == Catalog.PAINTS.size(), "a bucket for every paint")
	_check(town.judges.size() == 3, "three judges' stands")
	var road_hits := 0
	for q in Town.ring_path:
		if town.b.is_blocked(q, 0.0):
			road_hits += 1
	for line in Town.connectors:
		for i in 40:
			if town.b.is_blocked(line[0].lerp(line[1], i / 39.0), 0.0):
				road_hits += 1
	_check(Town.ring_path.size() > 300 and Town.connectors.size() == 4, "a winding road loops around the barangay with 4 roads in")
	_check(road_hits == 0, "the provincial road and its connectors are clear (%d hits)" % road_hits)
	_check(Array(town.recycle_spots).all(func(p: Vector3) -> bool: return absf(p.z - 101.0) > 1.5), "no litter spawns inside the kanal")
	_check(town.recycle_spots.size() >= 250, "lots of places for bottles and cans (%d)" % town.recycle_spots.size())
	_check(not town.b.is_blocked(Vector2(Town.TANOD_WAKE.x, Town.TANOD_WAKE.z), 0.3), "the tanod outpost wake-up spot is clear")
	_check(Town.surface_height(Vector2(Town.CART_HOME.x, Town.CART_HOME.z)) > 0.05 and Town.surface_height(Vector2(0, 50)) == 0.0, "ground heights for pads, sidewalks and roads")
	_check(town.shops.size() == 5 and town.shops.any(func(e: Dictionary) -> bool: return e.kind == "wheels") and town.shops.any(func(e: Dictionary) -> bool: return e.kind == "clothes"),
		"junk shop, supply store, flower shop, tire shop and the ukay-ukay")
	_check(town.shops.all(func(e: Dictionary) -> bool: return e.spots.size() >= Catalog.SHOP_SLOTS[e.kind]), "every shop has room for its daily stock")
	_check(town.pole_bases.size() > 20, "utility poles recorded for tying up banderitas (%d)" % town.pole_bases.size())
	for entry: Dictionary in town.shops:
		var facing := Vector3(-sin(entry.keeper_yaw), 0, -cos(entry.keeper_yaw))
		var counter: Vector3 = entry.keeper + facing * 2.0
		_check(not town.b.is_blocked(Vector2(counter.x, counter.z), 0.3), "%s: you can reach the counter" % entry.name)
		var reachable: bool = entry.spots.all(func(i: Dictionary) -> bool:
			var p: Vector3 = i.pos + facing * 1.6
			return not town.b.is_blocked(Vector2(p.x, p.z), 0.2))
		_check(reachable, "%s: every item can be reached" % entry.name)
	# The new places: somewhere to stand in front of each.
	for spot: Array in [[Town.DEPOT_KEEPER + Vector3(-2.2, 0, 0), "in front of Aling Pacing's counter"], [Town.DEPOT_KEEPER + Vector3(-6.0, 0, 0), "cart parking at the depot"],
			[Town.MARKET_TABLE + Vector3(0, 0, 2.2), "your night market table"], [Town.REPAIR_STALL + Vector3(0, 0, 1.6), "behind your repair stall"],
			[Town.REPAIR_QUEUE, "the front of the repair queue"], [Town.SAVINGS_BOARD + Vector3(0, 0, -2.0), "the savings board"],
			[Town.REQUESTS_BOARD + Vector3(0, 0, -2.2), "the requests board"], [Town.EVAC, "the evacuation centre drop-off"]]:
		_check(not town.b.is_blocked(Vector2(spot[0].x, spot[0].z), 0.3), "%s is walkable" % spot[1])
	var wheels: Dictionary = town.shops.filter(func(e: Dictionary) -> bool: return e.kind == "wheels")[0]
	_check(wheels.gear_spots.size() == Catalog.GEAR_RACK.size() and wheels.gear_spots.all(func(i: Dictionary) -> bool:
		var p: Vector3 = i.pos + Vector3(-1.3, 0, 0)
		return not town.b.is_blocked(Vector2(p.x, p.z), 0.2)), "the gear rack can be reached")
	_check(town.stores.filter(func(st: Dictionary) -> bool: return absf(st.pos.x) < Town.EXTENT and absf(st.pos.z) < Town.EXTENT).size() >= 4, "stores and eateries to deliver to (%d)" % town.stores.size())
	_check(town.stores.all(func(st: Dictionary) -> bool: return not town.b.is_blocked(Vector2(st.pos.x, st.pos.z), 0.3)), "every delivery drop-off is clear")
	var potholes := town.bumps.filter(func(bump: Dictionary) -> bool: return bump.kind == "pothole").size()
	_check(potholes >= 15 and town.bumps.size() > potholes, "potholes, manholes and rough patches on the roads")
	# Every parade route: clear of solid things, stands not on buildings,
	# and the parade is about as long as the original.
	for v in range(1, Town.ROUTES.size()):
		var other_holder := Node3D.new()
		root.add_child(other_holder)
		var other := Town.build(other_holder, false, v)
		var hits := 0
		var at := 0.0
		while at < other.route.length:
			for x: float in [-4.2, -2.0, 0.0, 2.0, 4.2]:
				var q := other.route.point(at, x)
				if other.b.is_blocked(Vector2(q.x, q.z), 0.0):
					hits += 1
			at += 1.0
		var name: String = Town.ROUTES[v].name
		_check(hits == 0, "%s: nothing solid on the route (%d hits)" % [name, hits])
		var bad := 0
		var all_solids: Array[Rect2] = other.b.solids
		var stand_rects := all_solids.filter(func(r: Rect2) -> bool: return r.size.is_equal_approx(Vector2(7.0, 3.0)) or r.size.is_equal_approx(Vector2(3.0, 7.0)))
		for st: Rect2 in stand_rects:
			for r: Rect2 in all_solids:
				if r != st and r.get_area() > 6.0 and st.intersection(r).get_area() > 1.5:
					bad += 1
		_check(stand_rects.size() == 3 and bad == 0, "%s: three judges' stands, none on a building (%d overlaps)" % [name, bad])
		var layout := Town.parade_layout(v)
		_check(layout.finish_s - Town.PARADE_START_S > 250.0 and layout.finish_s - Town.PARADE_START_S < 420.0 and layout.route.length - layout.finish_s > 50.0,
			"%s: a parade-length route (%.0f m to the finish)" % [name, layout.finish_s - Town.PARADE_START_S])
		other_holder.free()
	# The festival maps: the same shops and places, landmarks that block nothing.
	for id: String in Maps.ORDER:
		Maps.use(id)
		var map_holder := Node3D.new()
		root.add_child(map_holder)
		var map_town := Town.build(map_holder, true)
		var route_hits := 0
		var at_s := 0.0
		while at_s < map_town.route.length:
			for x: float in [-4.2, 0.0, 4.2]:
				var q := map_town.route.point(at_s, x)
				if map_town.b.is_blocked(Vector2(q.x, q.z), 0.0):
					route_hits += 1
			at_s += 1.5
		var spots_clear := [Town.TANOD_WAKE, Town.PERMIT_DESK + Vector3(0, 0, -1.2), Town.REGISTRY + Vector3(0, 0, -1.2), Town.CART_HOME, Town.PLAYER_START, Town.REQUESTS_BOARD + Vector3(0, 0, -1.2)].all(
			func(p: Vector3) -> bool: return not map_town.b.is_blocked(Vector2(p.x, p.z), 0.2))
		var kinds := map_town.shops.map(func(e: Dictionary) -> String: return e.kind)
		_check(route_hits == 0 and spots_clear and kinds.size() == 5, "%s: every shop, the parade route and the key spots are clear (%d route hits)" % [Maps.info(id).name, route_hits])
		var map_solids: Array[Rect2] = map_town.b.solids
		var map_overlaps := 0
		for i in map_solids.size():
			for j in range(i + 1, map_solids.size()):
				if map_solids[i].get_area() > 6.0 and map_solids[j].get_area() > 6.0 and not map_solids[i].size.is_equal_approx(map_solids[j].size):
					if map_solids[i].intersection(map_solids[j]).get_area() > 1.5:
						map_overlaps += 1
		_check(map_overlaps == 0, "%s: buildings do not overlap (%d pairs)" % [Maps.info(id).name, map_overlaps])
		map_holder.free()
	Maps.use("karosa")
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
