class_name Story
extends CanvasLayer
## The family story at the start of a new game: why you have a karosa and
## why you want to win the parade. Slow camera shots around home with
## story cards. Left-click (or tap) for the next card, Backspace or the
## Skip button skips it all. `finished` fires at the end either way.

signal finished

## [title, text, camera eye, camera look] (positions around home).
const PAGES := [
	["Ang Karosa ni Lolo", "Long ago, Lolo Pedro built a karosa out of bamboo, an old door and the wheels of a bicycle.\nHe called her \"Bituin\", the star. In her very first fiesta, the whole barangay cheered.",
		Vector3(40, 9, 30), Vector3(31.5, 1, 14)],
	["Tatay and Nanay", "Years later Tatay and Nanay rebuilt Bituin together. Nanay sewed the banderitas,\nTatay painted every flower. They won the fiesta three years in a row.\nYou were small then, riding on Tatay's shoulders behind the karosa.",
		Vector3(24, 4, 6), Vector3(31.5, 1, 14)],
	["The storm", "Then the big typhoon came. The flood took the garage roof, the paint, the flowers.\nBituin was left in pieces under a tarpaulin, and the family had no money to fix her.",
		Vector3(36, 3, 20), Vector3(31.5, 0.5, 14)],
	["Tatay's letter", "Tatay went to work abroad to rebuild the house. Before he left, he wrote you a letter:\n\n\"Anak, the karosa is yours now. Build her again, piece by piece.\nAnd when I come home for the fiesta, I want to see Bituin in the parade.\"",
		Vector3(30, 2.2, 26), Vector3(33, 0.6, 28.8)],
	["This fiesta", "This year Tatay is finally coming home, on the day of the parade.\nLola Ising says the whole barangay remembers Bituin.\n\nFind scrap, fix the cart, earn your pesos, and win the fiesta. For Tatay. For the family.",
		Vector3(55, 18, -5), Vector3(31.5, 1, 14)],
]

var index := 0
var camera := Camera3D.new()
var _panel := PanelContainer.new()
var _title := Label.new()
var _text := Label.new()
var _hint := Label.new()
var _fade := ColorRect.new()
var _clock := 0.0
var _done := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade.color = Color(0, 0, 0, 0.35)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	var style := Hud.panel_style(Color(0.96, 0.93, 0.84, 0.95), 8)
	style.border_color = Color(0.55, 0.45, 0.3)
	style.set_border_width_all(3)
	for side in ["left", "right", "top", "bottom"]:
		style.set("content_margin_" + side, 24.0)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.theme = Fonts.theme()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -40
	add_child(_panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 860
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_title.add_theme_font_override("font", Fonts.display())
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_color", Color(0.55, 0.1, 0.12))
	box.add_child(_title)
	_text.add_theme_font_size_override("font_size", 19)
	_text.add_theme_color_override("font_color", Color(0.12, 0.1, 0.18))
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.35, 0.3, 0.3))
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.text = "Click or tap: next   |   %s: skip the story" % Keys.key_name("tutorial_skip")
	row.add_child(_hint)
	var next := Button.new()
	next.name = "Next"
	next.text = "Next"
	next.pressed.connect(next_page)
	row.add_child(next)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "Skip story"
	skip.pressed.connect(finish)
	row.add_child(skip)
	Sfx.cue("transition", -4.0)
	_show()


## Called once the story is in the scene: its camera takes over.
func start(world: Node3D) -> void:
	world.add_child(camera)
	camera.fov = 65.0
	camera.current = true
	_show()


func _show() -> void:
	var page: Array = PAGES[index]
	_title.text = "%s   (%d/%d)" % [page[0], index + 1, PAGES.size()]
	_text.text = page[1]
	_clock = 0.0
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	_clock += delta
	if not camera.is_inside_tree():
		return
	# A slow drift past the scene on each card.
	var page: Array = PAGES[index]
	var eye: Vector3 = page[2]
	var look: Vector3 = page[3]
	var drift := (eye - look).cross(Vector3.UP).normalized() * _clock * 0.35
	camera.global_position = eye + drift + Vector3(0, -_clock * 0.05, 0)
	camera.look_at(look)


func next_page() -> void:
	if _done:
		return
	index += 1
	if index >= PAGES.size():
		finish()
	else:
		Sfx.play("click", -8.0, 0.8)
		_show()


func finish() -> void:
	if _done:
		return
	_done = true
	Settings.story_seen = true
	Settings.save()
	Sfx.stop_cue(1.0)
	camera.queue_free()
	finished.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if Keys.is_event(event, "tutorial_skip"):
		get_viewport().set_input_as_handled()
		finish()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		next_page()
