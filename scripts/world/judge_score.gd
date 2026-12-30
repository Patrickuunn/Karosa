class_name JudgeScore
extends RefCounted
## Three judges, each 0 to 10.


static func rate(grid: SlotGrid) -> Dictionary:
	var stats := StatCalculator.calculate(grid, Catalog.SYNERGIES)
	var kinds := {}
	var parts := 0
	var finish := 0.0
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		parts += 1
		kinds[placed.scrap.id] = true
		finish += int(placed.state) / 2.0
	return {
		"Spectacle": clampi(roundi(stats.hype / 12.0), 0, 10),
		"Variety": mini(kinds.size() * 2, 10),
		"Craftsmanship": roundi(10.0 * finish / parts) if parts else 0,
	}
