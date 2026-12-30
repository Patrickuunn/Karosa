class_name Hud
extends CanvasLayer
## On-screen interface for free roam: clock, hotbar, prompts, map and pause.

signal resumed
signal quit_to_menu

var prompt := Label.new()
var message := Label.new()
var clock := Label.new()
var objective := Label.new()
var stats := Label.new()
var help := Label.new()
var crosshair := Control.new()
var progress := ProgressBar.new()
var hotbar := HBoxContainer.new()
var fade := ColorRect.new()
var title := Label.new()
var pause := PanelContainer.new()
var map: TownMap
var _message_time := 0.0
var _prompt_flash := 0.0
var _shake := 0.0


static func panel_style(color := Color(0.05, 0.06, 0.1, 0.72), radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func outlined(label: Label, size := 18) -> Label:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top_left := PanelContainer.new()
	top_left.add_theme_stylebox_override("panel", panel_style())
	top_left.position = Vector2(14, 12)
	root.add_child(top_left)
	var column := VBoxContainer.new()
	top_left.add_child(column)
	column.add_child(outlined(clock, 22))
	column.add_child(outlined(objective, 16))
	objective.add_theme_color_override("font_color", Color(1, 0.88, 0.45))

	var top_right := PanelContainer.new()
	top_right.add_theme_stylebox_override("panel", panel_style())
	top_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_right.offset_top = 12
	top_right.offset_right = -14
	root.add_child(top_right)
	top_right.add_child(outlined(stats, 16))

	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(func() -> void:
		crosshair.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.6))
		crosshair.draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1, 0.95)))
	root.add_child(crosshair)

	for entry: Array in [[prompt, 40.0], [message, 0.0]]:
		var label: Label = entry[0]
		outlined(label, 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if label == message else Control.PRESET_CENTER)
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.offset_top = 90.0 if label == message else entry[1]
		root.add_child(label)
	message.add_theme_font_size_override("font_size", 22)
	message.add_theme_color_override("font_color", Color(1, 0.95, 0.8))

	progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	progress.custom_minimum_size = Vector2(220, 14)
	progress.offset_left = -110
	progress.offset_top = 24
	progress.show_percentage = false
	progress.visible = false
	var fill := panel_style(Color(1.0, 0.75, 0.2), 6)
	progress.add_theme_stylebox_override("fill", fill)
	progress.add_theme_stylebox_override("background", panel_style(Color(0, 0, 0, 0.6), 6))
	root.add_child(progress)

	hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar.offset_top = -86
	hotbar.add_theme_constant_override("separation", 6)
	root.add_child(hotbar)

	outlined(help, 15)
	help.text = "WASD walk   Mouse / arrow keys look   Shift run   Space jump\nE use (hold to saw, paint and drill)   R unscrew   F wheels   G ride cart\n1-5 or wheel: pick item   Q drop   M map   P skip to parade   Esc pause   H hide help"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_left = 14
	help.offset_bottom = -12
	help.modulate = Color(1, 1, 1, 0.8)
	root.add_child(help)

	map = TownMap.new()
	map.visible = false
	map.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(map)

	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	root.add_child(fade)
	outlined(title, 42)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.grow_vertical = Control.GROW_DIRECTION_BOTH
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate.a = 0.0
	root.add_child(title)
	_build_pause(root)


func _build_pause(root: Control) -> void:
	pause.add_theme_stylebox_override("panel", panel_style(Color(0.08, 0.06, 0.12, 0.92), 16))
	pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause.visible = false
	pause.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(pause)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	pause.add_child(box)
	var heading := outlined(Label.new(), 34)
	heading.text = "Paused"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	for entry: Array in [["Resume", func() -> void: resumed.emit()], ["Main menu", func() -> void: quit_to_menu.emit()],
			["Quit game", func() -> void: get_tree().quit()]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.pressed.connect(entry[1])
		box.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if pause.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		resumed.emit()


func _process(delta: float) -> void:
	_message_time -= delta
	message.modulate.a = clampf(_message_time, 0.0, 1.0)
	_prompt_flash = maxf(_prompt_flash - delta, 0.0)
	_shake = maxf(_shake - delta * 3.0, 0.0)
	hotbar.position.x += sin(Time.get_ticks_msec() * 0.06) * _shake * 6.0
	if _prompt_flash > 0.0:
		prompt.modulate = Color(1, 0.35, 0.3) if fmod(_prompt_flash, 0.3) > 0.15 else Color(1, 0.8, 0.8)
	else:
		prompt.modulate = Color.WHITE


func say(text: String, seconds := 4.5) -> void:
	message.text = text
	_message_time = seconds


func set_prompt(text: String, warn := false) -> void:
	prompt.text = text
	if warn and _prompt_flash <= 0.0:
		prompt.modulate = Color(1, 0.6, 0.5)


func flash_warning(text: String) -> void:
	prompt.text = text
	_prompt_flash = 1.2
	_shake = 1.0
	say(text, 2.5)


func set_progress(value: float) -> void:
	progress.visible = value > 0.0
	progress.value = value * 100.0


func update_hotbar(shop: Workshop) -> void:
	for child in hotbar.get_children():
		child.queue_free()
	for i in Workshop.BACKPACK_SIZE:
		var slot := PanelContainer.new()
		var selected := i == shop.selected and i < shop.backpack.size()
		slot.add_theme_stylebox_override("panel", panel_style(Color(0.95, 0.7, 0.2, 0.85) if selected else Color(0.05, 0.06, 0.1, 0.7), 8))
		slot.custom_minimum_size = Vector2(118, 64)
		var label := outlined(Label.new(), 13)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if i < shop.backpack.size():
			var item := shop.backpack[i]
			var state: String = ["raw", "sawn", "painted"][item.state]
			if shop.is_upgrade(item):
				state = "upgrade"
			var paint := Catalog.paint_name(item.tint) if item.state == SlotGrid.State.PAINTED_LIT else ""
			label.text = "%d  %s\n%s %s" % [i + 1, item.scrap.display_name, state, paint]
		else:
			label.text = "%d\n-" % (i + 1)
			label.modulate = Color(1, 1, 1, 0.5)
		slot.add_child(label)
		hotbar.add_child(slot)
	hotbar.position.x = 0.0


## Fades to black, calls the action, then fades back with an optional title.
func fade_through(action: Callable, card := "", hold := 1.6) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.6)
	tween.tween_callback(action)
	if card != "":
		title.text = card
		tween.tween_property(title, "modulate:a", 1.0, 0.4)
		tween.tween_interval(hold)
		tween.tween_property(title, "modulate:a", 0.0, 0.4)
	tween.tween_property(fade, "modulate:a", 0.0, 0.7)


func show_pause(on: bool) -> void:
	pause.visible = on


## A simple overhead map of the barangay.
class TownMap extends Control:
	var player_pos := Vector3.ZERO
	var player_yaw := 0.0
	var cart_pos := Vector3.ZERO
	var scraps: PackedVector3Array = []
	const SCALE := 2.4

	func _init() -> void:
		custom_minimum_size = Vector2(520, 520)
		position = Vector2(-260, -260)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _to_map(p: Vector3) -> Vector2:
		return Vector2(260, 260) + Vector2(p.x, p.z) * SCALE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.35, 0.2, 0.92))
		for c: float in Town.STREETS:
			draw_rect(Rect2(_to_map(Vector3(c - Town.ROAD_HALF, 0, -Town.EXTENT)), Vector2(Town.ROAD_HALF * 2, Town.EXTENT * 2) * SCALE), Color(0.3, 0.3, 0.32))
			draw_rect(Rect2(_to_map(Vector3(-Town.EXTENT, 0, c - Town.ROAD_HALF)), Vector2(Town.EXTENT * 2, Town.ROAD_HALF * 2) * SCALE), Color(0.3, 0.3, 0.32))
		var font := ThemeDB.fallback_font
		for entry: Array in [[Town.HOUSE, "Home", Color(1, 0.85, 0.3)], [Vector3(-35, 0, -36), "Plaza", Color(0.6, 0.85, 1)],
				[Vector3(38, 0, -14), "Junk shop", Color(0.9, 0.7, 0.5)], [Vector3(58, 0, -12), "Vulcanizing", Color(0.9, 0.7, 0.5)],
				[Vector3(-12, 0, -53), "Karinderya", Color(1, 0.6, 0.6)], [Vector3(-12, 0, -15), "Tindahan", Color(1, 0.6, 0.6)]]:
			var p := _to_map(entry[0])
			draw_circle(p, 6, entry[2])
			draw_string(font, p + Vector2(8, 5), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		for s in scraps:
			draw_circle(_to_map(s), 2.5, Color(1, 1, 0.6, 0.7))
		draw_rect(Rect2(_to_map(cart_pos) - Vector2(4, 4), Vector2(8, 8)), Color(0.9, 0.5, 0.2))
		var p := _to_map(player_pos)
		var f := Vector2(-sin(player_yaw), -cos(player_yaw))
		draw_colored_polygon(PackedVector2Array([p + f * 10, p + f.rotated(2.5) * 7, p + f.rotated(-2.5) * 7]), Color(0.3, 0.8, 1.0))
		draw_string(font, Vector2(12, 24), "Barangay Karosa  (M to close)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
