class_name MeshKit
extends RefCounted
## Placeholder models built from primitives. Swap any of these for a Blender
## .glb later: keep the origin at the base and the front facing -Z.

const WHEEL_X := 1.0
const WHEEL_Z := 1.4
## Turns a mounted part to face outward from its socket.
const SOCKET_YAW := {
	SlotDef.Socket.FRONT: 0.0, SlotDef.Socket.TAIL: PI, SlotDef.Socket.SIDE_L: PI / 2.0,
	SlotDef.Socket.SIDE_R: -PI / 2.0, SlotDef.Socket.DECK: 0.0, SlotDef.Socket.ROOF: 0.0,
}


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, mat, pos, rot)


static func ball(parent: Node3D, radius: float, mat: Material, pos: Vector3, squash := 1.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 12
	mesh.rings = 6
	return _mesh(parent, mesh, mat, pos)


static func tube(parent: Node3D, bottom: float, top: float, height: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return _mesh(parent, mesh, mat, pos, rot)


static func ring(parent: Node3D, outer: float, inner: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer
	mesh.inner_radius = inner
	mesh.rings = 16
	mesh.ring_segments = 6
	return _mesh(parent, mesh, mat, pos, rot)


static func prism(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, mat, pos, rot)


static func text(parent: Node3D, words: String, pos: Vector3, size := 0.004, color := Color.WHITE, rot := Vector3.ZERO) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.pixel_size = size
	label.font_size = 64
	label.outline_size = 12
	label.modulate = color
	label.position = pos
	label.rotation = rot
	parent.add_child(label)
	return label


# --- Scraps ---

## Colour of a part in each crafting state. Paint pulls it toward the tint.
static func finish(base: Color, state: int, tint: Color) -> Color:
	match state:
		SlotGrid.State.RAW:
			return base.darkened(0.3).lerp(Color(0.45, 0.42, 0.38), 0.3)
		SlotGrid.State.PAINTED_LIT:
			return base.lerp(tint, 0.7) if tint != Color.WHITE else base.lightened(0.15)
	return base


## A scrap sitting on its own origin, front facing -Z.
static func scrap(data: ScrapDef, state: int = SlotGrid.State.RAW, tint := Color.WHITE) -> Node3D:
	var root := Node3D.new()
	root.name = String(data.id)
	var lit := state == SlotGrid.State.PAINTED_LIT
	var m := func(tex: String, base: Color, glow := 0.0) -> StandardMaterial3D:
		return Mats.obj(tex, finish(base, state, tint), glow * (1.0 if lit else 0.25))
	match String(data.id):
		"bamboo_arch":
			var bamboo: StandardMaterial3D = m.call("bamboo", Color(0.86, 0.75, 0.45))
			for side: float in [-1.0, 1.0]:
				tube(root, 0.06, 0.05, 1.3, bamboo, Vector3(side * 0.38, 0.65, 0))
				box(root, Vector3(0.36, 0.08, 0.08), bamboo, Vector3(side * 0.22, 1.38, 0), Vector3(0, 0, side * -0.5))
			box(root, Vector3(0.2, 0.08, 0.08), bamboo, Vector3(0, 1.48, 0))
			for y: float in [0.3, 1.0]:
				ring(root, 0.075, 0.05, m.call("fabric", Color(0.5, 0.35, 0.2)), Vector3(-0.38, y, 0))
				ring(root, 0.075, 0.05, m.call("fabric", Color(0.5, 0.35, 0.2)), Vector3(0.38, y, 0))
		"paper_flower":
			for i in 3:
				var x := (i - 1) * 0.22
				var top := 0.45 + (i % 2) * 0.15
				tube(root, 0.02, 0.02, top, m.call("plain", Color(0.25, 0.55, 0.25)), Vector3(x, top / 2.0, 0))
				var petal: StandardMaterial3D = m.call("fabric", [Color(1.0, 0.4, 0.62), Color(1.0, 0.78, 0.2), Color(0.95, 0.35, 0.3)][i], 0.3)
				for p in 6:
					var a := TAU * p / 6.0
					ball(root, 0.07, petal, Vector3(x + cos(a) * 0.09, top + 0.05, sin(a) * 0.09), 0.6)
				ball(root, 0.05, m.call("plain", Color(1.0, 0.9, 0.3)), Vector3(x, top + 0.07, 0))
		"tin_drum":
			var drum: StandardMaterial3D = m.call("metal", Color(0.55, 0.6, 0.66))
			tube(root, 0.3, 0.3, 0.6, drum, Vector3(0, 0.3, 0))
			for y: float in [0.12, 0.48]:
				ring(root, 0.32, 0.29, m.call("metal", Color(0.75, 0.2, 0.18)), Vector3(0, y, 0))
			tube(root, 0.3, 0.3, 0.03, m.call("rust", Color(0.8, 0.8, 0.8)), Vector3(0, 0.61, 0))
		"capiz_lantern":
			tube(root, 0.03, 0.03, 0.8, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(0, 0.4, 0))
			box(root, Vector3(0.35, 0.03, 0.03), m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(0.15, 0.78, 0))
			var shell: StandardMaterial3D = m.call("tile", Color(1.0, 0.92, 0.7), 2.5)
			tube(root, 0.12, 0.2, 0.18, shell, Vector3(0.3, 0.55, 0), Vector3.ZERO, 8)
			tube(root, 0.2, 0.12, 0.18, shell, Vector3(0.3, 0.37, 0), Vector3.ZERO, 8)
			ball(root, 0.035, m.call("plain", Color(1, 0.6, 0.3)), Vector3(0.3, 0.25, 0))
		"banana_leaf":
			tube(root, 0.05, 0.04, 0.35, m.call("plain", Color(0.35, 0.5, 0.22)), Vector3(0, 0.17, 0))
			for i in 4:
				var a := TAU * i / 4.0 + 0.4
				var leaf: StandardMaterial3D = m.call("foliage", Color(0.4, 0.72, 0.3))
				box(root, Vector3(0.22, 0.85, 0.02), leaf, Vector3(cos(a) * 0.18, 0.7, sin(a) * 0.18), Vector3(sin(a) * 0.45, -a, cos(a) * -0.45))
		"scrap_tire":
			ring(root, 0.4, 0.22, m.call("plain", Color(0.13, 0.13, 0.14)), Vector3(0, 0.1, 0))
			tube(root, 0.22, 0.22, 0.04, m.call("rust", Color(0.7, 0.7, 0.7)), Vector3(0, 0.1, 0))
		"parol":
			tube(root, 0.025, 0.025, 0.5, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(0, 0.25, 0))
			var star: StandardMaterial3D = m.call("fabric", Color(1.0, 0.25, 0.3), 2.0)
			for i in 5:
				var a := TAU * i / 5.0
				prism(root, Vector3(0.12, 0.28, 0.06), star, Vector3(sin(a) * 0.15, 0.72 + cos(a) * 0.15, 0), Vector3(0, 0, -a))
			tube(root, 0.1, 0.1, 0.07, m.call("fabric", Color(1.0, 0.85, 0.2), 2.0), Vector3(0, 0.72, 0), Vector3(PI / 2, 0, 0))
			for x: float in [-0.06, 0.06]:
				box(root, Vector3(0.03, 0.3, 0.01), m.call("fabric", Color(1.0, 0.85, 0.2)), Vector3(x, 0.42, 0.02))
		"bilao":
			box(root, Vector3(0.06, 0.25, 0.06), m.call("bamboo", Color(0.8, 0.65, 0.35)), Vector3(0, 0.12, 0.05))
			tube(root, 0.42, 0.4, 0.05, m.call("nipa", Color(0.92, 0.78, 0.5)), Vector3(0, 0.45, 0), Vector3(PI / 2.0, 0, 0), 14)
			ring(root, 0.43, 0.39, m.call("bamboo", Color(0.7, 0.52, 0.28)), Vector3(0, 0.45, -0.01), Vector3(PI / 2.0, 0, 0))
		"sawali_panel":
			box(root, Vector3(0.9, 1.15, 0.04), m.call("nipa", Color(0.85, 0.72, 0.48)), Vector3(0, 0.6, 0))
			for x: float in [-0.46, 0.46]:
				box(root, Vector3(0.05, 1.2, 0.06), m.call("bamboo", Color(0.8, 0.66, 0.38)), Vector3(x, 0.6, 0))
		"plastic_bottles":
			for i in 6:
				var a := TAU * i / 6.0
				var bottle: StandardMaterial3D = m.call("plain", [Color(0.55, 0.85, 0.75), Color(0.45, 0.7, 0.95), Color(0.6, 0.9, 0.5)][i % 3], 0.2)
				var p := Vector3(cos(a) * 0.16, 0, sin(a) * 0.16) if i else Vector3.ZERO
				tube(root, 0.06, 0.05, 0.3, bottle, p + Vector3(0, 0.15, 0))
				tube(root, 0.02, 0.02, 0.06, m.call("plain", Color(0.9, 0.2, 0.2)), p + Vector3(0, 0.33, 0))
		"coconut_shells":
			var shell: StandardMaterial3D = m.call("bark", Color(0.5, 0.33, 0.18))
			for p: Vector3 in [Vector3(-0.15, 0.09, 0), Vector3(0.15, 0.09, 0), Vector3(0, 0.09, 0.15), Vector3(0, 0.24, 0.05)]:
				ball(root, 0.14, shell, p, 0.7)
		"tarpaulin":
			for x: float in [-0.48, 0.48]:
				tube(root, 0.025, 0.025, 1.25, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(x, 0.62, 0))
			box(root, Vector3(0.94, 0.55, 0.015), m.call("fabric", Color(0.97, 0.97, 0.97)), Vector3(0, 0.92, 0))
			box(root, Vector3(0.94, 0.08, 0.02), m.call("fabric", Color(0.2, 0.45, 0.9)), Vector3(0, 1.17, 0))
			box(root, Vector3(0.94, 0.08, 0.02), m.call("fabric", Color(0.95, 0.3, 0.6)), Vector3(0, 0.67, 0))
			for z: float in [-0.012, 0.012]:
				var label := text(root, "HAPPY 7th BDAY\nJUN-JUN!", Vector3(0, 0.92, z), 0.0028, Color(0.9, 0.15, 0.35))
				if z > 0.0:
					label.rotation.y = PI
		"chrome_horse":
			var chrome: StandardMaterial3D = m.call("metal", Color(0.92, 0.94, 0.98))
			box(root, Vector3(0.3, 0.06, 0.5), m.call("metal", Color(0.3, 0.3, 0.32)), Vector3(0, 0.03, 0))
			box(root, Vector3(0.14, 0.18, 0.38), chrome, Vector3(0, 0.33, 0.02))
			box(root, Vector3(0.1, 0.22, 0.1), chrome, Vector3(0, 0.5, -0.16), Vector3(-0.5, 0, 0))
			box(root, Vector3(0.09, 0.09, 0.18), chrome, Vector3(0, 0.62, -0.25))
			for x: float in [-0.05, 0.05]:
				for z: float in [-0.14, 0.15]:
					box(root, Vector3(0.04, 0.24, 0.04), chrome, Vector3(x, 0.16, z), Vector3(0.3 if z < 0 else -0.2, 0, 0))
			box(root, Vector3(0.03, 0.2, 0.05), chrome, Vector3(0, 0.38, 0.24), Vector3(0.7, 0, 0))
		"rice_sack":
			var sack: StandardMaterial3D = m.call("fabric", Color(0.92, 0.9, 0.82))
			box(root, Vector3(0.55, 0.42, 0.35), sack, Vector3(0, 0.21, 0))
			ball(root, 0.2, sack, Vector3(0, 0.44, 0), 0.5)
			box(root, Vector3(0.56, 0.06, 0.36), m.call("fabric", Color(0.2, 0.5, 0.25)), Vector3(0, 0.18, 0))
		"old_umbrella":
			tube(root, 0.02, 0.02, 1.0, m.call("metal", Color(0.4, 0.4, 0.42)), Vector3(0, 0.5, 0))
			var canopy_a: StandardMaterial3D = m.call("fabric", Color(0.9, 0.2, 0.25))
			var canopy_b: StandardMaterial3D = m.call("fabric", Color(0.98, 0.95, 0.9))
			for i in 8:
				var a := TAU * i / 8.0
				var droop := 0.15 if i == 3 else 0.0
				box(root, Vector3(0.24, 0.02, 0.5), canopy_a if i % 2 else canopy_b, Vector3(sin(a) * 0.22, 0.92 - droop, cos(a) * 0.22), Vector3(-0.42 - droop, a, 0))
		"plywood":
			box(root, Vector3(0.9, 1.15, 0.05), m.call("wood", Color(0.86, 0.68, 0.45)), Vector3(0, 0.6, 0))
			box(root, Vector3(0.06, 0.3, 0.12), m.call("wood", Color(0.6, 0.45, 0.3)), Vector3(-0.3, 0.15, 0.05))
			box(root, Vector3(0.06, 0.3, 0.12), m.call("wood", Color(0.6, 0.45, 0.3)), Vector3(0.3, 0.15, 0.05))
		"banderitas":
			for x: float in [-0.45, 0.45]:
				tube(root, 0.02, 0.02, 0.65, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(x, 0.32, 0))
			box(root, Vector3(0.92, 0.01, 0.01), m.call("plain", Color(0.2, 0.2, 0.2)), Vector3(0, 0.6, 0))
			for i in 7:
				var flag_mat: StandardMaterial3D = m.call("fabric", [Color(1, 0.2, 0.25), Color(1, 0.85, 0.2), Color(0.2, 0.45, 1), Color(0.3, 0.8, 0.4)][i % 4], 0.3)
				prism(root, Vector3(0.1, 0.14, 0.005), flag_mat, Vector3(-0.39 + i * 0.13, 0.53, 0), Vector3(0, 0, PI))
		"electric_fan":
			var body: StandardMaterial3D = m.call("plain", Color(0.35, 0.6, 0.85))
			tube(root, 0.18, 0.2, 0.06, body, Vector3(0, 0.03, 0))
			tube(root, 0.03, 0.03, 0.55, m.call("metal", Color(0.8, 0.8, 0.82)), Vector3(0, 0.3, 0))
			box(root, Vector3(0.14, 0.14, 0.2), body, Vector3(0, 0.62, 0.06))
			ring(root, 0.27, 0.25, m.call("metal", Color(0.85, 0.85, 0.88)), Vector3(0, 0.66, -0.06), Vector3(PI / 2.0, 0, 0))
			var blades := Node3D.new()
			blades.position = Vector3(0, 0.66, -0.06)
			blades.add_to_group("spin")
			root.add_child(blades)
			for i in 3:
				box(blades, Vector3(0.09, 0.22, 0.01), m.call("plain", Color(0.75, 0.9, 1.0)), Vector3(sin(TAU * i / 3.0) * 0.12, cos(TAU * i / 3.0) * 0.12, 0), Vector3(0, 0, -TAU * i / 3.0))
		"tricycle_wheels":
			for x: float in [-0.2, 0.2]:
				ring(root, 0.42, 0.28, Mats.obj("plain", Color(0.1, 0.1, 0.1)), Vector3(x, 0.42, 0), Vector3(0, 0, PI / 2.0))
				tube(root, 0.28, 0.28, 0.08, Mats.obj("metal", Color(0.85, 0.85, 0.2)), Vector3(x, 0.42, 0), Vector3(0, 0, PI / 2.0))
			tube(root, 0.04, 0.04, 0.5, Mats.obj("metal", Color(0.6, 0.6, 0.6)), Vector3(0, 0.42, 0), Vector3(0, 0, PI / 2.0))
		_:
			box(root, Vector3(0.4, 0.4, 0.4), m.call("plain", Color.MAGENTA), Vector3(0, 0.2, 0))
	return root


# --- Carts and floats ---

static func wheel(parent: Node3D, pos: Vector3, level: int) -> Node3D:
	var hub := Node3D.new()
	hub.position = pos
	hub.add_to_group("wheel")
	parent.add_child(hub)
	var radius := 0.45 if level == 0 else 0.5
	var tire := Mats.obj("plain", Color(0.1, 0.1, 0.11))
	if level == 0:
		ring(hub, radius, radius - 0.06, tire, Vector3.ZERO, Vector3(0, 0, PI / 2.0))
		for i in 6:
			box(hub, Vector3(0.015, radius * 1.85, 0.015), Mats.obj("metal", Color(0.8, 0.8, 0.82)), Vector3.ZERO, Vector3(PI * i / 6.0, 0, 0))
	else:
		ring(hub, radius, radius - 0.15, tire, Vector3.ZERO, Vector3(0, 0, PI / 2.0))
		tube(hub, radius - 0.15, radius - 0.15, 0.1, Mats.obj("metal", Color(0.85, 0.82, 0.25)), Vector3.ZERO, Vector3(0, 0, PI / 2.0), 12)
		for i in 3:
			box(hub, Vector3(0.12, radius * 0.6, 0.05), Mats.obj("metal", Color(0.3, 0.3, 0.3)), Vector3.ZERO, Vector3(PI * i / 3.0, 0, 0))
	tube(hub, 0.05, 0.05, 0.16, Mats.obj("metal", Color(0.5, 0.5, 0.5)), Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	return hub


## Height of the deck top. Without wheels the cart rests on hollow blocks.
static func deck_height(wheels_on: bool) -> float:
	return 0.75 if wheels_on else 0.36


## World position of a slot's mount point on a cart at the origin.
static func mount_point(slot: SlotDef, wheels_on: bool) -> Vector3:
	return slot.local_pos + Vector3(0, deck_height(wheels_on) - 0.75, 0)


## The bamboo-and-plywood kariton with everything screwed to it.
static func cart(grid: SlotGrid, wheels_on: bool, wheel_level := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "CartModel"
	var drop := deck_height(wheels_on) - 0.75
	var wood := Mats.obj("wood", Color(0.72, 0.5, 0.3))
	var bamboo := Mats.obj("bamboo", Color(0.88, 0.76, 0.45))
	box(root, Vector3(1.8, 0.1, 3.9), wood, Vector3(0, 0.7 + drop, 0))
	for x: float in [-0.92, 0.92]:
		tube(root, 0.06, 0.06, 4.0, bamboo, Vector3(x, 0.64 + drop, 0), Vector3(PI / 2.0, 0, 0))
	for z: float in [-1.85, 0.0, 1.85]:
		tube(root, 0.05, 0.05, 1.9, bamboo, Vector3(0, 0.62 + drop, z), Vector3(0, 0, PI / 2.0))
	# Push bar at the back.
	for x: float in [-0.6, 0.6]:
		tube(root, 0.035, 0.035, 0.7, bamboo, Vector3(x, 0.95 + drop, 2.15), Vector3(-0.5, 0, 0))
	tube(root, 0.04, 0.04, 1.4, bamboo, Vector3(0, 1.25 + drop, 2.32), Vector3(0, 0, PI / 2.0))
	var plate := box(root, Vector3(0.7, 0.18, 0.03), Mats.obj("plain", Color(0.95, 0.85, 0.2)), Vector3(0, 0.55 + drop, -1.97))
	text(plate, "KAROSA", Vector3(0, 0, -0.02), 0.0025, Color(0.1, 0.15, 0.5), Vector3(0, PI, 0))
	if wheels_on:
		for x: float in [-WHEEL_X, WHEEL_X]:
			for z: float in [-WHEEL_Z, WHEEL_Z]:
				wheel(root, Vector3(x, 0.45 if wheel_level == 0 else 0.5, z), wheel_level)
		for z: float in [-WHEEL_Z, WHEEL_Z]:
			tube(root, 0.03, 0.03, 2.1, Mats.obj("metal", Color(0.45, 0.45, 0.45)), Vector3(0, 0.45, z), Vector3(0, 0, PI / 2.0))
	else:
		for x: float in [-0.7, 0.7]:
			for z: float in [-1.4, 1.4]:
				box(root, Vector3(0.4, 0.3, 0.2), Mats.obj("hollow_block", Color(0.8, 0.8, 0.78)), Vector3(x, 0.15, z))
	var roof_poles := {}
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		var node := scrap(placed["scrap"], placed["state"], placed.get("tint", Color.WHITE))
		node.name = String(slot.id)
		node.position = mount_point(slot, wheels_on)
		node.rotation.y = SOCKET_YAW[slot.socket]
		root.add_child(node)
		if slot.socket == SlotDef.Socket.ROOF:
			roof_poles[slot.local_pos.z] = slot.local_pos.y
		elif slot.socket == SlotDef.Socket.SIDE_L or slot.socket == SlotDef.Socket.SIDE_R:
			box(root, Vector3(0.2, 0.06, 0.4), wood, node.position + Vector3(-signf(slot.local_pos.x) * 0.08, -0.03, 0))
	for z: float in roof_poles:
		var top: float = roof_poles[z] + drop
		var base := 0.75 + drop
		tube(root, 0.05, 0.05, top - base, bamboo, Vector3(0, (top + base) / 2.0, z))
		box(root, Vector3(0.5, 0.05, 0.5), wood, Vector3(0, top - 0.025, z))
	return root


## A rival barangay's float for the parade.
static func rival_float(theme: int, banner: String, seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var skirt_color := Color.from_hsv(rng.randf(), 0.55, 0.9)
	box(body, Vector3(2.4, 0.5, 5.0), Mats.obj("fabric", skirt_color), Vector3(0, 0.55, 0))
	box(body, Vector3(2.5, 0.1, 5.1), Mats.obj("wood", Color(0.75, 0.55, 0.35)), Vector3(0, 0.85, 0))
	for x: float in [-1.1, 1.1]:
		for z: float in [-1.8, 1.8]:
			wheel(root, Vector3(x, 0.45, z), 1)
	# Flower trim along the edge.
	for i in 18:
		var z := -2.4 + i * 0.28
		for x: float in [-1.22, 1.22]:
			ball(body, 0.1, Mats.obj("fabric", [Color(1, 0.4, 0.6), Color(1, 0.85, 0.2), Color(1, 1, 1)][i % 3], 0.2), Vector3(x, 0.92, z))
	match theme:
		0:  # Carabao
			var grey := Mats.obj("fabric", Color(0.42, 0.4, 0.42))
			box(body, Vector3(1.0, 0.9, 1.9), grey, Vector3(0, 1.55, 0.3))
			box(body, Vector3(0.6, 0.6, 0.7), grey, Vector3(0, 1.85, -0.9))
			for side: float in [-1.0, 1.0]:
				tube(body, 0.08, 0.02, 0.9, Mats.obj("tile", Color(0.92, 0.9, 0.82)), Vector3(side * 0.55, 2.2, -0.95), Vector3(0, 0, side * -1.2))
				box(body, Vector3(0.22, 0.6, 0.22), grey, Vector3(side * 0.35, 1.2, -0.4))
				box(body, Vector3(0.22, 0.6, 0.22), grey, Vector3(side * 0.35, 1.2, 1.0))
		1:  # Mango
			ball(body, 1.0, Mats.obj("fabric", Color(1.0, 0.78, 0.15)), Vector3(0, 2.0, 0), 1.3)
			box(body, Vector3(0.6, 0.08, 0.3), Mats.obj("foliage", Color(0.3, 0.7, 0.3)), Vector3(0.25, 3.3, 0), Vector3(0, 0, -0.4))
		2:  # Bangus
			var fish := Mats.obj("metal", Color(0.75, 0.82, 0.9))
			ball(body, 0.7, fish, Vector3(0, 1.8, 0), 0.9)
			box(body, Vector3(0.12, 1.0, 1.3), fish, Vector3(0, 1.8, 0.2))
			prism(body, Vector3(1.0, 0.8, 0.1), fish, Vector3(0, 1.8, 1.55), Vector3(PI / 2.0, 0, PI / 2.0))
			ball(body, 0.1, Mats.obj("plain", Color(0.05, 0.05, 0.05)), Vector3(0.5, 2.0, -0.55))
		_:  # Sun of the flag
			var gold := Mats.obj("fabric", Color(1.0, 0.82, 0.2), 0.6)
			tube(body, 0.75, 0.75, 0.15, gold, Vector3(0, 2.1, 0), Vector3(PI / 2.0, 0, 0), 16)
			for i in 8:
				var a := TAU * i / 8.0
				prism(body, Vector3(0.35, 0.7, 0.1), gold, Vector3(sin(a) * 1.05, 2.1 + cos(a) * 1.05, 0), Vector3(0, 0, -a))
	for i in 4:
		var sample: ScrapDef = Catalog.SCRAPS[rng.randi() % Catalog.SCRAPS.size()]
		var prop := scrap(sample, SlotGrid.State.PAINTED_LIT, Color.from_hsv(rng.randf(), 0.6, 1.0))
		prop.position = Vector3(-0.85 if i % 2 else 0.85, 0.9, -2.0 if i < 2 else 2.0)
		body.add_child(prop)
	var sign := box(body, Vector3(2.2, 0.45, 0.06), Mats.obj("fabric", Color(0.98, 0.96, 0.9)), Vector3(0, 1.25, -2.56))
	text(sign, banner, Vector3(0, 0, -0.04), 0.0035, Color(0.7, 0.1, 0.15), Vector3(0, PI, 0))
	return root


# --- Tools held in first person ---

static func saw() -> Node3D:
	var root := Node3D.new()
	box(root, Vector3(0.02, 0.12, 0.55), Mats.obj("metal", Color(0.8, 0.82, 0.85)), Vector3(0, 0, -0.2))
	box(root, Vector3(0.05, 0.14, 0.14), Mats.obj("wood", Color(0.6, 0.35, 0.18)), Vector3(0, 0.03, 0.1))
	return root


static func drill() -> Node3D:
	var root := Node3D.new()
	box(root, Vector3(0.08, 0.1, 0.24), Mats.obj("plain", Color(0.95, 0.65, 0.1)), Vector3(0, 0, 0))
	box(root, Vector3(0.06, 0.18, 0.08), Mats.obj("plain", Color(0.15, 0.15, 0.15)), Vector3(0, -0.12, 0.06), Vector3(0.25, 0, 0))
	var bit := tube(root, 0.012, 0.004, 0.14, Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3(0, 0, -0.18), Vector3(PI / 2.0, 0, 0), 6)
	bit.name = "Bit"
	return root


static func brush() -> Node3D:
	var root := Node3D.new()
	box(root, Vector3(0.03, 0.03, 0.28), Mats.obj("wood", Color(0.7, 0.5, 0.3)), Vector3(0, 0, 0.05))
	box(root, Vector3(0.09, 0.035, 0.06), Mats.obj("metal", Color(0.7, 0.7, 0.7)), Vector3(0, 0, -0.11))
	var bristles := box(root, Vector3(0.085, 0.03, 0.07), Mats.obj("fabric", Color(0.9, 0.85, 0.7)), Vector3(0, 0, -0.17))
	bristles.name = "Bristles"
	return root


static func hand() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.08, 0.2)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Mats.obj("plain", Color(0.76, 0.55, 0.4))
	return node
