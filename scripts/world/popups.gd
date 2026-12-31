class_name Popups
extends CanvasLayer
## Paper forms: the karosa permit to sign, the "are you sure?" list
## before selling things to Mang Berto, the requests board, a flood rescue
## call and the savings board.

signal signed(signature: String)
signal sell_confirmed(indices: Array, recyclables: bool)
signal sack_requested
signal request_done(index: int)
signal rescue_answered(accepted: bool)
signal goal_bought(id: String)
signal goal_chosen(id: String)
signal storage_store(index: int)
signal storage_take(index: int)
signal storage_upgrade
signal registered(karosa: String, team: String)
signal wear_chosen(id: String)
signal give_chosen(id: int, amount: int)

var permit: PanelContainer
var selling: PanelContainer
## Any other open form (board, rescue, savings).
var form: PanelContainer
var name_field: LineEdit
var _checks: Array[CheckBox] = []
var _recycle_check: CheckBox


func is_open() -> bool:
	return permit != null or selling != null or form != null


func close() -> void:
	for panel: PanelContainer in [permit, selling, form]:
		if panel:
			panel.queue_free()
	permit = null
	selling = null
	form = null
	_checks.clear()
	_recycle_check = null


## Today's requests. Each row says what's wanted and the reward, with a
## button that's only active when you have the things.
func show_board(requests: Array[Dictionary], shop: Workshop) -> void:
	close()
	var made := _paper(560.0)
	form = made[0]
	form.name = "Board"
	var box: VBoxContainer = made[1]
	_ink(box, "BARANGAY KAROSA REQUESTS BOARD", 22, true)
	_ink(box, "New requests every morning. Bring what they ask for and get paid.", 14, true)
	for i in requests.size():
		var req := requests[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var done := i in shop.requests_done
		var label := _ink(row, "%s%s\n%s  -  PHP %d" % ["DONE: " if done else "", req.text, req.who, req.reward], 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var give := MainMenu.fiesta_button("Done" if done else "Hand over")
		give.name = "Give%d" % i
		give.custom_minimum_size = Vector2(170, 46)
		give.disabled = done or not Requests.can_do(req, shop)
		give.pressed.connect(func() -> void:
			close()
			request_done.emit(i))
		row.add_child(give)
	var back := MainMenu.fiesta_button("Close")
	back.name = "Close"
	back.pressed.connect(close)
	box.add_child(back)


## A neighbour is stranded by the flood. You can say no.
func show_rescue(distance: float, fare: int) -> void:
	close()
	var made := _paper(500.0)
	form = made[0]
	form.name = "Rescue"
	var box: VBoxContainer = made[1]
	_ink(box, "TULONG! FLOOD RESCUE", 24, true)
	_ink(box, "A neighbour is stranded by the flood %d m away.\nFerry them to the evacuation centre at the barangay hall\nfor PHP %d." % [roundi(distance), fare], 16, true)
	_ink(box, "Risky: deep water can wreck electrics, and debris can puncture a tire.", 14, true)
	var yes := MainMenu.fiesta_button("I'll help")
	yes.name = "Accept"
	yes.pressed.connect(func() -> void:
		close()
		rescue_answered.emit(true))
	box.add_child(yes)
	var no := MainMenu.fiesta_button("Decline")
	no.name = "Decline"
	no.pressed.connect(func() -> void:
		close()
		rescue_answered.emit(false))
	box.add_child(no)


## The shelf at home: put backpack things on it, take them back, or buy
## a bigger shelf. The form reopens after each action (see World).
func show_storage(shop: Workshop) -> void:
	close()
	var made := _paper(640.0)
	form = made[0]
	form.name = "Storage"
	var box: VBoxContainer = made[1]
	_ink(box, "ESTANTE: YOUR STORAGE SHELF", 22, true)
	_ink(box, "%d / %d slots used. Keep spare parts here instead of on the floor." % [shop.storage.size(), shop.storage_slots()], 15, true)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	box.add_child(columns)
	for side in 2:
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 300
		col.add_theme_constant_override("separation", 4)
		columns.add_child(col)
		_ink(col, "Backpack (%d/%d)" % [shop.backpack.size(), Workshop.BACKPACK_SIZE] if side == 0 else "On the shelf", 17)
		var list := shop.backpack if side == 0 else shop.storage
		if list.is_empty():
			_ink(col, "(empty)", 14)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(300, mini(maxi(list.size(), 1), 7) * 40)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		for i in list.size():
			var item: Dictionary = list[i]
			var state: String = ["raw", "sawn", "painted"][item.state]
			var button := Button.new()
			button.name = ("Store%d" if side == 0 else "Take%d") % i
			button.text = "%s %s (%s)" % ["Put away:" if side == 0 else "Take:", item.scrap.display_name, state]
			button.custom_minimum_size = Vector2(290, 36)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if side == 0:
				button.disabled = shop.storage_full() or shop.is_recyclable(item)
				button.pressed.connect(func() -> void: storage_store.emit(i))
			else:
				button.disabled = shop.is_full()
				button.pressed.connect(func() -> void: storage_take.emit(i))
			rows.add_child(button)
	var cost := shop.storage_upgrade_cost()
	var upgrade := MainMenu.fiesta_button("Bigger shelf: %d slots for PHP %d" % [Workshop.STORAGE_SLOTS[shop.storage_level + 1], cost] if cost > 0 else "Biggest shelf already")
	upgrade.name = "Upgrade"
	upgrade.custom_minimum_size.x = 480
	upgrade.disabled = cost < 0 or shop.money < cost
	upgrade.pressed.connect(func() -> void: storage_upgrade.emit())
	box.add_child(upgrade)
	var back := MainMenu.fiesta_button("Close")
	back.name = "Close"
	back.pressed.connect(close)
	box.add_child(back)


## The savings board at home: what you're saving for, and buying it.
func show_goals(shop: Workshop) -> void:
	close()
	var made := _paper(600.0)
	form = made[0]
	form.name = "Goals"
	var box: VBoxContainer = made[1]
	_ink(box, "IPON: WHAT ARE YOU SAVING FOR?", 22, true)
	_ink(box, "You have PHP %d." % shop.money, 18, true)
	for id: String in Workshop.GOALS:
		var goal: Dictionary = Workshop.GOALS[id]
		var owned := shop.owns_goal(id)
		_ink(box, "%s  -  PHP %d%s" % [goal.name, goal.price, "   (yours!)" if owned else "   (saving for this)" if shop.current_goal() == id else ""], 19)
		_ink(box, goal.blurb, 14)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(560, 14)
		bar.show_percentage = false
		bar.value = 100.0 if owned else 100.0 * clampf(float(shop.money) / goal.price, 0.0, 1.0)
		box.add_child(bar)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var buy := MainMenu.fiesta_button("Owned" if owned else "Buy it")
		buy.name = "Buy_" + id
		buy.custom_minimum_size = Vector2(200, 46)
		buy.disabled = shop.goal_problem(id) != ""
		buy.pressed.connect(func() -> void:
			close()
			goal_bought.emit(id))
		row.add_child(buy)
		if not owned and shop.current_goal() != id:
			var pick := MainMenu.fiesta_button("Save for this")
			pick.name = "Pick_" + id
			pick.custom_minimum_size = Vector2(220, 46)
			pick.pressed.connect(func() -> void:
				close()
				goal_chosen.emit(id))
			row.add_child(pick)
	var back := MainMenu.fiesta_button("Close")
	back.name = "Close"
	back.pressed.connect(close)
	box.add_child(back)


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
	_ink(box, "PERMIT TO CARRY PASSENGERS (KAROSA)", 18, true)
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


## Multiplayer: who's playing, where they sit, and giving them money.
func show_players(net: Net) -> void:
	close()
	var made := _paper(560.0)
	form = made[0]
	form.name = "Players"
	var box: VBoxContainer = made[1]
	_ink(box, "PLAYERS", 22, true)
	_ink(box, "Everyone keeps their own money. Give some to a friend here.", 14, true)
	for id: int in net.players:
		var info: Dictionary = net.players[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var where := "driving" if net.driver_id == id else "seat %d" % (int(info.seat) + 1) if int(info.seat) >= 0 else "on foot"
		var label := _ink(row, "%s%s  (%s%s)" % [info.name, " (you)" if id == net.me() else "", where, ", in bed" if info.in_bed else ""], 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == net.me():
			continue
		for amount: int in [20, 50, 100]:
			var give := Button.new()
			give.name = "Give%d_%d" % [id, amount]
			give.text = "Give P%d" % amount
			give.pressed.connect(func() -> void:
				give_chosen.emit(id, amount)
				show_players(net))
			row.add_child(give)
	var back := MainMenu.fiesta_button("Close")
	back.name = "Close"
	back.pressed.connect(close)
	box.add_child(back)


## Change clothes: everything you own, by slot. Click one to wear it.
func show_wardrobe(shop: Workshop) -> void:
	close()
	var made := _paper(620.0)
	form = made[0]
	form.name = "Wardrobe"
	var box: VBoxContainer = made[1]
	_ink(box, "UKAY-UKAY NI ALING MERCY", 22, true)
	_ink(box, "\"Buy from the rack (new clothes every morning), or change into something you own.\"", 14, true)
	for slot: String in Wardrobe.SLOTS:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		_ink(box, {"shirt": "Tops", "bottom": "Shorts and pants", "hat": "Hats", "shoes": "Footwear"}[slot] + ":", 16)
		box.add_child(row)
		for id: String in shop.clothes_owned():
			if Wardrobe.ITEMS[id].slot != slot:
				continue
			var pick := Button.new()
			pick.name = "Wear_" + id
			pick.text = ("* " if shop.outfit.get(slot, "") == id else "") + Wardrobe.ITEMS[id].name
			pick.add_theme_font_size_override("font_size", 14)
			pick.add_theme_color_override("font_color", Wardrobe.ITEMS[id].color.lightened(0.3))
			pick.pressed.connect(func() -> void:
				wear_chosen.emit(id)
				show_wardrobe(shop))
			row.add_child(pick)
	var back := MainMenu.fiesta_button("Close")
	back.name = "Close"
	back.pressed.connect(close)
	box.add_child(back)


## Name your karosa and your team. Once registered the names can't change.
func show_registry() -> void:
	close()
	var made := _paper(520.0)
	form = made[0]
	form.name = "Registry"
	var box: VBoxContainer = made[1]
	_ink(box, "BARANGAY KAROSA", 24, true)
	_ink(box, "KAROSA REGISTRY", 18, true)
	_ink(box, "Your karosa's name and your team's name go on the parade board,\nthe Soapbox Derby sheet and the side of your cart.\nThey are PERMANENT: choose well!")
	_ink(box, "Name of the karosa:")
	var karosa := LineEdit.new()
	karosa.name = "KarosaName"
	karosa.placeholder_text = "e.g. Bituin ng Barangay"
	karosa.max_length = 24
	box.add_child(karosa)
	_ink(box, "Team name:")
	var team := LineEdit.new()
	team.name = "TeamName"
	team.placeholder_text = "e.g. Team Sampaguita"
	team.max_length = 24
	box.add_child(team)
	var ok := MainMenu.fiesta_button("Register (permanent)")
	ok.name = "Register"
	ok.disabled = true
	var check := func(_t: String) -> void: ok.disabled = karosa.text.strip_edges() == "" or team.text.strip_edges() == ""
	karosa.text_changed.connect(check)
	team.text_changed.connect(check)
	ok.pressed.connect(func() -> void:
		var names := [karosa.text, team.text]
		close()
		registered.emit(names[0], names[1]))
	box.add_child(ok)
	var later := MainMenu.fiesta_button("Not yet")
	later.name = "Later"
	later.pressed.connect(close)
	box.add_child(later)
	karosa.grab_focus.call_deferred()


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
