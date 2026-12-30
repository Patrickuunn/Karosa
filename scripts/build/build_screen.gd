extends Control
## Placeholder build UI: pick a scrap and a state for each slot.

const CHASSIS := preload("res://data/chassis/starter.tres")
const SCRAPS: Array[ScrapDef] = [
	preload("res://data/scraps/bamboo_arch.tres"),
	preload("res://data/scraps/paper_flower.tres"),
	preload("res://data/scraps/tin_drum.tres"),
	preload("res://data/scraps/capiz_lantern.tres"),
	preload("res://data/scraps/banana_leaf.tres"),
	preload("res://data/scraps/scrap_tire.tres"),
]
const SYNERGIES: Array[SynergyDef] = [
	preload("res://data/synergies/flower_garden.tres"),
	preload("res://data/synergies/light_show.tres"),
]

var _grid: SlotGrid = RunState.grid if RunState.grid else SlotGrid.new(CHASSIS)
var _stats_label := Label.new()


func _ready() -> void:
	RunState.grid = _grid
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(root)
	for slot in CHASSIS.slots:
		root.add_child(_make_slot_row(slot))
	root.add_child(_stats_label)
	var start := Button.new()
	start.text = "Start parade"
	start.pressed.connect(get_tree().change_scene_to_file.bind("res://scenes/parade/parade_run.tscn"))
	root.add_child(start)
	_refresh()


func _make_slot_row(slot: SlotDef) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = String(slot.id).capitalize()
	label.custom_minimum_size.x = 140
	var scrap_pick := OptionButton.new()
	scrap_pick.add_item("(empty)")
	for i in SCRAPS.size():
		if _grid.can_place(slot.id, SCRAPS[i]):
			scrap_pick.add_item(SCRAPS[i].display_name)
			scrap_pick.set_item_metadata(scrap_pick.item_count - 1, i)
	var state_pick := OptionButton.new()
	for state_name: String in SlotGrid.State.keys():
		state_pick.add_item(state_name.capitalize())

	# Restore the build when coming back from a parade.
	var placed := _grid.placement(slot.id)
	if not placed.is_empty():
		for item in range(1, scrap_pick.item_count):
			if SCRAPS[scrap_pick.get_item_metadata(item)] == placed["scrap"]:
				scrap_pick.select(item)
		state_pick.select(placed["state"])

	var apply := func(_index: int) -> void:
		if scrap_pick.selected <= 0:
			_grid.remove(slot.id)
		else:
			_grid.place(slot.id, SCRAPS[scrap_pick.get_selected_metadata()], state_pick.selected)
		_refresh()
	scrap_pick.item_selected.connect(apply)
	state_pick.item_selected.connect(apply)

	for child: Control in [label, scrap_pick, state_pick]:
		row.add_child(child)
	return row


func _refresh() -> void:
	var s := StatCalculator.calculate(_grid, SYNERGIES)
	_stats_label.text = "Mass %.0f kg | Height %.2f m%s\nCoM %.2v | Tip angle %.0f deg\nHype %d | Integrity %d\nSynergies: %s" % [
		s.total_mass, s.height, " (too tall for derby)" if s.over_clearance else "",
		s.com, s.tip_angle_deg, s.hype, s.integrity,
		", ".join(s.active_synergies) if s.active_synergies else "none"]
