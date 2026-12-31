extends Node3D
## Soapbox Derby. First an entry form and waiver: pick which save's karosa
## races, read the risks and sign. Then the earlier runs of the rival
## barangays play, your crew pushes you off, and you steer down a new hill
## course each time, with obstacles, ramps and a drop.
##
## Unlike before, the race now changes the chosen save: the karosa's
## condition, tires and axle carry home, parts that shake loose wait at the
## home carport, and a wreck sends every part there to rebuild (the glass
## shattered).

const VIEWS := ["Chase", "First person", "Side"]
const COUNTDOWN := 3.6
## Seconds of each rival's earlier run shown before your turn.
const INTRO_SHOT := 5.0

var sim: DerbySim
var shop: Workshop
## The save whose karosa is racing.
var slot := -1
var course_seed := 1
var rig := Node3D.new()
var camera := Camera3D.new()
var sky: DayNight
var rivals: Array[Dictionary] = []
var _body: Node3D
var _driver: Node3D
var _crank: Node3D
var _spin: Node3D
var _state := "contract"
var _clock := 0.0
var _view := 0
var _steer := 0.0
var _steer_input := 0.0
var _rear_angle := 0.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _cam_pos := Vector3.ZERO
var _last_count := 4
var _ui := CanvasLayer.new()
var _readout := Label.new()
var _alert := Label.new()
var _big := Label.new()
var _bar := ProgressBar.new()
var _results := PanelContainer.new()
var _pause := PanelContainer.new()
var _new_best := false
var _crew: Array[Person] = []
## The contract (entry form), while it's up.
var contract: PanelContainer
var _chosen := -1
## Rival runs for the intro: { sim, rig, name, time }.
var _intro: Array[Dictionary] = []
var _intro_index := 0
var _caption := Label.new()
## Pieces flying off: { node, vel, spin, ground }.
var _debris: Array[Dictionary] = []
var _saved := false
var _lost_names: PackedStringArray = []
## Rain on the hill (less grip) and the time of day, drawn from the course.
var wet := false
var weather: Weather
var _bounce := Vector2.ZERO
var _bounce_speed := Vector2.ZERO
var _celebration: Celebration
const COURSE_NAMES := {"karosa": "Barangay Hill Road", "baguio": "Kennon Road Downhill", "bacolod": "Capitol Hill Run", "davao": "Shrine Hills Descent"}


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	get_tree().paused = false
	course_seed = randi_range(1, 99999)
	var dice := RandomNumberGenerator.new()
	dice.seed = course_seed
	# Rain is likelier in misty Baguyo and on the Dabao coast.
	wet = dice.randf() < {"baguio": 0.5, "davao": 0.4}.get(Maps.current, 0.3)
	sim = DerbySim.new({"wet": wet}, course_seed)
	sky = DayNight.new()
	sky.lamps = []
	sky.hour = [8.5, 11.0, 15.5, 17.4][dice.randi() % 4]
	add_child(sky)
	sky.focus = rig
	add_child(rig)
	_build_course()
	add_child(camera)
	camera.current = true
	camera.far = 700.0
	_build_ui()
	weather = Weather.new()
	weather.sky = sky
	weather.focus = camera
	add_child(weather)
	weather.set_plan({"kind": Weather.Kind.RAIN if wet else Weather.Kind.CLEAR, "start": 0.0, "end": 30.0})
	weather.rain = 0.55 if wet else 0.0
	camera.global_position = Vector3(8, sim.height_at(0.0) + 6.0, 14)
	camera.look_at(sim.route.point(40.0) + Vector3(0, sim.height_at(40.0), 0))
	Sfx.music("day")
	_show_contract()


# --- The entry form ---

func _show_contract() -> void:
	_state = "contract"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	contract = PanelContainer.new()
	contract.name = "Contract"
	var style := Hud.panel_style(Color(0.96, 0.93, 0.84), 6)
	style.border_color = Color(0.55, 0.45, 0.3)
	style.set_border_width_all(3)
	for side in ["left", "right", "top", "bottom"]:
		style.set("content_margin_" + side, 22.0)
	contract.add_theme_stylebox_override("panel", style)
	contract.theme = Fonts.theme()
	contract.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	contract.grow_horizontal = Control.GROW_DIRECTION_BOTH
	contract.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ui.add_child(contract)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 640
	box.add_theme_constant_override("separation", 6)
	contract.add_child(box)
	_ink(box, "SOAPBOX DERBY - ENTRY FORM AND WAIVER", 22, true)
	var ramps := sim.features.filter(func(f: Dictionary) -> bool: return f.kind == "ramp").size()
	var drops := sim.features.filter(func(f: Dictionary) -> bool: return f.kind == "drop").size()
	var blocks := sim.features.filter(func(f: Dictionary) -> bool: return f.kind == "obstacle").size()
	_ink(box, "%s, course No. %d%s" % [COURSE_NAMES.get(Maps.current, "Hill Road"), course_seed, "  -  RAIN: the road is slippery" if wet else ""], 15, true)
	_ink(box, "%d m downhill, %d ramp%s, %d drop%s, %d obstacles" % [roundi(sim.route.length), ramps, "" if ramps == 1 else "s",
		drops, "" if drops == 1 else "s", blocks], 15, true)
	_ink(box, "I understand that:\n" +
		"  - The karosa has no engine. My crew pushes, then gravity does the rest.\n" +
		"  - My only brakes are what my karosa has fitted (a fixed gear means just my knees).\n" +
		"  - Hitting obstacles and hay bales adds time and damages the karosa.\n" +
		"  - Flying off a ramp at full speed can shake parts loose, bend the axle or burst a tire.\n" +
		"  - Landing hard on a bent axle, or very hard, can break the karosa into pieces.\n" +
		"  - Damage, loose parts and wrecks go home with the karosa: parts wait at my carport\n" +
		"    and shattered glass must be replaced. Quitting before the finish changes nothing.", 14)
	_ink(box, "Which karosa will you race?", 16)
	var group := ButtonGroup.new()
	var ready_slots := SaveGame.derby_slots()
	for n in ready_slots:
		var data: Dictionary = SaveGame.read(n).get("shop", {})
		var karosa: String = str(data.get("karosa_name", ""))
		var brake_level := clampi(int(data.get("brake", 0)), 0, Workshop.BRAKES.size() - 1)
		var pick := Button.new()
		pick.name = "Pick%d" % n
		pick.toggle_mode = true
		pick.button_group = group
		pick.text = "%s%s:  %s,  brakes: %s%s" % [SaveGame.slot_name(n), "  \"%s\"" % karosa if karosa != "" else "", SaveGame.summary(n),
			Workshop.BRAKES[brake_level].name, ",  BENT AXLE" if bool(data.get("bent_axle", false)) else ""]
		pick.add_theme_font_size_override("font_size", 14)
		pick.pressed.connect(func() -> void: _chosen = n)
		box.add_child(pick)
		if _chosen < 0:
			_chosen = n
			pick.button_pressed = true
	_ink(box, "Signature of the driver:", 15)
	var signature := LineEdit.new()
	signature.name = "Signature"
	signature.placeholder_text = "Type your name to sign"
	signature.max_length = 24
	box.add_child(signature)
	var sign_button := MainMenu.fiesta_button("Sign and race")
	sign_button.name = "Sign"
	sign_button.disabled = true
	signature.text_changed.connect(func(text: String) -> void: sign_button.disabled = text.strip_edges() == "" or _chosen < 0)
	sign_button.pressed.connect(func() -> void: sign_contract(_chosen))
	box.add_child(sign_button)
	var back := MainMenu.fiesta_button("Back to menu")
	back.name = "Back"
	back.pressed.connect(_to_menu)
	box.add_child(back)
	if ready_slots.is_empty():
		_ink(box, "No save has a karosa ready for the derby (wheels on, %d parts)." % Workshop.MIN_PARTS, 15, true)
	signature.grab_focus.call_deferred()


func _ink(box: Control, text: String, size := 15, center := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.12, 0.1, 0.18))
	if center:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return label


## Signs the form with save `n`'s karosa and starts the show.
func sign_contract(n: int) -> void:
	if n < 0 or not SaveGame.exists(n):
		return
	slot = n
	var data := SaveGame.read(n)
	var chassis: ChassisDef = load("res://data/chassis/starter.tres")
	shop = Workshop.from_dict(data.get("shop", {}), chassis)
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	# The hill is dressed for the save's map: rebuild it if that differs.
	var rebuild := shop.map_id != Maps.current
	Maps.use(shop.map_id)
	sim = DerbySim.new({"mass": stats.total_mass, "height": stats.height, "covered": shop.covered, "wheel_level": shop.wheel_level,
		"tires": shop.tires, "condition": shop.condition, "brake": shop.brake, "bent_axle": shop.bent_axle, "wet": wet}, course_seed)
	rivals = DerbySim.rival_times(course_seed, PackedStringArray(), wet)
	# The hill's shape and dressing belong to the save's map: rebuild it.
	if rebuild:
		var old := get_node_or_null("Course")
		if old:
			old.name = "OldCourse"
			old.queue_free()
		_build_course()
	if contract:
		contract.queue_free()
		contract = null
	Sfx.play("cash", -8.0, 1.3)
	_build_cart()
	_build_crew()
	_place_cart(0.0)
	_start_intro()


# --- Building the hill ---

func _basis_at(at_s: float) -> Basis:
	var sample := sim.route.sample(at_s)
	return Basis(Vector3.UP, sample.yaw) * Basis(Vector3.RIGHT, -atan(sim.slope_at(at_s)))


func _ground_point(at_s: float, side_x: float, drop := 0.0) -> Vector3:
	var sample := sim.route.sample(at_s)
	var p: Vector3 = sample.pos + sample.right * side_x
	p.y = sim.height_at(at_s) - drop
	return p


func _build_course() -> void:
	var b := StaticBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = course_seed
	var root := Node3D.new()
	root.name = "Course"
	add_child(root)
	var step := 1.5
	var at := -20.0
	while at < sim.route.length + 30.0:
		var sample := sim.route.sample(at)
		var p: Vector3 = sample.pos
		p.y = sim.height_at(at)
		var xf := Transform3D(_basis_at(at), p)
		b.box(Transform3D(xf.basis, xf * Vector3(0, -0.6, 0)), Vector3(110.0, 1.0, step + 0.4), Mats.world("grass"), Color(0.85, 0.95, 0.8))
		b.box(Transform3D(xf.basis, xf * Vector3(0, -0.08, 0)), Vector3(DerbySim.LANE_HALF * 2.0 + 1.6, 0.16, step + 0.2), Mats.world("asphalt"))
		if int(at / 3.0) % 3 == 0:
			b.box(Transform3D(xf.basis, xf * Vector3(0, 0.005, 0)), Vector3(0.14, 0.02, 1.6), Mats.world("plain"), Color(0.95, 0.95, 0.9))
		at += step
	# Hay bales line both sides.
	at = 4.0
	while at < sim.finish_s:
		var sample := sim.route.sample(at)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = sample.pos + sample.right * side * (DerbySim.LANE_HALF + 0.75)
			p.y = sim.height_at(at)
			b.box(Transform3D(_basis_at(at), p + Vector3(0, 0.3, 0)), Vector3(0.8, 0.6, 1.3), Mats.world("fabric"), Color(0.95, 0.82, 0.45))
		at += 1.4
	_build_town(b, rng, root)
	_build_features(b, root)
	b.commit(root)
	# Start and finish arches with banners.
	for entry: Array in [[1.0, "SOAPBOX DERBY - COURSE %d" % course_seed, Color(0.15, 0.4, 0.8)], [sim.finish_s, "FINISH", Color(0.85, 0.15, 0.2)]]:
		var xf := Transform3D(Basis(Vector3.UP, sim.route.sample(entry[0]).yaw), sim.route.point(entry[0]) + Vector3(0, sim.height_at(entry[0]), 0))
		for side: float in [-1.0, 1.0]:
			MeshKit.box(root, Vector3(0.4, 5.0, 0.4), Mats.obj("wood", Color(0.95, 0.92, 0.85)), xf * Vector3(side * (DerbySim.LANE_HALF + 1.6), 2.5, 0))
		var banner := MeshKit.box(root, Vector3(DerbySim.LANE_HALF * 2.0 + 3.6, 1.1, 0.12), Mats.obj("fabric", entry[2]), xf * Vector3(0, 4.6, 0))
		banner.basis = xf.basis
		for face: float in [-1.0, 1.0]:
			var label := MeshKit.text(banner, entry[1], Vector3(0, 0, face * 0.08), 0.0065, Color(1, 0.92, 0.3), Vector3(0, 0.0 if face > 0 else PI, 0))
			label.outline_size = 10
	# Crowds at the start, at every ramp and drop, and at the finish.
	var spots: Array[float] = [6.0, sim.finish_s - 6.0, sim.finish_s + 4.0]
	for f in sim.features:
		if f.kind == "ramp" or f.kind == "drop":
			spots.append(f.s + 4.0)
	var crowd_rng := RandomNumberGenerator.new()
	crowd_rng.seed = 12
	for spot_s: float in spots:
		var sample := sim.route.sample(spot_s)
		for k in 6:
			for side: float in [-1.0, 1.0]:
				var person := Person.create(crowd_rng, Person.Mood.CHEER if k % 2 == 0 else Person.Mood.WAVE, crowd_rng.randf() < 0.3)
				var p: Vector3 = sample.pos + sample.right * side * (DerbySim.LANE_HALF + 2.2 + crowd_rng.randf() * 1.5) + sample.forward * (k - 3) * 1.2
				p.y = sim.height_at(spot_s + (k - 3) * 1.2)
				person.place(p, atan2(side * sample.right.x, side * sample.right.z))
				person.excitement = 0.9
				root.add_child(person)


## Houses, sari-sari stores and kubo down both sides of the hill, with
## trees, banderitas and tents, so the run passes through a barangay.
func _build_town(b: StaticBatch, rng: RandomNumberGenerator, root: Node3D) -> void:
	var kit := Town.new()
	# The kit's own batch is never used: free its collision body.
	kit.b.body.free()
	kit.b = b
	kit.root = root
	kit.rng.seed = course_seed + 5
	var owners := ["Aling Nena", "Mang Tonyo", "Ate Joy", "Kuya Ben", "Lola Iska", "Mang Pido"]
	var at := 20.0
	var k := 0
	while at < sim.finish_s + 20.0:
		var sample := sim.route.sample(at)
		var bend := sim.route.max_curvature(at - 15.0, 30.0)
		for side: float in [-1.0, 1.0]:
			var off := rng.randf_range(12.0, 17.0) + (8.0 if bend > 0.02 else 0.0)
			var p: Vector3 = sample.pos + sample.right * side * off
			p.y = sim.height_at(at) - 0.3
			var facing: Vector3 = sample.right * side
			var xf := Transform3D(Basis(Vector3.UP, atan2(facing.x, facing.z)), p)
			# A concrete footing so the house sits level on the slope.
			b.box(Transform3D(xf.basis, xf * Vector3(0, -1.2, 3.5)), Vector3(8.0, 2.6, 8.0), Mats.world("concrete"), Color(0.62, 0.6, 0.56))
			match (k + int(side > 0.0)) % 5:
				0, 2:
					kit.house(xf, rng.randf_range(6.0, 9.0), 6.5, 1 + rng.randi() % 2)
				1:
					kit.sari_sari(xf, owners[rng.randi() % owners.size()])
				3:
					kit.bahay_kubo(xf)
				4:
					# A tent with plastic chairs for the watchers.
					for x: float in [-2.0, 2.0]:
						for z: float in [0.0, 4.0]:
							b.box(Transform3D(xf.basis, xf * Vector3(x, 1.25, z)), Vector3(0.08, 2.5, 0.08), Mats.world("metal"), Color(0.8, 0.8, 0.8))
					b.box(Transform3D(xf.basis, xf * Vector3(0, 2.55, 2.0)), Vector3(4.6, 0.1, 4.6), Mats.world("fabric"), Color.from_hsv(rng.randf(), 0.7, 0.95))
					for c in 4:
						b.box(Transform3D(xf.basis, xf * Vector3(-1.5 + c, 0.25, 1.5)), Vector3(0.45, 0.5, 0.45), Mats.world("plain"), Color(0.95, 0.95, 0.95))
		# Trees between the houses.
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var p: Vector3 = sample.pos + sample.right * side * rng.randf_range(24.0, 45.0) + sample.forward * 6.0
				p.y = sim.height_at(at + 6.0) - 0.2
				# Pines in Baguio, mango and coconut trees elsewhere.
				if rng.randf() < 0.5:
					kit._palm(p)
				else:
					kit._mango(p)
		# Banderitas strung across the road now and then.
		if k % 3 == 0:
			var left := _ground_point(at, -DerbySim.LANE_HALF - 1.5)
			var right := _ground_point(at, DerbySim.LANE_HALF + 1.5)
			for end: Vector3 in [left, right]:
				b.cylinder(Transform3D(Basis(), end + Vector3(0, 2.5, 0)), 0.06, 0.06, 5.0, Mats.world("bamboo"), Color.WHITE, 6)
			for f in 12:
				var q := left.lerp(right, (f + 0.5) / 12.0) + Vector3(0, 4.6 - 0.4 * sin(PI * (f + 0.5) / 12.0), 0)
				b.box(Transform3D(Basis(Vector3.UP, sample.yaw), q), Vector3(0.3, 0.32, 0.02), Mats.world("fabric"), Color.from_hsv(f / 12.0, 0.8, 1.0))
			# Festival touches: flower baskets, MassKara masks or fruit.
			if Maps.is_festival():
				var top := right + Vector3(0, 5.1, 0)
				match Maps.current:
					"baguio":
						for petal in 6:
							b.sphere(top + Vector3(cos(petal) * 0.3, 0, sin(petal) * 0.3), Vector3(0.2, 0.2, 0.2), Mats.world("fabric"), Color(1.0, 0.35, 0.5) if petal % 2 else Color(1.0, 0.85, 0.2), 3, 6)
					"bacolod":
						b.sphere(top, Vector3(0.55, 0.65, 0.2), Mats.world("plain"), Color.from_hsv(rng.randf(), 0.7, 1.0), 4, 8)
					"davao":
						b.sphere(top, Vector3(0.35, 0.4, 0.35), Mats.world("plain"), Color(0.55, 0.6, 0.2), 3, 7)
		at += rng.randf_range(11.0, 15.0)
		k += 1


## Ramps, drops and obstacles, built where the rules put them.
func _build_features(b: StaticBatch, root: Node3D) -> void:
	for f in sim.features:
		match f.kind:
			"ramp":
				# A plywood kicker with a painted stripe, on timber legs.
				var start: float = f.s - DerbySim.RAMP_LENGTH
				var p0 := _ground_point(start, 0.0)
				var p1 := _ground_point(f.s, 0.0)
				p1.y += f.height
				var mid := (p0 + p1) / 2.0
				var yaw: float = sim.route.sample(f.s).yaw
				var pitch := atan2(p1.y - p0.y, Vector2(p1.x - p0.x, p1.z - p0.z).length())
				var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
				b.box(Transform3D(turn, mid), Vector3(DerbySim.LANE_HALF * 2.0, 0.12, p0.distance_to(p1)), Mats.world("wood"), Color(0.85, 0.65, 0.4))
				b.box(Transform3D(turn, mid + Vector3(0, 0.07, 0)), Vector3(DerbySim.LANE_HALF * 2.0, 0.02, 0.4), Mats.world("plain"), Color(0.95, 0.2, 0.15))
				for x: float in [-DerbySim.LANE_HALF + 0.3, 0.0, DerbySim.LANE_HALF - 0.3]:
					var leg := _ground_point(f.s - 0.2, x)
					b.box(Transform3D(Basis(Vector3.UP, yaw), leg + Vector3(0, f.height / 2.0, 0)), Vector3(0.15, f.height, 0.15), Mats.world("wood"), Color(0.55, 0.38, 0.22))
				_sign(root, f.s - 14.0, "RAMP!", Color(0.95, 0.75, 0.1))
			"drop":
				# Warning chevrons on the edge.
				for x in 6:
					var p := _ground_point(f.s - 0.3, -DerbySim.LANE_HALF + 0.6 + x * 1.2)
					b.box(Transform3D(Basis(Vector3.UP, sim.route.sample(f.s).yaw), p + Vector3(0, 0.01, 0)), Vector3(0.6, 0.03, 0.4), Mats.world("plain"),
						Color(0.95, 0.85, 0.1) if x % 2 else Color(0.1, 0.1, 0.1))
				_sign(root, f.s - 14.0, "DROP AHEAD", Color(0.95, 0.4, 0.1))
			"pothole":
				var hole := _ground_point(f.s, f.x)
				b.cylinder(Transform3D(_basis_at(f.s), hole + Vector3(0, 0.01, 0)), f.half, f.half * 0.8, 0.02, Mats.world("dirt"), Color(0.12, 0.1, 0.09), 10)
				b.cylinder(Transform3D(_basis_at(f.s), hole + Vector3(0, 0.005, 0)), f.half * 1.2, f.half * 1.2, 0.015, Mats.world("concrete"), Color(0.35, 0.34, 0.33), 10)
			"cracks":
				var length: float = f.length
				var k := 0.0
				while k < length:
					var crack := _ground_point(f.s + k, 0.0)
					b.box(Transform3D(_basis_at(f.s + k), crack + Vector3(0, 0.01, 0)), Vector3(DerbySim.LANE_HALF * 2.0 - 0.4, 0.02, 0.9), Mats.world("dirt"), Color(0.42, 0.4, 0.38))
					for c in 4:
						b.box(Transform3D(_basis_at(f.s + k) * Basis(Vector3.UP, randf() * PI), _ground_point(f.s + k, randf_range(-3.0, 3.0)) + Vector3(0, 0.05, 0)),
							Vector3(0.3, 0.08, 0.22), Mats.world("concrete"), Color(0.55, 0.54, 0.5))
					k += 1.0
				_sign(root, f.s - 12.0, "BROKEN ROAD", Color(0.95, 0.6, 0.15))
			"obstacle":
				var p := _ground_point(f.s, f.x)
				var turn := Basis(Vector3.UP, sim.route.sample(f.s).yaw)
				var w: float = f.half * 2.0 - 0.3
				match f.name:
					"hay bales":
						for k in 3:
							b.box(Transform3D(turn, p + turn * Vector3(-w / 2.0 + (k + 0.5) * w / 3.0, 0.35, 0)), Vector3(w / 3.0 - 0.05, 0.7, 0.9), Mats.world("fabric"), Color(0.95, 0.82, 0.45))
						b.box(Transform3D(turn, p + Vector3(0, 0.95, 0)), Vector3(w * 0.6, 0.5, 0.9), Mats.world("fabric"), Color(0.92, 0.78, 0.4))
					"tire stack":
						for k in 3:
							for level in 3:
								b.cylinder(Transform3D(turn, p + turn * Vector3(-w / 3.0 + k * w / 3.0, 0.12 + level * 0.24, 0)), 0.42, 0.42, 0.22, Mats.world("plain"), Color(0.08, 0.08, 0.08), 12)
					"oil drums":
						for k in 3:
							b.cylinder(Transform3D(turn, p + turn * Vector3(-w / 3.0 + k * w / 3.0, 0.45, 0)), 0.3, 0.3, 0.9, Mats.world("metal"), [Color(0.2, 0.4, 0.8), Color(0.85, 0.2, 0.15), Color(0.95, 0.7, 0.1)][k], 10)
					"traffic cones":
						for k in 5:
							b.cylinder(Transform3D(turn, p + turn * Vector3(-w / 2.0 + (k + 0.5) * w / 5.0, 0.35, 0)), 0.18, 0.03, 0.7, Mats.world("plain"), Color(1.0, 0.45, 0.05), 8)
					_:
						# A bamboo gate post with a painted sign.
						b.cylinder(Transform3D(turn, p + turn * Vector3(0, 1.0, 0)), 0.08, 0.08, 2.0, Mats.world("bamboo"), Color.WHITE, 6)
						b.box(Transform3D(turn, p + Vector3(0, 1.4, 0)), Vector3(w, 0.5, 0.08), Mats.world("wood"), Color(0.9, 0.2, 0.2))
						b.box(Transform3D(turn, p + Vector3(0, 0.5, 0)), Vector3(w, 0.9, 0.15), Mats.world("bamboo"), Color(0.85, 0.75, 0.45))


func _sign(root: Node3D, at_s: float, words: String, color: Color) -> void:
	var p := _ground_point(at_s, DerbySim.LANE_HALF + 1.2)
	MeshKit.box(root, Vector3(0.1, 1.8, 0.1), Mats.obj("metal", Color(0.4, 0.4, 0.42)), p + Vector3(0, 0.9, 0))
	var board := MeshKit.box(root, Vector3(1.6, 0.6, 0.06), Mats.obj("plain", color), p + Vector3(0, 1.9, 0))
	board.rotation.y = sim.route.sample(at_s).yaw
	for face: float in [-1.0, 1.0]:
		MeshKit.text(board, words, Vector3(0, 0, face * 0.04), 0.005, Color(0.1, 0.1, 0.12), Vector3(0, 0.0 if face > 0 else PI, 0))


func _build_cart() -> void:
	var model := MeshKit.cart(shop.grid, true, shop.wheel_level, shop.covered, shop.cart_look())
	rig.add_child(model)
	_body = model.get_node("Deck")
	_driver = _body.get_node("Body/Driver")
	_driver.visible = true
	_crank = _body.get_node("Body/Crank")
	_spin = _body.get_node("Body/SteeringWheel/Spin")
	for i in 4:
		var mount := model.find_child("Tire%d" % i, true, false) as Node3D
		if mount:
			MeshKit.squash_tire(mount, shop.tires[i])
	var number := MeshKit.box(_body.get_node("Body"), Vector3(0.6, 0.45, 0.04), Mats.obj("plain", Color(0.98, 0.98, 0.95)), Vector3(0, 0.55, -2.0 * MeshKit.chassis_scale(shop.size_code()).y - 0.05))
	MeshKit.text(number, "7", Vector3(0, 0, -0.03), 0.008, Color(0.1, 0.1, 0.15), Vector3(0, PI, 0))


## Your crew: they push you off the start line, then stay and cheer.
func _build_crew() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in 3:
		var person := Person.create(rng, Person.Mood.WALK)
		person.marching = true
		add_child(person)
		_crew.append(person)


func _update_crew() -> void:
	var pose := sim.pose()
	var forward := -rig.global_basis.z
	var flat := Vector3(forward.x, 0, forward.z).normalized()
	var right := flat.cross(Vector3.UP)
	var length := 2.6 * MeshKit.chassis_scale(shop.size_code()).y
	for k in _crew.size():
		var person := _crew[k]
		if sim.s < DerbySim.PUSH_DISTANCE and _state in ["countdown", "race"]:
			var p: Vector3 = pose.pos - flat * (length + 0.3 + (0.9 if k == 2 else 0.0)) + right * (k - 1) * 0.7
			p.y = sim.height_at(sim.s - length)
			person.place(p, atan2(-flat.x, -flat.z) + PI)
			person.mood = Person.Mood.WALK
		elif person.mood != Person.Mood.CHEER:
			person.mood = Person.Mood.CHEER
			person.marching = false
			person.excitement = 1.0


# --- The rivals' earlier runs ---

func _start_intro() -> void:
	_state = "intro"
	_clock = 0.0
	_intro_index = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var rng := RandomNumberGenerator.new()
	rng.seed = course_seed + 3
	for k in rivals.size():
		var info: Dictionary = rivals[k]
		var run := DerbySim.new({"mass": info.mass, "height": 1.1, "wheel_level": info.wheel_level, "brake": 3}, course_seed)
		# Skip ahead to just before a ramp or drop: that's the good bit.
		var jumps := run.features.filter(func(f: Dictionary) -> bool: return f.kind == "ramp" or f.kind == "drop")
		var target: float = jumps[k % jumps.size()].s - 45.0 if not jumps.is_empty() else 30.0
		var guard := 0
		while run.s < target and not run.finished and guard < 20000:
			var c := DerbySim.autopilot(run)
			run.step(1.0 / 30.0, c[0], c[1], c[2])
			guard += 1
		var grid := SlotGrid.new(load("res://data/chassis/starter.tres"))
		var slots := grid.chassis.slots.filter(func(s: SlotDef) -> bool: return s.socket != SlotDef.Socket.PANEL)
		for n in 4:
			var slot_def: SlotDef = slots.pop_at(rng.randi() % slots.size())
			grid.place(slot_def.id, Catalog.STREET[rng.randi() % Catalog.STREET.size()], SlotGrid.State.PAINTED_LIT, Color.from_hsv(rng.randf(), 0.7, 0.95))
		var model := MeshKit.cart(grid, true, info.wheel_level, false, {})
		var driver := model.find_child("Driver", true, false) as Node3D
		if driver:
			driver.visible = true
		var holder := Node3D.new()
		holder.add_child(model)
		holder.visible = false
		add_child(holder)
		_intro.append({"sim": run, "rig": holder, "name": info.name, "time": info.time, "wheels": info.wheel_level})
	Sfx.cue("cutscene", -2.0)
	_show_intro_shot()


func _show_intro_shot() -> void:
	for i in _intro.size():
		(_intro[i].rig as Node3D).visible = i == _intro_index
	if _intro_index >= _intro.size():
		_end_intro()
		return
	var shot: Dictionary = _intro[_intro_index]
	_caption.text = "Earlier today: %s\nFinished in %s\n(click or Space to skip)" % [shot.name, _time_text(shot.time)]
	_clock = 0.0


func _play_intro(delta: float) -> void:
	if _intro_index >= _intro.size():
		return
	var shot: Dictionary = _intro[_intro_index]
	var run: DerbySim = shot.sim
	var c := DerbySim.autopilot(run)
	run.step(delta, c[0], c[1], c[2])
	if "landed" in run.news:
		Sfx.play("thud", -6.0, 0.9)
	var pose := run.pose()
	var holder: Node3D = shot.rig
	holder.position = pose.pos
	holder.basis = Basis(Vector3.UP, pose.yaw) * Basis(Vector3.RIGHT, -pose.pitch)
	# The wheels roll and the rider steers, the same as your karosa.
	var radius := MeshKit.wheel_radius(int(shot.wheels))
	for wheel in holder.find_children("*", "Node3D", true, false):
		if wheel.is_in_group("wheel"):
			wheel.rotation.x -= run.speed * delta / radius
		elif wheel.is_in_group("steer"):
			wheel.rotation.y = -c[2] * 0.3
	var deck := holder.get_child(0).get_node_or_null("Deck") as Node3D
	if deck:
		var body := deck.get_node("Body")
		var crank: Node3D = body.get_node("Crank")
		MeshKit.pose_driver(deck, body.get_node("Driver"), crank, body.get_node("SteeringWheel/Spin"), -c[2] * 0.3)
	var side := holder.global_basis.x * 9.0 + Vector3(0, 2.5, 0) - holder.global_basis.z * 3.0
	camera.global_position = camera.global_position.lerp(pose.pos + side, 1.0 if _clock < delta * 1.5 else clampf(4.0 * delta, 0.0, 1.0))
	camera.look_at(pose.pos + Vector3(0, 0.8, 0))
	if _clock > INTRO_SHOT or run.finished:
		_intro_index += 1
		_show_intro_shot()


func skip_intro() -> void:
	if _state == "intro":
		_intro_index = _intro.size()
		_show_intro_shot()


func _end_intro() -> void:
	for shot in _intro:
		(shot.rig as Node3D).queue_free()
	_intro.clear()
	_caption.text = ""
	Sfx.stop_cue(1.2)
	_state = "countdown"
	_clock = 0.0
	_last_count = 4
	_camera(0.0, true)


# --- UI ---

func _build_ui() -> void:
	add_child(_ui)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Hud.panel_style())
	panel.theme = Fonts.theme()
	panel.position = Vector2(14, 12)
	_ui.add_child(panel)
	panel.add_child(Hud.outlined(_readout, 17))
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_bar.custom_minimum_size = Vector2(420, 12)
	_bar.offset_left = -210
	_bar.offset_top = 14
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("fill", Hud.panel_style(Color(1, 0.8, 0.2), 5))
	_bar.add_theme_stylebox_override("background", Hud.panel_style(Color(0, 0, 0, 0.5), 5))
	_ui.add_child(_bar)
	_big.add_theme_font_override("font", Fonts.display())
	_big.add_theme_color_override("font_color", Color(1, 0.86, 0.3))
	_big.add_theme_color_override("font_outline_color", Color(0.5, 0.05, 0.1))
	for label: Label in [_alert, _big, _caption]:
		Hud.outlined(label, 26 if label == _alert else 30 if label == _caption else 72)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if label == _alert else Control.PRESET_CENTER_BOTTOM if label == _caption else Control.PRESET_CENTER)
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.grow_vertical = Control.GROW_DIRECTION_BOTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.offset_top = 40.0 if label == _alert else -150.0 if label == _caption else 0.0
		_ui.add_child(label)
	var help := Hud.outlined(Label.new(), 15)
	help.text = "%s push off   %s brake   %s/%s steer   %s camera   Esc pause" % [Keys.key_name("forward"), Keys.key_name("back"),
		Keys.key_name("left"), Keys.key_name("right"), Keys.key_name("camera")]
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.offset_top = -34
	_ui.add_child(help)
	for panel_node: PanelContainer in [_results, _pause]:
		panel_node.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.93), 16))
		panel_node.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel_node.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel_node.grow_vertical = Control.GROW_DIRECTION_BOTH
		panel_node.process_mode = Node.PROCESS_MODE_ALWAYS
		panel_node.visible = false
		_ui.add_child(panel_node)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.theme = Fonts.theme()
	_pause.add_child(box)
	box.add_child(Hud.title_label("Paused", 40))
	for entry: Array in [["Resume", _toggle_pause], ["Restart race", _restart], ["Main menu", _to_menu]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.name = entry[0].get_slice(" ", 0)
		button.pressed.connect(entry[1])
		box.add_child(button)
	var catcher := PauseCatcher.new()
	catcher.process_mode = Node.PROCESS_MODE_ALWAYS
	catcher.on_escape = _toggle_pause
	add_child(catcher)


## Catches Esc even while the tree is paused.
class PauseCatcher extends Node:
	var on_escape: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			on_escape.call()


func _toggle_pause() -> void:
	if _state in ["results", "contract", "wreck"]:
		return
	var on := not get_tree().paused
	get_tree().paused = on
	_pause.visible = on
	Sfx.hold_music("pause", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	get_tree().paused = false
	Sfx.stop_music()
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().paused = false
	Sfx.stop_music()
	get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _state == "intro":
		var click: bool = event is InputEventMouseButton and event.pressed
		var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER]
		if click or key:
			skip_intro()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look := 0.0025 * Settings.mouse_scale
		_look_yaw = clampf(_look_yaw - event.relative.x * look, -2.0, 2.0)
		_look_pitch = clampf(_look_pitch - event.relative.y * look, -0.6, 0.9)
	elif Keys.is_event(event, "camera"):
		_view = (_view + 1) % VIEWS.size()
		_look_yaw = 0.0
		_look_pitch = 0.0


# --- Race ---

func _physics_process(delta: float) -> void:
	_clock += delta
	match _state:
		"contract":
			return
		"intro":
			_play_intro(delta)
			return
		"countdown":
			var n := 3 - int(_clock)
			_big.text = str(n) if n > 0 else "GO!"
			if n != _last_count and n >= 0:
				_last_count = n
				Sfx.play("drum", -2.0 if n > 0 else 2.0)
			if _clock >= COUNTDOWN:
				_big.text = ""
				_state = "race"
				Sfx.play("cheer", -6.0)
		"race":
			_steer_input = Keys.axis("left", "right")
			race(delta, 1.0 if Keys.held("forward") else 0.0, 1.0 if Keys.held("back") else 0.0, _steer_input)
		"done":
			if _clock > 7.0:
				_show_results()
		"wreck":
			if _clock > 3.0:
				_show_breakdown()
	if _state == "wreck" or _state == "breakdown":
		_fly_debris(delta)
		return
	_place_cart(delta)
	_update_crew()
	if _celebration == null:
		_camera(delta)
	if weather:
		weather.step(delta, 12.0, 0.0)
	_update_ui()


## One frame of racing (tests drive this directly).
func race(delta: float, push: float, brake: float, steer: float) -> void:
	if _state == "intro":
		skip_intro()
	if _state == "countdown":
		_state = "race"
		_big.text = ""
	if _state != "race":
		return
	_steer_input = steer
	sim.step(delta, push, brake, steer)
	for what in sim.news:
		match what:
			"bale":
				Sfx.play("thud", 0.0, 0.9)
				Sfx.play("rattle", -4.0)
			"hit":
				Sfx.play("crash", -2.0)
				_bounce_speed += Vector2(-1.5, randf_range(-3.0, 3.0))
			"rattle":
				Sfx.play("rattle", -8.0, randf_range(0.9, 1.2))
				_bounce_speed.y += randf_range(-1.2, 1.2)
			"landed":
				Sfx.play("thud", -4.0, 0.8)
				_bounce_speed.x -= 2.5 + sim.hardest_landing * 0.3
			"hard":
				Sfx.play("crash", -6.0, 0.8)
				Sfx.play("rattle", -2.0)
			"loose":
				_shake_off_prop()
			"pop":
				Sfx.play("pop", 0.0)
	Sfx.loop("wind", sim.speed > 6.0, -30.0)
	Sfx.set_loop_volume("wind", lerpf(-30.0, -12.0, clampf(sim.speed / 18.0, 0.0, 1.0)))
	if sim.wrecked:
		_wreck()
	elif sim.finished:
		_finish()


## A decoration tumbles off the karosa and rolls to the roadside
## (scripted, no physics; it's gone from the save too).
func _shake_off_prop() -> void:
	var body := _body.get_node("Body")
	var deco: Array[String] = []
	for slot_def in shop.grid.chassis.slots:
		if slot_def.socket != SlotDef.Socket.PANEL:
			deco.append(String(slot_def.id))
	var props := body.get_children().filter(func(n: Node) -> bool: return n is Node3D and String(n.name) in deco)
	if props.is_empty():
		return
	var prop: Node3D = props[randi() % props.size()]
	_lost_names.append(String(prop.name))
	_throw(prop, -rig.global_basis.z * sim.speed * 0.5 + rig.global_basis.x * randf_range(-3.0, 3.0) + Vector3(0, 3.0, 0))
	Sfx.play("thud", 0.0, 1.3)


func _throw(node: Node3D, velocity: Vector3) -> void:
	var xf := node.global_transform
	node.get_parent().remove_child(node)
	add_child(node)
	node.global_transform = xf
	_debris.append({"node": node, "vel": velocity, "spin": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))})


func _fly_debris(delta: float) -> void:
	for piece in _debris:
		var node: Node3D = piece.node
		if not is_instance_valid(node):
			continue
		var vel: Vector3 = piece.vel
		vel.y -= DerbySim.G * delta
		node.global_position += vel * delta
		node.rotation += (piece.spin as Vector3) * delta
		var ground := sim.height_at(sim.route.nearest_s(node.global_position))
		if node.global_position.y < ground:
			node.global_position.y = ground
			vel *= Vector3(0.6, -0.25, 0.6)
			piece.spin = (piece.spin as Vector3) * 0.5
		piece.vel = vel


## The karosa breaks apart: every part flies forward, then the breakdown sheet.
func _wreck() -> void:
	_state = "wreck"
	_clock = 0.0
	Sfx.loop("wind", false)
	Sfx.play("crash", 4.0, 0.7)
	Sfx.play("wipeout")
	Sfx.play("rattle", 0.0)
	var forward := -rig.global_basis.z
	var body := _body.get_node("Body")
	for node in body.get_children():
		if node is Node3D and node != _driver:
			_throw(node, forward * sim.speed * randf_range(0.5, 1.1) + rig.global_basis.x * randf_range(-4.0, 4.0) + Vector3(0, randf_range(2.0, 6.0), 0))
	for node in rig.find_children("Tire*", "Node3D", true, false):
		_throw(node, forward * sim.speed * 0.8 + rig.global_basis.x * randf_range(-3.0, 3.0) + Vector3(0, 3.0, 0))
	_apply_to_save()


func _show_breakdown() -> void:
	_state = "breakdown"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.theme = Fonts.theme()
	_results.add_child(box)
	box.add_child(Hud.title_label("Breakdown!", 44))
	var body := Hud.outlined(Label.new(), 17)
	body.text = "\n".join(PackedStringArray([
		"Your karosa broke into pieces %d m down the hill (landing at %.1f m/s)." % [roundi(sim.s), sim.hardest_landing],
		"",
		"Every part was carried home to the carport of your %s." % SaveGame.slot_name(slot).to_lower(),
		"The glass shattered, the wheels came off and the axle is bent.",
		"Rebuild it from scratch: pick the parts up, drill them back on,",
		"put the wheels back, and straighten the axle at the saw bench.",
		"",
		"Tip: brake before ramps. Full speed into the air is how karosas break."]))
	box.add_child(body)
	for entry: Array in [["Race again", _restart], ["Main menu", _to_menu]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.name = entry[0].get_slice(" ", 0)
		button.pressed.connect(entry[1])
		button.focus_mode = Control.FOCUS_NONE
		box.add_child(button)
	_results.visible = true


func _finish() -> void:
	_state = "done"
	_clock = 0.0
	Sfx.loop("wind", false)
	_big.text = "FINISH!"
	Sfx.play("fanfare")
	Sfx.play("cheer")
	var time := sim.total_time()
	_new_best = Settings.derby_best <= 0.0 or time < Settings.derby_best
	if _new_best:
		Settings.derby_best = snappedf(time, 0.01)
		Settings.save()
	_apply_to_save()
	# The winner's moment (a smaller one if you didn't win).
	_celebration = Celebration.start(self, rig.global_position, rig.rotation.y, camera, place() == 1, _crew)
	if place() == 1:
		_big.text = "KAMPEON!"


## What the race did to the karosa goes home with it.
func _apply_to_save() -> void:
	if _saved or slot < 0:
		return
	_saved = true
	var data := SaveGame.read(slot)
	if not data.has("shop"):
		return
	shop.condition = minf(shop.condition, sim.integrity)
	var tires := sim.tires()
	for i in 4:
		if tires[i] < shop.tires[i]:
			shop.tires[i] = tires[i]
			if tires[i] < DerbySim.FLAT_AT:
				shop.punctured[i] = true
	shop.bent_axle = shop.bent_axle or sim.bent_axle
	if sim.wrecked:
		shop.wreck_karosa()
	elif sim.parts_lost > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = course_seed
		shop.shake_loose(sim.parts_lost, rng)
	data.shop = shop.to_dict()
	SaveGame.write(data, slot)


func place() -> int:
	var time := sim.total_time()
	return 1 + rivals.filter(func(r: Dictionary) -> bool: return r.time < time).size()


func _show_results() -> void:
	if _state == "results":
		return
	_state = "results"
	_big.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.theme = Fonts.theme()
	_results.add_child(box)
	var spot := place()
	box.add_child(Hud.title_label(["1st place! Kampeon ng derby!", "2nd place!", "3rd place!", "4th place"][spot - 1], 44))
	var lines := PackedStringArray()
	lines.append("Your time: %s   (%.1f s racing + %.0f s penalties)" % [_time_text(sim.total_time()), sim.elapsed, sim.penalty])
	lines.append("Top speed %d km/h   Jumps %d   Hay bales %d   Obstacles hit %d" % [roundi(sim.top_speed * 3.6), sim.jumps, sim.bales_hit, sim.obstacles_hit])
	lines.append("NEW BEST TIME!" if _new_best else "Best time: %s" % _time_text(Settings.derby_best))
	var damage := PackedStringArray()
	if sim.parts_lost > 0:
		damage.append("%d part%s shook loose (waiting at your carport)" % [sim.parts_lost, "" if sim.parts_lost == 1 else "s"])
	if sim.bent_axle:
		damage.append("bent axle")
	if sim.flats() > 0:
		damage.append("%d flat tire%s" % [sim.flats(), "" if sim.flats() == 1 else "s"])
	lines.append("Karosa condition %d%%%s" % [roundi(sim.integrity), (": " + ", ".join(damage)) if not damage.is_empty() else ""])
	lines.append("")
	var team := "%s (you)" % (shop.team_name.to_upper() if shop.team_name != "" else "BRGY. KAROSA")
	var board: Array = rivals.duplicate()
	board.append({"name": team, "time": sim.total_time()})
	board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	for i in board.size():
		lines.append("%d.  %s   %s" % [i + 1, board[i].name, _time_text(board[i].time)])
	lines.append("")
	lines.append("Heavier karosas roll faster, tall ones catch the wind, soft tires drag.")
	lines.append("Better brakes (tire shop) let you slow down for bends and ramps.")
	var body := Hud.outlined(Label.new(), 17)
	body.text = "\n".join(lines)
	box.add_child(body)
	for entry: Array in [["Race again", _restart], ["Main menu", _to_menu]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.name = entry[0].get_slice(" ", 0)
		button.pressed.connect(entry[1])
		button.focus_mode = Control.FOCUS_NONE
		box.add_child(button)
	_results.visible = true
	Sfx.play("cash")


static func _time_text(seconds: float) -> String:
	return "%d:%05.2f" % [floori(seconds / 60.0), fmod(seconds, 60.0)]


func _place_cart(delta: float) -> void:
	if shop == null:
		return
	var pose := sim.pose()
	rig.position = pose.pos
	rig.basis = Basis(Vector3.UP, pose.yaw) * Basis(Vector3.RIGHT, -pose.pitch)
	var max_steer := 0.55 / (1.0 + sim.speed * 0.09)
	_steer = move_toward(_steer, -_steer_input * max_steer, 2.2 * delta)
	for node in get_tree().get_nodes_in_group("steer"):
		if rig.is_ancestor_of(node):
			node.rotation.y = _steer
	var radius := MeshKit.wheel_radius(shop.wheel_level)
	_rear_angle -= sim.speed * delta / radius
	for wheel in get_tree().get_nodes_in_group("wheel"):
		if rig.is_ancestor_of(wheel):
			wheel.rotation.x -= sim.speed * delta / radius
	# Springy suspension: the deck dips on landings and bumps, leans in
	# bends, and shivers when sliding or flat out.
	var lean := clampf(_steer_input * sim.speed * 0.006, -0.08, 0.08)
	_bounce_speed += (-_bounce * 60.0 - _bounce_speed * 7.0) * delta
	_bounce += _bounce_speed * delta
	var shiver := sin(sim.elapsed * 30.0) * 0.02 if sim.sliding else sin(sim.elapsed * 41.0) * 0.006 * clampf(sim.speed - DerbySim.SHAKE_SPEED, 0.0, 4.0)
	_body.rotation.z = lean + _bounce.y * 0.05 + shiver
	_body.rotation.x = _bounce.x * 0.04
	_spin.rotation.z = _steer * 3.0
	_crank.rotation.x = _rear_angle * shop.crank_ratio()
	MeshKit.pose_driver(_body, _driver, _crank, _spin, _steer)


func _camera(delta: float, snap := false) -> void:
	if shop == null:
		return
	var swipe := TouchControls.take_look()
	_look_yaw = clampf(_look_yaw - swipe.x, -2.0, 2.0)
	_look_pitch = clampf(_look_pitch - swipe.y, -0.6, 0.9)
	var pose := sim.pose()
	var forward := -rig.global_basis.z
	(_driver.get_node("Torso/Head") as Node3D).visible = VIEWS[_view] != "First person"
	camera.fov = 82.0 if VIEWS[_view] == "First person" else 72.0
	if VIEWS[_view] == "First person":
		# The same seat view as riding in free roam.
		var eye: Vector3 = (_driver.get_node("Torso") as Node3D).to_global(Vector3(0, 0.8, 0.02))
		camera.global_position = eye
		_cam_pos = eye
		_look_yaw = move_toward(_look_yaw, 0.0, 0.8 * delta)
		_look_pitch = move_toward(_look_pitch, 0.0, 0.8 * delta)
		var flat := Vector3(forward.x, 0, forward.z).normalized()
		var look := flat.rotated(Vector3.UP, _look_yaw)
		look = look.rotated(look.cross(Vector3.UP).normalized(), _look_pitch - 0.3 - pose.pitch)
		camera.look_at(eye + look * 10.0)
		return
	var target: Vector3 = pose.pos + Vector3(0, 1.4, 0)
	var flat_back := -Vector3(forward.x, 0, forward.z).normalized()
	var want := target + flat_back * 8.0 + Vector3(0, 3.6, 0)
	if VIEWS[_view] == "Side":
		want = target + rig.global_basis.x * 8.0 + flat_back * 2.0 + Vector3(0, 1.8, 0)
	_look_yaw = move_toward(_look_yaw, 0.0, 0.6 * delta)
	want = target + (want - target).rotated(Vector3.UP, _look_yaw)
	_cam_pos = want if snap else _cam_pos.lerp(want, clampf(5.0 * delta, 0.0, 1.0))
	camera.global_position = _cam_pos
	camera.look_at(target)


func _update_ui() -> void:
	_bar.value = sim.progress() * 100.0
	var leader: Dictionary = rivals[0] if not rivals.is_empty() else {"name": "", "time": 0.0}
	_readout.text = "SOAPBOX DERBY  (course %d)\nTime %s%s\nSpeed %d km/h\nTo beat: %s %s\nBest: %s\nBrakes: %s%s\nView: %s (%s)" % [course_seed, _time_text(sim.total_time()),
		"  (+%.0f s)" % sim.penalty if sim.penalty > 0.0 else "", roundi(sim.speed * 3.6), leader.name, _time_text(leader.time),
		_time_text(Settings.derby_best) if Settings.derby_best > 0.0 else "-", Workshop.BRAKES[shop.brake].name if shop else "-",
		"\nBENT AXLE: it pulls right" if sim.bent_axle else "", VIEWS[_view], Keys.key_name("camera")]
	if _state != "race":
		_alert.text = ""
		return
	var lines := PackedStringArray()
	for e in sim.events:
		lines.append(e.text)
	var jump := sim.jump_ahead(35.0)
	if sim.s < DerbySim.PUSH_DISTANCE:
		lines.append("Hold %s: your crew pushes you off!" % Keys.key_name("forward"))
	elif not jump.is_empty() and sim.speed > 14.5:
		lines.append("%s ahead! Brake (%s) or you'll land hard" % ["Ramp" if jump.kind == "ramp" else "Drop", Keys.key_name("back")])
	elif not sim.obstacle_ahead(22.0).is_empty():
		lines.append("Obstacle ahead: swerve!")
	elif sim.speed > sim.safe_speed() * 1.05:
		lines.append("Bend ahead! Brake (%s)" % Keys.key_name("back"))
	_alert.text = "\n".join(lines)
