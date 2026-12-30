class_name Popups
extends CanvasLayer
## Paper forms: the trisikad permit to sign, and the "are you sure?" list
## before selling things to Mang Berto.

signal signed(signature: String)
signal sell_confirmed(indices: Array, recyclables: bool)
signal sack_requested

var permit: PanelContainer
var selling: PanelContainer
var name_field: LineEdit
var _checks: Array[CheckBox] = []
var _recycle_check: CheckBox


func is_open() -> bool:
	return permit != null or selling != null


func close() -> void:
	for panel: PanelContainer in [permit, selling]:
		if panel:
			panel.queue_free()
	permit = null
	selling = null
	_checks.clear()
	_recycle_check = null


func _paper(width: float) -> Array:
	var panel := PanelContainer.new()
	var style := Hud.panel_style(Color(0.96, 0.93, 0.84), 6)
	style.border_color = Color(0.55, 0.45, 0.3)
	style.set_border_width_all(3)
	for side in ["left", "right", "top", "bottom"]:
		style.set("content_margin_" + side, 26.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.theme = Fonts.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	add_child(panel)
	return [panel, box]


func _ink(box: Control, text: String, size := 17, center := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.12, 0.1, 0.18))
	if center:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return label


func show_permit() -> void:
	close()
	var made := _paper(520.0)
	permit = made[0]
	var box: VBoxContainer = made[1]
	_ink(box, "REPUBLIC OF THE PHILIPPINES", 14, true)
	_ink(box, "BARANGAY KAROSA", 24, true)
	_ink(box, "PERMIT TO CARRY PASSENGERS (TRISIKAD)", 18, true)
	_ink(box, "This allows the bearer's karosa to pick up passengers within the\nbarangay. The bearer promises to drive carefully, obey the curfew\nand charge fair fares.")
	_ink(box, "Name of driver:")
	name_field = LineEdit.new()
	name_field.placeholder_text = "Type your name here"
	name_field.max_length = 24
	box.add_child(name_field)
	_ink(box, "Signature:")
	var signature := _ink(box, "", 34, true)
	signature.name = "Signature"
	signature.add_theme_font_override("font", Fonts.display())
	signature.add_theme_color_override("font_color", Color(0.1, 0.2, 0.6))
	name_field.text_changed.connect(func(text: String) -> void: signature.text = text)
	var sign_button := MainMenu.fiesta_button("Sign")
	sign_button.name = "Sign"
	sign_button.disabled = true
	name_field.text_changed.connect(func(text: String) -> void: sign_button.disabled = text.strip_edges() == "")
	sign_button.pressed.connect(func() -> void:
		var who := name_field.text
		close()
		signed.emit(who))
	name_field.text_submitted.connect(func(_text: String) -> void:
		if not sign_button.disabled:
			sign_button.pressed.emit())
	box.add_child(sign_button)
	var later := MainMenu.fiesta_button("Not yet")
	later.name = "Later"
	later.pressed.connect(close)
	box.add_child(later)
	name_field.grab_focus.call_deferred()


## Recyclables come ticked; everything else in the backpack starts unticked,
## so nothing is sold by accident.
func show_selling(shop: Workshop) -> void:
	close()
	var made := _paper(540.0)
	selling = made[0]
	var box: VBoxContainer = made[1]
	_ink(box, "MANG BERTO'S SCALE", 24, true)
	_ink(box, "Tick what you want to sell. Are you sure? Sold things are gone.", 15, true)
	var total := _ink(box, "", 20, true)
	var update := func() -> void:
		var sum := 0
		for check in _checks:
			if check.button_pressed:
				sum += int(check.get_meta("value"))
		if _recycle_check and _recycle_check.button_pressed:
			sum += shop.recyclables_value()
		total.text = "You will get PHP %d" % sum
	if shop.recyclables_value() > 0:
		_recycle_check = _row(box, "Sako of recyclables, %.1f kg: PHP %d" % [shop.sack_weight(), shop.recyclables_value()], true)
		_recycle_check.toggled.connect(func(_on: bool) -> void: update.call())
	for i in shop.backpack.size():
		var item := shop.backpack[i]
		if shop.is_recyclable(item):
			continue
		var value := Workshop.resale_value(item.scrap)
		var check := _row(box, "%s: PHP %d" % [item.scrap.display_name, value], false)
		check.set_meta("index", i)
		check.set_meta("value", value)
		check.toggled.connect(func(_on: bool) -> void: update.call())
		_checks.append(check)
	update.call()
	var yes := MainMenu.fiesta_button("Yes, sell the ticked things")
	yes.name = "Sell"
	yes.pressed.connect(func() -> void:
		var indices := []
		for check in _checks:
			if check.button_pressed:
				indices.append(check.get_meta("index"))
		var recycle := _recycle_check != null and _recycle_check.button_pressed
		close()
		sell_confirmed.emit(indices, recycle))
	box.add_child(yes)
	if not shop.has_pile_sack:
		var sack := MainMenu.fiesta_button("Lend me a sack for the pile")
		sack.name = "Sack"
		sack.pressed.connect(func() -> void:
			close()
			sack_requested.emit())
		box.add_child(sack)
	var no := MainMenu.fiesta_button("Cancel")
	no.name = "Cancel"
	no.pressed.connect(close)
	box.add_child(no)


func _row(box: VBoxContainer, text: String, ticked: bool) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = ticked
	for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		check.add_theme_color_override(state, Color(0.12, 0.1, 0.18))
	for icon in ["checkbox_checked_color", "checkbox_unchecked_color"]:
		check.add_theme_color_override(icon, Color(0.12, 0.1, 0.18))
	box.add_child(check)
	return check
