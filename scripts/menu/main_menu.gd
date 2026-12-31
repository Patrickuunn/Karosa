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
	Net.ensure(get_tree())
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
	Sfx.music("day")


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
	# Singleplayer always opens the saves screen: continue a saved game,
	# delete an extra one, or start a new fiesta.
	var single := fiesta_button("Singleplayer")
	single.name = "Singleplayer"
	single.pressed.connect(func() -> void:
		Sfx.play("click")
		column.visible = false
		_fill_saves(new_game)
		new_game.visible = true)
	column.add_child(single)
	single.grab_focus.call_deferred()
	var lobby := _build_lobby(ui)
	lobby.set_meta("menu", column)
	var multi := fiesta_button("Multiplayer (LAN, beta)")
	multi.name = "Multiplayer"
	multi.tooltip_text = "Up to 4 players on the same Wi-Fi or a virtual LAN like Tailscale."
	multi.pressed.connect(func() -> void:
		Sfx.play("click")
		column.visible = false
		lobby.visible = true)
	column.add_child(multi)
	# The derby opens once any save has a parade-ready karosa.
	var derby_open := SaveGame.derby_ready()
	var derby := fiesta_button("Soapbox Derby" if derby_open else "Soapbox Derby   (locked)", not derby_open)
	derby.name = "Derby"
	derby.tooltip_text = "Pick one of your saves' karosas and race it downhill." if derby_open else \
		"Unlocks when one of your saves has a karosa ready for the parade: wheels on and at least %d parts." % Workshop.MIN_PARTS
	derby.pressed.connect(func() -> void:
		Sfx.play("click")
		get_tree().change_scene_to_file("res://scenes/derby/derby_run.tscn"))
	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	modes.add_theme_constant_override("separation", 10)
	column.add_child(modes)
	derby.custom_minimum_size.x = 300
	modes.add_child(derby)
	var race := fiesta_button("Karosa Grand Prix" if derby_open else "Grand Prix   (locked)", not derby_open)
	race.name = "Race"
	race.custom_minimum_size.x = 300
	race.tooltip_text = "Lap races through the streets of any map, with random weather."
	race.pressed.connect(func() -> void:
		Sfx.play("click")
		get_tree().change_scene_to_file("res://scenes/race/race_run.tscn"))
	modes.add_child(race)
	if not derby_open:
		var why := Hud.outlined(Label.new(), 14)
		why.text = "The Soapbox Derby and Grand Prix unlock when one of your saves has a parade-ready karosa\n(wheels on and at least %d parts)." % Workshop.MIN_PARTS
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		why.modulate = Color(1, 1, 1, 0.8)
		column.add_child(why)
	var controls := ControlsMenu.new()
	var settings_panel := SettingsPanel.new()
	var codes := _build_codes(ui)
	for entry: Array in [["Controls", controls], ["Settings", settings_panel], ["Codes", codes]]:
		var panel: Control = entry[1]
		panel.visible = false
		if panel.get_parent() == null:
			ui.add_child(_centered(panel))
		if panel.has_signal("closed"):
			panel.closed.connect(func() -> void: column.visible = true)
		var button := fiesta_button(entry[0])
		button.name = entry[0]
		button.pressed.connect(func() -> void:
			column.visible = false
			if panel == codes:
				_fill_code_slots(codes)
			panel.visible = true)
		column.add_child(button)
	var quit := fiesta_button("Quit")
	quit.pressed.connect(func() -> void: get_tree().quit())
	column.add_child(quit)
	new_game.set_meta("menu", column)
	codes.set_meta("menu", column)
	var footer := Hud.outlined(Label.new(), 14)
	footer.text = "Prototype build. Placeholder art and sound made in code."
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	footer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_right = -12
	footer.offset_bottom = -10
	ui.add_child(footer)


## The saves screen: every saved game with Continue (and Delete for the
## extra ones), then a new fiesta with the deadline and the tutorial.
func _build_new_game(ui: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "NewGame"
	panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.94), 16))
	panel.visible = false
	ui.add_child(_centered(panel))
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_fill_saves(panel)
	return panel


func _fill_saves(panel: PanelContainer) -> void:
	var box: VBoxContainer = panel.get_node("Box")
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.add_child(Hud.title_label("Singleplayer", 40))
	var saved := SaveGame.slots()
	if not saved.is_empty():
		var list_label := Hud.outlined(Label.new(), 16)
		list_label.text = "Your saved games:"
		list_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(list_label)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(620, mini(saved.size(), 4) * 58)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 6)
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		for n in saved:
			var save_row := HBoxContainer.new()
			save_row.add_theme_constant_override("separation", 8)
			rows.add_child(save_row)
			var resume := fiesta_button("Continue %s   (%s)" % [SaveGame.slot_name(n), SaveGame.summary(n)])
			resume.name = "Continue" if n == 0 else "Continue%d" % n
			resume.custom_minimum_size = Vector2(470, 50)
			resume.add_theme_font_size_override("font_size", 17)
			resume.pressed.connect(func() -> void:
				Sfx.play("click")
				if RunState.load_saved(n):
					get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
			save_row.add_child(resume)
			var erase := fiesta_button("Delete" if n > 0 else "Default", n == 0)
			erase.name = "Delete%d" % n
			erase.custom_minimum_size = Vector2(130, 50)
			erase.add_theme_font_size_override("font_size", 17)
			erase.tooltip_text = "The default save can't be deleted. Restart it from the pause menu instead." if n == 0 else "Delete this save"
			erase.pressed.connect(_confirm_delete.bind(panel, n))
			save_row.add_child(erase)
	var free := SaveGame.free_slot()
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
	var where := ""
	if free == 0:
		where = "\nThis will be your default save. It can't be deleted."
	elif free > 0:
		where = "\nThis new game goes in %s (your default save stays as it is)." % SaveGame.slot_name(free)
	else:
		where = "\nAll %d save slots are used. Delete one to start a new game." % SaveGame.MAX_SLOTS
	var describe := func(v: float) -> void:
		var days := int(v)
		var probe := Workshop.new(null, days)
		var mood := "Rush! Lots of scrap and rarer finds every day." if days <= 2 else "Recommended: time to explore and shop." if days <= 4 else "Relaxed: less scrap per day, more time to build."
		label.text = "New fiesta. Days until the parade: %d\n%d scraps a day.  %s%s" % [days, probe.scraps_per_day(), mood, where]
	describe.call(slider.value)
	slider.value_changed.connect(describe)
	var map_label := Hud.outlined(Label.new(), 17)
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var map_pick := OptionButton.new()
	map_pick.name = "Map"
	for id: String in Maps.ORDER:
		map_pick.add_item(Maps.info(id).name)
	var show_map := func(i: int) -> void:
		map_label.text = "Map: %s\n%s" % [Maps.info(Maps.ORDER[i]).name, Maps.info(Maps.ORDER[i]).blurb]
	show_map.call(0)
	map_pick.item_selected.connect(show_map)
	box.add_child(map_label)
	box.add_child(map_pick)
	var tutorial := CheckBox.new()
	tutorial.name = "Tutorial"
	tutorial.text = "Play the first-day tutorial (a tour of every shop; you can skip it)"
	tutorial.button_pressed = saved.is_empty()
	tutorial.add_theme_font_size_override("font_size", 16)
	box.add_child(tutorial)
	var story := CheckBox.new()
	story.name = "Story"
	story.text = "Play the story: why you have a karosa (about a minute; you can skip it)"
	story.button_pressed = true
	story.add_theme_font_size_override("font_size", 16)
	box.add_child(story)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var start := fiesta_button("Start new game", free < 0)
	start.name = "Start"
	start.custom_minimum_size = Vector2(260, 50)
	start.pressed.connect(func() -> void:
		var slot := SaveGame.free_slot()
		if slot < 0:
			return
		SaveGame.use_slot(slot)
		RunState.new_game(int(slider.value), tutorial.button_pressed, Maps.ORDER[map_pick.selected], story.button_pressed)
		RunState.save()
		get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
	row.add_child(start)
	var back := fiesta_button("Back")
	back.name = "Back"
	back.custom_minimum_size = Vector2(160, 50)
	back.pressed.connect(func() -> void:
		panel.visible = false
		panel.get_meta("menu").visible = true)
	row.add_child(back)


## Multiplayer lobby: host or join, see who's in, start the shared game
## (the host's chosen save) or a race.
func _build_lobby(ui: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Lobby"
	panel.visible = false
	panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.95), 14))
	panel.theme = Fonts.theme()
	ui.add_child(_centered(panel))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = 600
	panel.add_child(box)
	box.add_child(Hud.title_label("Multiplayer", 38))
	var help := Hud.outlined(Label.new(), 14)
	help.text = "Up to %d players. Everyone keeps their own money; there is one karosa: one driver,\nthree back seats and a seat beside them. The day ends when everyone is in bed.\nSame Wi-Fi works; over the internet use Tailscale or ZeroTier (port %d)." % [Net.MAX_PLAYERS, Net.PORT]
	box.add_child(help)
	var player_name := LineEdit.new()
	player_name.name = "PlayerName"
	player_name.placeholder_text = "Your name"
	player_name.max_length = 16
	box.add_child(player_name)
	var address := LineEdit.new()
	address.name = "Address"
	address.placeholder_text = "Host's IP address (for Join), e.g. 192.168.1.20"
	box.add_child(address)
	var saves := OptionButton.new()
	saves.name = "HostSave"
	box.add_child(saves)
	var status := Hud.outlined(Label.new(), 15)
	status.name = "Status"
	box.add_child(status)
	var roster := Hud.outlined(Label.new(), 15)
	roster.name = "Roster"
	box.add_child(roster)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var start := fiesta_button("Start game", true)
	start.name = "StartMP"
	var race := fiesta_button("Start a race", true)
	race.name = "RaceMP"
	var net := Net.ensure(get_tree())
	var refresh := func() -> void:
		var names := PackedStringArray()
		for id: int in net.players:
			names.append("%s%s" % [net.players[id].name, " (host)" if id == 1 else ""])
		roster.text = "Players: " + (", ".join(names) if not names.is_empty() else "-")
		start.disabled = not (net.active and net.hosting and saves.item_count > 0)
		race.disabled = start.disabled or not SaveGame.derby_ready()
	net.roster_changed.connect(refresh)
	net.status_changed.connect(func(text: String) -> void:
		status.text = text
		refresh.call())
	panel.visibility_changed.connect(func() -> void:
		saves.clear()
		for n in SaveGame.slots():
			saves.add_item("Host with %s (%s)" % [SaveGame.slot_name(n), SaveGame.summary(n)], n)
		refresh.call())
	for entry: Array in [["Host", func() -> void: net.host(player_name.text)], ["Join", func() -> void: net.join(player_name.text, address.text)]]:
		var button := fiesta_button(entry[0])
		button.name = entry[0] + "MP"
		button.custom_minimum_size = Vector2(150, 50)
		button.pressed.connect(entry[1])
		row.add_child(button)
	for button: Button in [start, race]:
		button.custom_minimum_size = Vector2(190, 50)
		row.add_child(button)
	start.pressed.connect(func() -> void:
		if saves.selected >= 0 and RunState.load_saved(saves.get_item_id(saves.selected)):
			net.start_game())
	race.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/race/race_run.tscn"))
	var back := fiesta_button("Back")
	back.name = "Back"
	back.pressed.connect(func() -> void:
		net.leave()
		status.text = ""
		panel.visible = false
		panel.get_meta("menu").visible = true)
	box.add_child(back)
	var note := Hud.outlined(Label.new(), 13)
	note.text = "Beta: shared karosa, seats, money gifts, bedtime and races work. Accounts, room codes\nand a co-op parade come later."
	note.modulate = Color(1, 1, 1, 0.75)
	box.add_child(note)
	return panel


## "Delete Save 3? This can't be undone." Yes rebuilds the list.
func _confirm_delete(panel: PanelContainer, n: int) -> void:
	var box: VBoxContainer = panel.get_node("Box")
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.add_child(Hud.title_label("Delete %s?" % SaveGame.slot_name(n), 34))
	var warn := Hud.outlined(Label.new(), 18)
	warn.text = "%s\nIts karosa, money and days will be gone. This can't be undone." % SaveGame.summary(n)
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(warn)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := fiesta_button("Yes, delete it")
	yes.name = "ConfirmDelete"
	yes.custom_minimum_size = Vector2(240, 50)
	yes.pressed.connect(func() -> void:
		SaveGame.delete_slot(n)
		Sfx.play("thud", -6.0)
		_fill_saves(panel))
	row.add_child(yes)
	var no := fiesta_button("Cancel")
	no.name = "CancelDelete"
	no.custom_minimum_size = Vector2(160, 50)
	no.pressed.connect(_fill_saves.bind(panel))
	row.add_child(no)


## Main menu > Codes: type a gift code and pick which save gets it.
func _build_codes(ui: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "CodesPanel"
	panel.add_theme_stylebox_override("panel", Hud.panel_style(Color(0.07, 0.06, 0.12, 0.94), 16))
	ui.add_child(_centered(panel))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(Hud.title_label("Codes", 40))
	var hint := Hud.outlined(Label.new(), 16)
	hint.text = "Got a code? Type it here. Each code works once per save."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var field := LineEdit.new()
	field.name = "CodeField"
	field.placeholder_text = "Type a code"
	field.max_length = 32
	field.custom_minimum_size = Vector2(420, 44)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 22)
	box.add_child(field)
	var target := OptionButton.new()
	target.name = "CodeSlot"
	target.custom_minimum_size = Vector2(420, 40)
	box.add_child(target)
	var result := Hud.outlined(Label.new(), 18)
	result.name = "CodeResult"
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var redeem := fiesta_button("Redeem")
	redeem.name = "Redeem"
	redeem.custom_minimum_size = Vector2(200, 50)
	var submit := func() -> void:
		var n := target.get_item_id(target.selected) if target.item_count > 0 else -1
		var answer := Codes.redeem(field.text, n)
		result.text = answer.text
		result.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55) if answer.ok else Color(1.0, 0.55, 0.45))
		Sfx.play("cash" if answer.ok else "error")
		if answer.ok:
			field.text = ""
			_fill_code_slots(panel)
	redeem.pressed.connect(submit)
	field.text_submitted.connect(func(_text: String) -> void: submit.call())
	row.add_child(redeem)
	var back := fiesta_button("Back")
	back.name = "CodesBack"
	back.custom_minimum_size = Vector2(160, 50)
	back.pressed.connect(func() -> void:
		panel.visible = false
		result.text = ""
		panel.get_meta("menu").visible = true)
	row.add_child(back)
	return panel


## Lists the saves a code can go to, the one played last first.
func _fill_code_slots(panel: PanelContainer) -> void:
	var target: OptionButton = panel.find_child("CodeSlot", true, false)
	var keep := target.get_item_id(target.selected) if target.item_count > 0 and target.selected >= 0 else Settings.last_slot
	target.clear()
	var saved := SaveGame.slots()
	if saved.is_empty():
		target.add_item("No save yet: it goes to your next new game", -1)
		target.disabled = true
		return
	target.disabled = false
	for n in saved:
		target.add_item("Give it to %s (%s)" % [SaveGame.slot_name(n), SaveGame.summary(n)], n)
	var index := target.get_item_index(keep)
	target.select(index if index >= 0 else 0)
