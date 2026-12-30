class_name MeshKit
extends RefCounted
## Placeholder models built from primitives. Replace with .glb files later.


static func part(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3, glow := false) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow:
		material.emission_enabled = true
		material.emission = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, color, pos)


static func ball(parent: Node3D, radius: float, color: Color, pos: Vector3, glow := false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return part(parent, mesh, color, pos, glow)


static func tube(parent: Node3D, radius: float, height: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return part(parent, mesh, color, pos)


static func ring(parent: Node3D, outer: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer
	mesh.inner_radius = outer * 0.8
	return part(parent, mesh, color, pos)


## A scrap sitting on its own origin. Painted copies are brighter.
static func scrap(data: ScrapDef, state: int = SlotGrid.State.RAW) -> Node3D:
	var root := Node3D.new()
	var lit := state == SlotGrid.State.PAINTED_LIT
	var tint := func(c: Color) -> Color:
		return c.lightened(0.25) if lit else c if state == SlotGrid.State.TRIMMED else c.darkened(0.3)
	match String(data.id):
		"bamboo_arch":
			for x: float in [-0.45, 0.45]:
				tube(root, 0.08, 1.5, tint.call(Color("c9a45c")), Vector3(x, 0.75, 0))
			box(root, Vector3(1.1, 0.14, 0.14), tint.call(Color("c9a45c")), Vector3(0, 1.55, 0))
		"paper_flower":
			tube(root, 0.04, 0.5, tint.call(Color("3a8f45")), Vector3(0, 0.25, 0))
			for i in 6:
				var a := TAU * i / 6.0
				ball(root, 0.16, tint.call(Color("ff5fa2")), Vector3(cos(a) * 0.22, 0.6, sin(a) * 0.22), lit)
			ball(root, 0.13, tint.call(Color("ffd84a")), Vector3(0, 0.65, 0), lit)
		"tin_drum":
			tube(root, 0.35, 0.6, tint.call(Color("9aa4ad")), Vector3(0, 0.3, 0))
			tube(root, 0.37, 0.08, tint.call(Color("c0392b")), Vector3(0, 0.6, 0))
		"capiz_lantern":
			ball(root, 0.3, tint.call(Color("ffe9a8")), Vector3(0, 0.45, 0), lit)
			box(root, Vector3(0.5, 0.06, 0.5), tint.call(Color("b5562b")), Vector3(0, 0.75, 0))
			box(root, Vector3(0.08, 0.3, 0.08), tint.call(Color("b5562b")), Vector3(0, 0.1, 0))
		"banana_leaf":
			for i in 3:
				var leaf := box(root, Vector3(0.3, 0.9, 0.04), tint.call(Color("4caf50")), Vector3((i - 1) * 0.22, 0.45, 0))
				leaf.rotation.z = (1 - i) * 0.4
		_:
			ring(root, 0.42, tint.call(Color("3a3a3a")), Vector3(0, 0.12, 0))
	return root


## The bamboo-and-wood kart with bicycle wheels and everything screwed to it.
static func cart(grid: SlotGrid, wheels_on: bool) -> Node3D:
	var root := Node3D.new()
	var deck_y := 0.6 if wheels_on else 0.15
	var drop := deck_y - 0.6
	box(root, Vector3(1.8, 0.15, 3.8), Color("8a5a32"), Vector3(0, deck_y, 0))
	for x: float in [-0.85, 0.85]:
		box(root, Vector3(0.12, 0.2, 3.9), Color("c9a45c"), Vector3(x, deck_y + 0.1, 0))
	if wheels_on:
		for x: float in [-1.05, 1.05]:
			for z: float in [-1.4, 1.4]:
				var wheel := ring(root, 0.5, Color("222222"), Vector3(x, 0.5, z))
				wheel.rotation.z = PI / 2.0
				for i in 3:
					var spoke := box(root, Vector3(0.02, 0.86, 0.02), Color("cccccc"), Vector3(x, 0.5, z))
					spoke.rotation.x = PI * i / 3.0
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		var node := scrap(placed.scrap, placed.state)
		node.name = String(slot.id)
		var mount := 0.7 if slot.socket != SlotDef.Socket.ROOF else slot.local_pos.y
		node.position = Vector3(slot.local_pos.x, mount + drop, slot.local_pos.z)
		root.add_child(node)
		if slot.socket == SlotDef.Socket.ROOF:
			box(root, Vector3(0.1, mount - 0.6, 0.1), Color("c9a45c"), Vector3(0, (mount + 0.6) / 2.0 + drop, 0))
	return root
