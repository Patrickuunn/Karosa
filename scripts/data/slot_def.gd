class_name SlotDef
extends Resource
## One fixed socket on a chassis. Units are meters and kilograms.

enum Socket { FRONT, ROOF, SIDE_L, SIDE_R, TAIL, DECK }

@export var id: StringName
@export var socket: Socket = Socket.DECK
@export var local_pos := Vector3.ZERO
## A scrap needs at least one of these tags. Empty accepts any scrap.
@export var accepts_tags := PackedStringArray()
@export var max_mass := 50.0
