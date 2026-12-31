class_name SettingsPanel
extends PanelContainer
## Brightness, mouse sensitivity, music volume, graphics quality, night scares and fullscreen.

signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Fonts.theme()
	add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.95), 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	box.add_child(Hud.title_label("Settings", 34))
	_slider(box, "Brightness", 0.5, 1.6, Settings.brightness, func(v: float) -> void: Settings.brightness = v)
	_slider(box, "Mouse sensitivity", 0.3, 3.0, Settings.mouse_scale, func(v: float) -> void: Settings.mouse_scale = v)
	_slider(box, "Music volume", 0.0, 1.0, Settings.music_volume, func(v: float) -> void:
		Settings.music_volume = v
		Sfx.update_music_volume())
	var quality := Hud.outlined(Label.new(), 17)
	quality.text = "Graphics quality"
	box.add_child(quality)
	var pick := OptionButton.new()
	pick.name = "Graphics"
	for n: String in Graphics.NAMES:
		pick.add_item(n)
	pick.selected = Settings.graphics
	pick.tooltip_text = "Low is the original look and the fastest. Medium and High add sharper shadows, smoother edges,\nricher colours, rounder models, wet roads in the rain and a sharpening pass."
	pick.item_selected.connect(func(i: int) -> void:
		Settings.graphics = i
		# Re-apply to whatever 3D scene is behind the menu.
		for node in get_tree().root.find_children("*", "Node3D", true, false):
			if node is DayNight:
				Graphics.apply(node))
	box.add_child(pick)
	var scares := CheckButton.new()
	scares.text = "Night scares (kapre, white lady, manananggal)"
	scares.button_pressed = Settings.scares
	scares.toggled.connect(func(on: bool) -> void: Settings.scares = on)
	box.add_child(scares)
	var full := CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	full.toggled.connect(func(on: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	box.add_child(full)
	var done := MainMenu.fiesta_button("Done")
	done.pressed.connect(func() -> void:
		Settings.save()
		visible = false
		closed.emit())
	box.add_child(done)


func _slider(box: VBoxContainer, title: String, low: float, high: float, value: float, on_change: Callable) -> void:
	var label := Hud.outlined(Label.new(), 17)
	box.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size.x = 360
	var show_value := func(v: float) -> void: label.text = "%s: %d%%" % [title, roundi(v * 100.0)]
	show_value.call(value)
	slider.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		show_value.call(v))
	box.add_child(slider)
