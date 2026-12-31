class_name PhotoMode
extends CanvasLayer
## Photo mode, anywhere in the game (free roam, parade, derby, Grand Prix):
## press K (or the camera button on touch screens). The game freezes and
## the HUD hides; fly a free camera with W/A/S/D, Space/Shift up and down,
## the mouse (or drag) to look, mouse wheel to zoom. Click or Enter takes a
## picture, saved to the Photos folder (user://photos). K or Esc leaves.

static var instance: PhotoMode
## Last picture taken (tests read this).
static var last_photo := ""

var active := false
var camera := Camera3D.new()
var _old_camera: Camera3D
var _yaw := 0.0
var _pitch := 0.0
var _hidden: Array[CanvasItem] = []
var _hidden_layers: Array[CanvasLayer] = []
var _hint := Label.new()
var _was_paused := false
var _flash := ColorRect.new()
var _icon := Button.new()


func _ready() -> void:
	instance = self
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hint.text = "PHOTO MODE   WASD fly, Space/Shift up/down, mouse look, wheel zoom   Click/Enter: take photo   K/Esc: leave"
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.position = Vector2(16, 12)
	_hint.visible = false
	add_child(_hint)
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	# A small camera icon in the corner (click it when the mouse is free, or press K).
	_icon.name = "PhotoIcon"
	_icon.text = "[o] PHOTO (%s)" % Keys.key_name("photo")
	_icon.add_theme_font_size_override("font_size", 14)
	_icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_icon.offset_left = -150
	_icon.offset_top = -44
	_icon.offset_right = -10
	_icon.offset_bottom = -10
	_icon.focus_mode = Control.FOCUS_NONE
	_icon.pressed.connect(enter)
	add_child(_icon)


func _unhandled_input(event: InputEvent) -> void:
	if Keys.is_event(event, "photo"):
		get_viewport().set_input_as_handled()
		if active:
			leave()
		else:
			enter()
		return
	if not active:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			leave()
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
			take_photo()
	elif event is InputEventMouseMotion:
		var look := 0.003 * Settings.mouse_scale
		_yaw -= event.relative.x * look
		_pitch = clampf(_pitch - event.relative.y * look, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				take_photo()
			MOUSE_BUTTON_WHEEL_UP:
				camera.fov = clampf(camera.fov - 3.0, 20.0, 100.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.fov = clampf(camera.fov + 3.0, 20.0, 100.0)


## Freezes the game and takes over the camera, where the current one is.
func enter() -> void:
	var scene := get_tree().current_scene
	_old_camera = get_viewport().get_camera_3d()
	if active or scene == null or _old_camera == null:
		return
	active = true
	_was_paused = get_tree().paused
	if not Net.on():
		get_tree().paused = true
	scene.add_child(camera)
	camera.global_transform = _old_camera.global_transform
	camera.fov = _old_camera.fov
	camera.far = maxf(_old_camera.far, 500.0)
	var euler := camera.global_basis.get_euler()
	_yaw = euler.y
	_pitch = euler.x
	camera.current = true
	_hidden.clear()
	_hidden_layers.clear()
	for node in scene.find_children("*", "CanvasLayer", true, false):
		if node is CanvasLayer and node.visible and node.layer >= 0:
			_hidden_layers.append(node)
			node.visible = false
	if TouchControls.instance and TouchControls.instance.visible:
		_hidden_layers.append(TouchControls.instance)
		TouchControls.instance.visible = false
	_hint.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if is_instance_valid(camera) and camera.get_parent() == null:
		camera.free()


func leave() -> void:
	if not active:
		return
	active = false
	_hint.visible = false
	for node in _hidden_layers:
		if is_instance_valid(node):
			node.visible = true
	_hidden_layers.clear()
	if is_instance_valid(_old_camera):
		_old_camera.current = true
	if camera.get_parent():
		camera.get_parent().remove_child(camera)
	if not Net.on():
		get_tree().paused = _was_paused


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	_icon.visible = not active and scene != null and scene.name != "MainMenu" and get_viewport().get_camera_3d() != null
	if not active:
		return
	var swipe := TouchControls.take_look()
	_yaw -= swipe.x
	_pitch = clampf(_pitch - swipe.y, -1.5, 1.5)
	camera.rotation = Vector3(_pitch, _yaw, 0)
	var move := Vector3(Keys.axis("left", "right"), 0, Keys.axis("forward", "back"))
	var up := (1.0 if Keys.held("jump") else 0.0) - (1.0 if Keys.held("run") else 0.0)
	camera.global_position += (camera.global_basis * move + Vector3(0, up, 0)) * 8.0 * delta
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 3.0)


## Saves what the camera sees (without the HUD) to user://photos.
func take_photo() -> String:
	if not active:
		return ""
	_hint.visible = false
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://photos")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var file := "user://photos/karosa_%s_%d.png" % [stamp, Time.get_ticks_msec() % 1000]
	if image:
		image.save_png(file)
	last_photo = file
	_hint.visible = active
	_flash.color.a = 0.8
	Sfx.play("click", 0.0, 1.6)
	return file
