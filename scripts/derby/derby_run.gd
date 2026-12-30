extends Node3D
## Soapbox Derby: your default save's karosa races down a hill road on
## gravity alone, against the clock and three rival barangays. Unlocked
## from the main menu once that karosa is parade-ready. The race never
## changes your save; only your best time is kept.

const VIEWS := ["Chase", "First person", "Side"]
const COUNTDOWN := 3.6

var sim: DerbySim
var shop: Workshop
var rig := Node3D.new()
var camera := Camera3D.new()
var sky: DayNight
var rivals: Array[Dictionary] = []
var _body: Node3D
var _driver: Node3D
var _crank: Node3D
var _spin: Node3D
var _state := "countdown"
var _clock := 0.0
var _view := 0
var _steer := 0.0
var _steer_input := 0.0
var _rear_angle := 0.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _cam_pos := Vector3.ZERO
var _last_count := 4
var _last_bales := 0
var _ui := CanvasLayer.new()
var _readout := Label.new()
var _alert := Label.new()
var _big := Label.new()
var _bar := ProgressBar.new()
var _results := PanelContainer.new()
var _pause := PanelContainer.new()
var _new_best := false


func _ready() -> void:
	Settings.load_once()
	Sfx.setup(self)
	get_tree().paused = false
	var data := SaveGame.read(0)
	var chassis: ChassisDef = load("res://data/chassis/starter.tres")
	shop = Workshop.from_dict(data.get("shop", {}), chassis) if data.has("shop") else Workshop.new(SlotGrid.new(chassis))
	var stats := StatCalculator.calculate(shop.grid, Catalog.SYNERGIES)
	sim = DerbySim.new({"mass": stats.total_mass, "height": stats.height, "covered": shop.covered, "wheel_level": shop.wheel_level,
		"tires": shop.tires, "condition": shop.condition})
	rivals = DerbySim.rival_times()
	sky = DayNight.new()
	sky.lamps = []
	sky.hour = 15.5
	add_child(sky)
	sky.focus = rig
	_build_course()
	_build_cart()
	add_child(camera)
	camera.current = true
	camera.far = 700.0
	_build_ui()
	_place_cart(0.0)
	_camera(0.0, true)
	Sfx.music("day")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Building the hill ---

func _basis_at(at_s: float) -> Basis:
	var sample := sim.route.sample(at_s)
	return Basis(Vector3.UP, sample.yaw) * Basis(Vector3.RIGHT, -atan(sim.slope_at(at_s)))


func _build_course() -> void:
	var b := StaticBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var root := Node3D.new()
	root.name = "Course"
	add_child(root)
	var at := -20.0
	while at < sim.route.length + 30.0:
		var sample := sim.route.sample(at)
		var p: Vector3 = sample.pos
		p.y = sim.height_at(at)
		var xf := Transform3D(_basis_at(at), p)
		b.box(Transform3D(xf.basis, xf * Vector3(0, -0.6, 0)), Vector3(90.0, 1.0, 3.4), Mats.world("grass"), Color(0.85, 0.95, 0.8))
		b.box(Transform3D(xf.basis, xf * Vector3(0, -0.08, 0)), Vector3(DerbySim.LANE_HALF * 2.0 + 1.6, 0.16, 3.2), Mats.world("asphalt"))
		if int(at / 3.0) % 3 == 0:
			b.box(Transform3D(xf.basis, xf * Vector3(0, 0.005, 0)), Vector3(0.14, 0.02, 1.6), Mats.world("plain"), Color(0.95, 0.95, 0.9))
		at += 3.0
	# Hay bales line both sides; trees and the odd kubo further out.
	at = 4.0
	while at < sim.finish_s:
		var sample := sim.route.sample(at)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = sample.pos + sample.right * side * (DerbySim.LANE_HALF + 0.75)
			p.y = sim.height_at(at)
			b.box(Transform3D(_basis_at(at), p + Vector3(0, 0.3, 0)), Vector3(0.8, 0.6, 1.3), Mats.world("fabric"), Color(0.95, 0.82, 0.45))
		if rng.randf() < 0.45:
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var p: Vector3 = sample.pos + sample.right * side * rng.randf_range(9.0, 34.0)
			p.y = sim.height_at(at) - 0.2
			var trunk := rng.randf_range(4.0, 7.0)
			b.cylinder(Transform3D(Basis(), p + Vector3(0, trunk / 2.0, 0)), 0.18, 0.13, trunk, Mats.world("bark"), Color.WHITE, 6)
			b.sphere(p + Vector3(0, trunk, 0), Vector3(1.8, 1.3, 1.8), Mats.world("foliage"), Color(0.5, 0.75, 0.4).darkened(rng.randf() * 0.25), 3, 7)
		at += 2.6
	b.commit(root)
	# Start and finish arches with banners.
	for entry: Array in [[1.0, "SOAPBOX DERBY - BRGY. KAROSA", Color(0.15, 0.4, 0.8)], [sim.finish_s, "FINISH", Color(0.85, 0.15, 0.2)]]:
		var xf := Transform3D(Basis(Vector3.UP, sim.route.sample(entry[0]).yaw), sim.route.point(entry[0]) + Vector3(0, sim.height_at(entry[0]), 0))
		for side: float in [-1.0, 1.0]:
			MeshKit.box(root, Vector3(0.4, 5.0, 0.4), Mats.obj("wood", Color(0.95, 0.92, 0.85)), xf * Vector3(side * (DerbySim.LANE_HALF + 1.6), 2.5, 0))
		var banner := MeshKit.box(root, Vector3(DerbySim.LANE_HALF * 2.0 + 3.6, 1.1, 0.12), Mats.obj("fabric", entry[2]), xf * Vector3(0, 4.6, 0))
		banner.basis = xf.basis
		for face: float in [-1.0, 1.0]:
			var label := MeshKit.text(banner, entry[1], Vector3(0, 0, face * 0.08), 0.0065, Color(1, 0.92, 0.3), Vector3(0, 0.0 if face > 0 else PI, 0))
			label.outline_size = 10
	# A crowd at the start and at the finish.
	var crowd_rng := RandomNumberGenerator.new()
	crowd_rng.seed = 12
	for spot_s: float in [6.0, sim.finish_s - 6.0, sim.finish_s + 4.0]:
		var sample := sim.route.sample(spot_s)
		for k in 7:
			for side: float in [-1.0, 1.0]:
				var person := Person.create(crowd_rng, Person.Mood.CHEER if k % 2 == 0 else Person.Mood.WAVE, crowd_rng.randf() < 0.3)
				var p: Vector3 = sample.pos + sample.right * side * (DerbySim.LANE_HALF + 2.2 + crowd_rng.randf() * 1.5) + sample.forward * (k - 3) * 1.2
				p.y = sim.height_at(spot_s)
				person.place(p, atan2(side * sample.right.x, side * sample.right.z))
				person.excitement = 0.9
				add_child(person)


func _build_cart() -> void:
	add_child(rig)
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
	var number := MeshKit.box(_body.get_node("Body"), Vector3(0.6, 0.45, 0.04), Mats.obj("plain", Color(0.98, 0.98, 0.95)), Vector3(0, 0.55, -2.0 * MeshKit.chassis_scale(shop.chassis_level).y - 0.05))
	MeshKit.text(number, "7", Vector3(0, 0, -0.03), 0.008, Color(0.1, 0.1, 0.15), Vector3(0, PI, 0))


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
	for label: Label in [_alert, _big]:
		Hud.outlined(label, 26 if label == _alert else 72)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if label == _alert else Control.PRESET_CENTER)
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.grow_vertical = Control.GROW_DIRECTION_BOTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.offset_top = 40.0 if label == _alert else 0.0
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
	if _state == "results":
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
			if _clock > 2.5:
				_show_results()
	_place_cart(delta)
	_camera(delta)
	_update_ui()


## One frame of racing (tests drive this directly).
func race(delta: float, push: float, brake: float, steer: float) -> void:
	if _state == "countdown":
		_state = "race"
		_big.text = ""
	if _state != "race":
		return
	_steer_input = steer
	sim.step(delta, push, brake, steer)
	if sim.bales_hit > _last_bales:
		_last_bales = sim.bales_hit
		Sfx.play("thud", 0.0, 0.9)
		Sfx.play("rattle", -4.0)
	Sfx.loop("wind", sim.speed > 6.0, -30.0)
	Sfx.set_loop_volume("wind", lerpf(-30.0, -12.0, clampf(sim.speed / 18.0, 0.0, 1.0)))
	if sim.finished:
		_finish()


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
	lines.append("Your time: %s   (%.1f s racing + %.0f s hay bale penalties)" % [_time_text(sim.total_time()), sim.elapsed, sim.penalty])
	lines.append("Top speed %d km/h   Hay bales hit %d" % [roundi(sim.top_speed * 3.6), sim.bales_hit])
	lines.append("NEW BEST TIME!" if _new_best else "Best time: %s" % _time_text(Settings.derby_best))
	lines.append("")
	var board: Array = rivals.duplicate()
	board.append({"name": "BRGY. KAROSA (you)", "time": sim.total_time()})
	board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	for i in board.size():
		lines.append("%d.  %s   %s" % [i + 1, board[i].name, _time_text(board[i].time)])
	lines.append("")
	lines.append("Heavier karosas roll faster, tall ones catch the wind, soft tires drag.")
	lines.append("Brake before the bends, or you'll run wide into the hay.")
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
	# The deck shivers when sliding.
	_body.rotation.z = sin(sim.elapsed * 30.0) * 0.02 if sim.sliding else move_toward(_body.rotation.z, 0.0, delta)
	_spin.rotation.z = _steer * 3.0
	_crank.rotation.x = _rear_angle * shop.crank_ratio()
	MeshKit.pose_driver(_body, _driver, _crank, _spin, _steer)


func _camera(delta: float, snap := false) -> void:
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
	_readout.text = "SOAPBOX DERBY\nTime %s%s\nSpeed %d km/h\nTo beat: %s %s\nBest: %s\nView: %s (%s)" % [_time_text(sim.total_time()),
		"  (+%.0f s)" % sim.penalty if sim.penalty > 0.0 else "", roundi(sim.speed * 3.6), leader.name, _time_text(leader.time),
		_time_text(Settings.derby_best) if Settings.derby_best > 0.0 else "-", VIEWS[_view], Keys.key_name("camera")]
	if _state != "race":
		_alert.text = ""
		return
	var lines := PackedStringArray()
	for e in sim.events:
		lines.append(e.text)
	if sim.s < DerbySim.PUSH_DISTANCE:
		lines.append("Hold %s: your crew pushes you off!" % Keys.key_name("forward"))
	elif sim.speed > sim.safe_speed() * 1.05:
		lines.append("Bend ahead! Brake (%s)" % Keys.key_name("back"))
	_alert.text = "\n".join(lines)
