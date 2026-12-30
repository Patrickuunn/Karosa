class_name SlotDef
extends Resource
## One fixed socket on a chassis. Units are meters and kilograms.

## PANEL sockets take a flat wall or roof piece (plywood, yero, karton...)
## that is drawn to fit the cart, instead of the item's own model.
## PLANTER sockets are flower boxes hung on the sides: flowers only.
enum Socket { FRONT, ROOF, SIDE_L, SIDE_R, TAIL, DECK, PANEL, MIRROR, PLANTER }

@export var id: StringName
@export var socket: Socket = Socket.DECK
@export var local_pos := Vector3.ZERO
## A scrap needs at least one of these tags. Empty accepts any scrap.
@export var accepts_tags := PackedStringArray()
@export var max_mass := 50.0
## Parts here are shrunk to this size so they clear the driver's seat.
@export var fit_scale := 1.0
