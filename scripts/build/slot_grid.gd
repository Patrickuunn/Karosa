class_name SlotGrid
extends RefCounted
## Holds what is placed in each chassis slot and rejects invalid placements.

enum State { RAW, TRIMMED, PAINTED_LIT }

var chassis: ChassisDef
var _placed := {}  # slot id -> { "scrap": ScrapDef, "state": State, "tint": Color }


func _init(chassis_def: ChassisDef) -> void:
	chassis = chassis_def


func find_slot(slot_id: StringName) -> SlotDef:
	for slot in chassis.slots:
		if slot.id == slot_id:
			return slot
	return null


func can_place(slot_id: StringName, scrap: ScrapDef) -> bool:
	var slot := find_slot(slot_id)
	if slot == null or scrap == null or scrap.mass > slot.max_mass or "upgrade" in scrap.tags or "recyclable" in scrap.tags:
		return false
	if slot.accepts_tags.is_empty():
		return true
	for tag in scrap.tags:
		if tag in slot.accepts_tags:
			return true
	return false


func place(slot_id: StringName, scrap: ScrapDef, state := State.RAW, tint := Color.WHITE) -> bool:
	if not can_place(slot_id, scrap):
		return false
	_placed[slot_id] = {"scrap": scrap, "state": state, "tint": tint}
	return true


func remove(slot_id: StringName) -> void:
	_placed.erase(slot_id)


func placement(slot_id: StringName) -> Dictionary:
	return _placed.get(slot_id, {})
