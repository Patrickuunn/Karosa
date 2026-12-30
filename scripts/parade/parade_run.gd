extends Node3D
## Placeholder 3D view and HUD for ParadeSim. Everything is boxes for now.

const TAG_COLORS := {
	"wood": Color("b98a4a"), "paper": Color("ff5fa2"), "metal": Color("9aa4ad"),
	"lamp": Color("ffd84a"), "flower": Color("4caf50"), "rubber": Color("333333"),
}
const ROAD_LOOP := 60.0

var sim: ParadeSim
var _rig := Node3D.new()
var _lead: MeshInstance3D
var _scenery: Array[Node3D] = []
var _props := {}  # slot id -> MeshInstance3D
var _hud := Label.new()
var _alert := Label.new()
var _bars := {}
var _results := VBoxContainer.new()


func _ready() -> void:
	var grid := RunState.grid
	if grid == null:
		grid = SlotGrid.new(load("res://data/chassis/starter.tres"))
	var synergies: Array[SynergyDef] = [
		load("res://data/synergies/flower_garden.tres"),
		load("res://data/synergies/light_show.tres"),
	]
	sim = ParadeSim.new(grid, StatCalculator.calculate(grid, synergies))
	_build_world()
	_build_rig(grid)
	_build_hud()


func _physics_process(delta: float) -> void:
	if sim.finished:
		return
	var throttle := _axis([KEY_S, KEY_DOWN], [KEY_W, KEY_UP])
	var balance := _axis([KEY_A, KEY_LEFT], [KEY_D, KEY_RIGHT])
	sim.step(delta, throttle, balance, Input.is_physical_key_pressed(KEY_SPACE))
	_update_view(delta)
	if sim.finished:
		_show_results()


func _axis(negative: Array, positive: Array) -> float:
	var held := func(key: Key) -> bool: return Input.is_physical_key_pressed(key)
	return float(positive.any(held)) - float(negative.any(held))


func _box(size: Vector3, color: Color, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func _build_world() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 4.5, 9), Vector3(0, 1.2, -4))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("87c9f0")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("808080")
	add_child(environment)
	_box(Vector3(8, 0.2, 80), Color("55555c"), Vector3(0, -0.6, -25))
	for i in 12:
		var z := -i * ROAD_LOOP / 12.0
		var group := Node3D.new()
		group.position.z = z
		add_child(group)
		_scenery.append(group)
		_box(Vector3(0.2, 0.02, 2), Color.WHITE, Vector3(0, -0.48, 0), group)
		for side: float in [-5.0, 5.0]:
			_box(Vector3(0.6, 1.4, 0.6), Color.from_hsv(fmod(i * 0.23, 1.0), 0.7, 0.9), Vector3(side, 0.2, 0), group)
	_lead = _box(Vector3(1.6, 1.2, 2.0), Color("c0392b"), Vector3(0, 0.3, -12))


func _build_rig(grid: SlotGrid) -> void:
	add_child(_rig)
	_box(Vector3(2.0, 0.5, 4.0), Color("7a4a2a"), Vector3(0, 0.2, 0), _rig)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.4, 1.4]:
			_box(Vector3(0.3, 0.8, 0.8), Color("222222"), Vector3(x, -0.1, z), _rig)
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		var scrap: ScrapDef = placed["scrap"]
		var color := Color.WHITE
		for tag in scrap.tags:
			if tag in TAG_COLORS:
				color = TAG_COLORS[tag]
				break
		var height := 0.4 + scrap.height_add
		_props[slot.id] = _box(Vector3(0.6, height, 0.6), color, slot.local_pos + Vector3(0, height / 2.0 - 0.4, 0), _rig)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var column := VBoxContainer.new()
	column.position = Vector2(20, 20)
	layer.add_child(column)
	for bar_name: String in ["Flow", "Integrity", "Lean"]:
		var label := Label.new()
		label.text = bar_name
		column.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(260, 20)
		bar.show_percentage = false
		column.add_child(bar)
		_bars[bar_name] = bar
	column.add_child(_hud)
	var help := Label.new()
	help.text = "W/S speed   A/D balance   Space perform"
	column.add_child(help)
	_alert.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_alert.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_alert.offset_top = 40
	_alert.add_theme_font_size_override("font_size", 32)
	layer.add_child(_alert)
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_results.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(_results)


func _update_view(delta: float) -> void:
	_rig.rotation.z = -deg_to_rad(sim.lean)
	_lead.position.z = -4.0 - sim.gap
	for group in _scenery:
		group.position.z += sim.speed * delta
		if group.position.z > 5.0:
			group.position.z -= ROAD_LOOP
	for slot_id in sim.lost_slots:
		if slot_id in _props:
			_props[slot_id].visible = false
	_bars["Flow"].value = sim.flow
	_bars["Integrity"].value = sim.integrity
	_bars["Lean"].value = 100.0 * absf(sim.lean) / sim.tip_limit
	var gap_hint := "good"
	if sim.gap < ParadeSim.FLOW_GAP.x:
		gap_hint = "too close, slow down"
	elif sim.gap > ParadeSim.FLOW_GAP.y:
		gap_hint = "falling behind, speed up"
	_hud.text = "Hype %d\nTime %d s\nGap %.0f m (%s)\nLeaning %s" % [
		sim.hype, ceili(ParadeSim.DURATION - sim.elapsed), sim.gap, gap_hint,
		"right" if sim.lean > 2.0 else "left" if sim.lean < -2.0 else "level"]
	var lines: PackedStringArray = []
	var soon := sim.upcoming_event()
	if not soon.is_empty():
		lines.append("%s ahead: pushes %s" % [soon.name, "right" if soon.push > 0 else "left"])
	if sim.in_judge_zone():
		lines.append("JUDGES! Perform for double hype")
	_alert.text = "\n".join(lines)


func _show_results() -> void:
	_alert.text = ""
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 32)
	label.text = "%s\nScore %d" % ["WIPEOUT!" if sim.wiped_out else "Parade complete!", sim.final_score()]
	_results.add_child(label)
	for entry: Array in [["Run again", "res://scenes/parade/parade_run.tscn"], ["Back to build", "res://scenes/build/build_screen.tscn"]]:
		var button := Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE  # Space is the perform key.
		button.pressed.connect(get_tree().change_scene_to_file.bind(entry[1]))
		_results.add_child(button)
