class_name MainMenu
extends Node3D
## Title screen over a slow flyover of the barangay at golden hour.

var _camera := Camera3D.new()
var _t := 0.0
var _settings := PanelContainer.new()


static func fiesta_button(text: String, locked := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 54)
	button.add_theme_font_size_override("font_size", 22)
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


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.1, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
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
	layer.add_child(bunting)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(column)
	var title := Hud.outlined(Label.new(), 96)
	title.text = "KAROSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1, 0.84, 0.22))
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_outline_color", Color(0.55, 0.05, 0.1))
	column.add_child(title)
	var subtitle := Hud.outlined(Label.new(), 22)
	subtitle.text = "Build a float from scrap. Win the barangay fiesta."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	column.add_child(Control.new())
	var single := fiesta_button("Singleplayer")
	single.pressed.connect(func() -> void:
		Sfx.play("click")
		get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
	column.add_child(single)
	single.grab_focus.call_deferred()
	column.add_child(fiesta_button("Multiplayer   (locked: coming soon)", true))
	column.add_child(fiesta_button("Soapbox Derby   (locked: coming soon)", true))
	var settings := fiesta_button("Settings")
	settings.pressed.connect(func() -> void: _settings.visible = not _settings.visible)
	column.add_child(settings)
	var quit := fiesta_button("Quit")
	quit.pressed.connect(func() -> void: get_tree().quit())
	column.add_child(quit)
	_build_settings(column)
	var footer := Hud.outlined(Label.new(), 14)
	footer.text = "Prototype build. Placeholder art and sound made in code."
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	footer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_right = -12
	footer.offset_bottom = -10
	layer.add_child(footer)


func _build_settings(column: VBoxContainer) -> void:
	_settings.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.05, 0.05, 0.1, 0.85), 12))
	_settings.visible = false
	column.add_child(_settings)
	var box := VBoxContainer.new()
	_settings.add_child(box)
	var full := CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	full.toggled.connect(func(on: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	box.add_child(full)
	var label := Hud.outlined(Label.new(), 16)
	label.text = "Mouse sensitivity"
	box.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.5
	slider.max_value = 3.0
	slider.step = 0.1
	slider.value = RunState.mouse_scale
	slider.custom_minimum_size.x = 300
	slider.value_changed.connect(func(v: float) -> void: RunState.mouse_scale = v)
	box.add_child(slider)
