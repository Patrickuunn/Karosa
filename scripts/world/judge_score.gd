class_name JudgeScore
extends RefCounted
## Three design judges, each 0 to 10.
## Spectacle: total hype. Variety: different parts and paint colours.
## Craftsmanship: how many parts were sawn and painted.


static func rate(grid: SlotGrid) -> Dictionary:
	var stats := StatCalculator.calculate(grid, Catalog.SYNERGIES)
	var kinds := {}
	var colors := {}
	var parts := 0
	var finish := 0.0
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		parts += 1
		kinds[placed.scrap.id] = true
		if placed.state == SlotGrid.State.PAINTED_LIT:
			colors[placed.get("tint", Color.WHITE).to_html()] = true
		finish += int(placed.state) / 2.0
	return {
		"Spectacle": clampi(roundi(stats.hype / 14.0), 0, 10),
		"Variety": mini(kinds.size() + colors.size(), 10),
		"Craftsmanship": roundi(10.0 * finish / parts) if parts else 0,
	}
