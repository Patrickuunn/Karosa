class_name SynergyDef
extends Resource
## Active when at least min_count placed scraps each carry every required tag.

@export var id: StringName
@export var display_name := ""
@export var required_tags := PackedStringArray()
@export var min_count := 2
@export var hype_bonus := 0
@export var com_shift := Vector3.ZERO
