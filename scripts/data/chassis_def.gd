class_name ChassisDef
extends Resource
## X is width, Y is up, Z is length (negative Z is the front).

@export var id: StringName
@export var display_name := ""
@export var slots: Array[SlotDef] = []
@export_range(1, 4) var max_crew := 4
@export var base_mass := 100.0
@export var base_com := Vector3.ZERO
## Half width (x) and half length (y) of the wheel footprint.
@export var half_extents := Vector2(1.0, 2.0)
## Rigs taller than this must tuck in the derby.
@export var max_height := 3.0
