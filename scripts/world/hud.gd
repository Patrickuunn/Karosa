class_name Hud
extends CanvasLayer
## On-screen interface for free roam: clock, money, hotbar, prompts,
## minimap and big map, key binds overlay and the pause menu.

signal resumed
signal quit_to_menu
signal unstuck_pressed
signal restart_confirmed
signal save_pressed
signal quit_game
## Esc, which must work even while the game is paused.
signal escape_pressed
signal players_pressed

var prompt := Label.new()
var message := Label.new()
## Dark bubbles behind the prompt and messages so they read on any background.
var prompt_bubble := PanelContainer.new()
var message_bubble := PanelContainer.new()
var clock := Label.new()
var objective := Label.new()
var money := Label.new()
var stats := Label.new()
var condition_bar := ProgressBar.new()
var condition_label := Label.new()
var binds_hint := Label.new()
var binds := PanelContainer.new()
var binds_text := Label.new()
var crosshair := Control.new()
var progress := ProgressBar.new()
var hotbar := HBoxContainer.new()
var fade := ColorRect.new()
var hurt := ColorRect.new()
var title := Label.new()
var pause := PanelContainer.new()
var confirm := PanelContainer.new()
var controls: ControlsMenu
var settings: SettingsPanel
var popups: Popups
## Above 0 after a sleepless night: the screen pulses.
var dizzy := 0.0
var _haze := ColorRect.new()
var minimap: TownMap
var compass := Control.new()
var compass_label := Label.new()
var carry := Label.new()
## Home arrow state, set by the world every frame.
var home_angle := 0.0
var home_distance := 0.0
var map: TownMap
## The info panels (top left and top right, not the minimap). When
## folded, only a one-line summary shows. Toggled with Tab.
var _info_left: PanelContainer
var _info_right: PanelContainer
var _left_detail: Array[Control] = []
var compact_line := Label.new()
var _right_tab := Label.new()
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


## Big title in the fiesta font with a red outline.
static func title_label(text: String, size := 42) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Fonts.display())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1, 0.86, 0.3))
	label.add_theme_constant_override("outline_size", maxi(8, floori(size / 5.0)))
	label.add_theme_color_override("font_outline_color", Color(0.5, 0.05, 0.1))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	return label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Fonts.theme()
	add_child(root)
	hurt.color = Color(0.9, 0.1, 0.05, 0.0)
	hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt)
	_haze.color = Color(0.35, 0.15, 0.5, 0.0)
	_haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_haze)

	var top_left := PanelContainer.new()
	top_left.add_theme_stylebox_override("panel", panel_style())
	top_left.position = Vector2(14, 12)
	root.add_child(top_left)
	_info_left = top_left
	var column := VBoxContainer.new()
	top_left.add_child(column)
	column.add_child(outlined(clock, 22))
	column.add_child(outlined(money, 20))
	money.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55))
	column.add_child(outlined(objective, 16))
	column.add_child(outlined(carry, 15))
	column.add_child(outlined(compact_line, 14))
	compact_line.modulate = Color(1, 1, 1, 0.75)
	_left_detail = [objective, carry]
	carry.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	objective.add_theme_color_override("font_color", Color(1, 0.88, 0.45))

	var right := VBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_top = 12
	right.offset_right = -14
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	minimap = TownMap.new(true)
	# Square, at its own size, on the right edge.
	minimap.size_flags_horizontal = Control.SIZE_SHRINK_END
	minimap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(minimap)
	var top_right := PanelContainer.new()
	top_right.add_theme_stylebox_override("panel", panel_style())
	top_right.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(top_right)
	_info_right = top_right
	outlined(_right_tab, 14)
	_right_tab.size_flags_horizontal = Control.SIZE_SHRINK_END
	_right_tab.modulate = Color(1, 1, 1, 0.75)
	right.add_child(_right_tab)
	var stats_box := VBoxContainer.new()
	top_right.add_child(stats_box)
	stats_box.add_child(outlined(stats, 15))
	stats_box.add_child(outlined(condition_label, 15))
	condition_bar.custom_minimum_size = Vector2(200, 12)
	condition_bar.show_percentage = false
	condition_bar.add_theme_stylebox_override("background", panel_style(Color(0, 0, 0, 0.5), 5))
	condition_bar.add_theme_stylebox_override("fill", panel_style(Color(0.4, 0.85, 0.4), 5))
	stats_box.add_child(condition_bar)

	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(func() -> void:
		crosshair.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.6))
		crosshair.draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1, 0.95)))
	root.add_child(crosshair)

	# Arrow at the top of the screen pointing to your house.
	compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compass.offset_top = 46
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.visible = false
	compass.draw.connect(func() -> void:
		var r := 26.0
		compass.draw_circle(Vector2.ZERO, r + 6.0, Color(0.05, 0.06, 0.1, 0.7))
		var dir := Vector2(sin(home_angle), -cos(home_angle))
		var tip := dir * r
		compass.draw_colored_polygon(PackedVector2Array([tip, -dir * 8.0 + dir.orthogonal() * 12.0, -dir * 2.0, -dir * 8.0 - dir.orthogonal() * 12.0]), Color(1, 0.85, 0.3))
		compass.draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 32, Color(1, 0.85, 0.3, 0.9), 2.0))
	root.add_child(compass)
	outlined(compass_label, 16)
	compass_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compass_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass_label.offset_top = 82
	compass_label.visible = false
	root.add_child(compass_label)

	for pair: Array in [[prompt_bubble, prompt], [message_bubble, message]]:
		var bubble: PanelContainer = pair[0]
		var label: Label = pair[1]
		outlined(label, 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 4)
		var style := panel_style(Color(0.04, 0.04, 0.08, 0.78), 12)
		style.border_color = Color(1, 0.85, 0.3, 0.55) if bubble == message_bubble else Color(1, 1, 1, 0.18)
		style.set_border_width_all(2)
		style.content_margin_left = 16
		style.content_margin_right = 16
		bubble.add_theme_stylebox_override("panel", style)
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.visible = false
		bubble.add_child(label)
		root.add_child(bubble)
	message.add_theme_font_size_override("font_size", 21)
	message.add_theme_color_override("font_color", Color(1, 0.95, 0.8))

	progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	progress.custom_minimum_size = Vector2(220, 14)
	progress.offset_left = -110
	progress.offset_top = 24
	progress.show_percentage = false
	progress.visible = false
	progress.add_theme_stylebox_override("fill", panel_style(Color(1.0, 0.75, 0.2), 6))
	progress.add_theme_stylebox_override("background", panel_style(Color(0, 0, 0, 0.6), 6))
	root.add_child(progress)

	hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar.offset_top = -86
	hotbar.add_theme_constant_override("separation", 6)
	root.add_child(hotbar)

	outlined(binds_hint, 15)
	binds_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	binds_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	binds_hint.offset_left = 14
	binds_hint.offset_bottom = -12
	binds_hint.modulate = Color(1, 1, 1, 0.85)
	root.add_child(binds_hint)
	binds.add_theme_stylebox_override("panel", panel_style(Color(0.05, 0.05, 0.1, 0.88), 12))
	binds.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	binds.grow_vertical = Control.GROW_DIRECTION_BEGIN
	binds.offset_left = 14
	binds.offset_bottom = -40
	binds.visible = false
	binds.add_child(outlined(binds_text, 15))
	root.add_child(binds)
	refresh_binds()

	map = TownMap.new(false)
	map.visible = false
	map.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(map)

	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	root.add_child(fade)
	var card := title_label("", 46)
	title.queue_free()
	title = card
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.grow_vertical = Control.GROW_DIRECTION_BOTH
	title.modulate.a = 0.0
	root.add_child(title)
	_build_pause(root)
	set_compact(Settings.hud_compact)


## Folds the info panels to one line each (the minimap stays), or opens them.
func set_compact(on: bool) -> void:
	Settings.hud_compact = on
	for node in _left_detail:
		node.visible = not on
	_info_right.visible = not on
	_right_tab.visible = on
	_right_tab.text = "%s: cart info" % Keys.hint("panels")
	compact_line.text = "%s: %s the info panels" % [Keys.hint("panels"), "open" if on else "fold"]
	_info_left.reset_size()


func is_compact() -> bool:
	return Settings.hud_compact


func _build_pause(root: Control) -> void:
	for panel: PanelContainer in [pause, confirm]:
		panel.add_theme_stylebox_override("panel", panel_style(Color(0.08, 0.06, 0.12, 0.94), 16))
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		panel.visible = false
		root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	pause.add_child(box)
	box.add_child(title_label("Paused", 40))
	controls = ControlsMenu.new()
	settings = SettingsPanel.new()
	for entry: Array in [
			["Resume", func() -> void: resumed.emit()],
			["Controls", func() -> void:
				pause.visible = false
				controls.visible = true],
			["Settings", func() -> void:
				pause.visible = false
				settings.visible = true],
			["Save game", func() -> void: save_pressed.emit()],
			["Players and money", func() -> void:
				resumed.emit()
				players_pressed.emit()],
			["Unstuck (brings your cart)", func() -> void: unstuck_pressed.emit()],
			["Restart from Day 1", func() -> void:
				pause.visible = false
				confirm.visible = true],
			["Main menu", func() -> void: quit_to_menu.emit()],
			["Quit game", func() -> void: quit_game.emit()]]:
		var button := MainMenu.fiesta_button(entry[0])
		button.name = entry[0].get_slice(" ", 0)
		button.pressed.connect(entry[1])
		box.add_child(button)
		if entry[0] == "Players and money":
			button.visible = Net.on()
	for panel: Control in [controls, settings]:
		panel.visible = false
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		root.add_child(panel)
		panel.closed.connect(func() -> void:
			pause.visible = true
			refresh_binds())
	# Restart confirmation (singleplayer only).
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 12)
	confirm.add_child(cbox)
	cbox.add_child(title_label("Restart everything?", 34))
	var warn := outlined(Label.new(), 18)
	warn.text = "Your cart, parts, money and days will be lost.\nYou start again on Day 1. This cannot be undone."
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cbox.add_child(warn)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	cbox.add_child(row)
	var yes := MainMenu.fiesta_button("Yes, restart")
	yes.name = "ConfirmRestart"
	yes.custom_minimum_size = Vector2(220, 50)
	yes.pressed.connect(func() -> void: restart_confirmed.emit())
	row.add_child(yes)
	var no := MainMenu.fiesta_button("Cancel")
	no.name = "CancelRestart"
	no.custom_minimum_size = Vector2(180, 50)
	no.pressed.connect(func() -> void:
		confirm.visible = false
		pause.visible = true)
	row.add_child(no)


func menu_open() -> bool:
	return pause.visible or confirm.visible or controls.visible or settings.visible or (popups != null and popups.is_open())


func refresh_binds() -> void:
	binds_hint.text = "Press %s to see key binds" % Keys.hint("binds")
	var lines: PackedStringArray = ["Key binds (change them in Pause > Controls)", ""]
	for row: Array in Keys.ACTIONS:
		lines.append("%-6s  %s" % [Keys.key_name(row[0]), row[1]])
	lines.append("%-6s  %s" % ["Mouse", "Look (arrow keys also work)"])
	lines.append("%-6s  %s" % ["1-5", "Choose a backpack item (or mouse wheel)"])
	lines.append("%-6s  %s" % ["Esc", "Pause"])
	binds_text.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		escape_pressed.emit()


func _process(delta: float) -> void:
	_message_time -= delta
	_haze.color.a = dizzy * (0.13 + 0.08 * sin(Time.get_ticks_msec() / 600.0))
	message_bubble.modulate.a = clampf(_message_time, 0.0, 1.0)
	message_bubble.visible = _message_time > 0.0 and message.text != ""
	prompt_bubble.visible = prompt.text != ""
	# Keep both bubbles centred and sized to their text.
	var screen := get_viewport().get_visible_rect().size
	for bubble: PanelContainer in [prompt_bubble, message_bubble]:
		if bubble.visible:
			bubble.size = bubble.get_combined_minimum_size()
	prompt_bubble.position = Vector2((screen.x - prompt_bubble.size.x) / 2.0, screen.y / 2.0 + 34.0)
	message_bubble.position = Vector2((screen.x - message_bubble.size.x) / 2.0, 96.0)
	_prompt_flash = maxf(_prompt_flash - delta, 0.0)
	_shake = maxf(_shake - delta * 3.0, 0.0)
	hotbar.modulate = Color(1, 1.0 - _shake * 0.6, 1.0 - _shake * 0.6)
	hurt.color.a = maxf(hurt.color.a - delta * 0.8, 0.0)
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


## Red flash at the screen edges when the cart takes damage.
func flash_damage(strength := 0.35) -> void:
	hurt.color = Color(0.9, 0.1, 0.05, clampf(strength, 0.0, 0.5))


## A pale flash for a jumpscare.
func scare_flash() -> void:
	hurt.color = Color(0.95, 0.95, 1.0, 0.75)


func set_condition(value: float) -> void:
	condition_bar.value = value
	condition_label.text = "Cart condition %d%%%s" % [roundi(value), "  (repair at the saw bench)" if value < 70.0 else ""]
	var fill := condition_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color(0.4, 0.85, 0.4) if value > 60.0 else Color(1.0, 0.75, 0.2) if value > 30.0 else Color(0.95, 0.25, 0.2)


func set_home_arrow(on: bool, angle: float, distance: float, goal := "") -> void:
	compass.visible = on
	compass_label.visible = on
	if on:
		home_angle = angle
		home_distance = distance
		if goal != "":
			compass_label.text = "%s  %d m" % [goal, roundi(distance)]
		else:
			compass_label.text = "Home  %d m" % roundi(distance) if distance > 6.0 else "You're home!"
		compass.queue_redraw()


func set_progress(value: float) -> void:
	progress.visible = value > 0.0
	progress.value = value * 100.0


func update_hotbar(shop: Workshop) -> void:
	for child in hotbar.get_children():
		child.queue_free()
	var hands := PanelContainer.new()
	hands.name = "Hands"
	hands.add_theme_stylebox_override("panel", panel_style(Color(0.95, 0.7, 0.2, 0.85) if shop.bare_hands() else Color(0.05, 0.06, 0.1, 0.7), 8))
	hands.custom_minimum_size = Vector2(70, 64)
	var hands_label := outlined(Label.new(), 13)
	hands_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hands_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hands_label.text = "%s\nHands" % Keys.key_name("hands")
	hands.add_child(hands_label)
	hotbar.add_child(hands)
	for i in Workshop.BACKPACK_SIZE:
		var slot := PanelContainer.new()
		var selected := i == shop.selected and i < shop.backpack.size()
		slot.add_theme_stylebox_override("panel", panel_style(Color(0.95, 0.7, 0.2, 0.85) if selected else Color(0.05, 0.06, 0.1, 0.7), 8))
		slot.custom_minimum_size = Vector2(122, 64)
		var label := outlined(Label.new(), 13)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if i < shop.backpack.size():
			var item := shop.backpack[i]
			var state: String = ["raw", "sawn", "painted"][item.state]
			if shop.is_upgrade(item):
				state = "upgrade"
			elif shop.is_recyclable(item):
				state = "sell: PHP %d" % item.scrap.sell_value
			elif item.scrap.shop != &"":
				state = "ready"
			var paint := Catalog.paint_name(item.tint) if item.state == SlotGrid.State.PAINTED_LIT else ""
			label.text = "%d  %s\n%s %s" % [i + 1, item.scrap.display_name, state, paint]
		else:
			label.text = "%d\n-" % (i + 1)
			label.modulate = Color(1, 1, 1, 0.5)
		slot.add_child(label)
		hotbar.add_child(slot)


## Fades to black, calls the action, then fades back with an optional title.
## The background music goes quiet for the whole transition.
func fade_through(action: Callable, card := "", hold := 1.6) -> void:
	var tween := create_tween()
	var reason := "fade%d" % tween.get_instance_id()
	Sfx.hold_music(reason, true)
	if card != "":
		Sfx.cue("transition", -2.0)
	tween.tween_property(fade, "modulate:a", 1.0, 0.6)
	tween.tween_callback(action)
	if card != "":
		title.text = card
		title.scale = Vector2.ONE * 0.9
		tween.tween_property(title, "modulate:a", 1.0, 0.4)
		tween.parallel().tween_property(title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(hold)
		tween.tween_property(title, "modulate:a", 0.0, 0.4)
	tween.tween_property(fade, "modulate:a", 0.0, 0.7)
	tween.tween_callback(func() -> void:
		if card != "":
			Sfx.stop_cue(1.0)
		Sfx.hold_music(reason, false))


func show_pause(on: bool) -> void:
	pause.visible = on
	if not on:
		confirm.visible = false
		controls.visible = false
		settings.visible = false


## The barangay map. The minimap follows the player; the big map shows
## everything, with coordinates. Both update every frame.
class TownMap extends Control:
	var player_pos := Vector3.ZERO
	var player_yaw := 0.0
	var cart_pos := Vector3.ZERO
	var scraps: PackedVector3Array = []
	## [position, label, colour, label offset]
	var places: Array = []
	var small := false
	## Day, afternoon, evening and night colours, set by the world.
	var time_tint := Color.WHITE
	## Karosa job: the line along the streets and where it ends.
	var route := PackedVector3Array()
	var job := Vector3.INF
	var time_name := ""
	var _scale := 2.4

	func _init(is_small: bool) -> void:
		small = is_small
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		if small:
			custom_minimum_size = Vector2(200, 200)
			_scale = 1.3
		else:
			custom_minimum_size = Vector2(660, 660)
			position = Vector2(-330, -330)
			_scale = 660.0 / (Town.OUTER * 2.0 + 10.0)

	func _to_map(p: Vector3) -> Vector2:
		var centre := Vector2(player_pos.x, player_pos.z) if small else Vector2.ZERO
		return size / 2.0 + (Vector2(p.x, p.z) - centre) * _scale

	func _v(p: Vector2) -> Vector3:
		return Vector3(p.x, 0, p.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.22, 0.38, 0.2, 0.92) * Color(time_tint, 1.0))
		var road := Color(0.32, 0.32, 0.34) * Color(time_tint, 1.0)
		var width := maxf(Town.ROAD_HALF * 2.0 * _scale, 3.0)
		if Town.ring_path.size() > 1:
			var line := PackedVector2Array()
			for q in Town.ring_path:
				line.append(_to_map(_v(q)))
			line.append(line[0])
			draw_polyline(line, road, width)
		for c_line in Town.connectors:
			draw_line(_to_map(_v(c_line[0])), _to_map(_v(c_line[1])), road, width)
		for c: float in Town.STREETS:
			draw_rect(Rect2(_to_map(Vector3(c - Town.ROAD_HALF, 0, -Town.EXTENT)), Vector2(Town.ROAD_HALF * 2, Town.EXTENT * 2) * _scale), road)
			draw_rect(Rect2(_to_map(Vector3(-Town.EXTENT, 0, c - Town.ROAD_HALF)), Vector2(Town.EXTENT * 2, Town.ROAD_HALF * 2) * _scale), road)
		draw_rect(Rect2(_to_map(Vector3(-Town.EXTENT - 20, 0, 100.1)), Vector2(Town.EXTENT * 2 + 40, 1.8) * _scale), Color(0.3, 0.45, 0.5))
		var font := Fonts.body()
		for place: Array in places:
			var p := _to_map(place[0])
			draw_circle(p, 6 if not small else 4, place[2])
			var near: bool = Vector2(place[0].x - player_pos.x, place[0].z - player_pos.z).length() < 45.0
			if not small or near:
				var offset: Vector2 = place[3] if place.size() > 3 else Vector2(8, 5)
				var font_size := 13 if not small else 11
				var at := p + offset * (1.0 if not small else 0.8)
				# Keep the name inside the map: flip it to the other side of
				# the dot if it would run off an edge.
				var text_w := font.get_string_size(place[1], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				if at.x + text_w > size.x - 4.0:
					at.x = p.x - text_w - 6.0
				at.x = maxf(at.x, 4.0)
				at.y = clampf(at.y, font_size + 2.0, size.y - 22.0)
				draw_string(font, at, place[1], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
		if route.size() > 1:
			var way := PackedVector2Array()
			for q in route:
				way.append(_to_map(q))
			draw_polyline(way, Color(0.3, 1.0, 0.55, 0.9), 4.0 if not small else 3.0)
		if job != Vector3.INF:
			draw_circle(_to_map(job), 7.0, Color(0.3, 1.0, 0.55))
			draw_circle(_to_map(job), 3.0, Color(0.05, 0.2, 0.1))
		for s2 in scraps:
			draw_circle(_to_map(s2), 1.8 if not small else 2.0, Color(1, 1, 0.6, 0.75))
		draw_rect(Rect2(_to_map(cart_pos) - Vector2(4, 4), Vector2(8, 8)), Color(0.95, 0.5, 0.2))
		var home := _to_map(Town.HOUSE)
		if small and not Rect2(Vector2.ZERO, size).grow(-8).has_point(home):
			# Home is off the minimap: show an arrow on the edge.
			var dir := (home - size / 2.0).normalized()
			var edge := size / 2.0 + dir * (size.x / 2.0 - 12.0)
			draw_colored_polygon(PackedVector2Array([edge + dir * 9.0, edge + dir.orthogonal() * 7.0, edge - dir.orthogonal() * 7.0]), Color(1, 0.85, 0.3))
			draw_string(font, edge - dir * 18.0 - Vector2(14, -4), "Home", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.85, 0.3))
		var me := _to_map(player_pos)
		var f := Vector2(-sin(player_yaw), -cos(player_yaw))
		draw_colored_polygon(PackedVector2Array([me + f * 11, me + f.rotated(2.5) * 7, me + f.rotated(-2.5) * 7]), Color(0.3, 0.85, 1.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.85, 0.3, 0.9), false, 3.0)
		if time_name != "":
			var tag_w := font.get_string_size(time_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(font, Vector2(size.x - tag_w - 8, 16), time_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(time_tint.lerp(Color.WHITE, 0.6), 1.0))
		if small:
			draw_string(font, Vector2(6, size.y - 8), "N ^   %s: big map" % Keys.hint("map"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		else:
			draw_string(Fonts.display(), Vector2(14, 32), Maps.info().name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.86, 0.3))
			draw_string(font, Vector2(14, 54), "You are at (%d, %d)    Home is at (%d, %d)" % [player_pos.x, player_pos.z, Town.HOUSE.x, Town.HOUSE.z], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			draw_string(font, Vector2(14, size.y - 14), "You (blue)  Cart (orange)  Scrap (yellow)    %s arrow home    %s close" % [Keys.hint("guide"), Keys.hint("map")], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
