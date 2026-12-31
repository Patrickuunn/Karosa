extends Node3D
## The fiesta parade through Barangay Karosa: an intro flyover, a countdown,
## then you drive your karosa in a convoy past the crowds and the judges.

## Rival floats: [name, style]. The names are drawn fresh each fiesta.
var rivals: Array = []
const INTRO_TIME := 7.0
const VIEWS := ["Chase", "First person", "High", "Side", "Front"]
## Times of day a parade can run at: [hour, name].
const TIMES := [[9.5, "Morning"], [14.5, "Afternoon"], [17.6, "Sunset"], [19.8, "Night"]]

var sim: ParadeSim
var shop: Workshop
var town: Town
var sky: DayNight
var crowd := Crowd.new()
var camera := Camera3D.new()
var rig := Node3D.new()
var body: Node3D
var _prize := 0
var _place := 0
var _props := {}  # slot id -> Node3D
var _crew: Array[Person] = []
## Rival floats with their place in the convoy: { node, offset }.
var _rivals: Array[Dictionary] = []
var _band: Array[Dictionary] = []
var _judges: Array[Dictionary] = []
var _stats: BuildStats
var _state := "intro"
var _clock := 0.0
var _view := 0
## Right mouse button drag swings the camera around the float; the wheel zooms.
var _driver: Node3D
var _crank: Node3D
var _spin_wheel: Node3D
var _orbit_yaw := 0.0
var _orbit_pitch := 0.0
var _zoom := 1.0
var _cam_pos := Vector3.ZERO
var _music: AudioStreamPlayer
var _ui: CanvasLayer
var _bars := {}
var _readout := Label.new()
var _alert := Label.new()
var _big := Label.new()
var _route_bar := ProgressBar.new()
var _results := PanelContainer.new()
var _help := Label.new()
var _wipe_tween: Tween
var _last_hits := 0
var _last_count := 4
var _steer_input := 0.0
var _pause_panel := PanelContainer.new()
## This fiesta's twists: { route, route_name, hour, time_name, weather }.
var twist := {}
var weather: Weather
## How much better the rival floats are (one step per parade you've won).
var rival_level := 0
## Front-wheel angle, smoothed like the free-roam cart (positive is left).
var _steer := 0.0
var _rear_angle := 0.0
var _tire_mounts: Array[Node3D] = []
## First-person look, the same as riding in free roam: the mouse turns
## your head and it drifts back to the road.
var _look_yaw := 0.0
var _look_pitch := 0.0


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	shop = RunState.ensure()
	Maps.use(shop.map_id)
	var grid := shop.grid
	_stats = StatCalculator.calculate(grid, Catalog.SYNERGIES)
	twist = pick_twist(shop.seasons, shop.parade_day)
	rival_level = mini(shop.parade_wins, 6)
	var names := RivalNames.pick(4, shop.seasons * 31 + shop.parade_day)
	for i in names.size():
		rivals.append(["BRGY. " + names[i], i])
	town = Town.build(self, false, twist.route)
	sky = DayNight.new()
	sky.lamps = town.lamps
	sky.hour = twist.hour
	add_child(sky)
	sky.focus = rig
	var waterproof := shop.motor != &"" and ("waterproof" in Catalog.find(shop.motor).tags or shop.sealed)
	sim = ParadeSim.new(grid, _stats, Town.parade_layout(twist.route), shop.wheel_level, shop.condition, shop.covered, {
		"tires": shop.tires, "punctured": shop.punctured, "gear_top": shop.gear_top(), "gear_pull": shop.gear_pull(),
		"motor": shop.motor_power(), "float": shop.float_chassis, "weather": twist.weather, "motor_waterproof": waterproof,
		"seed": randi()})
	# The stands may have shifted to where there was room.
	for i in mini(town.judges.size(), sim.judge_s.size()):
		sim.judge_s[i] = town.judges[i].s
	_build_weather()
	add_child(camera)
	camera.current = true
	camera.far = 600.0
	_build_float(grid)
	_build_convoy()
	_build_crowd()
	_build_judges()
	_build_ui()
	_build_pause()
	get_tree().paused = false
	_place_convoy(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Each fiesta gets a route, a time of day and weather. The same fiesta
## always gets the same ones (so reloading doesn't reroll them).
static func pick_twist(seasons: int, parade_day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seasons, parade_day, "twist"])
	var route := rng.randi() % Town.ROUTES.size()
	var time: Array = TIMES[rng.randi() % TIMES.size()]
	var roll := rng.randf()
	var what := "flood" if roll < 0.15 else "rain" if roll < 0.45 else "clear"
	return {"route": route, "route_name": Town.ROUTES[route].name, "hour": time[0], "time_name": time[1], "weather": what}


## Rain and flood water for wet parades.
func _build_weather() -> void:
	if twist.weather == "clear":
		return
	weather = Weather.new()
	weather.sky = sky
	weather.focus = rig
	add_child(weather)
	var flood: bool = twist.weather == "flood"
	weather.set_plan({"kind": Weather.Kind.STORM if flood else Weather.Kind.RAIN, "start": 0.0, "end": 24.0, "depth": 0.35})
	weather.rain = 1.0 if flood else 0.55
	weather.flood = 0.35 if flood else 0.0


func _build_float(grid: SlotGrid) -> void:
	add_child(rig)
	var model := MeshKit.cart(grid, true, shop.wheel_level, shop.covered, shop.cart_look())
	rig.add_child(model)
	body = model.get_node("Deck")
	_driver = body.get_node("Body/Driver")
	_driver.visible = true
	_crank = body.get_node("Body/Crank")
	_spin_wheel = body.get_node("Body/SteeringWheel/Spin")
	for i in 4:
		var mount := model.find_child("Tire%d" % i, true, false) as Node3D
		if mount:
			_tire_mounts.append(mount)
	for slot in grid.chassis.slots:
		var node := model.find_child(String(slot.id), true, false) as Node3D
		if node:
			_props[slot.id] = node
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	# Your crew pushes from behind and walks alongside.
	for spot: Vector3 in [Vector3(-0.55, 0, 2.7), Vector3(0.55, 0, 2.7), Vector3(-1.7, 0, 0.3), Vector3(1.7, 0, -0.6)]:
		var crew := Person.create(rng, Person.Mood.WALK)
		crew.place(spot, 0.0)
		crew.marching = true
		rig.add_child(crew)
		_crew.append(crew)
	var length_scale := MeshKit.chassis_scale(shop.size_code()).y
	var banner := MeshKit.box(model.get_node("Deck/Body"), Vector3(1.7, 0.35, 0.05), Mats.obj("fabric", Color(0.98, 0.96, 0.9)), Vector3(0, 0.45, (-2.5 if shop.covered else -2.05) * length_scale))
	MeshKit.text(banner, shop.karosa_name.to_upper() if shop.karosa_name != "" else Maps.info().short, Vector3(0, 0, -0.03), 0.003, Color(0.75, 0.1, 0.15), Vector3(0, PI, 0))


func _build_convoy() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var offsets := [13.0, 26.0, -13.0, -26.0]
	for i in rivals.size():
		var node := MeshKit.rival_float(rivals[i][1], rivals[i][0], 50 + i, rival_level)
		add_child(node)
		for k in 2:
			var dancer := Person.create(rng, Person.Mood.CHEER if k == 0 else Person.Mood.WAVE)
			dancer.place(Vector3(0.6 - k * 1.2, 0.9, 1.0 + k * 0.6), 0.0)
			dancer.excitement = 0.8
			node.get_node("Body").add_child(dancer)
		_rivals.append({"node": node, "offset": offsets[i]})
	# A drum-and-lyre band and majorettes march at the front.
	for i in 10:
		var musician := Person.create(rng, Person.Mood.WALK)
		musician.marching = true
		add_child(musician)
		if i < 2:
			var baton := MeshKit.tube(musician, 0.02, 0.02, 0.7, Mats.obj("metal", Color(0.95, 0.95, 0.95)), Vector3(0.35, 1.2, -0.25), Vector3(0, 0, 1.2))
			baton.add_to_group("baton")
		else:
			MeshKit.tube(musician, 0.22, 0.22, 0.3, Mats.obj("plain", [Color(0.9, 0.15, 0.2), Color(0.95, 0.95, 0.95)][i % 2]), Vector3(0, 1.0, -0.3), Vector3(PI / 2.0, 0, 0), 12)
		_band.append({"node": musician, "row": floori(i / 2.0), "side": -1.0 if i % 2 == 0 else 1.0})


## The side of the street (-1 or 1) with a judges' stand near s, or 0.
func _judge_side_near(at: float) -> float:
	for i in mini(town.judges.size(), sim.judge_s.size()):
		if absf(at - sim.judge_s[i]) < 5.5:
			return float(town.judges[i].side)
	return 0.0


func _build_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var route := sim.route
	var at := sim.s - 25.0
	while at < sim.finish_s + 18.0:
		at += 1.5
		if route.max_curvature(at - 10.0, 20.0) > 0.0:
			continue
		var sample := route.sample(at)
		var along_x := absf(sample.forward.x) > 0.5
		var skip := false
		for c: float in Town.STREETS:
			var coord: float = sample.pos.x if along_x else sample.pos.z
			if absf(coord - c) < Town.LOT_EDGE + 1.0:
				skip = true
		if absf(at - sim.finish_s) < 1.5 or absf(at - Town.PARADE_START_S - 8.0) < 1.5:
			skip = true
		if skip:
			continue
		for side: float in [-1.0, 1.0]:
			if _judge_side_near(at) == side:
				continue
			for row in (2 if rng.randf() < 0.45 else 1):
				var offset := Town.ROAD_HALF + 0.7 + row * 0.75 + rng.randf_range(0.0, 0.4)
				var p: Vector3 = sample.pos + sample.right * side * offset + sample.forward * rng.randf_range(-0.4, 0.4)
				p.y = 0.12
				var to_road: Vector3 = -sample.right * side
				crowd.add_member(p, atan2(-to_road.x, -to_road.z) + rng.randf_range(-0.3, 0.3), rng)
	crowd.umbrellas = twist.weather != "clear"
	add_child(crowd)
	crowd.finalize()


func _build_judges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in sim.judge_s.size():
		var sample := sim.route.sample(sim.judge_s[i])
		var judge_side: float = town.judges[i].side if i < town.judges.size() else -1.0
		var base: Vector3 = sample.pos + sample.right * judge_side * (Town.LOT_EDGE + 1.6)
		var cards: Array[Label3D] = []
		for k in 3:
			var judge := Person.create(rng, Person.Mood.SIT)
			var along: Vector3 = sample.forward * (k - 1) * 1.8
			judge.place(base + along - sample.right * judge_side * 0.2 + Vector3(0, 0.6, 0), atan2(judge_side * sample.right.x, judge_side * sample.right.z))
			add_child(judge)
			var card := Label3D.new()
			card.text = ""
			card.font_size = 96
			card.pixel_size = 0.012
			card.outline_size = 16
			card.modulate = Color(1, 1, 1)
			card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			card.position = base + along + Vector3(0, 2.7, 0)
			card.visible = false
			add_child(card)
			cards.append(card)
		_judges.append({"cards": cards, "shown": false})


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Hud.panel_style())
	panel.theme = Fonts.theme()
	panel.position = Vector2(14, 12)
	_ui.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	for bar_name: String in ["Flow", "Integrity", "Lean"]:
		var label := Hud.outlined(Label.new(), 15)
		label.text = bar_name
		column.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(240, 16)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", Hud.panel_style(Color(0, 0, 0, 0.5), 5))
		bar.add_theme_stylebox_override("fill", Hud.panel_style({"Flow": Color(0.3, 0.7, 1.0), "Integrity": Color(0.4, 0.85, 0.4), "Lean": Color(1, 0.75, 0.2)}[bar_name], 5))
		column.add_child(bar)
		_bars[bar_name] = bar
	column.add_child(Hud.outlined(_readout, 16))
	_route_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_route_bar.custom_minimum_size = Vector2(420, 12)
	_route_bar.offset_left = -210
	_route_bar.offset_top = 14
	_route_bar.show_percentage = false
	_route_bar.add_theme_stylebox_override("fill", Hud.panel_style(Color(1, 0.8, 0.2), 5))
	_route_bar.add_theme_stylebox_override("background", Hud.panel_style(Color(0, 0, 0, 0.5), 5))
	_ui.add_child(_route_bar)
	_big.add_theme_font_override("font", Fonts.display())
	_big.add_theme_color_override("font_color", Color(1, 0.86, 0.3))
	_big.add_theme_color_override("font_outline_color", Color(0.5, 0.05, 0.1))
	for label: Label in [_alert, _big]:
		Hud.outlined(label, 26 if label == _alert else 64)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if label == _alert else Control.PRESET_CENTER)
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.grow_vertical = Control.GROW_DIRECTION_BOTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.offset_top = 40.0 if label == _alert else 0.0
		_ui.add_child(label)
	_alert.add_theme_color_override("font_color", Color(1, 0.92, 0.6))
	_alert.add_theme_font_override("font", Fonts.body())
	_help.add_theme_font_override("font", Fonts.body())
	Hud.outlined(_help, 15)
	_help.text = "%s/%s speed and brake   %s/%s steer   %s/%s crew lean   %s perform for the judges   %s camera   right-drag look around   wheel zoom   Esc pause" % [
		Keys.key_name("forward"), Keys.key_name("back"), Keys.key_name("left"), Keys.key_name("right"), Keys.key_name("lean_left"),
		Keys.key_name("lean_right"), Keys.key_name("perform"), Keys.key_name("camera")]
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help.offset_top = -34
	_ui.add_child(_help)
	_results.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.93), 16))
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_results.grow_vertical = Control.GROW_DIRECTION_BOTH
	_results.visible = false
	_ui.add_child(_results)


func _key(key: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(key) else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and VIEWS[_view] == "First person" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look := 0.0025 * Settings.mouse_scale
		_look_yaw = clampf(_look_yaw - event.relative.x * look, -2.0, 2.0)
		_look_pitch = clampf(_look_pitch - event.relative.y * look, -0.6, 0.9)
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var turn := 0.005 * Settings.mouse_scale
		_orbit_yaw = wrapf(_orbit_yaw - event.relative.x * turn, -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch - event.relative.y * turn, -0.5, 1.2)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - 0.1, 0.4, 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + 0.1, 0.4, 2.0)
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if Keys.is_event(event, "camera"):
		_view = (_view + 1) % VIEWS.size()
		_orbit_yaw = 0.0
		_orbit_pitch = 0.0
		_look_yaw = 0.0
		_look_pitch = 0.0
		_zoom = 1.0
	elif (event.physical_keycode == KEY_ENTER or Keys.is_event(event, "perform")) and _state == "intro" and _clock > 1.0:
		_clock = INTRO_TIME


## Catches Esc even while the tree is paused.
class PauseCatcher extends Node:
	var on_escape: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			on_escape.call()


func _build_pause() -> void:
	var catcher := PauseCatcher.new()
	catcher.process_mode = Node.PROCESS_MODE_ALWAYS
	catcher.on_escape = _toggle_pause
	add_child(catcher)
	_pause_panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.08, 0.06, 0.12, 0.94), 16))
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_panel.visible = false
	_ui.add_child(_pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(box)
	box.add_child(Hud.title_label("Paused", 40))
	var resume := MainMenu.fiesta_button("Resume")
	resume.pressed.connect(_toggle_pause)
	box.add_child(resume)
	var give_up := MainMenu.fiesta_button("Give up (counts as a breakdown)")
	give_up.custom_minimum_size.x = 420
	give_up.pressed.connect(func() -> void:
		_toggle_pause()
		sim.integrity = 0.0
		sim.wiped_out = true
		sim.finished = true
		if _state == "drive":
			_finish())
	box.add_child(give_up)


func _toggle_pause() -> void:
	if _state == "ending" or _state == "results":
		return
	var on := not get_tree().paused
	get_tree().paused = on
	_pause_panel.visible = on
	if _music:
		_music.stream_paused = on
	_capture_mouse(not on)


## The mouse is captured while you drive, like riding in free roam, and
## free in menus and on the results screen.
func _capture_mouse(on: bool) -> void:
	var driving := _state == "countdown" or _state == "drive"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and driving else Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	_clock += delta
	if weather:
		weather.step(delta, sky.hour, 0.0)
		sky.apply(sky.hour)
	match _state:
		"intro":
			_intro()
			if _clock >= INTRO_TIME:
				_state = "countdown"
				_clock = 0.0
				_capture_mouse(true)
		"countdown":
			var n := 3 - int(_clock)
			_big.text = str(n) if n > 0 else "GO!"
			if n != _last_count and n >= 0:
				_last_count = n
				Sfx.play("drum", -2.0 if n > 0 else 2.0)
			if _clock >= 3.6:
				_big.text = ""
				_state = "drive"
				_start_music()
			_chase_camera(delta, true)
		"drive":
			_steer_input = Keys.axis("left", "right")
			sim.step(delta, Keys.axis("back", "forward"), _steer_input, Keys.held("perform"), Keys.axis("lean_left", "lean_right"))
			_after_step()
			_chase_camera(delta)
			if sim.finished:
				_finish()
		"ending":
			_chase_camera(delta)
			if _clock > 3.0:
				_show_results()
				_state = "results"
		"results":
			_place_convoy(delta)
			_chase_camera(delta)
	if _state != "drive":
		_place_convoy(delta)
	_update_ui()


## Runs the parade rules for one frame with the given controls (also used by tests).
func drive(delta: float, throttle: float, steer: float, perform := false, balance := 0.0) -> void:
	if _state != "drive":
		_state = "drive"
	sim.step(delta, throttle, steer, perform, balance)
	_after_step()
	if sim.finished and _state == "drive":
		_finish()


func _after_step() -> void:
	_place_convoy(get_physics_process_delta_time())
	for slot_id in sim.lost_slots:
		if _props.has(slot_id) and _props[slot_id].visible:
			_drop_prop(_props[slot_id])
	if sim.potholes_hit > _last_hits:
		_last_hits = sim.potholes_hit
		Sfx.play("thud")
	for i in _judges.size():
		if not _judges[i].shown and sim.s > sim.judge_s[i] + ParadeSim.JUDGE_REACH:
			_show_cards(i)


func _place_convoy(delta: float) -> void:
	var pose := sim.pose()
	rig.position = pose.pos
	rig.rotation.y = pose.yaw
	if not sim.wiped_out:
		body.rotation.z = -deg_to_rad(sim.visual_lean())
	# Front wheels and the steering wheel turn the same way as in free roam.
	var max_steer := 0.55 / (1.0 + sim.speed * 0.09)
	_steer = move_toward(_steer, -_steer_input * max_steer, 2.2 * delta)
	for steer in get_tree().get_nodes_in_group("steer"):
		if rig.is_ancestor_of(steer):
			steer.rotation.y = _steer
	var radius := MeshKit.wheel_radius(shop.wheel_level)
	_rear_angle -= sim.speed * delta / radius
	for wheel in get_tree().get_nodes_in_group("wheel"):
		wheel.rotation.x -= sim.speed * delta / radius if rig.is_ancestor_of(wheel) else sim.lead_speed * delta / 0.45
	for i in _tire_mounts.size():
		MeshKit.squash_tire(_tire_mounts[i], sim.tires[i])
	for crew in _crew:
		crew.marching = sim.speed > 0.3
		crew.excitement = 1.0 if sim.performing else 0.5
	var shift := 13.0 if sim.parked else 0.0
	for rival: Dictionary in _rivals:
		var at_s: float = (sim.lead_s if rival.offset > 0 else sim.follow_s) + (rival.offset - signf(rival.offset) * 13.0)
		var x := 0.0
		var stalled: bool = sim.parked and rival.offset == 13.0
		if stalled:
			# Pulled over at the curb, see-through so you can pass it.
			at_s = sim.parked_s
			x = 2.4
		elif rival.offset > 0:
			at_s -= shift
		var sample := sim.route.sample(at_s)
		rival.node.position = sample.pos + sample.right * x
		rival.node.rotation.y = sample.yaw
		if stalled != rival.get("ghost", false):
			rival.ghost = stalled
			_ghost(rival.node, 0.65 if stalled else 0.0)
		rival.node.get_node("Body").rotation.z = sin(sim.elapsed * 1.3 + rival.offset) * 0.015
	var band_front := sim.lead_s + 26.0 + 9.0 - shift
	for member: Dictionary in _band:
		var sample := sim.route.sample(band_front - member.row * 1.6)
		member.node.position = sample.pos + sample.right * member.side * 1.0
		member.node.rotation.y = sample.yaw
	for fan in get_tree().get_nodes_in_group("spin"):
		fan.rotation.z += delta * 8.0
	for baton in get_tree().get_nodes_in_group("baton"):
		baton.rotation.x += delta * 9.0
	crowd.focus = rig.position
	crowd.camera_pos = camera.global_position
	crowd.hype_level = clampf(sim.hype / 150.0, 0.2, 1.0)


## Makes a float see-through (0 = solid).
func _ghost(node: Node, amount: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).transparency = amount
	for child in node.get_children():
		_ghost(child, amount)


func _drop_prop(prop: Node3D) -> void:
	var copy: Node3D = prop.duplicate()
	add_child(copy)
	copy.global_transform = prop.global_transform
	prop.visible = false
	var side := signf(sim.lean) if sim.lean != 0.0 else 1.0
	var land := copy.global_position + rig.global_basis.x * side * randf_range(1.5, 2.5) + Vector3(0, -copy.global_position.y + 0.15, 0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(copy, "global_position", land, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(copy, "rotation", copy.rotation + Vector3(randf_range(1, 2), 0, side * 1.6), 0.6)
	Sfx.play("thud", 0.0, 1.3)


func _show_cards(i: int) -> void:
	_judges[i].shown = true
	var score := clampi(roundi(sim.judge_hype[i] / 5.0) + 3, 1, 10)
	var k := 0
	for card: Label3D in _judges[i].cards:
		card.text = str(clampi(score + [-1, 0, 1][k] * (1 if score < 10 else 0), 1, 10))
		card.visible = true
		card.scale = Vector3.ONE * 0.2
		create_tween().tween_property(card, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		k += 1
	Sfx.play("cheer", -6.0)


func _start_music() -> void:
	_music = AudioStreamPlayer.new()
	var s: AudioStreamWAV = Sfx.stream("music").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = floori(s.data.size() / 2.0)
	_music.stream = s
	_music.volume_db = -8.0
	add_child(_music)
	_music.play()
	Sfx.play("cheer", -4.0)


# --- Cameras ---

func _intro() -> void:
	var t := clampf(_clock / INTRO_TIME, 0.0, 1.0)
	var from := sim.route.point(sim.finish_s - 10.0) + Vector3(0, 22, 14)
	var mid := sim.route.point(sim.judge_s[0]) + Vector3(18, 16, 0)
	var to := sim.route.point(sim.s + 14.0) + Vector3(0, 6, -10)
	var p := from.lerp(mid, minf(t * 2.0, 1.0)).lerp(to, maxf(t * 2.0 - 1.0, 0.0))
	camera.global_position = p
	var look := sim.route.point(sim.finish_s).lerp(rig.global_position + Vector3(0, 1.5, 0), smoothstep(0.0, 1.0, t))
	camera.look_at(look)
	_big.text = Maps.info().festival if t < 0.3 else "Parada ng mga Karosa!" if t < 0.6 else "%s\n%s, %s" % [twist.route_name, twist.time_name,
		{"clear": "clear skies", "rain": "rain", "flood": "flooded streets!"}[twist.weather]]
	_big.add_theme_font_size_override("font_size", 52)
	_cam_pos = camera.global_position


func _chase_camera(delta: float, snap := false) -> void:
	_spin_wheel.rotation.z = _steer * 3.0
	_crank.rotation.x = _rear_angle * shop.crank_ratio()
	MeshKit.pose_driver(body, _driver, _crank, _spin_wheel, _steer)
	(_driver.get_node("Torso/Head") as Node3D).visible = VIEWS[_view] != "First person"
	camera.fov = 82.0 if VIEWS[_view] == "First person" else 75.0
	var pose := sim.pose()
	var yaw: float = pose.yaw
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var target: Vector3 = pose.pos + Vector3(0, 1.6, 0)
	var want := target + back * 9.0 + Vector3(0, 3.8, 0)
	match VIEWS[_view]:
		"First person":
			# The same seat view as riding in free roam: from the rider's
			# eyes, over the steering wheel, and the mouse turns your head.
			var eye: Vector3 = (_driver.get_node("Torso") as Node3D).to_global(Vector3(0, 0.8, 0.02))
			camera.global_position = eye
			_cam_pos = eye
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_look_yaw = move_toward(_look_yaw, 0.0, 0.8 * delta)
				_look_pitch = move_toward(_look_pitch, 0.0, 0.8 * delta)
			var look := (-back).rotated(Vector3.UP, _look_yaw)
			look = look.rotated(look.cross(Vector3.UP).normalized(), _look_pitch - 0.3)
			camera.look_at(eye + look * 10.0)
			return
		"High": want = target + back * 6.0 + Vector3(0, 13.0, 0)
		"Side": want = target + right * 9.0 + back * 2.0 + Vector3(0, 2.0, 0)
		"Front": want = target - back * 9.0 + Vector3(0, 2.5, 0)
	# Right-drag orbit and wheel zoom around the float.
	var offset := (want - target) * _zoom
	offset = offset.rotated(Vector3.UP, _orbit_yaw)
	var side_axis := offset.cross(Vector3.UP)
	if side_axis.length() > 0.01:
		offset = offset.rotated(side_axis.normalized(), -_orbit_pitch * 0.5)
	want = target + offset
	want.y = maxf(want.y, pose.pos.y + 0.6)
	_cam_pos = want if snap or _orbit_yaw != 0.0 else _cam_pos.lerp(want, clampf(4.0 * delta, 0.0, 1.0))
	camera.global_position = _cam_pos
	camera.look_at(target)


# --- HUD and results ---

func _update_ui() -> void:
	_bars["Flow"].value = sim.flow
	_bars["Integrity"].value = sim.integrity
	var lean_ratio := absf(sim.lean) / sim.tip_limit
	_bars["Lean"].value = 100.0 * clampf(lean_ratio, 0.0, 1.0)
	_bars["Lean"].modulate = Color(1, 0.35, 0.3) if lean_ratio > 0.6 else Color.WHITE
	_route_bar.value = sim.progress() * 100.0
	var gap := sim.gap()
	var hint := "good"
	if gap < ParadeSim.FLOW_GAP.x:
		hint = "too close!"
	elif gap > ParadeSim.FLOW_GAP.y:
		hint = "falling behind"
	var psi := PackedStringArray()
	for i in 4:
		psi.append(str(roundi(sim.tires[i] * shop.rated_psi())))
	_readout.text = "Hype %d\nSpeed %d km/h\nGap ahead %.0f m (%s)\nLeaning %s\nTires %s psi%s\nView: %s (C)" % [sim.hype, roundi(sim.speed * 3.6), gap, hint,
		"right" if sim.lean > 3.0 else "left" if sim.lean < -3.0 else "level", " ".join(psi), "  FLAT!" if sim.flats() > 0 else "", VIEWS[_view]]
	if _state != "drive":
		_alert.text = ""
		return
	var lines: PackedStringArray = []
	for e in sim.events:
		lines.append(e.text)
	if sim.corner_ahead() > 0.0 and sim.route.sample(sim.s).curv == 0.0:
		lines.append("Corner ahead! Slow down")
	if sim.gust_ahead() != 0.0:
		lines.append("Crosswind ahead from the %s!" % ("left" if sim.gust_ahead() > 0 else "right"))
	for hole in sim.potholes:
		var ahead: float = hole.s - sim.s
		if ahead > 0.0 and ahead < 14.0 and absf(hole.x - sim.x) < ParadeSim.WHEEL_X + hole.r + 0.4:
			lines.append("Pothole ahead on your %s!" % ("right" if hole.x > sim.x else "left"))
			break
	if sim.in_judge_zone():
		lines.append("JUDGES! Hold %s to perform" % Keys.key_name("perform"))
	elif sim.judge_s.any(func(js: float) -> bool: return js - sim.s > 0.0 and js - sim.s < 30.0):
		lines.append("Judges' stand ahead")
	_alert.text = "\n".join(lines)


func _finish() -> void:
	_state = "ending"
	_clock = 0.0
	_capture_mouse(false)
	for i in _judges.size():
		if not _judges[i].shown and sim.s > sim.judge_s[i] - ParadeSim.JUDGE_REACH:
			_show_cards(i)
	if _music:
		create_tween().tween_property(_music, "volume_db", -40.0, 2.5)
	if sim.wiped_out:
		_big.text = "BREAKDOWN!"
		Sfx.play("wipeout")
		crowd.shock = 2.0
		var side := signf(sim.lean) if sim.lean != 0.0 else 1.0
		# The deck sags onto one side; the float never rolls over.
		_wipe_tween = create_tween()
		_wipe_tween.tween_property(body, "rotation:z", -side * 0.22, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_wipe_tween.parallel().tween_property(body, "position:y", body.position.y - 0.15, 0.5)
		for node: Node3D in _props.values():
			if node.visible:
				_drop_prop(node)
	else:
		_big.text = "FINISH!"
		Sfx.play("fanfare")
		Sfx.play("cheer")
		crowd.hype_level = 1.0


func _show_results() -> void:
	_big.text = ""
	for child in _results.get_children():
		child.queue_free()
	var design := JudgeScore.rate(shop.grid, shop.covered, shop.float_chassis)
	var design_total := 0
	for key: String in design:
		design_total += design[key]
	var stand_scores: PackedStringArray = []
	for i in sim.judge_hype.size():
		stand_scores.append(str(clampi(roundi(sim.judge_hype[i] / 5.0) + 3, 1, 10)) if _judges[i].shown else "-")
	var total := design_total * 15 + sim.final_score()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150 + shop.seasons
	var board: Array = []
	for rival in rivals:
		board.append([rival[0], rng.randi_range(420, 980) + shop.seasons * 60 + rival_level * 220])
	board.append([("%s - %s (you)" % [shop.team_name.to_upper(), shop.karosa_name]) if shop.karosa_name != "" else "%s (you)" % Maps.info().short, total])
	board.sort_custom(func(a: Array, c: Array) -> bool: return a[1] > c[1])
	_place = 1 + board.find(board.filter(func(row: Array) -> bool: return row[0].ends_with("(you)"))[0])
	_prize = Workshop.prize(_place, design_total) if not sim.wiped_out else 50
	shop.money += _prize
	# The cart goes home the way it finished: worn, and with any flats.
	shop.condition = sim.integrity
	for i in 4:
		shop.tires[i] = sim.tires[i]
		shop.punctured[i] = sim.punctured[i]
	shop.best_place = _place if shop.best_place == 0 else mini(shop.best_place, _place)
	if _place == 1 and not sim.wiped_out:
		# The other barangays go home and build bigger floats.
		shop.parade_wins += 1
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.theme = Fonts.theme()
	_results.add_child(box)
	box.add_child(Hud.title_label("BREAKDOWN!" if sim.wiped_out else ["1st place! Kampeon!", "2nd place!", "3rd place!", "4th place", "5th place"][_place - 1], 44))
	var body_text := Hud.outlined(Label.new(), 17)
	var lines := PackedStringArray()
	var judges := PackedStringArray()
	for key: String in design:
		judges.append("%s %d/10" % [key, design[key]])
	lines.append("Design judges:   " + "   ".join(judges))
	lines.append("Judges' stands:  %s" % "  |  ".join(stand_scores))
	lines.append("Parade:  hype %d   integrity %d%%   flow %d%%   potholes hit %d" % [sim.hype, sim.integrity, sim.average_flow(), sim.potholes_hit])
	lines.append("")
	lines.append("TOTAL SCORE  %d" % total)
	lines.append("")
	for i in board.size():
		lines.append("%d.  %s   %d" % [i + 1, board[i][0], board[i][1]])
	lines.append("")
	lines.append("Prize: PHP %d   (you now have PHP %d)" % [_prize, shop.money])
	lines.append("Spend it at the junk shop, Fiesta Supply and the Dangwa Flower Shop,")
	lines.append("and repair your cart at the saw bench (condition %d%%)." % roundi(shop.condition))
	lines.append("Route: %s   %s   %s" % [twist.route_name, twist.time_name, {"clear": "Clear", "rain": "Rain", "flood": "Flood"}[twist.weather]])
	if _place == 1 and not sim.wiped_out:
		if shop.parade_wins == 1:
			# The end of the family story.
			lines.append("Tatay is in the crowd, waving his cap. \"Anak... that's Bituin. You brought her back.\"")
			lines.append("Lola Ising is crying, Nanay is on the phone telling everyone. Lolo would be proud.")
		lines.append("The other barangays are going home to build bigger floats. Next fiesta will be tougher!")
	if shop.punctures() > 0:
		lines.append("You have %d punctured tire%s: Mang Dado at the vulcanizing shop can patch them." % [shop.punctures(), "" if shop.punctures() == 1 else "s"])
	body_text.text = "\n".join(lines)
	box.add_child(body_text)
	# The next fiesta starts now, so quitting from this screen keeps the prize.
	shop.new_season()
	RunState.save()
	for entry: Array in [["Next fiesta (keep your karosa and pesos)", func() -> void:
				get_tree().change_scene_to_file("res://scenes/world/world.tscn")],
			["Main menu", func() -> void:
				get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.custom_minimum_size.x = 460
		button.pressed.connect(entry[1])
		button.focus_mode = Control.FOCUS_NONE
		box.add_child(button)
	_results.visible = true
	Sfx.play("cash")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
