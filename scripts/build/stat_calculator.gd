class_name StatCalculator
extends RefCounted
## Pure functions: the same build always gives the same stats.

const HYPE_MULTIPLIER: Array[float] = [1.0, 1.25, 1.5]  # RAW, TRIMMED, PAINTED_LIT


static func calculate(grid: SlotGrid, synergies: Array[SynergyDef] = []) -> BuildStats:
	var stats := BuildStats.new()
	var chassis := grid.chassis
	var weighted := chassis.base_com * chassis.base_mass
	stats.total_mass = chassis.base_mass
	stats.height = chassis.base_com.y
	var hype := 0.0
	var scraps: Array[ScrapDef] = []

	for slot in chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		var scrap: ScrapDef = placed["scrap"]
		var pos := slot.local_pos + scrap.com_offset
		var top := slot.local_pos.y + scrap.height_add
		if slot.socket == SlotDef.Socket.PANEL:
			# Walls and roofs are cut to fit the cart, whatever the piece was.
			var rise := panel_rise(slot)
			pos = slot.local_pos + Vector3(0, rise / 2.0, 0)
			top = slot.local_pos.y + rise
		scraps.append(scrap)
		weighted += pos * scrap.mass
		stats.total_mass += scrap.mass
		stats.height = maxf(stats.height, top)
		stats.integrity += scrap.integrity
		hype += scrap.hype * HYPE_MULTIPLIER[placed["state"]]

	if stats.total_mass > 0.0:
		stats.com = weighted / stats.total_mass

	for synergy in synergies:
		if _count_matching(scraps, synergy.required_tags) >= synergy.min_count:
			stats.active_synergies.append(synergy.id)
			hype += synergy.hype_bonus
			stats.com += synergy.com_shift

	stats.hype = roundi(hype)
	stats.over_clearance = stats.height > chassis.max_height
	var margin := minf(
		chassis.half_extents.x - absf(stats.com.x),
		chassis.half_extents.y - absf(stats.com.z))
	stats.tip_angle_deg = rad_to_deg(atan2(maxf(margin, 0.0), maxf(stats.com.y, 0.001)))
	return stats


## How tall a wall or roof panel stands above its socket.
static func panel_rise(slot: SlotDef) -> float:
	if slot.local_pos.y > 1.5:
		return 0.05
	return 0.6 if slot.local_pos.z < -1.5 else 0.9


static func _count_matching(scraps: Array[ScrapDef], tags: PackedStringArray) -> int:
	var count := 0
	for scrap in scraps:
		if Array(tags).all(func(tag: String) -> bool: return tag in scrap.tags):
			count += 1
	return count
