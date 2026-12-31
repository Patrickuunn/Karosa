class_name ControlsMenu
extends PanelContainer
## Rebind keys: click an action, then press the new key. A key that is
## already used by another action is refused. Esc cancels.

signal closed

var _buttons := {}
var _waiting := ""
var _status := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Fonts.theme()
	add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.95), 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var heading := Hud.title_label("Controls", 34)
	box.add_child(heading)
	var hint := Hud.outlined(Label.new(), 15)
	hint.text = "Click an action, then press the key you want. Esc cancels."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	# Phones and tablets: on-screen joystick and buttons, with a layout editor.
	var device_row := HBoxContainer.new()
	device_row.alignment = BoxContainer.ALIGNMENT_CENTER
	device_row.add_theme_constant_override("separation", 8)
	box.add_child(device_row)
	var device := OptionButton.new()
	device.name = "Device"
	device.add_item("Keyboard and mouse (PC / laptop)")
	device.add_item("Touch: joystick and buttons (mobile)")
	device.selected = 1 if Settings.touch else 0
	device.item_selected.connect(func(i: int) -> void:
		Settings.touch = i == 1
		Settings.save()
		if TouchControls.instance:
			TouchControls.instance.refresh())
	device_row.add_child(device)
	var edit_layout := Button.new()
	edit_layout.name = "EditTouch"
	edit_layout.text = "Edit touch layout"
	edit_layout.pressed.connect(func() -> void: TouchControls.show_editor())
	device_row.add_child(edit_layout)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for row: Array in Keys.ACTIONS:
		var label := Hud.outlined(Label.new(), 16)
		label.text = row[1]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(140, 32)
		button.pressed.connect(_start.bind(row[0]))
		grid.add_child(button)
		_buttons[row[0]] = button
	Hud.outlined(_status, 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	box.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var reset := MainMenu.fiesta_button("Reset to defaults")
	reset.custom_minimum_size = Vector2(220, 44)
	reset.pressed.connect(func() -> void:
		Keys.reset()
		Settings.save()
		_status.text = "Controls reset."
		_refresh())
	row.add_child(reset)
	var done := MainMenu.fiesta_button("Done")
	done.custom_minimum_size = Vector2(160, 44)
	done.pressed.connect(func() -> void:
		_waiting = ""
		visible = false
		closed.emit())
	row.add_child(done)
	_refresh()


func _refresh() -> void:
	for action: String in _buttons:
		_buttons[action].text = "Press a key..." if action == _waiting else Keys.key_name(action)


func _start(action: String) -> void:
	_waiting = action
	_status.text = "Press a new key for \"%s\"." % Keys.label(action)
	_buttons[action].text = ""
	_refresh()


## Handles the key press while waiting. Returns true if it was consumed.
func capture(event: InputEventKey) -> bool:
	if _waiting == "" or not event.pressed or event.echo:
		return false
	if event.physical_keycode == KEY_ESCAPE:
		_status.text = "Cancelled."
	else:
		var problem := Keys.rebind(_waiting, event.physical_keycode)
		_status.text = problem if problem != "" else "\"%s\" is now %s." % [Keys.label(_waiting), Keys.key_name(_waiting)]
		if problem != "":
			_refresh()
			return true
	_waiting = ""
	_refresh()
	return true


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and capture(event):
		get_viewport().set_input_as_handled()


func is_waiting() -> bool:
	return _waiting != ""
