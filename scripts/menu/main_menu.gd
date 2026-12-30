class_name MainMenu
extends Node3D
## Title screen over a slow flyover of the barangay at golden hour.

var _camera := Camera3D.new()
var _t := 0.0


static func fiesta_button(text: String, locked := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 54)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_font_override("font", Fonts.display())
	var colors := {"normal": Color(0.85, 0.15, 0.2), "hover": Color(1.0, 0.3, 0.3), "pressed": Color(0.65, 0.1, 0.15),
		"disabled": Color(0.25, 0.25, 0.3, 0.85), "focus": Color(1.0, 0.3, 0.3)}
	for state: String in colors:
		var style := Hud.panel_style(colors[state], 12)
		style.border_color = Color(1.0, 0.82, 0.2) if state != "disabled" else Color(0.5, 0.5, 0.55)
		style.set_border_width_all(3)
		if state == "focus":
			style.bg_color = Color(0, 0, 0, 0)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	button.add_theme_color_override("font_disabled_color", Color(0.7, 0.7, 0.75))
	button.add_theme_constant_override("outline_size", 5)
	button.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.05))
	if locked:
		button.disabled = true
		button.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	return button


func _ready() -> void:
	Settings.load_once()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Town.build(self)
	var sky := DayNight.new()
	sky.hour = 17.6
	add_child(sky)
	sky.focus = _camera
	sky.lamps = []
	add_child(_camera)
	_camera.current = true
	_camera.far = 600.0
	_build_ui()
	Sfx.setup(self)


func _process(delta: float) -> void:
	_t += delta
	var a := _t * 0.05
	_camera.global_position = Vector3(cos(a) * 55.0, 24.0 + sin(_t * 0.2) * 3.0, sin(a) * 55.0)
	_camera.look_at(Vector3(0, 2, 0))


func _centered(node: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH
	return node


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = Fonts.theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.1, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	var bunting := Control.new()
	bunting.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bunting.custom_minimum_size.y = 60
	bunting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bunting.draw.connect(func() -> void:
		var colors := [Color(0.9, 0.15, 0.2), Color(1, 0.82, 0.12), Color(0.15, 0.35, 0.85), Color(0.97, 0.97, 0.95), Color(0.3, 0.75, 0.35)]
		var w := bunting.size.x
		var n := int(w / 46.0) + 1
		bunting.draw_line(Vector2(0, 8), Vector2(w, 8), Color(0.2, 0.15, 0.1), 2.0)
		for i in n:
			var x := i * 46.0
			bunting.draw_colored_polygon(PackedVector2Array([Vector2(x + 4, 9), Vector2(x + 40, 9), Vector2(x + 22, 48)]), colors[i % colors.size()]))
	ui.add_child(bunting)
	var column := _centered(VBoxContainer.new()) as VBoxContainer
	column.add_theme_constant_override("separation", 12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(column)
	column.add_child(Hud.title_label("KAROSA", 110))
	var subtitle := Hud.outlined(Label.new(), 22)
	subtitle.text = "Build a float from scrap. Win the barangay fiesta."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	column.add_child(Control.new())
	var new_game := _build_new_game(ui)
	# Continue the game in memory, or the one saved on disk.
	var saved := SaveGame.summary()
	if RunState.workshop != null or saved != "":
		var resume := fiesta_button("Continue   (%s)" % (saved if saved != "" else "Day %d of %d" % [RunState.workshop.day, RunState.workshop.parade_day]))
		resume.name = "Continue"
		resume.pressed.connect(func() -> void:
			Sfx.play("click")
			if RunState.workshop == null and not RunState.load_saved():
				column.visible = false
				new_game.visible = true
				return
			get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
		column.add_child(resume)
		resume.grab_focus.call_deferred()
	var single := fiesta_button("New Game   (singleplayer)")
	single.name = "NewGameButton"
	single.pressed.connect(func() -> void:
		Sfx.play("click")
		column.visible = false
		new_game.visible = true)
	column.add_child(single)
	if saved == "" and RunState.workshop == null:
		single.grab_focus.call_deferred()
	column.add_child(fiesta_button("Multiplayer   (locked: coming soon)", true))
	column.add_child(fiesta_button("Soapbox Derby   (locked: coming soon)", true))
	var controls := ControlsMenu.new()
	var settings_panel := SettingsPanel.new()
	for entry: Array in [["Controls", controls], ["Settings", settings_panel]]:
		var panel: Control = entry[1]
		panel.visible = false
		ui.add_child(_centered(panel))
		panel.closed.connect(func() -> void: column.visible = true)
		var button := fiesta_button(entry[0])
		button.pressed.connect(func() -> void:
			column.visible = false
			panel.visible = true)
		column.add_child(button)
	var quit := fiesta_button("Quit")
	quit.pressed.connect(func() -> void: get_tree().quit())
	column.add_child(quit)
	new_game.set_meta("menu", column)
	var footer := Hud.outlined(Label.new(), 14)
	footer.text = "Prototype build. Placeholder art and sound made in code."
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	footer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_right = -12
	footer.offset_bottom = -10
	ui.add_child(footer)


## Choose how many days you get before the parade.
func _build_new_game(ui: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "NewGame"
	panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.94), 16))
	panel.visible = false
	ui.add_child(_centered(panel))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(Hud.title_label("New Fiesta", 40))
	var label := Hud.outlined(Label.new(), 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var slider := HSlider.new()
	slider.name = "Days"
	slider.min_value = Workshop.MIN_DAYS
	slider.max_value = Workshop.MAX_DAYS
	slider.step = 1
	slider.value = Workshop.DEFAULT_DAYS
	slider.custom_minimum_size.x = 420
	box.add_child(slider)
	var overwrite := "\nThis replaces your saved game." if SaveGame.exists() or RunState.workshop != null else ""
	var describe := func(v: float) -> void:
		var days := int(v)
		var probe := Workshop.new(null, days)
		var mood := "Rush! Lots of scrap and rarer finds every day." if days <= 2 else "Recommended: time to explore and shop." if days <= 4 else "Relaxed: less scrap per day, more time to build."
		label.text = "Days until the parade: %d\n%d scraps a day.  %s%s" % [days, probe.scraps_per_day(), mood, overwrite]
	describe.call(slider.value)
	slider.value_changed.connect(describe)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var start := fiesta_button("Start")
	start.name = "Start"
	start.custom_minimum_size = Vector2(200, 50)
	start.pressed.connect(func() -> void:
		RunState.new_game(int(slider.value))
		RunState.save()
		get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
	row.add_child(start)
	var back := fiesta_button("Back")
	back.custom_minimum_size = Vector2(160, 50)
	back.pressed.connect(func() -> void:
		panel.visible = false
		panel.get_meta("menu").visible = true)
	row.add_child(back)
	return panel
