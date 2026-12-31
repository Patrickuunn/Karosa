class_name Town
extends RefCounted
## Builds Barangay Karosa: streets, buildings, props and the parade route.
## The same layout is used by the menu backdrop, free roam and the parade.

const STREETS := [-70.0, 0.0, 70.0]
const EXTENT := 100.0
## Half-size of the whole map. Outside the barangay grid a winding
## provincial road loops around through fields and scattered houses.
static var OUTER := 215.0
const RING_POINTS := [Vector2(158.5, 42.5), Vector2(152, 95), Vector2(95, 162), Vector2(-25, 168), Vector2(-132, 140),
	Vector2(-172, 45), Vector2(-160, -88), Vector2(-92, -166), Vector2(28, -160), Vector2(128, -122), Vector2(165, -10), Vector2(158.5, 42.5)]
const RING_RADIUS := 34.0
## Sampled centre line of the provincial road, for the map and road checks.
static var ring_path: PackedVector2Array = []
## Straight roads from the barangay streets out to the provincial road.
static var connectors: Array[PackedVector2Array] = []
const ROAD_HALF := 4.5
const WALK := 2.5
const LOT_EDGE := ROAD_HALF + WALK
## Concrete sidewalks are tinted down so they don't glare in the sun.
const SIDEWALK_TINT := Color(0.8, 0.78, 0.74)
const STREET_NAMES_X := ["Mabini St.", "Rizal St.", "Bonifacio St."]
const STREET_NAMES_Z := ["Luna Ave.", "Del Pilar St.", "Aguinaldo St."]

## Home yard (south-east block, facing Del Pilar St.).
const HOUSE := Vector3(30, 0, 27)
const BENCH := Vector3(23.5, 0, 13)
const PAINT_SHELF := Vector3(23.0, 0, 18.5)
const BED := Vector3(33.0, 0, 28.8)
## The tanod outpost by the barangay hall, and where you wake up there.
const TANOD_OUTPOST := Vector3(-17, 0, -62.2)
const TANOD_WAKE := Vector3(-17, 0, -60.4)
## Where you wake up, beside the bed.
const WAKE_SPOT := Vector3(31.6, 0, 28.8)
const CART_HOME := Vector3(31.5, 0, 14)
const PLAYER_START := Vector3(28, 0, 18)
const UPGRADE_SPOT := Vector3(60.0, 0, -6.0)
## Mang Dado the vulcanizador sits here, in front of his shop.
const VULCANIZER := Vector3(58, 0, -6.4)
## The permit window outside the barangay hall.
const PERMIT_DESK := Vector3(-39.4, 0, -63.6)
## The daily requests board, beside the barangay hall.
## The karosa registry desk, where you name your karosa and team.
const REGISTRY := Vector3(-42.0, 0, -63.6)
const REQUESTS_BOARD := Vector3(-45.0, 0, -63.2)
## Flood evacuees are dropped off in front of the barangay hall.
const EVAC := Vector3(-31.0, 0.12, -64.6)
## Aling Pacing's rice, ice and water depot by the south road, past the
## rice fields: where delivery jobs start.
const DEPOT := Vector3(7.8, 0, 134.0)
## Where Aling Pacing stands to hand out deliveries.
const DEPOT_KEEPER := Vector3(9.8, 0, 134.0)
## The night market on the east road out of town, open on fiesta nights.
const NIGHT_MARKET := Vector3(138.0, 0, -7.8)
## Your table at the night market.
const MARKET_TABLE := Vector3(138.0, 0, -11.0)
## Your repair stall at the yard fence, and the queue on the sidewalk.
const REPAIR_STALL := Vector3(39.5, 0, 8.4)
const REPAIR_QUEUE := Vector3(39.5, 0.12, 6.3)
## Your storage shelf, against the left wall inside the house.
const STORAGE := Vector3(25.55, 0, 25.6)
## The savings board by your front door.
const SAVINGS_BOARD := Vector3(26.6, 0, 21.9)
## Climbable heaps of junk behind the junk yard: [centre, radius, height].
const JUNK_HILLS := [[Vector3(33, 0, -36), 9.0, 3.6], [Vector3(46, 0, -42), 6.5, 2.8], [Vector3(27.5, 0, -45), 5.5, 2.4]]
## A hill's flat top, as a share of its radius.
const HILL_TOP := 0.25

## Parade: start east of home, circle the plaza block, finish at the plaza.
const ROUTE_POINTS := [Vector2(98, 0), Vector2(0, 0), Vector2(0, -70), Vector2(-70, -70), Vector2(-70, 0), Vector2(0, 0), Vector2(0, 60)]
const ROUTE_RADIUS := 9.0
const PARADE_START_S := 30.0
const FINISH_POINT := Vector2(-22, 0)
## Every fiesta picks one of these routes. All start east of home on
## Del Pilar St. { name, points, finish, judges } (judges are street spots).
const ROUTES := [
	{"name": "Plaza Loop", "points": ROUTE_POINTS, "finish": FINISH_POINT, "judges": [Vector2(0, -40), Vector2(-56, -70), Vector2(-34, 0)]},
	{"name": "South Barrio Loop", "points": [Vector2(98, 0), Vector2(70, 0), Vector2(70, 70), Vector2(0, 70), Vector2(0, 0), Vector2(-70, 0), Vector2(-70, -92)],
		"finish": Vector2(-70, -25), "judges": [Vector2(70, 38), Vector2(0, 40), Vector2(-38, 0)]},
	{"name": "Junk Yard Run", "points": [Vector2(98, 0), Vector2(70, 0), Vector2(70, -70), Vector2(0, -70), Vector2(0, 0), Vector2(-70, 0), Vector2(-70, 92)],
		"finish": Vector2(-70, 25), "judges": [Vector2(70, -36), Vector2(36, -70), Vector2(-38, 0)]},
]

var route: Route
var finish_s := 0.0
## Parade potholes in route space: { s, x, r }.
var potholes: Array[Dictionary] = []
## Judge stands: { s, side } where side is -1 left or 1 right.
var judges: Array[Dictionary] = []
var scrap_spots: PackedVector3Array = []
## Where bottles, cans and karton turn up: sidewalks, gutters and yards.
var recycle_spots: PackedVector3Array = []
var lamps: Array[OmniLight3D] = []
## Base of every utility pole, so street decorations can be tied to them.
var pole_bases: PackedVector3Array = []
## Scrap you can buy by the kilo, in front of the junk heaps.
var pile_spots: PackedVector3Array = []
## The fenced junk yard. Leaving it with unpaid scrap means giving it back.
var junk_yard := Rect2()
var paint_buckets: Array[Dictionary] = []
## Road hazards the cart feels in free roam: { pos, r, kind }.
var bumps: Array[Dictionary] = []
## Shops: { kind, name, keeper (Vector3), items: [{ scrap, pos, yaw }] }.
var shops: Array[Dictionary] = []
## Areas where street scrap must not spawn (shop floors).
var no_scrap: Array[Rect2] = []
## Places that take deliveries: { name, label, pos } where pos is the
## road edge in front.
var stores: Array[Dictionary] = []
var b := StaticBatch.new()
var root: Node3D
var rng := RandomNumberGenerator.new()


## Which parade route the dressing and judges' stands follow.
var route_variant := 0


static func build(parent: Node3D, with_life := true, variant := 0) -> Town:
	var town := Town.new()
	town.route_variant = clampi(variant, 0, ROUTES.size() - 1)
	town.root = Node3D.new()
	town.root.name = "Town"
	parent.add_child(town.root)
	town._build(with_life)
	return town


func _build(with_life: bool) -> void:
	rng.seed = 20261230
	Mats.night_materials()
	var layout := parade_layout(route_variant)
	route = layout.route
	finish_s = layout.finish_s
	potholes = layout.potholes
	for js: float in layout.judge_s:
		judges.append({"s": js, "side": -1.0})
	_ground_and_streets()
	_home()
	_plaza_block()
	_north_east_block()
	_south_west_block()
	_south_east_neighbours()
	_outskirts()
	_street_furniture()
	_permit_window()
	_requests_board()
	_registry_desk()
	_junk_hills()
	_depot()
	_night_market()
	_repair_stall()
	signboard(SAVINGS_BOARD, 0.0, "IPON\n(savings board)", 0.005, Color(0.3, 0.55, 0.3), Color(1, 1, 0.9), 1.0)
	# After the poles, so the banderitas can be tied to them.
	_parade_dressing()
	_festival_dressing()
	b.commit(root)
	if with_life:
		_life()


## The parade route, finish, potholes, judges and gusts, without building
## anything. Used by the parade rules and their tests.
static func parade_layout(variant := 0) -> Dictionary:
	var plan: Dictionary = ROUTES[clampi(variant, 0, ROUTES.size() - 1)]
	var r := Route.new(PackedVector2Array(plan.points), ROUTE_RADIUS)
	var finish := _route_s_near(r, plan.finish, r.length * 0.6)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4242
	var holes: Array[Dictionary] = []
	var s := PARADE_START_S + 25.0
	while s < finish - 15.0:
		if r.max_curvature(s - 4.0, 8.0) == 0.0:
			holes.append({"s": s, "x": dice.randf_range(-2.6, 2.6), "r": dice.randf_range(0.55, 0.9)})
		s += dice.randf_range(14.0, 26.0)
	var judge_s: Array[float] = []
	for p: Vector2 in plan.judges:
		judge_s.append(r.nearest_s(Vector3(p.x, 0, p.y)))
	# Gusts sweep across the open plaza: [start, end, push].
	var gusts: Array[Vector3] = [Vector3(judge_s[0] + 14.0, judge_s[0] + 24.0, 38.0), Vector3(judge_s[1] + 18.0, judge_s[1] + 30.0, -42.0)]
	return {"route": r, "finish_s": finish, "potholes": holes, "judge_s": judge_s, "gusts": gusts, "name": Maps.route_name(variant), "variant": variant}


static func _route_s_near(r: Route, p: Vector2, from_s: float) -> float:
	var best := from_s
	var best_d := INF
	var s := from_s
	while s < r.length:
		var d := r.point(s).distance_to(Vector3(p.x, 0, p.y))
		if d < best_d:
			best_d = d
			best = s
		s += 0.5
	return best


# --- Helpers ---

func w(tex: String) -> StandardMaterial3D:
	return Mats.world(tex)


## Transform for a lot: origin at the lot's street-facing centre, local -Z
## facing the street.
func lot(pos: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), pos)


func at(xf: Transform3D, local: Vector3, extra_yaw := 0.0) -> Transform3D:
	return Transform3D(xf.basis * Basis(Vector3.UP, extra_yaw), xf * local)


## Box positioned by its base centre in lot space.
func lbox(xf: Transform3D, local: Vector3, size: Vector3, tex: String, color := Color.WHITE, collide := false) -> void:
	b.box(at(xf, local + Vector3(0, size.y / 2.0, 0)), size, w(tex), color, collide)


func sign_text(xf: Transform3D, local: Vector3, words: String, size: float, color: Color, outline := Color.BLACK) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.pixel_size = size
	label.font_size = 64
	label.outline_size = 14
	label.outline_modulate = outline
	label.modulate = color
	label.font = Fonts.display()
	var t := at(xf, local)
	label.transform = Transform3D(t.basis * Basis(Vector3.UP, PI), t.origin)
	label.double_sided = false
	root.add_child(label)
	return label


## A painted board on one or two posts with the text on its front (-Z side).
## Returns the board's world centre.
func signboard(base: Vector3, yaw: float, words: String, size := 0.006, board := Color(0.55, 0.32, 0.18),
		ink := Color(1, 0.95, 0.8), height := 1.6, posts := true) -> Vector3:
	var xf := lot(base, yaw)
	var lines := words.split("\n")
	var longest := 0
	for line in lines:
		longest = maxi(longest, line.length())
	var board_w := longest * 64.0 * size * 0.72 + 0.35
	var h := lines.size() * 64.0 * size * 1.15 + 0.25
	var centre := Vector3(0, height + h / 2.0, 0)
	lbox(xf, centre - Vector3(0, h / 2.0, 0), Vector3(board_w, h, 0.07), "wood", board)
	lbox(xf, centre - Vector3(0, h / 2.0 + 0.04, 0), Vector3(board_w + 0.1, 0.06, 0.1), "wood", board.darkened(0.35))
	lbox(xf, centre + Vector3(0, h / 2.0, 0), Vector3(board_w + 0.1, 0.06, 0.1), "wood", board.darkened(0.35))
	if posts:
		for x: float in ([-board_w / 2.0 + 0.1, board_w / 2.0 - 0.1] if board_w > 1.2 else [0.0]):
			lbox(xf, Vector3(x, 0, 0.06), Vector3(0.08, height + h * 0.9, 0.08), "wood", Color(0.45, 0.3, 0.2), true)
	sign_text(xf, centre + Vector3(0, 0, -0.045), words, size, ink, Color(0.15, 0.08, 0.05))
	return xf * centre


func is_road(p: Vector2, margin := 0.0) -> bool:
	if absf(p.x) <= EXTENT + 2.0 and absf(p.y) <= EXTENT + 2.0:
		for c: float in STREETS:
			if absf(p.x - c) < LOT_EDGE + margin or absf(p.y - c) < LOT_EDGE + margin:
				return true
	return near_outer_road(p, 6.0 + margin)


## Height of the walkable surface at a point: sidewalks, the home yard and
## the cart's parking pad sit a little above the road and grass.
static func surface_height(p: Vector2) -> float:
	var parking := Rect2(CART_HOME.x - 1.5, CART_HOME.z - 2.5, 3.0, 5.0)
	if parking.has_point(p):
		return 0.09
	if Rect2(18.0, 7.0, 24.0, 16.0).has_point(p):
		return 0.07
	if absf(p.x) <= EXTENT and absf(p.y) <= EXTENT:
		for c: float in STREETS:
			for coord: float in [p.x, p.y]:
				var off := absf(coord - c)
				if off > ROAD_HALF and off < ROAD_HALF + WALK:
					var other := p.y if coord == p.x else p.x
					var on_road := false
					for d: float in STREETS:
						if absf(other - d) < ROAD_HALF:
							on_road = true
					if not on_road:
						return 0.12
	return 0.0


## True near the provincial road or the roads that lead out to it.
static func near_outer_road(p: Vector2, reach: float) -> bool:
	for q in ring_path:
		if p.distance_squared_to(q) < reach * reach:
			return true
	for line in connectors:
		var a := line[0]
		var c := line[1]
		var t := clampf((p - a).dot(c - a) / (c - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(c, t)) < reach:
			return true
	return false


# --- Ground, roads and potholes ---

func _ground_and_streets() -> void:
	b.cube(Vector3(0, -0.5, 0), Vector3(OUTER * 2 + 160, 1.0, OUTER * 2 + 160), w("grass"), Maps.info().grass)
	b.add_collision(Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(OUTER * 2 + 160, 1.0, OUTER * 2 + 160), false)
	for i in STREETS.size():
		var c: float = STREETS[i]
		b.cube(Vector3(c, 0.01, 0), Vector3(ROAD_HALF * 2, 0.02, EXTENT * 2), w("asphalt"))
		b.cube(Vector3(0, 0.012, c), Vector3(EXTENT * 2, 0.02, ROAD_HALF * 2), w("asphalt"))
		for side: float in [-1.0, 1.0]:
			var off := c + side * (ROAD_HALF + WALK / 2.0)
			# Sidewalks stop at every crossing so they never cover the road.
			for span: Vector2 in _spans(ROAD_HALF + WALK):
				b.cube(Vector3(off, 0.06, (span.x + span.y) / 2.0), Vector3(WALK, 0.12, span.y - span.x), w("sidewalk"), SIDEWALK_TINT)
			for span: Vector2 in _spans(ROAD_HALF):
				b.cube(Vector3((span.x + span.y) / 2.0, 0.06, off), Vector3(span.y - span.x, 0.12, WALK), w("sidewalk"), SIDEWALK_TINT)
			# Curb paint, yellow and black, the way the barangay does it.
			for k in 40:
				var t := -EXTENT + 2.5 + k * 5.0
				var stripe := Color(0.95, 0.8, 0.15) if k % 2 else Color(0.12, 0.12, 0.12)
				if not _near_crossing(t):
					b.cube(Vector3(c + side * (ROAD_HALF + 0.08), 0.07, t), Vector3(0.16, 0.14, 5.0), w("concrete"), stripe)
					b.cube(Vector3(t, 0.071, c + side * (ROAD_HALF + 0.08)), Vector3(5.0, 0.14, 0.16), w("concrete"), stripe)
		# Gutters with drain grates along both curbs.
		for side: float in [-1.0, 1.0]:
			var g := c + side * (ROAD_HALF - 0.2)
			for span: Vector2 in _spans(ROAD_HALF):
				b.cube(Vector3(g, 0.022, (span.x + span.y) / 2.0), Vector3(0.4, 0.01, span.y - span.x), w("concrete"), Color(0.45, 0.45, 0.45))
				b.cube(Vector3((span.x + span.y) / 2.0, 0.023, g), Vector3(span.y - span.x, 0.01, 0.4), w("concrete"), Color(0.45, 0.45, 0.45))
			for k in 16:
				var t := -EXTENT + 8.0 + k * 12.0
				if not _near_crossing(t):
					_grate(Vector3(g, 0.03, t), 0.0)
					_grate(Vector3(t, 0.031, g), PI / 2.0)
	for i in STREETS.size():
		for j in STREETS.size():
			var cross := Vector3(STREETS[i], 0, STREETS[j])
			b.cube(cross + Vector3(0, 0.03, 0), Vector3(ROAD_HALF * 2, 0.02, ROAD_HALF * 2), w("asphalt"))
			# Zebra crossings on all four sides.
			for k in 9:
				var x := -ROAD_HALF + 0.5 + k * 1.0
				for side: float in [-1.0, 1.0]:
					var d := side * (ROAD_HALF + 1.4)
					b.cube(cross + Vector3(x, 0.034, d), Vector3(0.5, 0.01, 2.2), w("plain"), Color(0.95, 0.95, 0.9))
					b.cube(cross + Vector3(d, 0.035, x), Vector3(2.2, 0.01, 0.5), w("plain"), Color(0.95, 0.95, 0.9))
	# Manholes, rough patches and extra potholes on every street.
	for k in 22:
		var c: float = STREETS[k % 3]
		var along := rng.randf_range(-92, 92)
		if _near_crossing(along):
			continue
		var off := rng.randf_range(-2.2, 2.2)
		var p := Vector3(c + off, 0, along) if k % 2 else Vector3(along, 0, c + off)
		b.cylinder(Transform3D(Basis(), p + Vector3(0, 0.035, 0)), 0.42, 0.42, 0.02, w("metal"), Color(0.35, 0.33, 0.3), 12)
		for bar in 4:
			b.cube(p + Vector3(0, 0.047, -0.27 + bar * 0.18), Vector3(0.6, 0.006, 0.05), w("metal"), Color(0.22, 0.21, 0.2))
		bumps.append({"pos": p, "r": 0.4, "kind": "manhole"})
	for k in 12:
		var c: float = STREETS[k % 3]
		var along := rng.randf_range(-90, 90)
		if not _near_crossing(along):
			var off := rng.randf_range(-1.8, 1.8)
			_steel_plate(Vector3(c + off, 0, along) if k % 2 else Vector3(along, 0, c + off), 0.0 if k % 2 else PI / 2.0)
	for k in 18:
		var c: float = STREETS[k % 3]
		var along := rng.randf_range(-90, 90)
		if _near_crossing(along):
			continue
		var length := rng.randf_range(5.0, 11.0)
		var p := Vector3(c + rng.randf_range(-1.5, 1.5), 0, along) if k % 2 else Vector3(along, 0, c + rng.randf_range(-1.5, 1.5))
		var size := Vector3(rng.randf_range(3.0, 5.5), 0.012, length) if k % 2 else Vector3(length, 0.012, rng.randf_range(3.0, 5.5))
		b.cube(p + Vector3(0, 0.032, 0), size, w("dirt"), Color(0.62, 0.58, 0.55))
		for g in 14:
			b.cube(p + Vector3(rng.randf_range(-size.x, size.x) * 0.45, 0.04, rng.randf_range(-size.z, size.z) * 0.45), Vector3(0.18, 0.04, 0.15), w("concrete"), Color(0.5, 0.48, 0.45), false, rng.randf() * PI)
		bumps.append({"pos": p, "r": maxf(size.x, size.z) / 2.0, "extent": Vector2(size.x, size.z) / 2.0, "kind": "rough"})
	for hole in potholes:
		var hp := route.point(hole.s, hole.x)
		_pothole(hp, hole.r)
		bumps.append({"pos": hp, "r": hole.r, "kind": "pothole"})
	for k in 14:
		var c: float = STREETS[rng.randi() % 3]
		var along := rng.randf_range(-90, 90)
		var p := Vector3(c + rng.randf_range(-3, 3), 0, along) if k % 2 else Vector3(along, 0, c + rng.randf_range(-3, 3))
		if (c != 0.0 or k % 2 == 0) and not _near_crossing(along):
			var r := rng.randf_range(0.5, 1.0)
			_pothole(p, r)
			bumps.append({"pos": p, "r": r, "kind": "pothole"})
	_open_canals()


## Open stretches of roadside canal where the grates are missing. A wheel
## that drops in jolts the cart to a stop. They fill up when it rains.
## (Their own random numbers, so the rest of the town stays where it was.)
func _open_canals() -> void:
	var canal_rng := RandomNumberGenerator.new()
	canal_rng.seed = 7171
	var keep_clear: Array[Vector3] = [CART_HOME, VULCANIZER, UPGRADE_SPOT, PERMIT_DESK, DEPOT, NIGHT_MARKET, REPAIR_STALL, PLAYER_START]
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.22, 0.3, 0.28, 0.9)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.1
	water.metallic = 0.3
	var tries := 0
	var made := 0
	while made < 9 and tries < 60:
		tries += 1
		var c: float = STREETS[canal_rng.randi() % 3]
		var along := canal_rng.randf_range(-88, 88)
		var side := -1.0 if canal_rng.randf() < 0.5 else 1.0
		var x_axis := canal_rng.randf() < 0.5
		var length := canal_rng.randf_range(5.0, 9.0)
		if _near_crossing(along) or _near_crossing(along - length / 2.0) or _near_crossing(along + length / 2.0):
			continue
		var g := c + side * (ROAD_HALF - 0.45)
		var p := Vector3(g, 0, along) if x_axis else Vector3(along, 0, g)
		if keep_clear.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 16.0):
			continue
		if bumps.any(func(bump: Dictionary) -> bool: return bump.kind == "canal" and bump.pos.distance_to(p) < 20.0):
			continue
		var size := Vector3(0.9, 0.01, length) if x_axis else Vector3(length, 0.01, 0.9)
		b.cube(p + Vector3(0, 0.04, 0), size, w("dirt"), Color(0.12, 0.11, 0.1))
		b.cube(p + Vector3(0, 0.045, 0), Vector3(size.x - 0.1, 0.01, size.z - 0.1) if x_axis else Vector3(size.x - 0.1, 0.01, size.z - 0.1), water)
		# Broken concrete lips along both edges.
		for lip: float in [-0.5, 0.5]:
			var lp := p + (Vector3(lip, 0.05, 0) if x_axis else Vector3(0, 0.05, lip))
			b.cube(lp, Vector3(0.1, 0.06, length) if x_axis else Vector3(length, 0.06, 0.1), w("concrete"), Color(0.55, 0.55, 0.52))
		# Some have a warning: a striped barrel at one end.
		if made % 2 == 0:
			var end := p + (Vector3(0, 0, length / 2.0 + 0.4) if x_axis else Vector3(length / 2.0 + 0.4, 0, 0))
			b.cylinder(Transform3D(Basis(), end + Vector3(0, 0.45, 0)), 0.3, 0.3, 0.9, w("metal"), Color(0.95, 0.45, 0.1), 10)
			b.cylinder(Transform3D(Basis(), end + Vector3(0, 0.55, 0)), 0.31, 0.31, 0.14, w("plain"), Color(0.97, 0.97, 0.95), 10)
		bumps.append({"pos": p, "r": length / 2.0, "extent": Vector2(size.x, size.z) / 2.0, "kind": "canal"})
		made += 1


## Stretches of a street between crossings, leaving `gap` clear around each.
func _spans(gap: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var start := -EXTENT
	for c: float in STREETS:
		out.append(Vector2(start, c - gap))
		start = c + gap
	out.append(Vector2(start, EXTENT))
	return out


## Steel plates laid over road diggings, common on unfinished streets.
func _steel_plate(p: Vector3, yaw: float) -> void:
	var size := Vector3(2.4, 0.03, 1.6)
	b.cube(p + Vector3(0, 0.05, 0), size, w("metal"), Color(0.5, 0.48, 0.45), false, yaw)
	b.cube(p + Vector3(0, 0.052, 0), size * Vector3(0.96, 1.0, 0.9), w("rust"), Color(0.75, 0.7, 0.65), false, yaw)
	for corner: Vector2 in [Vector2(-1.1, -0.7), Vector2(1.1, -0.7), Vector2(-1.1, 0.7), Vector2(1.1, 0.7)]:
		b.cube(p + Vector3(corner.x, 0.07, corner.y).rotated(Vector3.UP, yaw), Vector3(0.06, 0.02, 0.06), w("metal"), Color(0.3, 0.3, 0.3))
	bumps.append({"pos": p, "r": 1.0, "kind": "plate"})


func _grate(p: Vector3, yaw: float) -> void:
	b.cube(p, Vector3(0.42, 0.012, 0.8), w("metal"), Color(0.18, 0.18, 0.18), false, yaw)
	for i in 6:
		var off := Vector3(0, 0.008, -0.3 + i * 0.12).rotated(Vector3.UP, yaw)
		b.cube(p + off, Vector3(0.38, 0.01, 0.04), w("metal"), Color(0.4, 0.4, 0.4), false, yaw)


func _crossing_of(p: Vector2) -> bool:
	for c: float in STREETS:
		for d: float in STREETS:
			if absf(p.x - c) < LOT_EDGE and absf(p.y - d) < LOT_EDGE:
				return true
	return false


func _near_crossing(t: float) -> bool:
	for c: float in STREETS:
		if absf(t - c) < LOT_EDGE + 2.5:
			return true
	return false


func _pothole(p: Vector3, r: float) -> void:
	var sides := 9
	for i in sides:
		var a := TAU * i / sides
		var rr := r * rng.randf_range(0.65, 1.0)
		b.cube(p + Vector3(cos(a) * rr * 0.5, 0.034, sin(a) * rr * 0.5), Vector3(rr, 0.012, rr * 0.7), w("dirt"), Color(0.35, 0.3, 0.26), false, a)
	b.cube(p + Vector3(0, 0.036, 0), Vector3(r * 1.1, 0.012, r * 0.9), w("asphalt"), Color(0.25, 0.24, 0.24), false, rng.randf() * PI)
	b.cylinder(Transform3D(Basis(), p + Vector3(0, 0.04, 0)), r * 0.6, r * 0.45, 0.01, w("plain"), Color(0.13, 0.12, 0.12), 7)


# --- Parade dressing ---

func _parade_dressing() -> void:
	# Banderitas zig-zag across the route every 9 m.
	var s := 6.0
	var colors := [Color(0.9, 0.15, 0.2), Color(1.0, 0.82, 0.12), Color(0.15, 0.35, 0.85), Color(0.97, 0.97, 0.95), Color(0.3, 0.75, 0.35), Color(1.0, 0.45, 0.7)]
	while s < route.length - 4.0:
		if route.max_curvature(s - 3.0, 6.0) == 0.0:
			# Each end is tied to a utility pole if one is close, or to a
			# bamboo pole planted on the sidewalk.
			var left := _tie_point(route.point(s, -ROAD_HALF - 0.6), 5.6)
			var right := _tie_point(route.point(s + 4.0, ROAD_HALF + 0.6), 5.6)
			var pts := b.wire(left, right, 0.7, w("plain"), rng, 0.0, 0.02)
			for k in range(1, pts.size() * 3):
				var t := float(k) / (pts.size() * 3)
				var p := _along(pts, t)
				var dir := (right - left).normalized()
				b.flag(p - dir * 0.13, p + dir * 0.13, p + Vector3(0, -0.38, 0), w("fabric"), colors[k % colors.size()])
		s += 9.0
	# Judges' stands.
	for judge in judges:
		# On whichever side of the street has room for the stand, sliding
		# along the street a little if neither side does.
		var placed := false
		var slides: Array[float] = [0.0]
		for k in range(1, 13):
			slides.append_array([k * 3.0, -k * 3.0])
		for slide: float in slides:
			for side_try: float in [-1.0, 1.0]:
				if _stand_fits(judge.s + slide, side_try):
					judge.s += slide
					judge.side = side_try
					placed = true
					break
			if placed:
				break
		var js: float = judge.s
		var side: float = judge.side
		var at_s := route.sample(js)
		var base: Vector3 = at_s.pos + at_s.right * side * (LOT_EDGE + 1.6)
		var xf := lot(base, at_s.yaw + (PI / 2.0 if side > 0 else -PI / 2.0))
		lbox(xf, Vector3(0, 0, 0), Vector3(7.0, 0.6, 3.0), "wood", Color(0.75, 0.55, 0.35), true)
		lbox(xf, Vector3(0, 0.6, -0.6), Vector3(6.0, 0.8, 0.6), "fabric", Color(0.12, 0.3, 0.75))
		lbox(xf, Vector3(0, 0.6, 1.4), Vector3(7.0, 3.2, 0.15), "fabric", Color(0.9, 0.15, 0.2))
		for x: float in [-3.4, 3.4]:
			lbox(xf, Vector3(x, 0.6, -1.4), Vector3(0.12, 2.9, 0.12), "bamboo")
			lbox(xf, Vector3(x, 0.6, 1.3), Vector3(0.12, 2.9, 0.12), "bamboo")
		b.gable(at(xf, Vector3(0, 3.5, 0), PI / 2.0), 3.4, 0.9, 7.6, w("fabric"), Color(1.0, 0.82, 0.12))
		lbox(xf, Vector3(0, 2.55, -1.42), Vector3(4.2, 0.9, 0.06), "fabric", Color(0.75, 0.08, 0.12))
		sign_text(xf, Vector3(0, 3.0, -1.47), "HURADO", 0.012, Color(1, 0.9, 0.3), Color(0.5, 0.05, 0.05))
	# Finish arch.
	var fin := route.sample(finish_s)
	var arch := lot(fin.pos, fin.yaw)
	for side: float in [-1.0, 1.0]:
		lbox(arch, Vector3(side * (ROAD_HALF + 0.8), 0, 0), Vector3(0.7, 6.5, 0.7), "bamboo", Color(0.9, 0.8, 0.5), true)
	lbox(arch, Vector3(0, 5.6, 0), Vector3(ROAD_HALF * 2 + 2.4, 1.2, 0.4), "fabric", Color(0.9, 0.15, 0.2))
	# Floats arrive from the +Z side, so FINISH faces them.
	var finish_sign := sign_text(arch, Vector3(0, 6.2, 0.25), Maps.info().finish, 0.0085, Color(1, 0.92, 0.3))
	finish_sign.rotation.y += PI
	sign_text(arch, Vector3(0, 6.2, -0.25), "MABUHAY!", 0.014, Color(1, 0.92, 0.3))
	# Start banner near the player's house.
	var start := route.sample(PARADE_START_S + 8.0)
	var gate := lot(start.pos, start.yaw)
	lbox(gate, Vector3(0, 5.8, 0), Vector3(ROAD_HALF * 2 + 1.5, 0.9, 0.1), "fabric", Color(0.15, 0.35, 0.85))
	var start_words: String = "PARADA NG KARO - SIMULA" if Maps.info().start == "" else "START - %s" % Maps.info().start
	var start_sign := sign_text(gate, Vector3(0, 6.25, 0.08), start_words, 0.0085, Color.WHITE)
	start_sign.rotation.y += PI
	for side: float in [-1.0, 1.0]:
		lbox(gate, Vector3(side * (ROAD_HALF + 0.75), 0, 0), Vector3(0.25, 6.7, 0.25), "bamboo", Color.WHITE, true)


## True if a judges' stand fits beside the route at s on `side`.
func _stand_fits(at_s: float, side: float) -> bool:
	if route.max_curvature(at_s - 5.0, 10.0) > 0.0:
		return false
	var probe := route.sample(at_s)
	for along: float in [-3.5, -1.75, 0.0, 1.75, 3.5]:
		for across: float in [-1.5, 0.0, 1.5]:
			var q: Vector3 = probe.pos + probe.right * side * (LOT_EDGE + 1.6 + across) + probe.forward * along
			if b.is_blocked(Vector2(q.x, q.z), 0.3):
				return false
	return true


## True if p is on the parade route's roadway (within `reach` of its lane).
func _on_route(p: Vector3, reach: float) -> bool:
	var along := 0.0
	while along < route.length:
		var q := route.point(along)
		if Vector2(q.x - p.x, q.z - p.z).length() < ROAD_HALF + reach * 0.5:
			return true
		along += 1.0
	return false


## Where a string of banderitas is tied: the nearest utility pole within
## 2.5 m, otherwise a new bamboo pole at `base`.
func _tie_point(base: Vector3, height: float) -> Vector3:
	var best := Vector3.INF
	var best_d := 2.5
	for pole in pole_bases:
		var d := Vector2(pole.x - base.x, pole.z - base.z).length()
		if d < best_d:
			best_d = d
			best = pole
	if best != Vector3.INF:
		var tie := Vector3(best.x, height, best.z)
		b.cylinder(Transform3D(Basis(), tie + Vector3(0, -0.06, 0)), 0.16, 0.16, 0.12, w("plain"), Color(0.2, 0.2, 0.2), 8)
		return tie
	b.post(Vector3(base.x, 0, base.z), 0.07, height + 0.35, w("bamboo"), Color(0.88, 0.76, 0.45), 6, true)
	b.cube(Vector3(base.x, 0.06, base.z), Vector3(0.3, 0.12, 0.3), w("concrete"), Color(0.7, 0.7, 0.68))
	b.cylinder(Transform3D(Basis(), Vector3(base.x, height - 0.06, base.z)), 0.1, 0.1, 0.12, w("plain"), Color(0.2, 0.2, 0.2), 6)
	return Vector3(base.x, height, base.z)


func _permit_window() -> void:
	var xf := lot(PERMIT_DESK, 0.0)
	lbox(xf, Vector3.ZERO, Vector3(1.8, 0.95, 0.6), "wood", Color(0.6, 0.42, 0.25), true)
	lbox(xf, Vector3(0, 0.95, 0), Vector3(1.9, 0.06, 0.7), "wood", Color(0.45, 0.3, 0.18))
	lbox(xf, Vector3(-0.35, 1.01, -0.05), Vector3(0.42, 0.015, 0.3), "plain", Color(0.98, 0.97, 0.92))
	lbox(xf, Vector3(0.4, 1.01, 0), Vector3(0.14, 0.1, 0.14), "plain", Color(0.7, 0.1, 0.1))
	for x: float in [-0.85, 0.85]:
		lbox(xf, Vector3(x, 0.95, 0.2), Vector3(0.07, 1.4, 0.07), "metal", Color(0.3, 0.3, 0.3))
	lbox(xf, Vector3(0, 2.3, 0.2), Vector3(2.0, 0.55, 0.07), "plain", Color(0.97, 0.95, 0.85))
	sign_text(xf, Vector3(0, 2.58, 0.14), "PERMIT WINDOW\nKAROSA / PASSENGERS", 0.0028, Color(0.1, 0.2, 0.55), Color(1, 1, 1))


func _registry_desk() -> void:
	var xf := lot(REGISTRY, 0.0)
	lbox(xf, Vector3.ZERO, Vector3(1.1, 0.95, 0.6), "wood", Color(0.6, 0.42, 0.25), true)
	lbox(xf, Vector3(0, 0.95, 0), Vector3(1.2, 0.06, 0.7), "wood", Color(0.45, 0.3, 0.18))
	lbox(xf, Vector3(0, 1.01, 0), Vector3(0.4, 0.015, 0.3), "plain", Color(0.98, 0.97, 0.92))
	lbox(xf, Vector3(0, 1.9, 0.2), Vector3(1.3, 0.45, 0.07), "plain", Color(0.97, 0.95, 0.85))
	sign_text(xf, Vector3(0, 1.9, 0.14), "KAROSA REGISTRY\nName your karosa", 0.0026, Color(0.55, 0.1, 0.1), Color(1, 1, 1))


## A corkboard beside the barangay hall with today's requests.
func _requests_board() -> void:
	signboard(REQUESTS_BOARD, 0.0, "REQUESTS BOARD\nMga pakiusap ngayong araw", 0.0042, Color(0.6, 0.42, 0.25), Color(1, 0.97, 0.85), 1.0)
	var xf := lot(REQUESTS_BOARD, 0.0)
	for k in 3:
		lbox(xf, Vector3(-0.55 + k * 0.55, 1.2, -0.09), Vector3(0.4, 0.5, 0.01), "plain", Color(0.98, 0.97, 0.9))


## Aling Pacing's depot: rice sacks, ice and water jugs for the stores.
func _depot() -> void:
	var xf := lot(DEPOT, PI / 2.0)
	var wall := Color(0.92, 0.9, 0.8)
	lbox(xf, Vector3(0, 0, 7.0), Vector3(10.0, 3.2, 0.2), "hollow_block", wall, true)
	for side: float in [-1.0, 1.0]:
		lbox(xf, Vector3(side * 5.0, 0, 3.5), Vector3(0.2, 3.2, 7.0), "hollow_block", wall, true)
	lbox(xf, Vector3(0, 0, 3.5), Vector3(10.0, 0.08, 7.0), "concrete", Color(0.75, 0.74, 0.7))
	lbox(xf, Vector3(0, 3.2, 3.0), Vector3(10.6, 0.1, 8.4), "roof", Color(0.35, 0.5, 0.75))
	for x: float in [-4.9, 4.9]:
		lbox(xf, Vector3(x, 0, -1.0), Vector3(0.15, 3.2, 0.15), "metal", Color(0.3, 0.3, 0.32), true)
	lbox(xf, Vector3(0, 3.3, -1.1), Vector3(9.0, 0.9, 0.1), "plain", Color(0.15, 0.45, 0.25))
	sign_text(xf, Vector3(0, 3.75, -1.17), "BIGASAN AT YELO NI ALING PACING\nRice - Ice - Water - Deliveries", 0.0046, Color(1, 0.97, 0.8))
	# Stacks of rice sacks, an ice chest and rows of water jugs.
	for k in 3:
		for h in 3 - k % 2:
			lbox(xf, Vector3(-3.8 + k * 0.8, h * 0.24, 5.6), Vector3(0.7, 0.24, 0.5), "fabric", Color(0.93, 0.9, 0.8).darkened(h * 0.04))
	lbox(xf, Vector3(1.6, 0, 5.8), Vector3(1.8, 0.9, 0.9), "metal", Color(0.85, 0.9, 0.95), true)
	sign_text(xf, Vector3(1.6, 1.2, 5.3), "YELO", 0.004, Color(0.2, 0.4, 0.8), Color(1, 1, 1))
	for k in 8:
		b.post(xf * Vector3(3.2 + (k % 4) * 0.4, 0, 3.6 + floori(k / 4.0) * 0.45), 0.15, 0.4, w("plain"), Color(0.35, 0.65, 0.95), 10)
	lbox(xf, Vector3(0, 0, 1.4), Vector3(3.0, 0.95, 0.6), "wood", Color(0.55, 0.38, 0.22), true)
	no_scrap.append(_rect_of(xf, Vector3(0, 0, 3.0), Vector2(11.0, 9.0)))


## A row of tiangge stalls with string lights on the east road. On fiesta
## nights vendors fill them and you can sell your painted work.
func _night_market() -> void:
	var xf := lot(NIGHT_MARKET, PI)
	b.cube(xf * Vector3(0, 0.03, 5.0), Vector3(26.0, 0.04, 11.0), w("dirt"), Color(0.75, 0.68, 0.55))
	var colors := [Color(0.9, 0.25, 0.3), Color(0.2, 0.45, 0.85), Color(1.0, 0.75, 0.15), Color(0.3, 0.7, 0.4), Color(0.9, 0.45, 0.75)]
	for k in 5:
		var x := -10.0 + k * 5.0
		lbox(xf, Vector3(x, 0, 3.2), Vector3(3.2, 0.85, 0.9), "wood", Color(0.6, 0.42, 0.25), true)
		lbox(xf, Vector3(x, 0.85, 3.2), Vector3(3.25, 0.02, 0.95), "fabric", colors[k])
		for side: float in [-1.6, 1.6]:
			for z: float in [2.2, 4.4]:
				lbox(xf, Vector3(x + side, 0, z), Vector3(0.08, 2.4, 0.08), "bamboo")
		lbox(xf, Vector3(x, 2.4, 3.3), Vector3(3.6, 0.05, 2.8), "fabric", colors[(k + 2) % colors.size()])
	signboard(xf * Vector3(0, 0, -0.6), PI, "NIGHT MARKET - TIANGGE SA GABI\nOpen on fiesta nights (no curfew)", 0.0042, Color(0.15, 0.12, 0.3), Color(1, 0.85, 0.35), 2.6)
	sign_text(xf, Vector3(0, 1.4, 2.65), "YOUR TABLE\nSell painted work", 0.003, Color(1, 0.95, 0.7))
	no_scrap.append(_rect_of(xf, Vector3(0, 0, 4.0), Vector2(27.0, 9.0)))


## Your little repair stall at the yard fence.
func _repair_stall() -> void:
	var xf := lot(REPAIR_STALL, 0.0)
	lbox(xf, Vector3.ZERO, Vector3(1.8, 0.85, 0.6), "wood", Color(0.62, 0.42, 0.25), true)
	lbox(xf, Vector3(0, 0.85, 0), Vector3(1.85, 0.03, 0.65), "metal", Color(0.4, 0.42, 0.45))
	for x: float in [-0.85, 0.85]:
		lbox(xf, Vector3(x, 0.85, 0.25), Vector3(0.06, 1.3, 0.06), "bamboo")
	lbox(xf, Vector3(0, 2.15, 0.0), Vector3(2.1, 0.05, 1.1), "fabric", Color(0.2, 0.5, 0.8))
	lbox(xf, Vector3(0, 1.7, -0.32), Vector3(1.9, 0.42, 0.05), "plain", Color(0.98, 0.95, 0.85))
	sign_text(xf, Vector3(0, 1.91, -0.36), "AYOS SILYA AT BENTILADOR\n(repairs)", 0.0026, Color(0.7, 0.1, 0.1), Color(1, 1, 1))


## Height of the junk hills at a point (0 away from them).
static func junk_hill_height(p: Vector2) -> float:
	var best := 0.0
	for hill: Array in JUNK_HILLS:
		var centre: Vector3 = hill[0]
		var radius: float = hill[1]
		var d := p.distance_to(Vector2(centre.x, centre.z))
		if d < radius:
			best = maxf(best, float(hill[2]) * minf((radius - d) / (radius * (1.0 - HILL_TOP)), 1.0))
	return best


func _junk_hills() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8128
	const SIDES := 18
	for hill: Array in JUNK_HILLS:
		var centre: Vector3 = hill[0]
		var radius: float = hill[1]
		var height: float = hill[2]
		b.cylinder(Transform3D(Basis(), centre + Vector3(0, height / 2.0, 0)), radius, radius * HILL_TOP, height, w("dirt"), Color(0.72, 0.62, 0.5), SIDES)
		var points := PackedVector3Array()
		for i in SIDES:
			var a := TAU * i / SIDES
			points.append(Vector3(cos(a) * radius, 0, sin(a) * radius))
			points.append(Vector3(cos(a) * radius * HILL_TOP, height, sin(a) * radius * HILL_TOP))
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		shape.shape = hull
		body.add_child(shape)
		body.position = centre
		root.add_child(body)
		# Flat, rusty bits half buried in the slopes.
		for k in int(radius * 7):
			var a := dice.randf() * TAU
			var d := sqrt(dice.randf()) * radius * 0.92
			var bit := centre + Vector3(cos(a) * d, 0, sin(a) * d)
			bit.y = junk_hill_height(Vector2(bit.x, bit.z))
			b.cube(bit, Vector3(dice.randf_range(0.2, 0.7), 0.06, dice.randf_range(0.2, 0.6)), w(["rust", "metal", "wood", "fabric"][k % 4]),
				Color.from_hsv(dice.randf(), 0.3, dice.randf_range(0.5, 0.9)), false, dice.randf() * PI)
	signboard(Vector3(38.5, 0, -27.0), PI, "TAMBAKAN\nFree to search. Watch your step!", 0.0032, Color(0.55, 0.32, 0.18), Color(1, 0.95, 0.8), 1.0)


func _along(pts: PackedVector3Array, t: float) -> Vector3:
	var f := t * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - i)


# --- Your home and workshop ---

func _home() -> void:
	var home := lot(HOUSE, 0.0)
	var wall := Color(0.98, 0.86, 0.62)
	# Floor and walls, with a door facing the yard.
	lbox(home, Vector3(0, 0, 0), Vector3(10, 0.15, 7), "tile", Color(0.9, 0.85, 0.78))
	lbox(home, Vector3(0, 0, 3.4), Vector3(10, 3.2, 0.2), "plaster", wall, true)
	lbox(home, Vector3(-4.9, 0, 0), Vector3(0.2, 3.2, 7), "plaster", wall, true)
	lbox(home, Vector3(4.9, 0, 0), Vector3(0.2, 3.2, 7), "plaster", wall, true)
	lbox(home, Vector3(-3.0, 0, -3.4), Vector3(4.0, 3.2, 0.2), "plaster", wall, true)
	lbox(home, Vector3(3.5, 0, -3.4), Vector3(3.0, 3.2, 0.2), "plaster", wall, true)
	lbox(home, Vector3(0.5, 2.3, -3.4), Vector3(3.0, 0.9, 0.2), "plaster", wall)
	lbox(home, Vector3(-4.9, 0, 0), Vector3(0.21, 0.6, 7.01), "plaster", Color(0.6, 0.45, 0.3))
	for x: float in [-3.0, 3.5]:
		b.cube(home * Vector3(x, 1.7, -3.51), Vector3(1.4, 1.0, 0.04), Mats.window_glow, Color.WHITE)
		for k in 5:
			b.cube(home * Vector3(x - 0.6 + k * 0.3, 1.7, -3.55), Vector3(0.03, 1.0, 0.03), w("metal"), Color(0.2, 0.2, 0.2))
	b.gable(at(home, Vector3(0, 3.2, 0), PI / 2.0), 8.0, 1.8, 11.2, w("roof"), Color(0.75, 0.3, 0.22))
	# Inside: bed, cabinet, table, electric fan, family photo.
	var bed := lot(BED, 0.0)
	lbox(bed, Vector3.ZERO, Vector3(1.6, 0.45, 2.3), "wood", Color(0.55, 0.35, 0.2), true)
	lbox(bed, Vector3(0, 0.45, 0), Vector3(1.5, 0.15, 2.2), "fabric", Color(0.3, 0.5, 0.85))
	lbox(bed, Vector3(0, 0.6, 0.8), Vector3(1.2, 0.15, 0.45), "fabric", Color(0.97, 0.97, 0.95))
	lbox(bed, Vector3(0, 0.6, -0.3), Vector3(1.45, 0.06, 1.3), "fabric", Color(0.95, 0.5, 0.6))
	lbox(home, Vector3(-3.8, 0, 2.5), Vector3(1.6, 2.0, 0.7), "wood", Color(0.5, 0.32, 0.2), true)
	lbox(home, Vector3(-1.5, 0, 1.0), Vector3(1.4, 0.75, 0.9), "wood", Color(0.62, 0.42, 0.25), true)
	# The storage shelf (estante): four boards on a wooden frame.
	var shelf_xf := lot(STORAGE, -PI / 2.0)
	for x: float in [-1.05, 1.05]:
		lbox(shelf_xf, Vector3(x, 0, 0), Vector3(0.08, 2.0, 0.55), "wood", Color(0.5, 0.33, 0.2), true)
	lbox(shelf_xf, Vector3(0, 0, 0.26), Vector3(2.1, 2.0, 0.04), "wood", Color(0.45, 0.3, 0.18))
	for k in 4:
		lbox(shelf_xf, Vector3(0, 0.1 + k * 0.5, 0), Vector3(2.1, 0.04, 0.55), "wood", Color(0.62, 0.42, 0.25))
	signboard(STORAGE + Vector3(0.1, 0, 0), -PI / 2.0, "ESTANTE (storage)", 0.003, Color(0.95, 0.9, 0.8), Color(0.3, 0.15, 0.1), 2.05, false)
	lbox(home, Vector3(-0.6, 0.75, 3.25), Vector3(0.8, 0.6, 0.05), "plain", Color(0.15, 0.2, 0.3))
	sign_text(home, Vector3(-0.6, 1.05, 3.2), "Home Sweet\nHome", 0.0016, Color(1, 0.95, 0.85))
	signboard(Vector3(BED.x, 0, 30.26), 0.0, "KAMA (bed)", 0.004, Color(0.95, 0.9, 0.8), Color(0.3, 0.15, 0.4), 1.4, false)
	# Yard: concrete pad, bamboo fence with a gate to the street.
	b.cube(Vector3(30, 0.04, 15), Vector3(24, 0.06, 16), w("concrete"), Color(0.74, 0.72, 0.68))
	for x: float in [17.5, 42.5]:
		_fence(Vector3(x, 0, 7.5), Vector3(x, 0, 31))
	_fence(Vector3(17.5, 0, 7.5), Vector3(26.5, 0, 7.5))
	_fence(Vector3(36.5, 0, 7.5), Vector3(42.5, 0, 7.5))
	_fence(Vector3(17.5, 0, 31), Vector3(42.5, 0, 31))
	# Saw bench with a vise and offcuts.
	var bench := lot(BENCH, PI / 2.0)
	lbox(bench, Vector3.ZERO, Vector3(2.2, 0.9, 1.0), "wood", Color(0.62, 0.42, 0.25), true)
	lbox(bench, Vector3(-0.8, 0.9, 0), Vector3(0.25, 0.2, 0.3), "metal", Color(0.3, 0.35, 0.4))
	for k in 4:
		lbox(bench, Vector3(0.4 + k * 0.15, 0.9, 0.3), Vector3(0.1, 0.05, 0.25), "wood", Color(0.8, 0.62, 0.4))
	signboard(BENCH + Vector3(-0.9, 0, 0), PI / 2.0, "LAGARI\n(saw bench)", 0.005, Color(0.55, 0.32, 0.18), Color(1, 0.95, 0.8), 1.3)
	# Paint shelf: buckets are looked up by colour.
	var shelf := lot(PAINT_SHELF, PI / 2.0)
	lbox(shelf, Vector3.ZERO, Vector3(4.0, 0.6, 0.9), "wood", Color(0.55, 0.38, 0.22), true)
	var k := 0
	for paint_name: String in Catalog.PAINTS:
		var p := shelf * Vector3(-1.6 + k * 0.64, 0.6, 0)
		var c: Color = Catalog.PAINTS[paint_name]
		b.post(p, 0.22, 0.4, w("metal"), Color(0.75, 0.75, 0.78))
		b.cylinder(Transform3D(Basis(), p + Vector3(0, 0.41, 0)), 0.2, 0.2, 0.02, w("plain"), c)
		b.cube(p + shelf.basis * Vector3(0, 0.22, -0.21), Vector3(0.3, 0.16, 0.03), w("plain"), c, false, PI / 2.0)
		paint_buckets.append({"name": paint_name, "color": c, "pos": p + Vector3(0, 0.3, 0)})
		k += 1
	signboard(PAINT_SHELF + Vector3(-0.9, 0, 0), PI / 2.0, "PINTURA\n(paint)", 0.005, Color(0.2, 0.4, 0.75), Color(1, 1, 0.9), 1.2)
	# Cart parking spot and a wall of tools.
	b.cube(CART_HOME + Vector3(0, 0.075, 0), Vector3(3.0, 0.02, 5.0), w("plain"), Color(0.95, 0.8, 0.2))
	b.cube(CART_HOME + Vector3(0, 0.08, 0), Vector3(2.8, 0.02, 4.8), w("concrete"), Color(0.8, 0.8, 0.78))
	lbox(home, Vector3(-4.0, 0, -3.65), Vector3(1.8, 1.5, 0.1), "wood", Color(0.7, 0.5, 0.3))
	for t in 5:
		lbox(home, Vector3(-4.7 + t * 0.35, 0.5, -3.75), Vector3(0.06, 0.6, 0.04), "metal", Color(0.4, 0.4, 0.42))
	# Sampayan: a clothesline with laundry.
	_clothesline(Vector3(38, 0, 25), Vector3(38, 0, 12))
	b.post(Vector3(40.5, 0, 20), 0.5, 1.0, w("metal"), Color(0.2, 0.4, 0.8), 12, true)
	b.cylinder(Transform3D(Basis(), Vector3(40.5, 1.0, 20)), 0.5, 0.5, 0.02, w("plain"), Color(0.15, 0.25, 0.4))


func _fence(a: Vector3, c: Vector3) -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var yaw := atan2(-dir.x, -dir.z)
	for h: float in [0.35, 0.85]:
		b.box(Transform3D(Basis(Vector3.UP, yaw), (a + c) / 2.0 + Vector3(0, h, 0)), Vector3(0.06, 0.06, length), w("bamboo"), Color(0.85, 0.72, 0.42))
	var n := int(length / 0.25)
	for i in n + 1:
		var p := a + dir * (i * length / n)
		b.post(p, 0.04, 1.05 + (0.1 if i % 2 else 0.0), w("bamboo"), Color(0.85, 0.72, 0.42), 5)
	b.add_collision(Transform3D(Basis(Vector3.UP, yaw), (a + c) / 2.0 + Vector3(0, 0.6, 0)), Vector3(0.15, 1.2, length))


func _clothesline(a: Vector3, c: Vector3) -> void:
	for p: Vector3 in [a, c]:
		b.post(p, 0.05, 2.0, w("bamboo"), Color(0.85, 0.72, 0.42), 6)
	var pts := b.wire(a + Vector3(0, 1.95, 0), c + Vector3(0, 1.95, 0), 0.25, w("plain"), rng, 0.0, 0.015)
	for i in 8:
		var p := _along(pts, 0.1 + i * 0.1)
		var cloth := Color.from_hsv(rng.randf(), 0.6, 0.95)
		var size := Vector3(0.02, rng.randf_range(0.4, 0.7), rng.randf_range(0.35, 0.6))
		var yaw := atan2(-(c - a).x, -(c - a).z)
		b.box(Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, -size.y / 2.0, 0)), size, w("fabric"), cloth)


# --- Buildings. Each faces local -Z toward the street. ---

const WALL_COLORS := [Color(0.98, 0.86, 0.62), Color(0.75, 0.9, 0.8), Color(0.95, 0.75, 0.78), Color(0.75, 0.85, 0.98),
	Color(0.98, 0.95, 0.75), Color(0.9, 0.9, 0.9), Color(0.85, 0.95, 0.65), Color(0.98, 0.78, 0.55)]
const ROOF_COLORS := [Color(0.75, 0.3, 0.22), Color(0.3, 0.45, 0.7), Color(0.35, 0.55, 0.35), Color(0.85, 0.85, 0.85), Color(0.6, 0.35, 0.5)]


func house(xf: Transform3D, width: float, depth: float, floors: int) -> void:
	var wall: Color = WALL_COLORS[rng.randi() % WALL_COLORS.size()]
	var tex := "plaster" if rng.randf() < 0.7 else "hollow_block"
	var h := 2.9
	for f in floors:
		var ground := f == 0
		var inset := 0.0 if ground else -0.4
		lbox(xf, Vector3(0, f * h, depth / 2.0 + inset), Vector3(width, h, depth), tex, wall if ground or rng.randf() < 0.7 else wall.darkened(0.1), true)
		var n := maxi(1, int(width / 3.0))
		for i in n:
			var x := -width / 2.0 + (i + 0.5) * width / n
			if ground and i == floori(n / 2.0):
				lbox(xf, Vector3(x, 0, inset - 0.04), Vector3(1.0, 2.1, 0.1), "wood", Color(0.5, 0.3, 0.18))
				lbox(xf, Vector3(x, 0, inset - 0.6), Vector3(1.6, 0.15, 1.0), "concrete")
				continue
			b.box(at(xf, Vector3(x, f * h + 1.55, inset - 0.03)), Vector3(1.2, 1.0, 0.06), Mats.window_glow, Color.WHITE)
			for k in 4:
				b.box(at(xf, Vector3(x - 0.45 + k * 0.3, f * h + 1.55, inset - 0.08)), Vector3(0.03, 1.0, 0.03), w("metal"), Color(0.18, 0.18, 0.18))
			if rng.randf() < 0.25:
				lbox(xf, Vector3(x + 0.4, f * h + 0.3, inset - 0.3), Vector3(0.7, 0.45, 0.5), "metal", Color(0.9, 0.9, 0.88))  # aircon
		if not ground and rng.randf() < 0.6:
			lbox(xf, Vector3(0, f * h, -0.55), Vector3(width * 0.8, 0.12, 1.1), "concrete")
			lbox(xf, Vector3(0, f * h + 0.12, -1.05), Vector3(width * 0.8, 0.9, 0.06), "metal", Color(0.25, 0.25, 0.28))
	var roof_color: Color = ROOF_COLORS[rng.randi() % ROOF_COLORS.size()]
	var top := floors * h
	if rng.randf() < 0.6:
		b.gable(at(xf, Vector3(0, top, depth / 2.0 - (0.2 if floors > 1 else 0.0)), PI / 2.0), depth + 1.2, 1.6, width + 0.8, w("roof"), roof_color)
	else:
		lbox(xf, Vector3(0, top, depth / 2.0), Vector3(width + 0.3, 0.6, depth + 0.3), tex, wall.darkened(0.08))
		if rng.randf() < 0.6:
			b.post(xf * Vector3(width / 2.0 - 1.0, top + 0.6, depth - 1.5), 0.45, 1.0, w("plain"), Color(0.2, 0.45, 0.85), 10)
	# Dirty base and a potted plant or two.
	lbox(xf, Vector3(0, 0, -0.01), Vector3(width + 0.02, 0.35, 0.05), "concrete", Color(0.55, 0.52, 0.48))
	for i in rng.randi_range(0, 2):
		var p := xf * Vector3(rng.randf_range(-width / 2.0 + 0.5, width / 2.0 - 0.5), 0, -0.7)
		b.post(p, 0.22, 0.35, w("plain"), Color(0.7, 0.35, 0.2), 8)
		b.sphere(p + Vector3(0, 0.6, 0), Vector3(0.35, 0.35, 0.35), w("foliage"), Color(0.5, 0.85, 0.45))


func sari_sari(xf: Transform3D, owner: String) -> void:
	house(xf, 7.0, 6.0, 1 + rng.randi() % 2)
	lbox(xf, Vector3(0, 0.9, -0.3), Vector3(3.2, 0.1, 0.6), "wood", Color(0.6, 0.4, 0.25))
	for k in 9:
		lbox(xf, Vector3(-1.5 + k * 0.38, 1.0, -0.1), Vector3(0.04, 1.3, 0.04), "metal", Color(0.25, 0.45, 0.3))
	for k in 10:
		lbox(xf, Vector3(-1.4 + k * 0.3, 1.7, -0.25), Vector3(0.16, 0.5, 0.02), "fabric", Color.from_hsv(rng.randf(), 0.8, 1.0))
	lbox(xf, Vector3(0, 2.35, -0.45), Vector3(4.2, 0.7, 0.08), "plain", Color(0.85, 0.12, 0.15))
	sign_text(xf, Vector3(0, 2.72, -0.5), "SARI-SARI STORE\n" + owner, 0.006, Color(1, 1, 0.9))
	stores.append({"name": owner, "label": "%s's sari-sari store" % owner, "pos": xf * Vector3(0, 0, -3.4)})
	lbox(xf, Vector3(0, 0, -1.6), Vector3(2.0, 0.45, 0.4), "wood", Color(0.55, 0.38, 0.22), true)
	lbox(xf, Vector3(2.6, 0, -0.9), Vector3(0.5, 1.0, 0.5), "fabric", Color(0.2, 0.4, 0.8))  # cooler
	sign_text(xf, Vector3(2.6, 1.2, -1.2), "ICE\nCOLD", 0.003, Color.WHITE)


func karinderya(xf: Transform3D) -> void:
	lbox(xf, Vector3(0, 0, 3.0), Vector3(9.0, 3.0, 4.0), "hollow_block", Color(0.95, 0.9, 0.75), true)
	lbox(xf, Vector3(0, 0, 0.6), Vector3(9.0, 0.1, 5.0), "tile", Color(0.85, 0.3, 0.25))
	for x: float in [-4.3, 4.3]:
		for z: float in [-1.8, 1.0]:
			lbox(xf, Vector3(x, 0, z), Vector3(0.15, 3.0, 0.15), "metal", Color(0.3, 0.3, 0.3), true)
	lbox(xf, Vector3(0, 3.0, 0.0), Vector3(9.4, 0.08, 6.5), "fabric", Color(0.15, 0.4, 0.85))
	lbox(xf, Vector3(0, 0, 1.2), Vector3(5.0, 1.0, 0.8), "tile", Color(0.9, 0.9, 0.88), true)
	for k in 5:
		var p := xf * Vector3(-2.0 + k, 1.0, 1.2)
		b.post(p, 0.25, 0.35, w("metal"), Color(0.75, 0.75, 0.78), 10)
		b.cylinder(Transform3D(Basis(), p + Vector3(0, 0.36, 0)), 0.2, 0.2, 0.02, w("plain"), [Color(0.45, 0.25, 0.12), Color(0.9, 0.6, 0.2), Color(0.35, 0.5, 0.2), Color(0.85, 0.75, 0.55), Color(0.75, 0.2, 0.1)][k])
	for t in 3:
		var p := Vector3(-3.0 + t * 3.0, 0, -0.8)
		lbox(xf, p, Vector3(1.4, 0.75, 0.9), "plain", Color(0.95, 0.95, 0.95), true)
		lbox(xf, p + Vector3(0, 0.75, 0), Vector3(1.45, 0.02, 0.95), "fabric", Color(0.9, 0.25, 0.3))
		for c: float in [-0.9, 0.9]:
			lbox(xf, p + Vector3(c, 0, 0), Vector3(0.45, 0.45, 0.45), "plain", Color(0.97, 0.97, 0.97))
	lbox(xf, Vector3(0, 3.1, -3.3), Vector3(7.8, 0.9, 0.1), "plain", Color(1.0, 0.85, 0.15))
	sign_text(xf, Vector3(0, 3.55, -3.36), "KARINDERYA NI MANG TONYO", 0.0065, Color(0.6, 0.05, 0.05), Color(1, 1, 0.9))
	lbox(xf, Vector3(-3.6, 0, 0.95), Vector3(1.2, 1.8, 0.08), "plain", Color(0.1, 0.2, 0.15))
	sign_text(xf, Vector3(-3.6, 1.2, 0.9), "MENU\nAdobo 60\nSinigang 75\nPancit 50\nLumpia 25\nKanin 15", 0.0032, Color(1, 1, 0.9))
	stores.append({"name": "Mang Tonyo", "label": "the karinderya", "pos": xf * Vector3(0, 0, -3.4)})


func panaderya(xf: Transform3D) -> void:
	house(xf, 8.0, 7.0, 1)
	lbox(xf, Vector3(0, 0.8, -0.35), Vector3(3.5, 1.0, 0.6), "plain", Color(0.7, 0.85, 0.95))
	for k in 8:
		b.sphere(xf * Vector3(-1.4 + k * 0.4, 1.35, -0.4), Vector3(0.14, 0.09, 0.12), w("plain"), Color(0.85, 0.6, 0.3), 3, 6)
	lbox(xf, Vector3(0, 2.3, -0.4), Vector3(5.6, 0.9, 0.08), "wood", Color(0.55, 0.3, 0.15))
	sign_text(xf, Vector3(0, 2.75, -0.46), "PANADERYA\nMAINIT NA PANDESAL", 0.0052, Color(1, 0.9, 0.6))
	stores.append({"name": "Aling Dely", "label": "the panaderya", "pos": xf * Vector3(0, 0, -3.4)})


func vulcanizing(xf: Transform3D) -> void:
	lbox(xf, Vector3(0, 0, 2.5), Vector3(7.0, 3.0, 5.0), "hollow_block", Color(0.7, 0.7, 0.7), true)
	lbox(xf, Vector3(0, 3.0, 1.0), Vector3(7.6, 0.08, 8.0), "roof", Color(0.6, 0.6, 0.62))
	for x: float in [-3.6, 3.6]:
		lbox(xf, Vector3(x, 0, -2.8), Vector3(0.15, 3.0, 0.15), "metal", Color(0.3, 0.3, 0.3), true)
	for k in 5:
		b.cylinder(Transform3D(Basis(), xf * Vector3(-2.5, 0.12 + k * 0.24, -1.0)), 0.42, 0.42, 0.22, w("plain"), Color(0.1, 0.1, 0.1), 12)
	lbox(xf, Vector3(2.5, 0, -1.0), Vector3(0.6, 0.9, 0.5), "metal", Color(0.85, 0.2, 0.15), true)
	# Sign hung from the roof edge.
	lbox(xf, Vector3(0, 2.25, -3.0), Vector3(3.0, 0.7, 0.06), "plain", Color(0.98, 0.95, 0.2))
	for x: float in [-1.2, 1.2]:
		lbox(xf, Vector3(x, 2.9, -3.0), Vector3(0.04, 0.1, 0.04), "metal", Color(0.3, 0.3, 0.3))
	sign_text(xf, Vector3(0, 2.6, -3.04), "VULCANIZING  24 HRS", 0.0042, Color(0.8, 0.05, 0.05), Color(1, 1, 1))


## A big fenced junk yard: Mang Berto buys bote, bakal and plastik at his
## booth by the gate and sells the good stuff from the rack.
func junk_shop(xf: Transform3D) -> void:
	var half := 11.0
	var depth := 16.0
	var sheet := Color(0.6, 0.55, 0.5)
	for side: float in [-1.0, 1.0]:
		lbox(xf, Vector3(side * half, 0, depth / 2.0), Vector3(0.1, 2.4, depth), "roof", sheet, true)
		lbox(xf, Vector3(side * (half + 4.0) / 2.0, 0, 0), Vector3(half - 4.0, 2.4, 0.1), "roof", sheet.darkened(0.08), true)
	# Back wall with a gap that leads to the junk hills.
	var gap := Vector2(-4.0, -1.6)
	for span: Vector2 in [Vector2(-half, gap.x), Vector2(gap.y, half)]:
		lbox(xf, Vector3((span.x + span.y) / 2.0, 0, depth), Vector3(span.y - span.x, 2.4, 0.1), "roof", sheet, true)
	b.cube(xf * Vector3(0, 0.03, depth / 2.0), Vector3(half * 2.0, 0.04, depth), w("dirt"), Color.WHITE, false, xf.basis.get_euler().y)
	no_scrap.append(_rect_of(xf, Vector3(0, 0, depth / 2.0), Vector2(half * 2.0 + 1.0, depth + 1.0)))
	junk_yard = _rect_of(xf, Vector3(0, 0, depth / 2.0), Vector2(half * 2.0, depth))
	for x: float in [-5.5, -4.0, -2.5, -1.0, 0.5, 2.0, 3.5, 5.0, 6.5]:
		pile_spots.append(xf * Vector3(x, 0, 9.2))
	for x: float in [-0.6, 0.8, 2.2, 5.0, 6.4, 7.8]:
		pile_spots.append(xf * Vector3(x, 0, 2.4))
	signboard(xf * Vector3(-0.5, 0, 11.2), xf.basis.get_euler().y + PI, "SCRAP PILE - P%d / KILO\nKumuha ng sako kay Mang Berto" % Catalog.PILE_PRICE_PER_KG, 0.0032, Color(0.95, 0.85, 0.3), Color(0.2, 0.1, 0.05), 1.2, true)
	# Gate arch and sign.
	for side: float in [-1.0, 1.0]:
		lbox(xf, Vector3(side * 4.0, 0, 0), Vector3(0.25, 3.4, 0.25), "metal", Color(0.3, 0.3, 0.32), true)
	lbox(xf, Vector3(0, 2.6, -0.05), Vector3(8.4, 1.1, 0.08), "plain", Color(0.95, 0.95, 0.9))
	sign_text(xf, Vector3(0, 3.15, -0.1), "JUNK SHOP NI MANG BERTO\nBumibili ng Bote - Bakal - Plastik", 0.0055, Color(0.1, 0.3, 0.6), Color(1, 1, 1))
	# Mang Berto's booth with a weighing scale.
	var booth := Vector3(-7.0, 0, 3.0)
	lbox(xf, booth + Vector3(0, 0, 0.9), Vector3(3.2, 2.5, 0.1), "wood", Color(0.6, 0.45, 0.3), true)
	lbox(xf, booth + Vector3(0, 0, -0.6), Vector3(3.2, 0.95, 0.5), "wood", Color(0.55, 0.38, 0.22), true)
	lbox(xf, booth + Vector3(0, 2.5, 0.1), Vector3(3.6, 0.1, 2.0), "roof", Color(0.75, 0.3, 0.22))
	lbox(xf, booth + Vector3(0.7, 0.95, -0.6), Vector3(0.45, 0.12, 0.35), "metal", Color(0.85, 0.2, 0.15))
	b.cylinder(at(xf, booth + Vector3(0.7, 1.2, -0.6)), 0.14, 0.14, 0.05, w("metal"), Color(0.9, 0.9, 0.92), 10)
	# Price list on the front fence, facing the street.
	signboard(xf * Vector3(-7.5, 0, -0.08), xf.basis.get_euler().y, "BILIHAN / KILO\nPLASTIK P30\nALUMINYO P120\nLATA P25  BAKAL P14\nKARTON P8  BOTE P6", 0.0028, Color(0.98, 0.95, 0.85), Color(0.2, 0.1, 0.05), 0.5, false)
	_shop_record("junk", xf, booth + Vector3(0, 0, 0.2), 0.0)
	# The sales rack.
	lbox(xf, Vector3(5.5, 0, 7.5), Vector3(10.4, 0.95, 1.1), "wood", Color(0.5, 0.36, 0.22), true)
	lbox(xf, Vector3(5.5, 0, 8.2), Vector3(10.4, 2.2, 0.08), "roof", Color(0.55, 0.5, 0.45))
	# Above the rack's back wall, clear of the price cards.
	lbox(xf, Vector3(5.5, 2.2, 8.2), Vector3(10.4, 0.3, 0.08), "roof", Color(0.55, 0.5, 0.45))
	signboard(xf * Vector3(5.5, 0, 8.15), xf.basis.get_euler().y, "PANG-KAROSA! Magandang gamit", 0.004, Color(0.85, 0.2, 0.2), Color(1, 0.95, 0.6), 2.5, false)
	# Sloping heaps of junk at the back, plus sorted piles.
	_heap(xf, Vector3(-7.3, 0, 12.8), 3.0, 1.9, "rust", Color(0.85, 0.75, 0.7))
	_heap(xf, Vector3(1.2, 0, 13.2), 2.6, 1.6, "metal", Color(0.75, 0.75, 0.75))
	_heap(xf, Vector3(6.5, 0, 12.6), 3.0, 1.4, "plain", Color(0.75, 0.9, 0.95))
	_heap(xf, Vector3(9.0, 0, 9.5), 1.8, 1.1, "fabric", Color(0.72, 0.55, 0.35))
	# Bales of flattened karton, strapped.
	for k in 3:
		for h in 2 + k % 2:
			lbox(xf, Vector3(-9.6 + k * 1.3, h * 0.55, 9.0), Vector3(1.2, 0.55, 1.0), "fabric", Color(0.7, 0.55, 0.35).darkened(h * 0.06))
			lbox(xf, Vector3(-9.6 + k * 1.3, h * 0.55 + 0.27, 9.0), Vector3(1.22, 0.04, 1.02), "plain", Color(0.85, 0.85, 0.8))
	# Sacks of bottles.
	for k in 5:
		var p := Vector3(-1.2 + k * 0.9, 0, 10.0 + (k % 2) * 0.4)
		b.sphere(xf * (p + Vector3(0, 0.4, 0)), Vector3(0.4, 0.45, 0.4), w("fabric"), Color(0.95, 0.95, 0.9), 3, 7)
		for g in 3:
			b.post(xf * (p + Vector3(-0.12 + g * 0.12, 0.75, 0)), 0.04, 0.22, w("plain"), [Color(0.3, 0.55, 0.3), Color(0.45, 0.3, 0.12), Color(0.75, 0.9, 0.95)][g], 6)
	# Tyre towers and drums along the fence.
	for t in 3:
		for k in 5:
			b.cylinder(Transform3D(Basis(), xf * Vector3(9.6, 0.12 + k * 0.24, 3.0 + t * 1.1)), 0.42, 0.42, 0.22, w("plain"), Color(0.1, 0.1, 0.1), 12)
	for k in 4:
		b.cylinder(Transform3D(Basis(), xf * Vector3(-9.5, 0.6, 5.5 + k * 0.9)), 0.35, 0.35, 1.2, w("rust"), Color(0.8, 0.75, 0.7), 10)
	# Rusty roof sheets leaning on the back fence.
	for k in 6:
		if k == 2:
			continue  # the way through to the back
		var lean_on := at(xf, Vector3(-8.0 + k * 3.0, 1.0, 15.6), 0.0)
		b.box(Transform3D(lean_on.basis * Basis(Vector3.RIGHT, -0.25), lean_on.origin), Vector3(2.4, 2.0, 0.04), w("rust"), Color(0.9, 0.85, 0.8))
	# A big platform scale and a kariton.
	lbox(xf, Vector3(-3.0, 0, 4.5), Vector3(1.4, 0.15, 1.4), "metal", Color(0.4, 0.42, 0.45), true)
	lbox(xf, Vector3(-3.0, 0.15, 5.1), Vector3(0.1, 1.1, 0.1), "metal", Color(0.4, 0.42, 0.45))
	b.cylinder(at(xf, Vector3(-3.0, 1.3, 5.1)), 0.22, 0.22, 0.06, w("plain"), Color(0.95, 0.95, 0.9), 12)
	lbox(xf, Vector3(3.5, 0.5, 3.5), Vector3(1.0, 0.5, 1.6), "wood", Color(0.55, 0.4, 0.25), true)


## A sloping mound of junk: a squashed dome with loose pieces on its surface.
func _heap(xf: Transform3D, centre: Vector3, radius: float, height: float, tex: String, tint: Color) -> void:
	b.sphere(xf * centre, Vector3(radius, height, radius), w(tex), tint.darkened(0.1), 4, 10)
	b.add_collision(at(xf, centre + Vector3(0, height * 0.4, 0)), Vector3(radius * 1.4, height * 0.8, radius * 1.4))
	var texs := ["rust", "metal", "wood", "fabric", "plain"]
	for k in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius * 0.92
		var y := height * sqrt(maxf(0.0, 1.0 - (d * d) / (radius * radius)))
		var size := Vector3(rng.randf_range(0.2, 0.8), rng.randf_range(0.05, 0.35), rng.randf_range(0.2, 0.7))
		var p := centre + Vector3(cos(a) * d, y, sin(a) * d)
		var tilt := Basis(Vector3(sin(a), 0, -cos(a)), atan2(d * height, radius * radius) * 0.9)
		b.box(Transform3D(xf.basis * tilt * Basis(Vector3.UP, rng.randf() * PI), xf * p), size,
			w(texs[k % texs.size()]), tint.lerp(Color.from_hsv(rng.randf(), 0.35, rng.randf_range(0.5, 0.95)), 0.5))
	for k in 4:
		var a := rng.randf() * TAU
		var p := centre + Vector3(cos(a), 0, sin(a)) * radius * 0.85
		b.cylinder(Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), 1.2), xf * (p + Vector3(0, 0.25, 0))), 0.35, 0.35, 0.2, w("plain"), Color(0.1, 0.1, 0.1), 10)


## The barangay tanod outpost, where curfew breakers spend the night.
func tanod_outpost(xf: Transform3D) -> void:
	var wall := Color(0.85, 0.9, 0.98)
	lbox(xf, Vector3(0, 0, 3.4), Vector3(5.0, 2.8, 0.15), "plaster", wall, true)
	for side: float in [-1.0, 1.0]:
		lbox(xf, Vector3(side * 2.5, 0, 1.7), Vector3(0.15, 2.8, 3.4), "plaster", wall, true)
	lbox(xf, Vector3(0, 0, 1.7), Vector3(5.0, 0.1, 3.4), "tile", Color(0.85, 0.85, 0.82))
	lbox(xf, Vector3(0, 2.8, 1.5), Vector3(5.6, 0.12, 4.2), "roof", Color(0.2, 0.35, 0.7))
	lbox(xf, Vector3(0, 0, 2.9), Vector3(2.4, 0.45, 0.6), "wood", Color(0.5, 0.35, 0.2), true)
	lbox(xf, Vector3(1.6, 0, 1.0), Vector3(1.0, 0.75, 0.6), "wood", Color(0.55, 0.38, 0.22), true)
	lbox(xf, Vector3(0, 2.2, -0.05), Vector3(4.4, 0.6, 0.06), "plain", Color(0.12, 0.25, 0.6))
	sign_text(xf, Vector3(0, 2.5, -0.1), "BARANGAY TANOD OUTPOST", 0.0048, Color(1, 0.95, 0.6))
	lbox(xf, Vector3(-1.6, 1.4, 3.3), Vector3(1.2, 0.8, 0.04), "plain", Color(0.95, 0.95, 0.9))
	sign_text(xf, Vector3(-1.6, 1.8, 3.27), "CURFEW\n10PM - 4AM", 0.0035, Color(0.7, 0.1, 0.1), Color(1, 1, 1))


## A storefront with a counter, a shopkeeper and goods on display tables.
func store(xf: Transform3D, kind: String, title: String, wall: Color, awning: Color) -> void:
	var width := 10.0
	var depth := 7.0
	lbox(xf, Vector3(0, 0, depth), Vector3(width, 3.0, 0.2), "plaster", wall, true)
	for side: float in [-1.0, 1.0]:
		lbox(xf, Vector3(side * width / 2.0, 0, depth / 2.0), Vector3(0.2, 3.0, depth), "plaster", wall, true)
	lbox(xf, Vector3(0, 0, depth / 2.0), Vector3(width, 0.1, depth), "tile", Color(0.92, 0.9, 0.85))
	lbox(xf, Vector3(0, 3.0, depth / 2.0), Vector3(width + 0.4, 0.3, depth + 0.4), "concrete", wall.darkened(0.2))
	for k in 8:
		lbox(xf, Vector3(-width / 2.0 + 0.62 + k * 1.25, 2.55, -0.45), Vector3(1.25, 0.08, 1.0), "fabric", awning if k % 2 else Color(0.97, 0.97, 0.95))
	lbox(xf, Vector3(0, 3.0, -0.15), Vector3(width, 0.8, 0.1), "plain", awning.darkened(0.25))
	sign_text(xf, Vector3(0, 3.42, -0.22), title, 0.0075, Color(1, 0.97, 0.85), Color(0.2, 0.05, 0.05))
	b.box(at(xf, Vector3(-width / 2.0 + 0.6, 1.6, -0.02)), Vector3(0.05, 2.4, 0.05), w("metal"), Color(0.3, 0.3, 0.3))
	# Counter at the back with the shopkeeper behind it.
	lbox(xf, Vector3(0, 0, depth - 1.6), Vector3(4.0, 1.0, 0.6), "wood", Color(0.55, 0.38, 0.22), true)
	lbox(xf, Vector3(1.4, 1.0, depth - 1.6), Vector3(0.4, 0.3, 0.35), "plain", Color(0.2, 0.2, 0.22))
	_shop_record(kind, xf, Vector3(0, 0, depth - 0.9), 0.0)
	for t in 2:
		lbox(xf, Vector3(-2.4 + t * 3.2, 0, 2.6), Vector3(3.0, 0.8, 1.1), "wood", Color(0.62, 0.42, 0.25), true)
		lbox(xf, Vector3(-2.4 + t * 3.2, 0.8, 2.6), Vector3(3.05, 0.02, 1.15), "fabric", awning)
	if kind == "wheels":
		# The gear rack: chainrings and sprockets on their own table.
		lbox(xf, Vector3(3.9, 0, 4.2), Vector3(1.0, 0.8, 1.7), "wood", Color(0.45, 0.45, 0.5), true)
		var gear_sign := sign_text(xf, Vector3(3.4, 1.3, 4.2), "GEARS", 0.004, Color(1, 0.85, 0.3))
		gear_sign.rotation.y += PI / 2.0
		# The brake rack along the other wall: rotors and calipers.
		lbox(xf, Vector3(-4.1, 0, 4.2), Vector3(1.0, 0.8, 2.4), "wood", Color(0.45, 0.45, 0.5), true)
		var brake_sign := sign_text(xf, Vector3(-3.6, 1.3, 4.2), "BRAKES", 0.004, Color(1, 0.85, 0.3))
		brake_sign.rotation.y -= PI / 2.0
		# Towers of tires and a rack of rims along the back wall.
		for t in 4:
			for k in 4 + t % 2:
				b.cylinder(Transform3D(Basis(), xf * Vector3(-4.0 + t * 0.95, 0.12 + k * 0.24, 6.1)), 0.4, 0.4, 0.22, w("plain"), Color(0.1, 0.1, 0.1), 12)
		lbox(xf, Vector3(2.6, 0, 6.5), Vector3(3.6, 1.8, 0.3), "metal", Color(0.4, 0.42, 0.45))
		for k in 6:
			b.cylinder(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), xf * Vector3(1.2 + (k % 3) * 1.1, 0.6 + floori(k / 3.0) * 0.75, 6.25)), 0.3, 0.3, 0.06, w("metal"), Color(0.85, 0.86, 0.9), 12)
	elif kind == "flowers":
		for k in 10:
			var p := xf * Vector3(rng.randf_range(-4.2, 4.2), 0, rng.randf_range(4.0, 5.6))
			b.post(p, 0.2, 0.35, w("plain"), Color(0.75, 0.75, 0.78), 8)
			b.sphere(p + Vector3(0, 0.55, 0), Vector3(0.3, 0.25, 0.3), w("foliage"), Color.from_hsv(rng.randf(), 0.6, 1.0))
	else:
		for k in 6:
			lbox(xf, Vector3(-4.2 + k * 0.5, 0, 5.8), Vector3(0.45, rng.randf_range(0.6, 1.8), 0.45), "plain", Color.from_hsv(rng.randf(), 0.4, 0.8))


## Rectangle (x, z) covering a lot-space box, for spawn exclusion.
func _rect_of(xf: Transform3D, centre: Vector3, size: Vector2) -> Rect2:
	var c := xf * centre
	var flipped := absf(xf.basis.x.z) > 0.5
	var s2 := Vector2(size.y, size.x) if flipped else size
	return Rect2(Vector2(c.x, c.z) - s2 / 2.0, s2)


## Records a shop: the keeper stands at `keeper` (lot space) and goods go on
## the display spots. The world fills `items` with each day's stock.
func _shop_record(kind: String, xf: Transform3D, keeper: Vector3, keeper_yaw: float) -> void:
	var entry := {"kind": kind, "name": Catalog.SHOP_NAMES[kind], "keeper": xf * keeper,
		"keeper_yaw": xf.basis.get_euler().y + keeper_yaw, "spots": [], "items": []}
	var yaw := xf.basis.get_euler().y
	var locals: Array[Vector3] = []
	if kind == "junk":
		for i in Catalog.SHOP_SLOTS.junk:
			locals.append(Vector3(1.2 + i * 1.7, 0.95, 7.4))
	else:
		# Four spots on each display table.
		for x: float in [-3.5, -2.75, -2.0, -1.25, -0.25, 0.5, 1.25, 2.0]:
			locals.append(Vector3(x, 0.82, 2.6))
	for local in locals:
		entry.spots.append({"pos": xf * local, "yaw": yaw})
	entry["gear_spots"] = []
	if kind == "wheels":
		for z: float in [3.65, 4.2, 4.75]:
			entry.gear_spots.append({"pos": xf * Vector3(3.9, 0.82, z), "yaw": yaw + PI / 2.0})
	entry["brake_spots"] = []
	if kind == "wheels":
		for z: float in [3.3, 3.75, 4.2, 4.65, 5.1]:
			entry.brake_spots.append({"pos": xf * Vector3(-4.1, 0.82, z), "yaw": yaw - PI / 2.0})
	shops.append(entry)


## Hollow-block wall with graffiti and the classic warning sign.
func graffiti_wall(xf: Transform3D, length: float) -> void:
	lbox(xf, Vector3.ZERO, Vector3(length, 2.2, 0.2), "hollow_block", Color(0.85, 0.83, 0.8), true)
	lbox(xf, Vector3(0, 2.2, 0), Vector3(length, 0.1, 0.25), "concrete")
	var words := ["BAWAL UMIHI DITO!", "KAROSA\nCREW", "BRGY 7\nROCKS", "MAHAL\nKITA\nINDAY", "PEACE\nYO!", "TODA\nKINGS", "SALAMAT\nPO!", "BASKETBALL\nIS LIFE"]
	var tags := mini(3, int(length / 4.0))
	for i in tags:
		var x := -length / 2.0 + (i + 0.5) * length / tags
		var color := Color.from_hsv(rng.randf(), 0.85, 1.0)
		for blob in 5:
			var size := Vector3(rng.randf_range(0.5, 1.4), rng.randf_range(0.3, 0.9), 0.02)
			lbox(xf, Vector3(x + rng.randf_range(-1.2, 1.2), rng.randf_range(0.4, 1.4), -0.11), size, "plain", Color.from_hsv(rng.randf(), 0.7, 0.95))
		var word: String = words[rng.randi() % words.size()]
		var label := sign_text(xf, Vector3(x, 1.1, -0.14), word, 0.009 if "\n" in word else 0.0065, color, Color(0.1, 0.1, 0.1))
		label.font = Fonts.marker()
		label.rotation.z = rng.randf_range(-0.12, 0.12)
		for drip in 4:
			lbox(xf, Vector3(x + rng.randf_range(-1, 1), rng.randf_range(0.3, 0.7), -0.12), Vector3(0.04, rng.randf_range(0.2, 0.5), 0.01), "plain", color)


func bahay_kubo(xf: Transform3D) -> void:
	for x: float in [-2.0, 2.0]:
		for z: float in [0.5, 4.5]:
			lbox(xf, Vector3(x, 0, z), Vector3(0.2, 1.2, 0.2), "bamboo", Color.WHITE, true)
	lbox(xf, Vector3(0, 1.2, 2.5), Vector3(4.6, 0.15, 4.6), "bamboo")
	lbox(xf, Vector3(0, 1.35, 2.5), Vector3(4.2, 2.0, 4.2), "nipa", Color(0.85, 0.75, 0.55), true)
	b.box(at(xf, Vector3(0, 2.4, 0.38)), Vector3(1.0, 0.8, 0.05), Mats.window_glow, Color.WHITE)
	b.gable(at(xf, Vector3(0, 3.35, 2.5), PI / 2.0), 5.6, 2.4, 5.4, w("nipa"), Color(0.75, 0.6, 0.35))
	for k in 5:
		lbox(xf, Vector3(0.9, k * 0.25, -0.3 - k * 0.15), Vector3(0.8, 0.06, 0.25), "bamboo")


func barangay_hall(xf: Transform3D) -> void:
	lbox(xf, Vector3(0, 0, 4.0), Vector3(14.0, 3.2, 8.0), "plaster", Color(0.97, 0.95, 0.88), true)
	lbox(xf, Vector3(0, 3.2, 4.0), Vector3(14.0, 3.0, 8.0), "plaster", Color(0.97, 0.95, 0.88), true)
	lbox(xf, Vector3(0, 6.2, 4.0), Vector3(14.6, 0.5, 8.6), "concrete", Color(0.25, 0.4, 0.75))
	for f in 2:
		for i in 5:
			var x := -5.6 + i * 2.8
			if f == 0 and i == 2:
				lbox(xf, Vector3(x, 0, -0.05), Vector3(1.8, 2.4, 0.1), "metal", Color(0.4, 0.6, 0.75))
				continue
			b.box(at(xf, Vector3(x, f * 3.2 + 1.7, -0.04)), Vector3(1.5, 1.2, 0.06), Mats.window_glow, Color.WHITE)
	for x: float in [-2.0, 2.0]:
		lbox(xf, Vector3(x, 0, -1.6), Vector3(0.35, 3.2, 0.35), "concrete", Color.WHITE, true)
	lbox(xf, Vector3(0, 3.2, -1.0), Vector3(5.0, 0.2, 2.2), "concrete")
	lbox(xf, Vector3(0, 3.4, -2.0), Vector3(5.0, 0.8, 0.06), "metal", Color(0.2, 0.2, 0.22))
	lbox(xf, Vector3(0, 5.3, -0.08), Vector3(9.0, 0.8, 0.1), "plain", Color(0.15, 0.3, 0.7))
	sign_text(xf, Vector3(0, 5.72, -0.15), Maps.info().hall, 0.0065, Color(1, 0.95, 0.6))
	_flagpole(xf * Vector3(5.5, 0, -2.5))


func _flagpole(p: Vector3) -> void:
	b.post(p, 0.3, 0.4, w("concrete"))
	b.post(p, 0.06, 8.0, w("metal"), Color(0.85, 0.85, 0.88), 8, true)
	var top := p + Vector3(0, 7.2, 0)
	b.cube(top + Vector3(0, 0.35, -0.95), Vector3(0.02, 0.6, 1.8), w("fabric"), Color(0.05, 0.22, 0.65))
	b.cube(top + Vector3(0, -0.25, -0.95), Vector3(0.02, 0.6, 1.8), w("fabric"), Color(0.8, 0.08, 0.15))
	b.flag(top + Vector3(0.012, 0.65, -0.05), top + Vector3(0.012, -0.55, -0.05), top + Vector3(0.012, 0.05, -1.05), w("fabric"), Color(0.98, 0.98, 0.98))
	b.sphere(top + Vector3(0.02, 0.05, -0.35), Vector3(0.02, 0.12, 0.12), w("plain"), Color(1, 0.85, 0.1), 2, 6)


func chapel(xf: Transform3D) -> void:
	lbox(xf, Vector3(0, 0, 7.0), Vector3(9.0, 5.5, 14.0), "plaster", Color(0.98, 0.97, 0.93), true)
	b.gable(at(xf, Vector3(0, 5.5, 7.0)), 10.0, 3.5, 14.8, w("roof"), Color(0.6, 0.15, 0.15))
	lbox(xf, Vector3(0, 0, -0.05), Vector3(2.0, 3.2, 0.1), "wood", Color(0.45, 0.25, 0.12))
	b.box(at(xf, Vector3(0, 4.2, -0.05)), Vector3(1.4, 1.4, 0.06), Mats.window_glow, Color(1.0, 0.7, 0.8))
	lbox(xf, Vector3(3.5, 0, 0.5), Vector3(2.4, 9.5, 2.4), "plaster", Color(0.97, 0.96, 0.9), true)
	b.box(at(xf, Vector3(3.5, 8.0, -0.72)), Vector3(1.0, 1.2, 0.05), w("plain"), Color(0.15, 0.15, 0.18))
	b.cylinder(at(xf, Vector3(3.5, 8.0, 0.5)), 0.4, 0.25, 0.6, w("metal"), Color(0.8, 0.65, 0.3))
	b.gable(at(xf, Vector3(3.5, 9.5, 0.5)), 2.6, 1.6, 2.6, w("roof"), Color(0.6, 0.15, 0.15))
	lbox(xf, Vector3(3.5, 11.1, 0.5), Vector3(0.15, 1.2, 0.15), "metal", Color(0.9, 0.8, 0.3))
	lbox(xf, Vector3(3.5, 11.5, 0.5), Vector3(0.7, 0.15, 0.15), "metal", Color(0.9, 0.8, 0.3))
	lbox(xf, Vector3(0, 0, -1.5), Vector3(6.0, 0.25, 3.0), "concrete")
	sign_text(xf, Vector3(0, 5.7, -0.1), "KAPILYA NG SAN ISIDRO", 0.006, Color(0.4, 0.2, 0.1), Color(1, 1, 1))


func basketball_court(centre: Vector3) -> void:
	b.cube(centre + Vector3(0, 0.05, 0), Vector3(15.0, 0.08, 26.0), w("court"))
	b.cube(centre + Vector3(0, 0.1, 0), Vector3(14.0, 0.01, 0.12), w("plain"), Color.WHITE)
	for side: float in [-1.0, 1.0]:
		b.cube(centre + Vector3(side * 7.0, 0.1, 0), Vector3(0.12, 0.01, 25.0), w("plain"), Color.WHITE)
		b.cube(centre + Vector3(0, 0.1, side * 12.5), Vector3(14.0, 0.01, 0.12), w("plain"), Color.WHITE)
		b.cube(centre + Vector3(0, 0.1, side * 9.6), Vector3(4.8, 0.01, 0.12), w("plain"), Color.WHITE)
		b.cube(centre + Vector3(0, 0.095, side * 11.0), Vector3(4.8, 0.012, 3.0), w("court"), Color(0.75, 0.35, 0.35))
		var pole := centre + Vector3(0, 0, side * 13.6)
		b.post(pole, 0.1, 3.6, w("metal"), Color(0.15, 0.3, 0.65), 8, true)
		b.cube(pole + Vector3(0, 3.6, -side * 0.6), Vector3(0.12, 0.12, 1.2), w("metal"), Color(0.15, 0.3, 0.65))
		b.cube(pole + Vector3(0, 3.6, -side * 1.25), Vector3(1.8, 1.05, 0.06), w("plain"), Color(0.97, 0.97, 0.97))
		b.cylinder(Transform3D(Basis(), pole + Vector3(0, 3.2, -side * 1.55)), 0.23, 0.23, 0.03, w("plain"), Color(0.95, 0.4, 0.1), 10)
	var label := Label3D.new()
	label.text = Maps.info().short
	label.font_size = 96
	label.pixel_size = 0.03
	label.modulate = Color(1, 0.9, 0.3)
	label.outline_size = 0
	label.position = centre + Vector3(0, 0.11, 0)
	label.rotation = Vector3(-PI / 2.0, PI / 2.0, 0)
	root.add_child(label)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			b.block(centre + Vector3(side * 9.0, 0, -9.0 + k * 6.0), Vector3(0.6, 0.45 + 0.0, 3.0), w("concrete"), Color(0.85, 0.85, 0.85), true)


## Houses along one block edge. kinds overrides the type at given slots.
func _row(origin: Vector3, dir: Vector3, length: float, yaw: float, specials := {}) -> void:
	var t := 0.0
	var index := 0
	while t < length - 6.0:
		var width := rng.randf_range(7.0, 10.0)
		width = minf(width, length - t)
		var p := origin + dir * (t + width / 2.0)
		var xf := lot(p, yaw)
		var kind: String = specials.get(index, "")
		if kind == "":
			var roll := rng.randf()
			kind = "wall" if roll < 0.12 else "gap" if roll < 0.2 else "house"
		match kind:
			"house": house(xf, width - 1.0, rng.randf_range(6.5, 9.0), 1 if rng.randf() < 0.55 else 2)
			"sari": sari_sari(xf, ["ALING NENA", "KUYA BOY", "MANG ISKO", "ATE LIZA"][rng.randi() % 4])
			"karinderya": karinderya(xf)
			"panaderya": panaderya(xf)
			"vulcanizing": vulcanizing(xf)
			"wall": graffiti_wall(lot(p + Vector3(0, 0, 0), yaw), width)
			"gap":
				scrap_spots.append(xf * Vector3(0, 0, 3.0))
				_palm(xf * Vector3(0, 0, 4.5))
		t += width + rng.randf_range(0.6, 2.0)
		index += 1


## Fills the frontage of a block given as (x0, z0, x1, z1) interior edges.
func _block(x0: float, z0: float, x1: float, z1: float, skip := [], specials := {}) -> void:
	var inset := 0.8
	var depth := 10.0
	if not "n" in skip:
		_row(Vector3(x0, 0, z0 + inset), Vector3.RIGHT, x1 - x0, 0.0, specials.get("n", {}))
	if not "s" in skip:
		_row(Vector3(x1, 0, z1 - inset), Vector3.LEFT, x1 - x0, PI, specials.get("s", {}))
	if not "e" in skip:
		_row(Vector3(x1 - inset, 0, z0 + depth), Vector3.BACK, z1 - z0 - depth * 2.0, -PI / 2.0, specials.get("e", {}))
	if not "w" in skip:
		_row(Vector3(x0 + inset, 0, z1 - depth), Vector3.FORWARD, z1 - z0 - depth * 2.0, PI / 2.0, specials.get("w", {}))


func _plaza_block() -> void:
	var e := LOT_EDGE + 0.8
	match Maps.current:
		"baguio":
			burnham_lake(Vector3(-35, 0, -36))
			baguio_cathedral(lot(Vector3(-70 + e, 0, -33), PI / 2.0))
		"bacolod":
			bandstand_plaza(Vector3(-35, 0, -36))
			san_sebastian(lot(Vector3(-70 + e, 0, -33), PI / 2.0))
		"davao":
			peoples_park(Vector3(-35, 0, -36))
			san_pedro_cathedral(lot(Vector3(-70 + e, 0, -33), PI / 2.0))
		_:
			basketball_court(Vector3(-35, 0, -36))
			chapel(lot(Vector3(-70 + e, 0, -33), PI / 2.0))
	barangay_hall(lot(Vector3(-35, 0, -70 + e), 0.0))
	# The ukay-ukay: second-hand clothes, a new rack every morning.
	store(lot(Vector3(-e, 0, -34), -PI / 2.0), "clothes", "UKAY-UKAY NI ALING MERCY", Color(0.98, 0.93, 0.78), Color(0.55, 0.25, 0.65))
	no_scrap.append(Rect2(-17.5, -40.0, 11.0, 12.0))
	karinderya(lot(Vector3(-e, 0, -53), -PI / 2.0))
	sari_sari(lot(Vector3(-e, 0, -15), -PI / 2.0), "ALING NENA")
	b.cube(Vector3(-35, 0.04, -14), Vector3(40, 0.05, 10), w("tile"), Color(0.85, 0.78, 0.7))
	for x in 5:
		b.block(Vector3(-51 + x * 8, 0, -14), Vector3(1.8, 0.45, 0.5), w("wood"), Color(0.6, 0.4, 0.25), true)
	for p: Vector3 in [Vector3(-55, 0, -20), Vector3(-15, 0, -24), Vector3(-55, 0, -52), Vector3(-15, 0, -55), Vector3(-25, 0, -10), Vector3(-45, 0, -10)]:
		_mango(p)
	_flagpole(Vector3(-35, 0, -20))
	tanod_outpost(lot(TANOD_OUTPOST, 0.0))
	for k in 6:
		scrap_spots.append(Vector3(rng.randf_range(-58, -12), 0, rng.randf_range(-58, -10)))


func _north_east_block() -> void:
	var e := LOT_EDGE + 0.8
	junk_shop(lot(Vector3(40, 0, -e), PI))
	vulcanizing(lot(Vector3(58, 0, -e), PI))
	_row(Vector3(27, 0, -e), Vector3.LEFT, 20.0, PI)
	_block(7, -63, 63, -7, ["s"])
	graffiti_wall(lot(Vector3(22, 0, -35), PI / 2.0), 16.0)
	for k in 6:
		scrap_spots.append(Vector3(rng.randf_range(14, 56), 0, rng.randf_range(-52, -22)))


func _south_west_block() -> void:
	var e := LOT_EDGE + 0.8
	_block(-63, 7, -7, 63, ["n"], {"s": {2: "wall"}})
	panaderya(lot(Vector3(-56, 0, e), 0.0))
	store(lot(Vector3(-44, 0, e), 0.0), "flowers", "DANGWA FLOWER SHOP", Color(0.98, 0.88, 0.92), Color(0.9, 0.35, 0.55))
	store(lot(Vector3(-30, 0, e), 0.0), "supply", "FIESTA SUPPLY & ELECTRONICS", Color(0.85, 0.92, 0.98), Color(0.15, 0.4, 0.85))
	sari_sari(lot(Vector3(-16, 0, e), 0.0), "ATE LIZA")
	for k in 6:
		var p := Vector3(rng.randf_range(-55, -20), 0, rng.randf_range(22, 50))
		_banana(p)
		scrap_spots.append(p + Vector3(1.5, 0, 0.5))
	_street_hoop(Vector3(-40, 0, 63 + 2.0))


func _south_east_neighbours() -> void:
	store(lot(Vector3(54, 0, LOT_EDGE + 0.8), 0.0), "wheels", "GULONG & MAGS CENTER", Color(0.95, 0.92, 0.8), Color(0.15, 0.15, 0.18))
	sari_sari(lot(Vector3(12, 0, LOT_EDGE + 0.8), 0.0), "KUYA BOY")
	_block(7, 7, 63, 63, ["n"], {"w": {0: "wall"}})
	for k in 4:
		scrap_spots.append(Vector3(rng.randf_range(46, 58), 0, rng.randf_range(20, 50)))


func _outskirts() -> void:
	var e := LOT_EDGE + 0.8
	# Houses facing the outer streets, then kubo and trees toward the edge.
	for start: float in [-63.0, 7.0]:
		_row(Vector3(70 + e, 0, start), Vector3.BACK, 56.0, PI / 2.0)
		_row(Vector3(-70 - e, 0, start + 56.0), Vector3.FORWARD, 56.0, -PI / 2.0)
		_row(Vector3(start + 56.0, 0, -70 - e), Vector3.LEFT, 56.0, PI)
		_row(Vector3(start, 0, 70 + e), Vector3.RIGHT, 56.0, 0.0)
	for k in 10:
		var p := Vector3(rng.randf_range(-90, 90), 0, rng.randf_range(86, 92)) if k % 2 else Vector3(rng.randf_range(86, 92) * (1 if k % 4 == 1 else -1), 0, rng.randf_range(-90, 90))
		if k % 3 == 0 and not b.is_blocked(Vector2(p.x, p.z), 5.0):
			bahay_kubo(lot(p, rng.randf() * TAU))
	_kanal(101.0)
	# Rice field to the south, a tree line around the edge, hills beyond.
	_field(Vector3(0, 0.02, 112), Vector3(200, 0.04, 16))
	for k in 70:
		var a := TAU * k / 70.0
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(118, 126)
		if absf(p.x) < 10.0 or absf(p.z) < 10.0:
			continue
		if k % 3 == 0:
			_mango(p)
		else:
			_palm(p)
	for k in 26:
		var a := TAU * k / 26.0 + rng.randf() * 0.2
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(OUTER + 85.0, OUTER + 145.0)
		var r := rng.randf_range(45, 85)
		var tall := 1.6 if Maps.current == "baguio" else 1.0
		b.cylinder(Transform3D(Basis(), p + Vector3(0, r * 0.35 * tall, 0)), r, r * 0.25, r * 0.7 * tall, w("foliage"), (Maps.info().hills as Color).darkened(rng.randf() * 0.2), 9)
	_far_landmark()
	for x: float in [-OUTER, OUTER]:
		b.add_collision(Transform3D(Basis(), Vector3(x, 2, 0)), Vector3(2, 4, OUTER * 2 + 4), false)
		b.add_collision(Transform3D(Basis(), Vector3(0, 2, x)), Vector3(OUTER * 2 + 4, 4, 2), false)
	_provincial_road()


## Open concrete canal running east-west, crossed by footbridges at each street.
func _kanal(z: float) -> void:
	var width := 1.8
	for side: float in [-1.0, 1.0]:
		b.cube(Vector3(0, 0.15, z + side * (width / 2.0 + 0.15)), Vector3(EXTENT * 2 + 40, 0.3, 0.3), w("concrete"), Color(0.6, 0.6, 0.57))
	b.cube(Vector3(0, 0.01, z), Vector3(EXTENT * 2 + 40, 0.02, width), w("dirt"), Color(0.25, 0.22, 0.18))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.25, 0.32, 0.3, 0.85)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.1
	water.metallic = 0.3
	water.vertex_color_use_as_albedo = false
	b.cube(Vector3(0, 0.08, z), Vector3(EXTENT * 2 + 40, 0.02, width), water)
	for k in 12:
		b.cube(Vector3(rng.randf_range(-100, 100), 0.1, z + rng.randf_range(-0.6, 0.6)), Vector3(0.3, 0.06, 0.2), w("plain"), Color.from_hsv(rng.randf(), 0.5, 0.8), false, rng.randf() * PI)
	var x := -EXTENT - 20.0
	while x < EXTENT + 20.0:
		var on_bridge := false
		for c: float in STREETS:
			if absf(x - c) < ROAD_HALF:
				on_bridge = true
		if not on_bridge:
			b.add_collision(Transform3D(Basis(), Vector3(x + 2.0, 0.6, z)), Vector3(4.0, 1.2, width + 0.6), false)
		x += 4.0
	for c: float in STREETS:
		b.cube(Vector3(c, 0.32, z), Vector3(ROAD_HALF * 2, 0.12, width + 1.0), w("concrete"), Color(0.7, 0.7, 0.68))
		for side: float in [-1.0, 1.0]:
			b.cube(Vector3(c + side * ROAD_HALF, 0.75, z), Vector3(0.12, 0.8, width + 1.0), w("metal"), Color(0.85, 0.7, 0.2))
	signboard(Vector3(12.0, 0, z - 2.2), PI, "KANAL - BAWAL MAGTAPON NG BASURA!", 0.0045, Color(0.95, 0.95, 0.9), Color(0.75, 0.1, 0.1), 1.2)


## The winding provincial road around the barangay, with roads leading in.
func _provincial_road() -> void:
	var ring := Route.new(Maps.ring(), RING_RADIUS)
	ring_path.clear()
	connectors.clear()
	var d := 0.0
	var asphalt := w("asphalt")
	while d < ring.length:
		var at_d := ring.sample(d)
		var p: Vector3 = at_d.pos
		ring_path.append(Vector2(p.x, p.z))
		b.cube(p + Vector3(0, 0.03, 0), Vector3(12.0, 0.02, 2.6), w("dirt"), Color(0.8, 0.72, 0.6), false, at_d.yaw)
		b.cube(p + Vector3(0, 0.045, 0), Vector3(ROAD_HALF * 2, 0.02, 2.6), asphalt, Color(0.92, 0.92, 0.92), false, at_d.yaw)
		if int(d / 2.0) % 3 == 0:
			b.cube(p + Vector3(0, 0.058, 0), Vector3(0.14, 0.01, 1.8), w("plain"), Color(0.95, 0.8, 0.2), false, at_d.yaw)
		d += 2.0
	# Roads from the street ends out to the ring, each with a welcome arch.
	for dir: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		var start := dir * EXTENT
		var best := ring_path[0]
		var best_off := INF
		for q in ring_path:
			var off := absf(q.x * dir.y - q.y * dir.x)
			if q.dot(dir) > EXTENT and off < best_off:
				best_off = off
				best = q
		var end := dir * best.dot(dir)
		connectors.append(PackedVector2Array([start, end]))
		var centre := (start + end) / 2.0
		var length := start.distance_to(end) + 2.0
		var size := Vector3(ROAD_HALF * 2, 0.02, length) if dir.x == 0.0 else Vector3(length, 0.02, ROAD_HALF * 2)
		b.cube(Vector3(centre.x, 0.05, centre.y), size, asphalt)
		var arch_at := dir * (EXTENT + 14.0)
		var arch := lot(Vector3(arch_at.x, 0, arch_at.y), atan2(dir.x, dir.y))
		for side: float in [-1.0, 1.0]:
			lbox(arch, Vector3(side * (ROAD_HALF + 0.9), 0, 0), Vector3(0.6, 6.0, 0.6), "concrete", Color(0.95, 0.92, 0.85), true)
		lbox(arch, Vector3(0, 5.2, 0), Vector3(ROAD_HALF * 2 + 2.4, 1.3, 0.4), "plain", Color(0.15, 0.4, 0.8))
		for face: float in [-1.0, 1.0]:
			var label := sign_text(arch, Vector3(0, 5.85, face * 0.22), Maps.info().welcome, 0.0065, Color(1, 0.92, 0.3), Color(0.1, 0.1, 0.3))
			if face > 0.0:
				label.rotation.y += PI
	# Lamps, houses and potholes along the way.
	d = 6.0
	var k := 0
	while d < ring.length - 4.0:
		var at_d := ring.sample(d)
		var side := 1.0 if k % 2 == 0 else -1.0
		var edge: Vector3 = at_d.pos + at_d.right * side * (ROAD_HALF + 1.2)
		if k % 2 == 0:
			_pole(edge, -at_d.right * side, k)
		var lot_pos: Vector3 = at_d.pos + at_d.right * side * 11.0
		var spot := Vector2(lot_pos.x, lot_pos.z)
		if rng.randf() < 0.55 and maxf(absf(spot.x), absf(spot.y)) > EXTENT + 30.0 and not b.is_blocked(spot, 6.0) and not near_outer_road(spot, 8.0):
			var face: Vector3 = at_d.right * side
			var yaw := atan2(face.x, face.z)
			var xf := lot(at_d.pos + at_d.right * side * (ROAD_HALF + 3.0), yaw)
			if rng.randf() < 0.2:
				bahay_kubo(xf)
			elif rng.randf() < 0.12:
				sari_sari(xf, ["MANG ANDOY", "ALING CORA", "KUYA JUN"][rng.randi() % 3])
			else:
				house(xf, rng.randf_range(6.0, 8.5), rng.randf_range(6.0, 8.0), 1)
		elif rng.randf() < 0.5:
			var tree: Vector3 = at_d.pos + at_d.right * side * rng.randf_range(9.0, 16.0)
			if not b.is_blocked(Vector2(tree.x, tree.z), 2.0):
				if rng.randf() < 0.6:
					_palm(tree)
				else:
					_mango(tree)
		if k % 3 == 1:
			var x := rng.randf_range(-2.4, 2.4)
			var hp: Vector3 = at_d.pos + at_d.right * x
			var r := rng.randf_range(0.5, 0.9)
			_pothole(hp + Vector3(0, 0.02, 0), r)
			bumps.append({"pos": hp, "r": r, "kind": "pothole"})
		elif k % 7 == 3:
			_steel_plate(at_d.pos + at_d.right * rng.randf_range(-1.5, 1.5) + Vector3(0, 0.02, 0), at_d.yaw)
		d += rng.randf_range(20.0, 30.0)
		k += 1
func _palm(p: Vector3) -> void:
	if Maps.info().trees == "pine":
		_pine(p)
		return
	var height := rng.randf_range(6.0, 9.0)
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
	var top := p
	var parts := 6
	for i in parts:
		var a := top
		top = top + (Vector3.UP + lean * (i * 0.6)).normalized() * (height / parts)
		var mid := (a + top) / 2.0
		var dir := (top - a).normalized()
		var xf := Transform3D(Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir)) if dir.cross(Vector3.UP).length() > 0.001 else Basis(), mid)
		b.cylinder(xf, 0.22 - i * 0.015, 0.2 - i * 0.015, height / parts + 0.05, w("bark"), Color(0.75, 0.65, 0.5), 6)
	b.add_collision(Transform3D(Basis(), p + Vector3(0, 1.5, 0)), Vector3(0.5, 3, 0.5))
	for f in 8:
		var a := TAU * f / 8.0 + rng.randf() * 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array([top, top + out * 1.3 + Vector3(0, 0.45, 0), top + out * 2.6 + Vector3(0, 0.1, 0), top + out * 3.4 + Vector3(0, -0.8, 0)])
		for i in 3:
			var c := (pts[i] + pts[i + 1]) / 2.0
			var d := pts[i + 1] - pts[i]
			b.box(Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), c), Vector3(0.75 - i * 0.18, 0.04, d.length() + 0.1), w("foliage"), Color(0.55, 0.85, 0.4))
	for c in 3:
		b.sphere(top + Vector3(cos(c * 2.1) * 0.25, -0.25, sin(c * 2.1) * 0.25), Vector3(0.18, 0.2, 0.18), w("plain"), Color(0.45, 0.55, 0.2), 3, 6)


func _mango(p: Vector3) -> void:
	if Maps.info().trees == "pine":
		_pine(p)
		return
	b.post(p, 0.3, 2.6, w("bark"), Color(0.7, 0.6, 0.5), 7, true)
	for c in 4:
		var off := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0, 1.0), rng.randf_range(-1.2, 1.2))
		b.sphere(p + Vector3(0, 3.6, 0) + off, Vector3.ONE * rng.randf_range(1.6, 2.4), w("foliage"), Color(0.75, 0.95, 0.7), 4, 8)


func _banana(p: Vector3) -> void:
	b.post(p, 0.16, 1.6, w("foliage"), Color(0.75, 0.9, 0.55), 6)
	for f in 6:
		var a := TAU * f / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var c := p + Vector3(0, 1.9, 0) + out * 0.8
		b.box(Transform3D(Basis.looking_at(out + Vector3(0, 0.35, 0), Vector3.UP), c), Vector3(0.6, 0.03, 1.8), w("foliage"), Color(0.6, 0.95, 0.45))


func _street_hoop(p: Vector3) -> void:
	b.post(p, 0.08, 3.4, w("wood"), Color(0.6, 0.45, 0.3), 6, true)
	b.cube(p + Vector3(0, 3.4, -0.4), Vector3(1.2, 0.8, 0.05), w("wood"), Color(0.85, 0.85, 0.85))
	b.cylinder(Transform3D(Basis(), p + Vector3(0, 3.1, -0.7)), 0.22, 0.22, 0.03, w("plain"), Color(0.9, 0.35, 0.1), 10)


func jeepney(xf: Transform3D, words: String) -> void:
	var body := Color.from_hsv(rng.randf(), 0.7, 0.85)
	lbox(xf, Vector3(0, 0.45, 0), Vector3(2.1, 1.0, 7.0), "metal", Color(0.9, 0.9, 0.92), true)
	lbox(xf, Vector3(0, 1.45, 0.6), Vector3(2.1, 1.1, 5.6), "plain", Color(0.15, 0.17, 0.2))
	lbox(xf, Vector3(0, 0.9, 0.6), Vector3(2.12, 0.35, 5.6), "plain", body)
	lbox(xf, Vector3(0, 2.55, 0.4), Vector3(2.2, 0.15, 6.4), "metal", Color(0.9, 0.9, 0.92))
	lbox(xf, Vector3(0, 0.45, -3.3), Vector3(1.9, 0.9, 1.0), "metal", body)
	lbox(xf, Vector3(0, 1.35, -3.6), Vector3(0.12, 0.35, 0.4), "metal", Color(0.95, 0.95, 1.0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-2.6, 2.3]:
			b.cylinder(Transform3D(Basis(Vector3.FORWARD, PI / 2.0), xf * Vector3(x, 0.45, z)), 0.45, 0.45, 0.3, w("plain"), Color(0.08, 0.08, 0.08), 10)
	for side: float in [-1.0, 1.0]:
		var label := sign_text(xf, Vector3(side * 1.07, 0.92, 0.6), words, 0.004, Color(1, 0.95, 0.4))
		label.rotation.y += side * PI / 2.0 + PI


func tricycle(xf: Transform3D) -> void:
	var c := Color.from_hsv(rng.randf(), 0.7, 0.85)
	lbox(xf, Vector3(0, 0.3, 0), Vector3(0.3, 0.6, 1.6), "metal", c, true)
	lbox(xf, Vector3(0.95, 0.3, 0.1), Vector3(1.2, 1.4, 1.8), "metal", c, true)
	lbox(xf, Vector3(0.95, 1.7, 0.1), Vector3(1.3, 0.1, 2.0), "metal", Color(0.9, 0.9, 0.9))
	for z: float in [-0.7, 0.7]:
		b.cylinder(Transform3D(Basis(Vector3.FORWARD, PI / 2.0), xf * Vector3(0, 0.3, z)), 0.3, 0.3, 0.1, w("plain"), Color(0.1, 0.1, 0.1), 8)


# --- Street furniture: poles, spaghetti wires, signs and vehicles ---

func _street_furniture() -> void:
	for i in STREETS.size():
		var c: float = STREETS[i]
		for axis in 2:
			var previous := Vector3.INF
			var k := 0
			var t := -EXTENT + 6.0
			while t < EXTENT - 4.0:
				if _near_crossing(t):
					t += 3.0
					previous = Vector3.INF
					continue
				var side := 1.0 if k % 2 == 0 else -1.0
				var off := c + side * (ROAD_HALF + 0.45)
				var base := Vector3(off, 0, t) if axis == 0 else Vector3(t, 0, off)
				var toward_road := Vector3(-side, 0, 0) if axis == 0 else Vector3(0, 0, -side)
				var top := _pole(base, toward_road, k)
				if previous != Vector3.INF:
					for wire in rng.randi_range(3, 6):
						var lift := Vector3(0, -wire * 0.18, 0)
						b.wire(previous + lift, top + lift, rng.randf_range(0.4, 1.4), w("plain"), rng, 0.06 if wire > 2 else 0.0, rng.randf_range(0.025, 0.05))
					if rng.randf() < 0.15:
						var mid := previous.lerp(top, 0.5) + Vector3(0, -0.8, 0)
						b.cube(mid + Vector3(0, -0.3, 0), Vector3(0.12, 0.08, 0.28), w("plain"), Color(0.9, 0.2, 0.2))
						b.cube(mid + Vector3(0.18, -0.4, 0), Vector3(0.12, 0.08, 0.28), w("plain"), Color(0.9, 0.2, 0.2))
						b.tube(PackedVector3Array([mid + Vector3(0, 0.8, 0), mid + Vector3(0, -0.25, 0)]), 0.015, w("plain"), Color.BLACK)
				# Service drop to the houses behind the sidewalk.
				if rng.randf() < 0.6:
					var house_point := base + toward_road * -5.0 + Vector3(rng.randf_range(-3, 3), 4.6, rng.randf_range(-3, 3))
					if axis == 0:
						house_point = Vector3(base.x - toward_road.x * 4.5, 4.6, base.z + rng.randf_range(-3, 3))
					else:
						house_point = Vector3(base.x + rng.randf_range(-3, 3), 4.6, base.z - toward_road.z * 4.5)
					b.wire(top + Vector3(0, -0.3, 0), house_point, 0.5, w("plain"), rng, 0.04, 0.02)
				previous = top
				k += 1
				t += rng.randf_range(17.0, 23.0)
	# Street name signs at every crossing.
	for i in STREETS.size():
		for j in STREETS.size():
			var p := Vector3(STREETS[i] + LOT_EDGE - 0.5, 0, STREETS[j] + LOT_EDGE - 0.5)
			b.post(p, 0.05, 3.0, w("metal"), Color(0.5, 0.5, 0.5), 6, true)
			for blade: Array in [[Maps.info().streets_x[i], 2.85, PI / 2.0], [Maps.info().streets_z[j], 2.5, 0.0]]:
				var name_text: String = blade[0]
				var blade_w := name_text.length() * 0.2 + 0.3
				var bx := lot(p, blade[2])
				lbox(bx, Vector3(0, blade[1] - 0.15, 0), Vector3(blade_w, 0.3, 0.04), "plain", Color(0.08, 0.45, 0.2))
				for face: float in [-1.0, 1.0]:
					var label := sign_text(bx, Vector3(0, blade[1], face * 0.03), name_text, 0.0045, Color.WHITE, Color(0.05, 0.3, 0.1))
					if face > 0.0:
						label.rotation.y += PI
	# Parked vehicles, away from this fiesta's parade route.
	for spot: Array in [[Vector3(70 - 2.8, 0, 32), 0.0, "KAROSA - POBLACION\nVIA BAYAN"], [Vector3(70 + 2.8, 0, -40), PI, "SAN ISIDRO EXPRESS"],
			[Vector3(-30, 0, 70 - 2.8), PI / 2.0, "BARANGAY KING"]]:
		if not _on_route(spot[0], 5.0):
			jeepney(lot(spot[0], spot[1]), spot[2])
	for k in 4:
		var trike := Vector3(70 - 3.0, 0, 46 + k * 2.6)
		if not _on_route(trike, 2.0):
			tricycle(lot(trike, 0.0))
	b.block(Vector3(70 - 6.5, 0, 50), Vector3(0.5, 0.2, 0.5), w("plain"))
	signboard(Vector3(70 - 6.8, 0, 50), -PI / 2.0, "TODA TERMINAL", 0.006, Color(0.15, 0.35, 0.75), Color(1, 0.9, 0.2), 1.9)
	_scrap_spots()


func _pole(base: Vector3, toward_road: Vector3, k: int) -> Vector3:
	var height := 7.5
	# Not in front of the barangay hall desks.
	for desk: Vector3 in [PERMIT_DESK, REGISTRY, REQUESTS_BOARD]:
		if Vector2(base.x - desk.x, base.z - desk.z).length() < 2.5:
			base += Vector3(3.0, 0, 0)
	pole_bases.append(base)
	b.post(base, 0.13, height, w("concrete"), Color(0.75, 0.74, 0.7), 6, true)
	var cross_dir := toward_road.cross(Vector3.UP)
	b.cube(base + Vector3(0, height - 0.4, 0), Vector3(0.12, 0.12, 0.12) + cross_dir.abs() * 1.6, w("wood"), Color(0.4, 0.3, 0.2))
	# Lamp arm reaching over the road.
	var arm_end := base + toward_road * 1.8 + Vector3(0, 6.4, 0)
	b.tube(PackedVector3Array([base + Vector3(0, 6.0, 0), base + toward_road * 0.9 + Vector3(0, 6.5, 0), arm_end]), 0.06, w("metal"), Color(0.35, 0.35, 0.38))
	b.cube(arm_end + Vector3(0, -0.1, 0), Vector3(0.35, 0.12, 0.35), w("metal"), Color(0.3, 0.3, 0.32))
	b.cube(arm_end + Vector3(0, -0.2, 0), Vector3(0.26, 0.08, 0.26), Mats.bulb, Color.WHITE)
	var light := OmniLight3D.new()
	light.position = arm_end + Vector3(0, -0.6, 0)
	light.omni_range = 15.0
	light.light_energy = 1.6
	light.light_color = Color(1.0, 0.82, 0.55)
	light.visible = false
	root.add_child(light)
	lamps.append(light)
	# Coils of spare cable and the odd transformer.
	var top := base + Vector3(0, height - 0.35, 0)
	if rng.randf() < 0.5:
		var coil := PackedVector3Array()
		for i in 25:
			var a := TAU * i / 12.0
			coil.append(top + Vector3(0, -1.2, 0) + cross_dir * cos(a) * 0.35 + Vector3(0, sin(a) * 0.35 - i * 0.01, 0) + toward_road * -0.2)
		b.tube(coil, 0.03, w("plain"), Color(0.08, 0.08, 0.08))
	if k % 4 == 1:
		b.cylinder(Transform3D(Basis(), base + toward_road * -0.45 + Vector3(0, 5.4, 0)), 0.32, 0.32, 0.9, w("metal"), Color(0.55, 0.58, 0.55), 10)
	if rng.randf() < 0.3:
		var hang := PackedVector3Array([top, top + cross_dir * 0.4 + Vector3(0, -1.0, 0), top + cross_dir * 0.3 + Vector3(0, -2.6, 0), top + cross_dir * 0.6 + Vector3(0, -3.1, 0)])
		b.tube(hang, 0.025, w("plain"), Color(0.08, 0.08, 0.08))
	return top


func _scrap_spots() -> void:
	var tries := 0
	while scrap_spots.size() < 90 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(-95, 95), rng.randf_range(-95, 95))
		if scrap_spots.size() > 40:
			p = Vector2(rng.randf_range(-OUTER + 15, OUTER - 15), rng.randf_range(-OUTER + 15, OUTER - 15))
		if absf(p.y - 101.0) < 2.5 or is_road(p, 0.5) or b.is_blocked(p, 1.0) or junk_hill_height(p) > 0.0:
			continue
		if Rect2(17, 7, 26, 25).has_point(p) or no_scrap.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		scrap_spots.append(Vector3(p.x, 0, p.y))
	var kept: PackedVector3Array = []
	for p in scrap_spots:
		if not b.is_blocked(Vector2(p.x, p.z), 0.5) and junk_hill_height(Vector2(p.x, p.z)) == 0.0 and absf(p.x) < OUTER - 10 and absf(p.z) < OUTER - 10:
			kept.append(p)
	scrap_spots = kept
	# Litter collects along curbs, under walls and by the stores.
	var tries2 := 0
	while recycle_spots.size() < 320 and tries2 < 6000:
		tries2 += 1
		var p := Vector2(rng.randf_range(-OUTER + 15, OUTER - 15), rng.randf_range(-OUTER + 15, OUTER - 15))
		var along_curb := rng.randf() < 0.55
		if along_curb:
			var c: float = STREETS[rng.randi() % 3]
			var off := c + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(ROAD_HALF + 0.4, LOT_EDGE - 0.4)
			var t := rng.randf_range(-EXTENT + 3, EXTENT - 3)
			p = Vector2(off, t) if rng.randf() < 0.5 else Vector2(t, off)
			if _crossing_of(p):
				continue
		elif is_road(p, 0.5):
			continue
		if junk_hill_height(p) > 0.0 or b.is_blocked(p, 0.4) or no_scrap.any(func(r: Rect2) -> bool: return r.has_point(p)) or Rect2(17, 7, 26, 25).has_point(p):
			continue
		if absf(p.y - 101.0) < 2.0:
			continue
		recycle_spots.append(Vector3(p.x, 0, p.y))


# --- Residents and animals ---

func _life() -> void:
	var people := Node3D.new()
	people.name = "People"
	root.add_child(people)
	# Walkers loop around blocks on the sidewalks.
	var loops := [[7, 7, 63, 63], [-63, 7, -7, 63], [7, -63, 63, -7], [-63, -63, -7, -7]]
	for i in 16:
		var r: Array = loops[i % loops.size()]
		# Walk down the middle of the sidewalk, 1.25 m from the block edge.
		var inset := 1.25
		var pts := PackedVector3Array([Vector3(r[0] - inset, 0.12, r[1] - inset), Vector3(r[2] + inset, 0.12, r[1] - inset),
			Vector3(r[2] + inset, 0.12, r[3] + inset), Vector3(r[0] - inset, 0.12, r[3] + inset)])
		if i % 2:
			pts.reverse()
		var p := Person.create(rng, Person.Mood.WALK, rng.randf() < 0.2)
		p.path = pts
		var start := rng.randi() % 4
		p.place(pts[start].lerp(pts[(start + 1) % 4], rng.randf()), 0.0)
		p._target = (start + 1) % 4
		people.add_child(p)
	# Fixed spots: [position, facing, mood].
	var spots := [
		[Vector3(-8.6, 0, -15.6), PI / 2.0, Person.Mood.SIT], [Vector3(-8.6, 0, -14.4), -PI / 2.0, Person.Mood.TALK],
		[Vector3(-11.5, 0, -15), -PI / 2.0, Person.Mood.IDLE], [Vector3(-9.2, 0, -50.0), -PI / 2.0, Person.Mood.SIT],
		[Vector3(-9.2, 0, -56.0), -PI / 2.0, Person.Mood.SIT], [Vector3(-12.0, 0, -53.0), PI / 2.0, Person.Mood.IDLE],
		[Vector3(-30, 0, -40), 0.0, Person.Mood.JUMP], [Vector3(-38, 0, -30), PI, Person.Mood.JUMP],
		[Vector3(-35, 0, -45), 0.5, Person.Mood.IDLE], [Vector3(-26, 0, -12), 1.0, Person.Mood.SWEEP],
		[Vector3(12, 0, 6.2), PI, Person.Mood.TALK], [Vector3(13, 0, 6.2), 0.0, Person.Mood.TALK],
		[Vector3(36, 0, -5.8), PI, Person.Mood.IDLE], [Vector3(58, 0, -6.4), PI, Person.Mood.SIT],
		[Vector3(-40, 0, 61), 0.0, Person.Mood.JUMP], [Vector3(67, 0, 44), -PI / 2.0, Person.Mood.TALK],
	]
	for spot: Array in spots:
		var p := Person.create(rng, spot[2], spot[2] == Person.Mood.JUMP)
		p.place(spot[0], spot[1])
		people.add_child(p)
	for i in 12:
		var c := Critter.create(rng, i % 6 == 0)
		var home := Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 60))
		for attempt in 50:
			if not is_road(Vector2(home.x, home.z)) and not b.is_blocked(Vector2(home.x, home.z), 1.5):
				break
			home = Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 60))
		c.home = home
		c.position = home
		people.add_child(c)


# --- Festival maps: landmarks, trees, fields and decorations ---

## A Benguet pine: a tall trunk and stacked dark-green cones.
func _pine(p: Vector3) -> void:
	# Never in front of the desks, the outpost or home.
	for keep: Vector3 in [PERMIT_DESK, REGISTRY, REQUESTS_BOARD, TANOD_WAKE, CART_HOME, PLAYER_START]:
		if Vector2(p.x - keep.x, p.z - keep.z).length() < 4.0:
			return
	var height := rng.randf_range(8.0, 12.0)
	b.post(p, 0.22, height * 0.35, w("bark"), Color(0.55, 0.42, 0.32), 7, true)
	for k in 4:
		var y := height * (0.3 + k * 0.17)
		var r := lerpf(2.0, 0.6, k / 3.0)
		b.cylinder(Transform3D(Basis(), p + Vector3(0, y + 1.0, 0)), r, 0.05, 2.4, w("foliage"), Color(0.25, 0.45, 0.3).darkened(rng.randf() * 0.15), 8)


## The farm strip south of town: rice, strawberries, sugarcane or bananas.
func _field(centre: Vector3, size: Vector3) -> void:
	match Maps.info().field:
		"rice":
			b.cube(centre, size, w("rice"))
		"strawberry":
			b.cube(centre, size, w("dirt"), Color(0.55, 0.4, 0.3))
			for row in 7:
				for k in 40:
					var p := centre + Vector3(-95 + k * 4.8, 0.15, -6 + row * 2.0)
					b.box(Transform3D(Basis(), p), Vector3(1.6, 0.3, 0.6), w("foliage"), Color(0.35, 0.65, 0.3))
					if k % 2 == 0:
						b.box(Transform3D(Basis(), p + Vector3(0.3, 0.2, 0)), Vector3(0.12, 0.12, 0.12), w("plain"), Color(0.9, 0.1, 0.15))
		"sugarcane":
			b.cube(centre, size, w("dirt"), Color(0.6, 0.5, 0.35))
			for row in 6:
				for k in 50:
					var p := centre + Vector3(-98 + k * 4.0 + rng.randf() * 1.2, 1.3, -6.5 + row * 2.6)
					b.box(Transform3D(Basis(Vector3.UP, rng.randf() * PI), p), Vector3(0.12, 2.6, 0.12), w("bamboo"), Color(0.6, 0.75, 0.35))
					b.box(Transform3D(Basis(Vector3.UP, rng.randf() * PI), p + Vector3(0, 1.2, 0)), Vector3(1.0, 0.04, 0.2), w("foliage"), Color(0.55, 0.8, 0.4))
		"banana":
			b.cube(centre, size, w("grass"), Color(0.9, 1.0, 0.85))
			for k in 45:
				_banana(centre + Vector3(-96 + k * 4.4, 0, rng.randf_range(-6.0, 6.0)))


## Far away: Mt. Apo (Davao), Mt. Kanlaon (Bacolod) or the Cordillera (Baguio).
func _far_landmark() -> void:
	match Maps.current:
		"davao":
			var p := Vector3(-260, 0, -330)
			b.cylinder(Transform3D(Basis(), p + Vector3(0, 70, 0)), 160.0, 18.0, 140.0, w("foliage"), Color(0.3, 0.45, 0.4), 12)
			b.cylinder(Transform3D(Basis(), p + Vector3(0, 146, 0)), 18.0, 4.0, 14.0, w("concrete"), Color(0.6, 0.6, 0.62), 10)
		"bacolod":
			var p := Vector3(330, 0, -250)
			b.cylinder(Transform3D(Basis(), p + Vector3(0, 60, 0)), 150.0, 22.0, 120.0, w("foliage"), Color(0.35, 0.45, 0.4), 12)
			b.sphere(p + Vector3(0, 130, 0), Vector3(14, 8, 14), w("plain"), Color(0.85, 0.85, 0.88), 3, 8)
		"baguio":
			for k in 5:
				var a := -0.6 + k * 0.35
				var p := Vector3(sin(a), 0, -cos(a)) * 360.0
				b.cylinder(Transform3D(Basis(), p + Vector3(0, 55, 0)), 110.0, 20.0, 110.0 + k * 10.0, w("foliage"), Color(0.2, 0.38, 0.3), 12)


## Burnham Park's lake with swan boats, ringed by pines (Baguio).
func burnham_lake(centre: Vector3) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.25, 0.45, 0.55, 0.9)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.08
	water.metallic = 0.3
	b.cube(centre + Vector3(0, 0.05, 0), Vector3(16.0, 0.1, 27.0), w("concrete"), Color(0.7, 0.68, 0.65))
	b.cube(centre + Vector3(0, 0.11, 0), Vector3(14.6, 0.02, 25.6), water)
	b.add_collision(Transform3D(Basis(), centre + Vector3(0, 0.6, 0)), Vector3(14.6, 1.2, 25.6))
	for k in 5:
		var p := centre + Vector3(rng.randf_range(-5, 5), 0.25, rng.randf_range(-10, 10))
		b.box(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3(1.0, 0.35, 1.8), w("plain"), Color(0.97, 0.97, 0.97))
		b.sphere(p + Vector3(0, 0.55, 0.7), Vector3(0.15, 0.4, 0.15), w("plain"), Color(0.97, 0.97, 0.97), 3, 6)
	for k in 10:
		var a := TAU * k / 10.0
		_pine(centre + Vector3(cos(a) * 10.5, 0, sin(a) * 16.0))
	signboard(centre + Vector3(8.8, 0, 14.0), PI, "BURNHAM PARK", 0.006, Color(0.2, 0.4, 0.3), Color(1, 1, 0.9), 1.4)
	# A giant sunflower, Panagbenga style.
	var f := centre + Vector3(-8.5, 0, 14.5)
	b.post(f, 0.15, 4.0, w("foliage"), Color(0.35, 0.6, 0.25), 6)
	for petal in 12:
		var a := TAU * petal / 12.0
		b.box(Transform3D(Basis(Vector3.FORWARD, a), f + Vector3(cos(a) * 0.9, 4.6 + sin(a) * 0.9, 0)), Vector3(0.5, 0.9, 0.08), w("fabric"), Color(1.0, 0.8, 0.1))
	b.cylinder(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), f + Vector3(0, 4.6, 0)), 0.6, 0.6, 0.15, w("plain"), Color(0.4, 0.25, 0.1), 12)


## Baguio Cathedral: pink walls, twin square towers with pointed roofs.
func baguio_cathedral(xf: Transform3D) -> void:
	var pink := Color(0.95, 0.72, 0.75)
	lbox(xf, Vector3(0, 0, 10.0), Vector3(11.0, 8.0, 16.0), "plaster", pink, true)
	b.gable(at(xf, Vector3(0, 8.0, 10.0)), 12.0, 3.5, 16.8, w("roof"), Color(0.55, 0.15, 0.2))
	for x: float in [-4.2, 4.2]:
		lbox(xf, Vector3(x, 0, 0.6), Vector3(2.8, 13.0, 2.8), "plaster", pink, true)
		b.cylinder(at(xf, Vector3(x, 15.0, 0.6)), 1.8, 0.1, 4.0, w("roof"), Color(0.55, 0.15, 0.2), 4)
		b.box(at(xf, Vector3(x, 10.5, -0.82)), Vector3(1.0, 1.6, 0.05), w("plain"), Color(0.15, 0.15, 0.18))
	lbox(xf, Vector3(0, 0, -0.05), Vector3(2.4, 3.8, 0.1), "wood", Color(0.45, 0.25, 0.12))
	b.box(at(xf, Vector3(0, 6.0, -0.05)), Vector3(2.2, 2.2, 0.06), Mats.window_glow, Color(1.0, 0.7, 0.8))
	for k in 6:
		lbox(xf, Vector3(0, 0, -1.0 - k * 0.5), Vector3(7.0, 0.3 - k * 0.04, 0.5), "concrete")
	sign_text(xf, Vector3(0, 8.3, -0.1), "OUR LADY OF ATONEMENT CATHEDRAL", 0.006, Color(0.4, 0.1, 0.15), Color(1, 1, 1))


## Bacolod Public Plaza: a round bandstand, paths and benches.
func bandstand_plaza(centre: Vector3) -> void:
	b.cube(centre + Vector3(0, 0.04, 0), Vector3(15.0, 0.06, 26.0), w("tile"), Color(0.88, 0.84, 0.78))
	b.cylinder(Transform3D(Basis(), centre + Vector3(0, 0.5, 0)), 4.5, 4.5, 1.0, w("concrete"), Color(0.95, 0.93, 0.88), 16)
	b.add_collision(Transform3D(Basis(), centre + Vector3(0, 0.5, 0)), Vector3(8.5, 1.0, 8.5))
	for k in 8:
		var a := TAU * k / 8.0
		b.post(centre + Vector3(cos(a) * 4.0, 1.0, sin(a) * 4.0), 0.18, 3.2, w("plaster"), Color(0.97, 0.97, 0.95), 8)
	b.cylinder(Transform3D(Basis(), centre + Vector3(0, 5.0, 0)), 5.2, 0.4, 2.2, w("roof"), Color(0.2, 0.45, 0.35), 16)
	for k in 6:
		var side := -1.0 if k % 2 == 0 else 1.0
		b.block(centre + Vector3(side * 6.0, 0, -10.0 + floori(k / 2.0) * 10.0), Vector3(0.5, 0.45, 1.8), w("wood"), Color(0.6, 0.4, 0.25), true)
	signboard(centre + Vector3(6.8, 0, 12.5), PI, "BACOLOD PUBLIC PLAZA", 0.006, Color(0.75, 0.15, 0.2), Color(1, 1, 0.9), 1.4)


## San Sebastian Cathedral: grey coral-stone front with two belfries.
func san_sebastian(xf: Transform3D) -> void:
	var stone := Color(0.7, 0.68, 0.62)
	lbox(xf, Vector3(0, 0, 10.0), Vector3(12.0, 9.0, 16.0), "concrete", stone, true)
	b.gable(at(xf, Vector3(0, 9.0, 10.0)), 13.0, 3.0, 16.8, w("roof"), Color(0.35, 0.35, 0.38))
	for x: float in [-4.6, 4.6]:
		lbox(xf, Vector3(x, 0, 0.6), Vector3(2.8, 14.0, 2.8), "concrete", stone.darkened(0.05), true)
		b.cylinder(at(xf, Vector3(x, 15.2, 0.6)), 1.4, 1.2, 2.4, w("concrete"), stone, 8)
		b.sphere(at(xf, Vector3(x, 16.8, 0.6)).origin, Vector3(1.1, 0.9, 1.1), w("metal"), Color(0.5, 0.5, 0.52), 4, 8)
	lbox(xf, Vector3(0, 0, -0.05), Vector3(2.6, 4.2, 0.1), "wood", Color(0.4, 0.22, 0.1))
	b.box(at(xf, Vector3(0, 6.6, -0.05)), Vector3(1.8, 1.8, 0.06), Mats.window_glow, Color(1.0, 0.85, 0.6))
	sign_text(xf, Vector3(0, 9.2, -0.1), "SAN SEBASTIAN CATHEDRAL", 0.006, Color(0.25, 0.2, 0.15), Color(1, 1, 1))


## Davao's People's Park: lawn, a durian-shaped dome and flower beds.
func peoples_park(centre: Vector3) -> void:
	b.cube(centre + Vector3(0, 0.03, 0), Vector3(15.0, 0.05, 26.0), w("grass"), Color(0.85, 1.0, 0.8))
	var dome := centre + Vector3(0, 0, -4.0)
	b.sphere(dome + Vector3(0, 2.4, 0), Vector3(3.2, 2.8, 3.2), w("plain"), Color(0.55, 0.62, 0.25), 5, 10)
	b.add_collision(Transform3D(Basis(), dome + Vector3(0, 2.0, 0)), Vector3(5.6, 4.0, 5.6))
	for k in 30:
		var a := TAU * k / 30.0
		var up := rng.randf_range(-0.6, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		b.cylinder(Transform3D(Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir)) if absf(up) < 0.99 else Basis(), dome + Vector3(0, 2.4, 0) + dir * Vector3(3.2, 2.8, 3.2)), 0.25, 0.02, 0.6, w("plain"), Color(0.5, 0.55, 0.2), 4)
	for k in 8:
		var p := centre + Vector3(rng.randf_range(-6, 6), 0.1, rng.randf_range(3, 12))
		b.cube(p, Vector3(2.0, 0.2, 1.2), w("dirt"), Color(0.45, 0.32, 0.2))
		for f in 5:
			b.sphere(p + Vector3(-0.8 + f * 0.4, 0.25, 0), Vector3(0.2, 0.2, 0.2), w("fabric"), Color.from_hsv(rng.randf(), 0.8, 1.0), 3, 6)
	signboard(centre + Vector3(6.8, 0, 12.5), PI, "RIZAL PARK / PEOPLE'S PARK", 0.0055, Color(0.15, 0.45, 0.3), Color(1, 1, 0.9), 1.4)


## San Pedro Cathedral: a white, sweeping modern front like a ship's prow.
func san_pedro_cathedral(xf: Transform3D) -> void:
	lbox(xf, Vector3(0, 0, 8.0), Vector3(12.0, 7.0, 16.0), "plaster", Color(0.97, 0.97, 0.95), true)
	b.gable(at(xf, Vector3(0, 7.0, 8.0)), 13.0, 2.0, 16.8, w("roof"), Color(0.75, 0.75, 0.78))
	for k in 6:
		var h := 14.0 - k * 1.8
		lbox(xf, Vector3(-5.0 + k * 2.0, 0, 0.3), Vector3(1.6, h, 0.6), "plaster", Color(0.98, 0.98, 0.97), true)
	lbox(xf, Vector3(5.5, 14.0, 0.3), Vector3(0.2, 2.2, 0.2), "metal", Color(0.9, 0.8, 0.3))
	lbox(xf, Vector3(5.5, 15.4, 0.3), Vector3(1.0, 0.2, 0.2), "metal", Color(0.9, 0.8, 0.3))
	lbox(xf, Vector3(0, 0, -0.05), Vector3(2.4, 3.6, 0.1), "wood", Color(0.45, 0.28, 0.15))
	sign_text(xf, Vector3(0, 7.3, -0.1), "SAN PEDRO CATHEDRAL", 0.006, Color(0.2, 0.25, 0.4), Color(1, 1, 1))


## Festival decorations along the parade route for the festival maps.
func _festival_dressing() -> void:
	if not Maps.is_festival():
		return
	var s := 12.0
	var k := 0
	while s < route.length - 8.0:
		if route.max_curvature(s - 3.0, 6.0) == 0.0:
			var side := -1.0 if k % 2 == 0 else 1.0
			var at_s := route.sample(s)
			var base: Vector3 = at_s.pos + at_s.right * side * (ROAD_HALF + 1.1)
			if not b.is_blocked(Vector2(base.x, base.z), 0.6):
				b.post(base, 0.07, 3.4, w("metal"), Color(0.3, 0.3, 0.32), 6)
				match Maps.current:
					"baguio":
						# Flower baskets on the posts.
						b.cylinder(Transform3D(Basis(), base + Vector3(0, 3.5, 0)), 0.35, 0.5, 0.4, w("wood"), Color(0.55, 0.38, 0.22), 8)
						for f in 6:
							var a := TAU * f / 6.0
							b.sphere(base + Vector3(cos(a) * 0.35, 3.85, sin(a) * 0.35), Vector3(0.2, 0.2, 0.2), w("fabric"), [Color(1.0, 0.3, 0.5), Color(1.0, 0.85, 0.2), Color(0.95, 0.4, 0.2)][f % 3], 3, 6)
					"bacolod":
						# A smiling MassKara mask with feathers.
						var face := base + Vector3(0, 3.8, 0)
						var hue := rng.randf()
						b.sphere(face, Vector3(0.6, 0.7, 0.2), w("plain"), Color.from_hsv(hue, 0.7, 1.0), 4, 8)
						b.box(Transform3D(Basis(), face + Vector3(0, -0.2, -0.18)), Vector3(0.6, 0.1, 0.05), w("plain"), Color(1, 1, 1))
						for e: float in [-0.22, 0.22]:
							b.box(Transform3D(Basis(), face + Vector3(e, 0.15, -0.18)), Vector3(0.18, 0.1, 0.05), w("plain"), Color(0.05, 0.05, 0.08))
						for f in 5:
							b.box(Transform3D(Basis(Vector3.FORWARD, -0.6 + f * 0.3), face + Vector3(-0.5 + f * 0.25, 0.75, 0.05)), Vector3(0.12, 0.8, 0.03), w("fabric"), Color.from_hsv(fmod(hue + f * 0.15, 1.0), 0.9, 1.0))
					"davao":
						# Fruit and orchids: durian, pomelo, bananas and waling-waling.
						b.sphere(base + Vector3(0, 3.7, 0), Vector3(0.35, 0.4, 0.35), w("plain"), Color(0.55, 0.6, 0.2), 3, 7)
						b.sphere(base + Vector3(0.35, 3.55, 0), Vector3(0.25, 0.25, 0.25), w("plain"), Color(0.7, 0.85, 0.3), 3, 6)
						for f in 4:
							b.sphere(base + Vector3(-0.3, 3.5 + f * 0.12, 0.1), Vector3(0.12, 0.08, 0.12), w("fabric"), Color(0.85, 0.3, 0.75), 3, 6)
		s += 18.0
		k += 1
	# A big festival sign over the route start.
	var start := route.sample(PARADE_START_S + 20.0)
	var gate := lot(start.pos, start.yaw)
	lbox(gate, Vector3(0, 7.3, 0), Vector3(ROAD_HALF * 2 + 1.5, 0.8, 0.1), "fabric", Color(0.85, 0.2, 0.45) if Maps.current == "baguio" else Color(0.1, 0.1, 0.12) if Maps.current == "bacolod" else Color(0.95, 0.6, 0.1))
	var words := sign_text(gate, Vector3(0, 7.7, 0.08), Maps.info().festival.to_upper(), 0.008, Color(1, 0.95, 0.4))
	words.rotation.y += PI
