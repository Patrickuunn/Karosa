class_name RaceRun
extends Node3D
## Karosa Grand Prix: lap races through the streets of the chosen map
## against rival barangays (and, in multiplayer, your friends). Pick a
## save's karosa, the map and the laps; the weather is drawn at random.
## The race pays prize money into that save and its wear carries home.

const VIEWS := ["Chase", "First person", "Side"]
const COUNTDOWN := 3.6
const PRIZES := [250, 150, 90, 50]

## Set by the network when the host starts a race for everyone.
static var pending := {}

var sim: RaceSim
var shop: Workshop
var slot := -1
var camera := Camera3D.new()
var sky: DayNight
var weather: Weather
var town: Town
var rigs: Array[Node3D] = []
var form: PanelContainer
var _state := "form"
var _clock := 0.0
var _view := 0
var _cam_pos := Vector3.ZERO
var _steer := 0.0
var _last_count := 4
var _ui := CanvasLayer.new()
var _readout := Label.new()
var _alert := Label.new()
var _big := Label.new()
var _results := PanelContainer.new()
var _remote_index := {}
var _send_in := 0.0
var _prize := 0
var _pause := PanelContainer.new()
var _look_yaw := 0.0
var _look_pitch := 0.0


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	get_tree().paused = false
	add_child(camera)
	camera.current = true
	camera.far = 900.0
	_build_ui()
	if not pending.is_empty():
		# Multiplayer: the host picked; everyone races their own copy of the karosa.
		var data: Dictionary = pending
		pending = {}
		shop = RunState.workshop if RunState.workshop else Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")))
		_setup(int(data.seed), int(data.laps), str(data.get("map", Maps.current)), int(data.get("rivals", 3)))
		return
	_show_form()


# --- The entry form ---

func _show_form() -> void:
	_state = "form"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sky = DayNight.new()
	sky.lamps = []
	sky.hour = 16.0
	add_child(sky)
	camera.global_position = Vector3(0, 60, 120)
	camera.look_at(Vector3.ZERO)
	form = PanelContainer.new()
	form.name = "RaceForm"
	form.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.94), 14))
	form.theme = Fonts.theme()
	form.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	form.grow_horizontal = Control.GROW_DIRECTION_BOTH
	form.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ui.add_child(form)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = 620
	form.add_child(box)
	box.add_child(Hud.title_label("Karosa Grand Prix", 40))
	var info := Hud.outlined(Label.new(), 15)
	info.text = "Lap race through the streets: potholes, manholes, drainage grates, steel plates\nand broken road. The weather is a surprise. Pedal (W), brake (S), steer (A/D)."
	box.add_child(info)
	var ready_slots := SaveGame.derby_slots()
	var picks := OptionButton.new()
	picks.name = "Karosa"
	for n in ready_slots:
		picks.add_item("%s: %s" % [SaveGame.slot_name(n), SaveGame.summary(n)], n)
	box.add_child(Hud.outlined(Label.new(), 16))
	(box.get_child(box.get_child_count() - 1) as Label).text = "Karosa:"
	box.add_child(picks)
	var map_pick := OptionButton.new()
	map_pick.name = "Map"
	for id: String in Maps.ORDER:
		map_pick.add_item(Maps.info(id).name)
	box.add_child(map_pick)
	var laps := OptionButton.new()
	laps.name = "Laps"
	for n: int in [1, 3, 5]:
		laps.add_item("%d lap%s" % [n, "" if n == 1 else "s"], n)
	laps.selected = 1
	box.add_child(laps)
	var rivals := OptionButton.new()
	rivals.name = "Rivals"
	for n: int in [1, 3, 5]:
		rivals.add_item("%d rival%s" % [n, "" if n == 1 else "s"], n)
	rivals.selected = 1
	box.add_child(rivals)
	if Net.on():
		var mp := Hud.outlined(Label.new(), 15)
		mp.text = "Multiplayer: everyone in the game races too." if Net.instance.hosting else "Waiting for the host to start the race..."
		box.add_child(mp)
	var start := MainMenu.fiesta_button("Start race", ready_slots.is_empty() or (Net.on() and not Net.instance.hosting))
	start.name = "Start"
	start.pressed.connect(func() -> void:
		var n: int = picks.get_item_id(picks.selected) if picks.selected >= 0 else -1
		begin(n, laps.get_item_id(laps.selected), Maps.ORDER[map_pick.selected], rivals.get_item_id(rivals.selected)))
	box.add_child(start)
	if ready_slots.is_empty():
		var why := Hud.outlined(Label.new(), 14)
		why.text = "You need a save with a parade-ready karosa (wheels on, %d parts)." % Workshop.MIN_PARTS
		box.add_child(why)
	var back := MainMenu.fiesta_button("Back to menu")
	back.name = "Back"
	back.pressed.connect(_to_menu)
	box.add_child(back)


## Starts a race with save `n`'s karosa (tests call this directly).
func begin(n: int, lap_count := 3, map_id := "karosa", rival_count := 3, race_seed := -1) -> void:
	if n < 0 or not SaveGame.exists(n):
		return
	slot = n
	var data := SaveGame.read(n)
	shop = Workshop.from_dict(data.get("shop", {}), load("res://data/chassis/starter.tres"))
	var seed_value := race_seed if race_seed > 0 else randi_range(1, 99999)
	if Net.on() and Net.instance.hosting:
		Maps.use(map_id)
		Net.instance.start_race(seed_value, lap_count, map_id, rival_count)
	_setup(seed_value, lap_count, map_id, rival_count)


func _setup(seed_value: int, lap_count: int, map_id: String, rival_count: int) -> void:
	if form:
		form.queue_free()
		form = null
	if sky:
		sky.queue_free()
	Maps.use(map_id)
	sim = RaceSim.new(seed_value, lap_count)
	# Your karosa decides the class; every rival races in the same one.
	sim.race_class = "ebike" if shop.motor_power() else "pedal"
	town = Town.build(self, false, 0)
	sky = DayNight.new()
	sky.lamps = town.lamps
	sky.hour = 20.5 if sim.weather == 3 else 14.0
	add_child(sky)
	weather = Weather.new()
	weather.sky = sky
	weather.focus = camera
	add_child(weather)
	weather.set_plan({"kind": [Weather.Kind.CLEAR, Weather.Kind.RAIN, Weather.Kind.STORM, Weather.Kind.CLEAR][sim.weather], "start": 0.0, "end": 30.0})
	weather.rain = [0.0, 0.55, 1.0, 0.0][sim.weather]
	sky.focus = camera
	# You first, then rival barangays, then friends.
	sim.add_racer({"name": shop.team_name.to_upper() if shop.team_name != "" else "YOU", "ai": false, "wheel_level": shop.wheel_level,
		"gear_top": shop.gear_top(), "gear_pull": shop.gear_pull(), "brake": shop.brake, "condition": shop.condition, "motor": shop.motor_power(),
		"tires": shop.tires})
	var names := RivalNames.pick(rival_count, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in names.size():
		sim.add_racer({"name": "BRGY. " + names[k], "ai": true, "wheel_level": rng.randi_range(0, 3), "gear_top": rng.randf_range(1.0, 1.3),
			"brake": rng.randi_range(0, 4), "skill": rng.randf_range(0.6, 1.0)})
	if Net.on():
		for id: int in Net.instance.players:
			if id != Net.instance.me():
				_remote_index[id] = sim.add_racer({"name": Net.instance.players[id].name, "remote": true, "ai": false})
	_build_track()
	_build_racers(rng)
	_state = "intro"
	_clock = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.cue("cutscene", -2.0)
	_big.text = "%s\n%s  -  %d laps  -  %s\n%s" % [Maps.info().name, sim.circuit_name(), sim.laps, sim.weather_name(), RaceSim.CLASSES[sim.race_class].name]


# --- Building ---

func _point(s: float, x: float, y := 0.0) -> Vector3:
	var p := sim.route.point(fposmod(s, sim.lap_length), x)
	return Vector3(p.x, y, p.z)


func _build_track() -> void:
	var b := StaticBatch.new()
	var root := Node3D.new()
	root.name = "Track"
	add_child(root)
	for h: Dictionary in sim.hazards:
		var p := _point(h.s, h.x, 0.06)
		var yaw: float = sim.route.sample(h.s).yaw
		match h.kind:
			"pothole":
				b.cylinder(Transform3D(Basis(), p), h.r, h.r * 0.8, 0.02, Mats.world("dirt"), Color(0.12, 0.1, 0.09), 10)
				b.cylinder(Transform3D(Basis(), p + Vector3(0, 0.005, 0)), h.r * 1.15, h.r * 1.15, 0.015, Mats.world("concrete"), Color(0.35, 0.34, 0.33), 10)
			"manhole":
				b.cylinder(Transform3D(Basis(), p), 0.45, 0.45, 0.02, Mats.world("metal"), Color(0.32, 0.3, 0.28), 14)
			"grate":
				b.box(Transform3D(Basis(Vector3.UP, yaw), p), Vector3(0.9, 0.02, 0.6), Mats.world("metal"), Color(0.2, 0.2, 0.2))
				for k in 5:
					b.box(Transform3D(Basis(Vector3.UP, yaw), p + Basis(Vector3.UP, yaw) * Vector3(-0.36 + k * 0.18, 0.012, 0)), Vector3(0.05, 0.01, 0.56), Mats.world("plain"), Color(0.05, 0.05, 0.05))
			"plate":
				b.box(Transform3D(Basis(Vector3.UP, yaw + 0.2), p), Vector3(2.0, 0.03, 1.6), Mats.world("metal"), Color(0.5, 0.5, 0.52))
			"rubble":
				b.box(Transform3D(Basis(Vector3.UP, yaw), p), Vector3(2.4, 0.02, 2.2), Mats.world("dirt"), Color(0.45, 0.42, 0.4))
				for k in 10:
					b.box(Transform3D(Basis(Vector3.UP, randf() * PI), p + Vector3(randf_range(-1.1, 1.1), 0.06, randf_range(-1.0, 1.0))), Vector3(0.25, 0.12, 0.2), Mats.world("concrete"), Color(0.55, 0.54, 0.5))
				b.cylinder(Transform3D(Basis(), p + Basis(Vector3.UP, yaw) * Vector3(1.4, 0.35, 0)), 0.2, 0.04, 0.7, Mats.world("plain"), Color(1.0, 0.45, 0.05), 8)
	# Start and finish line: checks across the road and an arch.
	for k in 16:
		for row in 2:
			var p := _point(0.0 + row * 0.5, -4.0 + k * 0.5 + 0.25, 0.05)
			b.box(Transform3D(Basis(Vector3.UP, sim.route.sample(0.0).yaw), p), Vector3(0.5, 0.01, 0.5), Mats.world("plain"), Color.WHITE if (k + row) % 2 else Color(0.05, 0.05, 0.05))
	b.commit(root)
	var arch_at := _point(0.0, 0.0)
	var arch := Transform3D(Basis(Vector3.UP, sim.route.sample(0.0).yaw), arch_at)
	for side: float in [-1.0, 1.0]:
		MeshKit.box(root, Vector3(0.4, 5.5, 0.4), Mats.obj("metal", Color(0.85, 0.85, 0.88)), arch * Vector3(side * 5.2, 2.75, 0))
	var banner := MeshKit.box(root, Vector3(11.0, 1.1, 0.15), Mats.obj("fabric", Color(0.85, 0.12, 0.18)), arch * Vector3(0, 5.2, 0))
	banner.basis = arch.basis
	for face: float in [-1.0, 1.0]:
		var label := MeshKit.text(banner, "KAROSA GRAND PRIX - %s" % Maps.info().short, Vector3(0, 0, face * 0.09), 0.006, Color(1, 0.92, 0.3), Vector3(0, 0.0 if face > 0 else PI, 0))
		label.outline_size = 10
	# Spectators along the first straight.
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.seed_value
	for k in 16:
		var side := -1.0 if k % 2 == 0 else 1.0
		var person := Person.create(rng, Person.Mood.CHEER, rng.randf() < 0.2)
		var p := _point(-20.0 + k * 2.5, side * 6.3)
		var at := sim.route.sample(fposmod(-20.0 + k * 2.5, sim.lap_length))
		person.place(p, atan2(side * at.right.x, side * at.right.z))
		person.excitement = 0.9
		add_child(person)


func _build_racers(rng: RandomNumberGenerator) -> void:
	for i in sim.racers.size():
		var rig := Node3D.new()
		var model: Node3D
		if i == 0:
			model = MeshKit.cart(shop.grid, true, shop.wheel_level, shop.covered, shop.cart_look())
		else:
			var grid := SlotGrid.new(load("res://data/chassis/starter.tres"))
			var slots := grid.chassis.slots.filter(func(s: SlotDef) -> bool: return s.socket != SlotDef.Socket.PANEL)
			for n in 4:
				var slot_def: SlotDef = slots.pop_at(rng.randi() % slots.size())
				grid.place(slot_def.id, Catalog.STREET[rng.randi() % Catalog.STREET.size()], SlotGrid.State.PAINTED_LIT, Color.from_hsv(rng.randf(), 0.7, 0.95))
			var outfit: Dictionary = Wardrobe.random_outfit(rng)
			if sim.racers[i].remote:
				for id: int in _remote_index:
					if _remote_index[id] == i:
						outfit = Net.instance.players[id].outfit
			model = MeshKit.cart(grid, true, rng.randi_range(0, 3), false, {"outfit": outfit, "horn": true, "horn_id": &"torotot"})
		var driver := model.find_child("Driver", true, false) as Node3D
		if driver:
			driver.visible = true
		rig.add_child(model)
		var tag := MeshKit.text(rig, sim.racers[i].name, Vector3(0, 3.0, 0), 0.007, Color(1, 0.95, 0.5) if i == 0 else Color.WHITE)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.outline_size = 8
		tag.visible = i != 0
		add_child(rig)
		rigs.append(rig)
	_place_rigs(0.0)


func _place_rigs(delta: float) -> void:
	for i in rigs.size():
		var pose := sim.pose(i)
		var rig := rigs[i]
		rig.position = pose.pos
		rig.rotation.y = pose.yaw
		var speed: float = sim.racers[i].speed
		for wheel in rig.find_children("*", "Node3D", true, false):
			if wheel.is_in_group("wheel"):
				wheel.rotation.x -= speed * delta / 0.4
		var model := rig.get_child(0) as Node3D
		var deck := model.get_node_or_null("Deck") as Node3D
		var driver := model.find_child("Driver", true, false) as Node3D
		if deck and driver:
			var body := deck.get_node("Body")
			var crank: Node3D = body.get_node("Crank")
			crank.rotation.x -= speed * delta / 0.4 * 0.6
			# Steer the front wheels and the steering wheel with the rider's hands.
			var steer := _steer if i == 0 else -float(sim.autopilot(i)[2]) * 0.3 if not sim.racers[i].remote else 0.0
			for node in rig.find_children("*", "Node3D", true, false):
				if node.is_in_group("steer"):
					node.rotation.y = steer
			var spin: Node3D = body.get_node("SteeringWheel/Spin")
			spin.rotation.z = steer * 3.0
			MeshKit.pose_driver(deck, driver, crank, spin, steer)


# --- UI ---

func _build_ui() -> void:
	add_child(_ui)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Hud.panel_style())
	panel.theme = Fonts.theme()
	panel.position = Vector2(14, 12)
	_ui.add_child(panel)
	panel.add_child(Hud.outlined(_readout, 17))
	_big.add_theme_font_override("font", Fonts.display())
	_big.add_theme_color_override("font_color", Color(1, 0.86, 0.3))
	for label: Label in [_alert, _big]:
		Hud.outlined(label, 26 if label == _alert else 52)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if label == _alert else Control.PRESET_CENTER)
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.grow_vertical = Control.GROW_DIRECTION_BOTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.offset_top = 40.0 if label == _alert else 0.0
		_ui.add_child(label)
	_results.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.93), 16))
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_results.grow_vertical = Control.GROW_DIRECTION_BOTH
	_results.visible = false
	_ui.add_child(_results)
	# Pause menu (Esc, or the II button on touch screens).
	_pause.name = "Pause"
	_pause.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.93), 16))
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause.visible = false
	_ui.add_child(_pause)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.theme = Fonts.theme()
	_pause.add_child(box)
	box.add_child(Hud.title_label("Paused", 40))
	var note := Hud.outlined(Label.new(), 14)
	note.name = "PauseNote"
	box.add_child(note)
	for entry: Array in [["Resume", toggle_pause], ["Restart race", _restart], ["Main menu", _to_menu]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.name = entry[0].get_slice(" ", 0)
		button.pressed.connect(entry[1])
		box.add_child(button)
	var catcher := PauseCatcher.new()
	catcher.process_mode = Node.PROCESS_MODE_ALWAYS
	catcher.on_escape = toggle_pause
	add_child(catcher)


## Catches Esc even while the game is paused.
class PauseCatcher extends Node:
	var on_escape: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			on_escape.call()


## Pauses or resumes. In multiplayer the race keeps going for everyone else,
## so only the menu opens.
func toggle_pause() -> void:
	if _state in ["form", "results"]:
		return
	var on := not _pause.visible
	_pause.visible = on
	(_pause.find_child("PauseNote", true, false) as Label).text = "Multiplayer: the race keeps going while this menu is open." if Net.on() else ""
	if not Net.on():
		get_tree().paused = on
	Sfx.hold_music("pause", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	get_tree().paused = false
	Sfx.hold_music("pause", false)
	Sfx.stop_cue(0.2)
	Sfx.stop_music()
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if _state == "intro" and ((event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and event.physical_keycode in [KEY_SPACE, KEY_ENTER])):
		skip_intro()
	elif Keys.is_event(event, "camera"):
		_view = (_view + 1) % VIEWS.size()
		_look_yaw = 0.0
		_look_pitch = 0.0
		_cam_pos = Vector3.ZERO
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look := 0.0025 * Settings.mouse_scale
		_look_yaw = clampf(_look_yaw - event.relative.x * look, -1.8, 1.8)
		_look_pitch = clampf(_look_pitch - event.relative.y * look, -0.6, 0.8)


func skip_intro() -> void:
	if _state == "intro":
		_state = "countdown"
		_clock = 0.0
		_big.text = ""
		Sfx.stop_cue(1.0)
		Sfx.music("race")


func _to_menu() -> void:
	get_tree().paused = false
	Sfx.hold_music("pause", false)
	Sfx.stop_cue(0.3)
	Sfx.stop_music()
	if Net.on():
		Net.instance.leave()
	get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")


# --- Racing ---

func _physics_process(delta: float) -> void:
	if sim == null:
		return
	_clock += delta
	match _state:
		"intro":
			# A slow flyover of the starting grid.
			var at := _point(10.0 + _clock * 8.0, 0.0)
			camera.global_position = at + Vector3(sin(_clock * 0.4) * 18.0, 12.0 - _clock, cos(_clock * 0.4) * 18.0)
			camera.look_at(sim.pose(0).pos + Vector3(0, 1.0, 0))
			if _clock > 6.0:
				skip_intro()
		"countdown":
			var n := 3 - int(_clock)
			_big.text = str(n) if n > 0 else "GO!"
			if n != _last_count and n >= 0:
				_last_count = n
				Sfx.play("drum", -2.0 if n > 0 else 2.0)
			if _clock >= COUNTDOWN:
				_big.text = ""
				_state = "race"
				sim.started = true
			_camera(delta)
		"race":
			var input := [1.0 if Keys.held("forward") else 0.0, 1.0 if Keys.held("back") else 0.0, Keys.axis("left", "right")]
			race(delta, input)
		"done":
			if _clock > 6.0:
				_show_results()
	_place_rigs(delta)
	_update_ui()


## One frame of racing (tests drive this directly). input: [pedal, brake, steer].
func race(delta: float, input: Array) -> void:
	if _state in ["intro", "countdown"]:
		skip_intro()
		_state = "race"
		sim.started = true
		_big.text = ""
	if _state != "race":
		return
	_steer = move_toward(_steer, -float(input[2]) * 0.5, 2.2 * delta)
	sim.step(delta, {0: input})
	_net_race(delta)
	weather.step(delta, 14.0, 0.0)
	_camera(delta)
	for e: Dictionary in sim.racers[0].events:
		if e.time > 1.95:
			Sfx.play("thud", -4.0, 0.9)
	if sim.racers[0].finished:
		_finish()


func _net_race(delta: float) -> void:
	if not Net.on():
		return
	var me: Dictionary = sim.racers[0]
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = 0.1
		Net.instance.racer.rpc(me.s, me.x, sim.lap_of(0), me.speed, me.time if me.finished else 0.0)
	for id: int in _remote_index:
		var info: Dictionary = Net.instance.players.get(id, {}).get("race", {})
		if info.is_empty():
			continue
		var r: Dictionary = sim.racers[_remote_index[id]]
		r.s = lerpf(r.s, float(info.s), 0.3)
		r.x = lerpf(r.x, float(info.x), 0.3)
		r.speed = float(info.speed)
		if float(info.done) > 0.0:
			r.finished = true
			r.time = float(info.done)


func _finish() -> void:
	_state = "done"
	_clock = 0.0
	var spot := sim.place_of(0)
	_big.text = "FINISH! %s" % ["1st place!", "2nd place", "3rd place", "%dth place" % spot][mini(spot - 1, 3)]
	Sfx.play("cheer")
	Sfx.stop_music()
	_prize = PRIZES[mini(spot - 1, PRIZES.size() - 1)] if spot <= PRIZES.size() else 0
	var pose := sim.pose(0)
	Celebration.start(self, pose.pos, pose.yaw, camera, spot == 1)
	_apply_to_save()


func _apply_to_save() -> void:
	if slot < 0 or shop == null:
		return
	var data := SaveGame.read(slot)
	if not data.has("shop"):
		return
	shop.money += _prize
	shop.condition = minf(shop.condition, sim.racers[0].integrity)
	data.shop = shop.to_dict()
	SaveGame.write(data, slot)


func _show_results() -> void:
	if _state == "results":
		return
	_state = "results"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.theme = Fonts.theme()
	_results.add_child(box)
	box.add_child(Hud.title_label("Results", 42))
	var lines := PackedStringArray()
	lines.append("%s, %s, %d laps, %s" % [Maps.info().name, sim.circuit_name(), sim.laps, sim.weather_name()])
	lines.append("")
	var order := sim.order()
	for k in order.size():
		var r: Dictionary = sim.racers[order[k]]
		lines.append("%d.  %s   %s" % [k + 1, r.name + (" (you)" if order[k] == 0 else ""), _time_text(r.time) if r.finished else "racing..."])
	lines.append("")
	lines.append("Prize: PHP %d%s" % [_prize, " (paid into %s)" % SaveGame.slot_name(slot) if slot >= 0 else ""])
	lines.append("Curbs hit %d   Karosa condition %d%%" % [sim.racers[0].curbs, roundi(sim.racers[0].integrity)])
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


static func _time_text(seconds: float) -> String:
	return "%d:%05.2f" % [floori(seconds / 60.0), fmod(seconds, 60.0)]


func _camera(delta: float) -> void:
	if rigs.is_empty():
		return
	var rig := rigs[0]
	var forward := -rig.global_basis.z
	var target := rig.global_position + Vector3(0, 1.4, 0)
	var want := target - forward * 8.0 + Vector3(0, 3.4, 0)
	var swipe := TouchControls.take_look()
	_look_yaw = clampf(_look_yaw - swipe.x, -1.8, 1.8)
	_look_pitch = clampf(_look_pitch - swipe.y, -0.6, 0.8)
	var driver := rig.find_child("Driver", true, false) as Node3D
	# Your own head is hidden in first person, so it doesn't fill the view.
	if driver:
		(driver.get_node("Torso/Head") as Node3D).visible = VIEWS[_view] != "First person"
	match VIEWS[_view]:
		"First person":
			# The same seat view as free roam: the mouse turns your head and it
			# drifts back to the road.
			var eye := (driver.get_node("Torso") as Node3D).to_global(Vector3(0, 0.8, 0.02)) if driver else target
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_look_yaw = move_toward(_look_yaw, 0.0, 0.8 * delta)
				_look_pitch = move_toward(_look_pitch, 0.0, 0.8 * delta)
			camera.fov = 82.0
			camera.global_position = eye
			var flat := Vector3(forward.x, 0, forward.z).normalized().rotated(Vector3.UP, _look_yaw)
			flat = flat.rotated(flat.cross(Vector3.UP).normalized(), _look_pitch - 0.3)
			camera.look_at(eye + flat * 10.0)
			_cam_pos = Vector3.ZERO
			return
		"Side":
			want = target + rig.global_basis.x * 8.0 - forward * 2.0 + Vector3(0, 1.6, 0)
	camera.fov = 72.0
	want = target + (want - target).rotated(Vector3.UP, _look_yaw)
	_cam_pos = _cam_pos.lerp(want, clampf(5.0 * delta, 0.0, 1.0)) if _cam_pos != Vector3.ZERO else want
	camera.global_position = _cam_pos
	camera.look_at(target)


func _update_ui() -> void:
	if sim.racers.is_empty():
		return
	var me: Dictionary = sim.racers[0]
	_readout.text = RaceSim.CLASSES[sim.race_class].name.to_upper() + "\nLap %d / %d   Place %d / %d\nTime %s\nSpeed %d km/h\nWeather: %s\nView: %s (%s)" % [sim.lap_of(0), sim.laps,
		sim.place_of(0), sim.racers.size(), _time_text(sim.elapsed), roundi(me.speed * 3.6), sim.weather_name(), VIEWS[_view], Keys.key_name("camera")]
	var lines := PackedStringArray()
	for e: Dictionary in me.events:
		lines.append(e.text)
	if _state == "race" and me.speed > sim.safe_speed(0) * 1.05:
		lines.append("Corner ahead! Brake (%s)" % Keys.key_name("back"))
	_alert.text = "\n".join(lines)
