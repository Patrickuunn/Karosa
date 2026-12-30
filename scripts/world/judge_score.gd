class_name JudgeScore
extends RefCounted
## Four design judges, each 0 to 10.
## Spectacle: total hype (and a float shell). Variety: different parts and
## paint colours. Craftsmanship: how much was sawn and painted.
## Floral: flowers on the float.


static func rate(grid: SlotGrid, covered := false, float_chassis := false) -> Dictionary:
	var stats := StatCalculator.calculate(grid, Catalog.SYNERGIES)
	var kinds := {}
	var colors := {}
	var parts := 0
	var flowers := 0
	var finish := 0.0
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		parts += 1
		kinds[placed.scrap.id] = true
		if "flower" in placed.scrap.tags:
			flowers += 2 if placed.scrap.shop == &"flowers" else 1
		if placed.state == SlotGrid.State.PAINTED_LIT:
			colors[placed.get("tint", Color.WHITE).to_html()] = true
		finish += int(placed.state) / 2.0
	return {
		"Spectacle": clampi(roundi(stats.hype / 14.0) + (2 if covered else 0) + (1 if float_chassis else 0), 0, 10),
		"Variety": mini(kinds.size() + colors.size(), 10),
		"Craftsmanship": roundi(10.0 * finish / parts) if parts else 0,
		"Floral": mini(flowers * 2 + (1 if covered else 0), 10),
	}
