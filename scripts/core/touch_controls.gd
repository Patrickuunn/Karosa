class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets: a joystick to walk and
## steer, a drag area on the right to look around, and buttons for every
## action. Each button sends the same key press the keyboard would, so
## every part of the game works with them unchanged.
##
## The layout can be edited (Controls > Edit touch layout): drag any
## control to move it, tap it and use Smaller/Bigger to resize it. The
## layout is saved in Settings.touch_layout.

## Buttons: [id, label, key]. Positions are fractions of the screen.
const BUTTONS := [
	["use", "E\nUse", "use"], ["jump", "Jump\nHorn", "jump"], ["ride", "G\nRide", "ride"], ["unscrew", "R\nUnscrew", "unscrew"],
	["wheels", "F\nWheels", "wheels"], ["drop", "Q\nDrop", "drop"], ["run", "Run", "run"], ["flashlight", "T\nLight", "flashlight"],
	["camera", "C\nCam", "camera"], ["map", "M\nMap", "map"], ["hands", "B\nHands", "hands"], ["next", "Item\n>", ""],
	["lean_left", "Z\nLean", "lean_left"], ["lean_right", "X\nLean", "lean_right"], ["pause", "II", ""],
	["skip", "Skip", "tutorial_skip"], ["photo", "Photo", "photo"], ["guide", "H\nHome", "guide"], ["parade", "P\nParade", "skip"],
]
const DEFAULTS := {
	"stick": [0.13, 0.72, 1.0], "use": [0.9, 0.62, 1.0], "jump": [0.9, 0.82, 1.0], "ride": [0.79, 0.82, 1.0], "unscrew": [0.79, 0.62, 0.9],
	"wheels": [0.68, 0.82, 0.9], "drop": [0.68, 0.62, 0.9], "run": [0.25, 0.9, 0.9], "flashlight": [0.95, 0.42, 0.8], "camera": [0.86, 0.42, 0.8],
	"map": [0.95, 0.24, 0.8], "hands": [0.77, 0.42, 0.8], "next": [0.86, 0.24, 0.8], "lean_left": [0.04, 0.42, 0.8], "lean_right": [0.12, 0.42, 0.8],
	"pause": [0.5, 0.06, 0.8], "skip": [0.62, 0.06, 0.8], "guide": [0.38, 0.06, 0.8], "parade": [0.27, 0.06, 0.8], "photo": [0.73, 0.06, 0.8],
}
const BASE_SIZE := 86.0
const STICK_SIZE := 220.0
const LOOK_SCALE := 0.006

## Look input from the right-hand drag area since the last frame (yaw, pitch).
static var look := Vector2.ZERO
static var instance: TouchControls

var editing := false
var _controls := {}
var _stick_touch := -1
var _look_touch := -1
var _stick_centre := Vector2.ZERO
var _stick_dir := Vector2.ZERO
var _held_keys := {}
var _drag_id := ""
var _drag_touch := -1
var _drag_offset := Vector2.ZERO
var _selected := ""
var _edit_bar: HBoxContainer
var _knob: Panel


func _ready() -> void:
	instance = self
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.load_once()
	_build()
	refresh()
	get_viewport().size_changed.connect(_layout)


## Shows or hides the controls to match the settings.
func refresh() -> void:
	visible = Settings.touch or editing
	for id: String in _controls:
		(_controls[id] as Control).modulate.a = Settings.touch_opacity
	_layout()
	if not visible:
		_release_all()


static func show_editor() -> void:
	if instance:
		instance._set_editing(true)


func _build() -> void:
	var stick := Panel.new()
	stick.name = "stick"
	stick.add_theme_stylebox_override("panel", _round(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.5)))
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stick)
	_knob = Panel.new()
	_knob.add_theme_stylebox_override("panel", _round(Color(1, 0.85, 0.3, 0.55), Color(1, 1, 1, 0.8)))
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(_knob)
	_controls.stick = stick
	for row: Array in BUTTONS:
		var b := Label.new()
		b.name = row[0]
		b.text = row[1]
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		b.add_theme_constant_override("outline_size", 5)
		b.add_theme_stylebox_override("normal", _round(Color(0.1, 0.1, 0.15, 0.45), Color(1, 1, 1, 0.6)))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_meta("key", row[2])
		add_child(b)
		_controls[row[0]] = b
	_edit_bar = HBoxContainer.new()
	_edit_bar.add_theme_constant_override("separation", 8)
	_edit_bar.visible = false
	add_child(_edit_bar)
	var title := Label.new()
	title.name = "EditTitle"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_edit_bar.add_child(title)
	for entry: Array in [["Smaller", func() -> void: _resize(-0.1)], ["Bigger", func() -> void: _resize(0.1)],
			["More see-through", func() -> void: _fade(-0.1)], ["Less", func() -> void: _fade(0.1)],
			["Reset layout", _reset_layout], ["Done", func() -> void: _set_editing(false)]]:
		var button := Button.new()
		button.name = "Edit" + entry[0].replace(" ", "")
		button.text = entry[0]
		button.add_theme_font_size_override("font_size", 18)
		button.custom_minimum_size = Vector2(0, 52)
		button.pressed.connect(entry[1])
		_edit_bar.add_child(button)


static func _round(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(999)
	return style


func _spot(id: String) -> Array:
	var saved: Variant = Settings.touch_layout.get(id, null)
	return saved if saved is Array and saved.size() == 3 else DEFAULTS[id]


func _layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	for id: String in _controls:
		var c: Control = _controls[id]
		var spot := _spot(id)
		var size := (STICK_SIZE if id == "stick" else BASE_SIZE) * float(spot[2]) * clampf(screen.y / 720.0, 0.6, 2.0)
		c.size = Vector2(size, size)
		c.position = Vector2(float(spot[0]) * screen.x, float(spot[1]) * screen.y) - c.size / 2.0
		var selected := editing and id == _selected
		var style := (c.get_theme_stylebox("panel") if id == "stick" else c.get_theme_stylebox("normal")) as StyleBoxFlat
		if style:
			style.border_color = Color(1, 0.85, 0.2) if selected else Color(1, 1, 1, 0.6)
			style.set_border_width_all(5 if selected else 2)
	var stick: Control = _controls.stick
	var knob_size := stick.size * 0.42
	_knob.size = knob_size
	_knob.position = stick.size / 2.0 - knob_size / 2.0 + _stick_dir * stick.size.x * 0.32
	_edit_bar.position = Vector2(screen.x / 2.0 - 420.0, 70.0)


func _set_editing(on: bool) -> void:
	editing = on
	_selected = ""
	_edit_bar.visible = on
	(_edit_bar.get_node("EditTitle") as Label).text = "Drag to move, tap then resize:"
	if not on:
		Settings.save()
	refresh()


func _resize(step: float) -> void:
	if _selected == "":
		return
	var spot := _spot(_selected).duplicate()
	spot[2] = clampf(float(spot[2]) + step, 0.5, 2.2)
	Settings.touch_layout[_selected] = spot
	_layout()


func _fade(step: float) -> void:
	Settings.touch_opacity = clampf(Settings.touch_opacity + step, 0.2, 1.0)
	refresh()


func _reset_layout() -> void:
	Settings.touch_layout = {}
	Settings.touch_opacity = 0.8
	refresh()


func _hit(pos: Vector2) -> String:
	for id: String in _controls:
		var c: Control = _controls[id]
		if c.get_global_rect().grow(8.0).has_point(pos):
			return id
	return ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if editing:
			_edit_touch(touch)
			return
		if touch.pressed:
			var id := _hit(touch.position)
			if id == "stick":
				_stick_touch = touch.index
				_stick_centre = (_controls.stick as Control).get_global_rect().get_center()
				_move_stick(touch.position)
				get_viewport().set_input_as_handled()
			elif id != "":
				_press(id, touch.index, true)
				get_viewport().set_input_as_handled()
			elif touch.position.x > get_viewport().get_visible_rect().size.x * 0.4 and _look_touch < 0 and not _over_ui(touch.position):
				_look_touch = touch.index
		else:
			if touch.index == _stick_touch:
				_stick_touch = -1
				_move_stick(_stick_centre)
			if touch.index == _look_touch:
				_look_touch = -1
			for id: String in _controls:
				if (_controls[id] as Control).get_meta("touch", -2) == touch.index:
					_press(id, touch.index, false)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if editing:
			if drag.index == _drag_touch and _drag_id != "":
				var screen := get_viewport().get_visible_rect().size
				var p := drag.position - _drag_offset
				var spot := _spot(_drag_id).duplicate()
				spot[0] = clampf(p.x / screen.x, 0.03, 0.97)
				spot[1] = clampf(p.y / screen.y, 0.05, 0.97)
				Settings.touch_layout[_drag_id] = spot
				_layout()
			return
		if drag.index == _stick_touch:
			_move_stick(drag.position)
			get_viewport().set_input_as_handled()
		elif drag.index == _look_touch:
			look += drag.relative * LOOK_SCALE * Settings.mouse_scale


## True over a visible menu button or form (taps there are for the menu).
func _over_ui(pos: Vector2) -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return hovered != null and hovered.get_global_rect().has_point(pos) and hovered.mouse_filter == Control.MOUSE_FILTER_STOP


func _edit_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		var id := _hit(touch.position)
		if id != "":
			_drag_id = id
			_selected = id
			_drag_touch = touch.index
			_drag_offset = touch.position - (_controls[id] as Control).get_global_rect().get_center()
			(_edit_bar.get_node("EditTitle") as Label).text = "Selected: %s" % id.replace("_", " ")
			_layout()
			get_viewport().set_input_as_handled()
	elif touch.index == _drag_touch:
		_drag_touch = -1
		_drag_id = ""


func _move_stick(pos: Vector2) -> void:
	var stick: Control = _controls.stick
	var radius := stick.size.x * 0.5
	var d := (pos - _stick_centre) / maxf(radius, 1.0)
	_stick_dir = d.limit_length(1.0) if _stick_touch >= 0 else Vector2.ZERO
	# The stick holds W/A/S/D like the keyboard.
	_hold("forward", _stick_dir.y < -0.35)
	_hold("back", _stick_dir.y > 0.35)
	_hold("left", _stick_dir.x < -0.35)
	_hold("right", _stick_dir.x > 0.35)
	_layout()


func _press(id: String, index: int, down: bool) -> void:
	var c: Control = _controls[id]
	c.set_meta("touch", index if down else -2)
	c.modulate = Color(1, 0.9, 0.5, Settings.touch_opacity) if down else Color(1, 1, 1, Settings.touch_opacity)
	match id:
		"pause":
			if down:
				_send_key(KEY_ESCAPE, true)
				_send_key(KEY_ESCAPE, false)
		"next":
			if down:
				var wheel := InputEventMouseButton.new()
				wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
				wheel.pressed = true
				Input.parse_input_event(wheel)
		_:
			_hold(String(c.get_meta("key")), down)


## Holds or lets go of an action's key, as if pressed on a keyboard.
func _hold(action: String, down: bool) -> void:
	if action == "" or bool(_held_keys.get(action, false)) == down:
		return
	_held_keys[action] = down
	_send_key(Keys.key(action), down)


static func _send_key(keycode: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode as Key
	ev.keycode = keycode as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func _release_all() -> void:
	for action: String in _held_keys.keys():
		_hold(action, false)
	_stick_touch = -1
	_look_touch = -1
	_stick_dir = Vector2.ZERO


## The look input since the last call, then cleared.
static func take_look() -> Vector2:
	var out := look
	look = Vector2.ZERO
	return out
