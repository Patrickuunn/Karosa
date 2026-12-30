class_name Tutorial
extends Node
## The first-day tour. The camera flies to each place in the barangay and
## a card explains what you can do there. Left-click goes to the next card;
## the "Skip tutorial" key (Backspace by default) ends the whole tour.

signal finished

var world: Node3D
var camera := Camera3D.new()
var index := -1
var steps: Array[Dictionary] = []
var _layer := CanvasLayer.new()
var _title: Label
var _body := Label.new()
var _hint := Label.new()
var _count := Label.new()
var _move: Tween
var _done := false


## Every card: title, text, where the camera is and what it looks at.
static func build_steps(days: int) -> Array[Dictionary]:
	var use := Keys.key_name("use")
	return [
		{"title": "Magandang umaga!", "eye": Vector3(31.6, 1.7, 27.4), "look": Vector3(35.0, 1.2, 25.0),
			"text": "You just woke up in your bed. The fiesta parade is in %d days, and Barangay Karosa needs a float.\nThis tour shows you every place in the barangay and what you can do there." % days},
		{"title": "Your karosa", "eye": Vector3(31.0, 6.5, 3.0), "look": Vector3(31.5, 0.8, 15.0),
			"text": "Your kariton waits on its pad in the yard. Hold %s on it to drill parts into its 32 spots: deck, walls, roof, mirrors\nand flower boxes on the sides. Hold %s to take the wheels off, %s to ride it. The big basket behind the seat carries deliveries." % [
				use, Keys.key_name("wheels"), Keys.key_name("ride")]},
		{"title": "Saw bench and paint", "eye": Vector3(27.5, 3.0, 10.5), "look": Vector3(23.3, 0.9, 15.5),
			"text": "Bring a raw scrap to the saw bench and hold %s to cut it (+25%% hype). Then hold %s at a paint bucket (+50%% hype, it glows at night).\nThe bench also repairs your cart for a few pesos." % [use, use]},
		{"title": "Savings board and repair stall", "eye": Vector3(33.0, 4.0, 3.5), "look": Vector3(34.0, 1.0, 14.0),
			"text": "The IPON board by your door shows what you're saving for: a bigger garage, then a roofed float chassis.\nAt the repair stall by the fence, neighbours queue with broken chairs and fans (8 AM to 6 PM). Hold %s to fix them for cash." % use},
		{"title": "Junk Shop ni Mang Berto", "eye": Vector3(40.0, 6.0, 5.0), "look": Vector3(40.0, 1.2, -12.0),
			"text": "Pick up bottles, cans and karton in your sako and sell them here by the kilo. He also buys old things (you confirm first).\nHis rack sells better parts, and with his sack you can buy scrap from the pile at the back for P%d a kilo." % Catalog.PILE_PRICE_PER_KG},
		{"title": "The junk hills", "eye": Vector3(22.0, 13.0, -20.0), "look": Vector3(34.0, 1.5, -38.0),
			"text": "Behind the junk yard: climb the hills and search. Everything up there is free, and it changes every day."},
		{"title": "Vulcanizing shop", "eye": Vector3(60.0, 5.0, 4.0), "look": Vector3(58.0, 1.0, -8.0),
			"text": "Mang Dado patches punctures and pumps your tires to the right pressure. Bring the cart with you.\nPotholes can puncture a tire; a flat drags you to one side. There's a free set of tricycle wheels lying nearby."},
		{"title": "Gulong & Mags Center", "eye": Vector3(54.0, 5.0, -4.0), "look": Vector3(54.0, 1.0, 11.0),
			"text": "Motorcycle and car wheels, mags, steering wheels, and the GEARS rack: bigger fixie gears raise your top speed\na step at a time (but you push off slower). Buy them, then hold %s on your cart to fit them." % use},
		{"title": "Fiesta Supply & Electronics", "eye": Vector3(-30.0, 5.0, -4.0), "look": Vector3(-30.0, 1.0, 11.0),
			"text": "LED lights, speakers, a horn, batteries for brownouts, a float body shell, solar panels and an e-bike motor that runs on them.\nFloods can break electrics: they sell waterproof versions, a seal kit, and repairs."},
		{"title": "Dangwa Flower Shop", "eye": Vector3(-44.0, 5.0, -4.0), "look": Vector3(-44.0, 1.0, 11.0),
			"text": "Fresh flowers every morning. Plant them in the flower boxes on the sides, or stack light things on the roof\nto make your karosa fully floral. The judges score flowers."},
		{"title": "Barangay hall", "eye": Vector3(-40.0, 6.0, -77.0), "look": Vector3(-40.0, 1.5, -62.0),
			"text": "File for a trisikad permit at the window (a fee of PHP 100 to 200) to carry passengers. Read the REQUESTS BOARD:\nnew jobs every morning. In floods it's the evacuation centre. Be home by 10 PM or the tanod takes you to the outpost."},
		{"title": "Bigasan at Yelo ni Aling Pacing", "eye": Vector3(-5.0, 6.0, 134.0), "look": Vector3(10.0, 1.5, 134.0),
			"text": "Down the south road past the rice fields. Park your cart here and Aling Pacing loads ice, water jugs or rice\ninto your basket for a sari-sari store. Nothing falls off = a bonus. Ice melts, so hurry!"},
		{"title": "Night market", "eye": Vector3(138.0, 6.0, 7.0), "look": Vector3(138.0, 1.5, -12.0),
			"text": "Out on the east road. On fiesta nights with no curfew the tiangge opens at 6 PM: sell things you've painted at your table."},
		{"title": "That's Barangay Karosa!", "eye": Vector3(30.0, 30.0, -10.0), "look": Vector3(30.0, 0.0, 20.0),
			"text": "%s shows every key, %s the big map. %s gets you unstuck and brings your cart to you (twice: home).\nDuring storms you may be asked to rescue a stranded neighbour: you can say no. Good luck at the fiesta!" % [
				Keys.key_name("binds"), Keys.key_name("map"), Keys.key_name("unstuck")]},
	]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera.fov = 70.0
	camera.far = 600.0
	world.add_child(camera)
	add_child(_layer)
	_layer.layer = 5
	var panel := PanelContainer.new()
	panel.name = "Card"
	panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.06, 0.05, 0.1, 0.9), 14))
	panel.theme = Fonts.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -24
	_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_title = Hud.title_label("", 32)
	box.add_child(_title)
	Hud.outlined(_body, 18)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_body)
	Hud.outlined(_hint, 15)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(1, 0.9, 0.6)
	box.add_child(_hint)
	Hud.outlined(_count, 13)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_count)
	camera.global_position = steps[0].eye if not steps.is_empty() else Vector3(30, 5, 20)
	camera.current = true
	next()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		next()
	elif Keys.is_event(event, "tutorial_skip"):
		get_viewport().set_input_as_handled()
		finish()
	elif event is InputEventKey or event is InputEventMouseButton:
		# Nothing else works during the tour.
		if not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()


## The next card (or the end of the tour).
func next() -> void:
	if _done:
		return
	index += 1
	if index >= steps.size():
		finish()
		return
	var step := steps[index]
	_title.text = step.title
	_body.text = step.text
	_hint.text = "Left-click: next   |   %s: skip the whole tutorial" % Keys.key_name("tutorial_skip")
	_count.text = "%d / %d" % [index + 1, steps.size()]
	Sfx.play("click", -6.0)
	if _move and _move.is_valid():
		_move.kill()
	var from_eye := camera.global_position
	var from_look := from_eye - camera.global_basis.z * 10.0
	var to_eye: Vector3 = step.eye
	var to_look: Vector3 = step.look
	_move = create_tween()
	_move.tween_method(func(t: float) -> void:
		var k := smoothstep(0.0, 1.0, t)
		camera.global_position = from_eye.lerp(to_eye, k)
		var look := from_look.lerp(to_look, k)
		if camera.global_position.distance_to(look) > 0.1:
			camera.look_at(look), 0.0, 1.0, 0.01 if index == 0 else 1.4)


func finish() -> void:
	if _done:
		return
	_done = true
	if _move and _move.is_valid():
		_move.kill()
	camera.queue_free()
	finished.emit()
	queue_free()
