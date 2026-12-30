class_name ScrapDef
extends Resource
## An immutable scrap type. Morph state belongs to the placed copy (see SlotGrid).

@export var id: StringName
@export var display_name := ""
@export var tags := PackedStringArray()
@export var mass := 5.0
@export var height_add := 0.0
@export var com_offset := Vector3.ZERO
@export var hype := 0
@export var integrity := 0
## Relative chance of spawning. Zero means it only appears at fixed spots.
@export var rarity := 1.0
@export_multiline var blurb := ""
## Shop that sells it ("" means it is found on the street).
@export var shop: StringName = &""
## Price in pesos when bought from a shop.
@export var price := 0
## Pesos per kilo the junk shop pays (recyclables only).
@export var sell_value := 0
## Weight range in kilos for recyclables. Each find gets a random weight.
@export var weight_range := Vector2.ZERO
