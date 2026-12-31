class_name MeshKit
extends RefCounted
## Placeholder models built from primitives. Swap any of these for a Blender
## .glb later: keep the origin at the base and the front facing -Z.

const WHEEL_X := 1.0
const WHEEL_Z := 1.4
## Turns a mounted part to face outward from its socket.
const SOCKET_YAW := {
	SlotDef.Socket.FRONT: 0.0, SlotDef.Socket.TAIL: PI, SlotDef.Socket.SIDE_L: PI / 2.0,
	SlotDef.Socket.SIDE_R: -PI / 2.0, SlotDef.Socket.DECK: 0.0, SlotDef.Socket.ROOF: 0.0, SlotDef.Socket.PANEL: 0.0, SlotDef.Socket.MIRROR: 0.0,
	SlotDef.Socket.PLANTER: 0.0,
}
## Deck size of the starter chassis before it is extended.
const DECK_W := 1.8
const DECK_L := 3.9
## Wheel radius, tire width and extra track width for each wheel set:
## bicycle, tricycle, motorcycle, car.
const WHEEL_RADIUS := [0.45, 0.5, 0.46, 0.55]
const TIRE_WIDTH := [0.07, 0.15, 0.12, 0.24]
const TRACK_EXTRA := [0.0, 0.0, 0.02, 0.1]
## Potted flowers: pot colour, petal colour, centre colour, look.
const FLOWER_LOOKS := {
	"gumamela": [Color(0.7, 0.4, 0.25), Color(0.9, 0.08, 0.15), Color(1.0, 0.85, 0.3), "star"],
	"bougainvillea": [Color(0.75, 0.75, 0.78), Color(0.9, 0.2, 0.6), Color(0.95, 0.9, 0.8), "cluster"],
	"marigold": [Color(0.3, 0.3, 0.32), Color(1.0, 0.55, 0.1), Color(0.9, 0.4, 0.05), "ball"],
	"ilang_ilang": [Color(0.95, 0.95, 0.92), Color(0.85, 0.85, 0.3), Color(0.55, 0.6, 0.2), "droop"],
	"waling_waling": [Color(0.95, 0.95, 0.92), Color(0.85, 0.45, 0.75), Color(0.6, 0.15, 0.35), "orchid"],
	"calachuchi": [Color(0.7, 0.4, 0.25), Color(0.98, 0.97, 0.93), Color(1.0, 0.82, 0.25), "star"],
	"mums": [Color(0.75, 0.75, 0.78), Color(1.0, 0.6, 0.78), Color(0.98, 0.98, 0.95), "ball"],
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
	mesh.radial_segments = Graphics.sides(12)
	mesh.rings = Graphics.sides(6)
	return _mesh(parent, mesh, mat, pos)


static func tube(parent: Node3D, bottom: float, top: float, height: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = Graphics.sides(sides)
	mesh.rings = 1
	return _mesh(parent, mesh, mat, pos, rot)


static func ring(parent: Node3D, outer: float, inner: float, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer
	mesh.inner_radius = inner
	mesh.rings = Graphics.sides(16)
	mesh.ring_segments = Graphics.sides(6)
	return _mesh(parent, mesh, mat, pos, rot)


static func prism(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, mat, pos, rot)


## A cylinder from a to b, for frames, rails and push bars.
static func rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, sides := 8) -> MeshInstance3D:
	var length := a.distance_to(b)
	var node := tube(parent, radius, radius, length, mat, (a + b) / 2.0, Vector3.ZERO, sides)
	var dir := (b - a) / maxf(length, 0.0001)
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		node.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	elif dir.y < 0.0:
		node.basis = Basis(Vector3.RIGHT, PI)
	return node


static func text(parent: Node3D, words: String, pos: Vector3, size := 0.004, color := Color.WHITE, rot := Vector3.ZERO) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.pixel_size = size
	label.font_size = 64
	label.outline_size = 12
	label.modulate = color
	label.font = Fonts.display()
	label.double_sided = false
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
	if "clothes" in data.tags:
		return _clothes_model(root, data)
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
				var label := text(root, "HAPPY 7th BDAY\nJUN-JUN!", Vector3(0, 0.92, z), 0.0013, Color(0.9, 0.15, 0.35))
				if z < 0.0:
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
		"tricycle_wheels", "moto_wheels", "car_wheels":
			# Two wheels of the set standing side by side, faces to the front.
			var level: int = Catalog.WHEEL_LEVELS[data.id]
			var r: float = WHEEL_RADIUS[level]
			var stand := Node3D.new()
			stand.rotation.y = PI / 2.0
			root.add_child(stand)
			for z: float in [-0.22, 0.22]:
				wheel(stand, Vector3(0, r, z), level, &"", 1.0 if z < 0.0 else -1.0)
		"moto_mags", "moto_chrome", "car_alloy", "car_chrome":
			var level: int = Catalog.RIM_LEVELS[data.id]
			var stand := Node3D.new()
			stand.rotation.y = PI / 2.0
			root.add_child(stand)
			wheel(stand, Vector3(0, WHEEL_RADIUS[level], 0), level, data.id, 1.0)
		"wheel_racing", "wheel_ship", "wheel_chrome":
			var holder := Node3D.new()
			holder.position = Vector3(0, 0.26, 0)
			root.add_child(holder)
			steering_wheel(holder, data.id)
		"chrome_mirror", "cracked_mirror", "broken_mirror":
			var arm: StandardMaterial3D = m.call("metal", Color(0.85, 0.87, 0.9) if data.id == &"chrome_mirror" else Color(0.35, 0.33, 0.3))
			tube(root, 0.018, 0.018, 0.34, arm, Vector3(0, 0.17, 0))
			box(root, Vector3(0.24, 0.16, 0.05), arm, Vector3(0, 0.38, 0))
			var glass := Mats.obj("plain", Color(0.65, 0.82, 1.0), 0.5)
			if data.id == &"broken_mirror":
				box(root, Vector3(0.1, 0.13, 0.01), glass, Vector3(-0.05, 0.38, 0.028))
				box(root, Vector3(0.09, 0.13, 0.01), Mats.obj("plain", Color(0.1, 0.1, 0.1)), Vector3(0.055, 0.38, 0.028))
			else:
				box(root, Vector3(0.21, 0.13, 0.01), glass, Vector3(0, 0.38, 0.028))
			if data.id == &"cracked_mirror":
				for crack: float in [0.7, -0.4, 1.9]:
					box(root, Vector3(0.006, 0.11, 0.004), Mats.obj("plain", Color(0.08, 0.08, 0.1)), Vector3(0.02, 0.38, 0.036), Vector3(0, 0, crack))
		"ebike_motor", "ebike_motor_wp":
			var shell := Mats.obj("metal", Color(0.2, 0.45, 0.85) if data.id == &"ebike_motor_wp" else Color(0.3, 0.3, 0.33))
			tube(root, 0.16, 0.16, 0.16, shell, Vector3(0, 0.16, 0), Vector3(0, 0, PI / 2.0), 14)
			tube(root, 0.05, 0.05, 0.24, Mats.obj("metal", Color(0.8, 0.8, 0.82)), Vector3(0, 0.16, 0), Vector3(0, 0, PI / 2.0), 8)
			box(root, Vector3(0.1, 0.02, 0.2), Mats.obj("plain", Color(1.0, 0.7, 0.1), 0.6), Vector3(0, 0.33, 0))
		"seal_kit":
			box(root, Vector3(0.26, 0.1, 0.18), Mats.obj("plain", Color(0.9, 0.55, 0.1)), Vector3(0, 0.05, 0))
			ring(root, 0.07, 0.045, Mats.obj("plain", Color(0.08, 0.08, 0.08)), Vector3(0, 0.12, 0))
		"solar_panel_wp":
			tube(root, 0.03, 0.03, 0.55, m.call("metal", Color(0.6, 0.6, 0.62)), Vector3(0, 0.27, 0.05))
			var wp := box(root, Vector3(0.9, 0.05, 0.6), Mats.obj("metal", Color(0.1, 0.35, 0.6)), Vector3(0, 0.58, 0), Vector3(-0.5, 0, 0))
			for edge: float in [-0.45, 0.45]:
				box(wp, Vector3(0.04, 0.07, 0.62), Mats.obj("plain", Color(0.06, 0.06, 0.07)), Vector3(edge, 0, 0))
			for edge: float in [-0.3, 0.3]:
				box(wp, Vector3(0.94, 0.07, 0.04), Mats.obj("plain", Color(0.06, 0.06, 0.07)), Vector3(0, 0, edge))
		"videoke":
			box(root, Vector3(0.6, 0.8, 0.45), Mats.obj("plain", Color(0.12, 0.12, 0.15)), Vector3(0, 0.4, 0))
			box(root, Vector3(0.45, 0.28, 0.02), Mats.obj("plain", Color(0.3, 0.6, 1.0), 2.0), Vector3(0, 0.6, -0.23))
			tube(root, 0.14, 0.12, 0.03, Mats.obj("plain", Color(0.25, 0.25, 0.28)), Vector3(0, 0.25, -0.23), Vector3(PI / 2.0, 0, 0), 12)
			box(root, Vector3(0.5, 0.05, 0.02), Mats.obj("plain", Color(1.0, 0.3, 0.6), 2.5), Vector3(0, 0.82, -0.23))
			var mic := tube(root, 0.025, 0.02, 0.18, Mats.obj("metal", Color(0.7, 0.7, 0.72)), Vector3(0.38, 0.5, -0.1), Vector3(0, 0, 0.4))
			ball(mic, 0.035, Mats.obj("metal", Color(0.3, 0.3, 0.32)), Vector3(0, 0.1, 0))
		"strobe_light":
			box(root, Vector3(0.3, 0.06, 0.2), Mats.obj("metal", Color(0.2, 0.2, 0.22)), Vector3(0, 0.03, 0))
			for x: float in [-0.13, 0.13]:
				box(root, Vector3(0.03, 0.3, 0.03), Mats.obj("metal", Color(0.2, 0.2, 0.22)), Vector3(x, 0.18, 0))
			box(root, Vector3(0.24, 0.16, 0.16), Mats.obj("metal", Color(0.15, 0.15, 0.17)), Vector3(0, 0.32, 0))
			box(root, Vector3(0.2, 0.12, 0.02), Mats.obj("plain", Color(1, 1, 1), 4.0 if lit else 1.0), Vector3(0, 0.32, -0.085))
		"rope_lights":
			var glow := Mats.obj("plain", Color(1.0, 0.75, 0.25), 3.0 if lit else 0.8)
			for i in 3:
				ring(root, 0.28 - i * 0.04, 0.25 - i * 0.04, glow, Vector3(0, 0.03 + i * 0.04, 0))
			box(root, Vector3(0.08, 0.05, 0.05), Mats.obj("plain", Color(0.15, 0.15, 0.15)), Vector3(0.3, 0.03, 0))
		"neon_sign":
			box(root, Vector3(0.9, 0.5, 0.04), Mats.obj("plain", Color(0.08, 0.08, 0.1)), Vector3(0, 0.45, 0))
			for x: float in [-0.35, 0.35]:
				box(root, Vector3(0.04, 0.2, 0.04), Mats.obj("metal", Color(0.3, 0.3, 0.3)), Vector3(x, 0.1, 0))
			box(root, Vector3(0.8, 0.02, 0.03), Mats.obj("plain", Color(0.3, 0.6, 1.0), 3.0), Vector3(0, 0.66, -0.03))
			box(root, Vector3(0.8, 0.02, 0.03), Mats.obj("plain", Color(0.3, 0.6, 1.0), 3.0), Vector3(0, 0.24, -0.03))
			var neon := text(root, "FIESTA", Vector3(0, 0.45, -0.025), 0.004, Color(1.0, 0.35, 0.75))
			neon.rotation.y = PI
			neon.modulate = Color(1.0, 0.45, 0.85) * (1.6 if lit else 1.0)
		"electric_horn":
			box(root, Vector3(0.16, 0.12, 0.1), Mats.obj("plain", Color(0.12, 0.12, 0.13)), Vector3(0, 0.06, 0.05))
			tube(root, 0.03, 0.11, 0.16, Mats.obj("plain", Color(0.85, 0.12, 0.12)), Vector3(0, 0.1, -0.1), Vector3(PI / 2.0, 0, 0), 10)
			for x: float in [-0.03, 0.03]:
				box(root, Vector3(0.01, 0.01, 0.2), Mats.obj("plain", [Color(0.9, 0.1, 0.1), Color(0.1, 0.1, 0.1)][int(x > 0.0)]), Vector3(x, 0.02, 0.15))
		"jeep_horn":
			var chrome: StandardMaterial3D = Mats.obj("metal", Color(0.92, 0.94, 0.98))
			box(root, Vector3(0.3, 0.05, 0.12), Mats.obj("metal", Color(0.3, 0.3, 0.32)), Vector3(0, 0.03, 0))
			for x: float in [-0.08, 0.08]:
				tube(root, 0.025, 0.09 + absf(x) * 0.3, 0.45 + x, chrome, Vector3(x, 0.13, -0.05), Vector3(PI / 2.0, 0, 0), 10)
		"hubcaps":
			var chrome: StandardMaterial3D = m.call("metal", Color(0.92, 0.94, 0.98))
			for i in 3:
				tube(root, 0.22, 0.2, 0.04, chrome, Vector3(0, 0.03 + i * 0.05, 0), Vector3.ZERO, 12)
			var leaning := tube(root, 0.22, 0.2, 0.04, chrome, Vector3(0, 0.25, 0.12), Vector3(1.2, 0, 0), 12)
			ball(leaning, 0.05, m.call("metal", Color(0.8, 0.8, 0.85)), Vector3(0, 0.03, 0), 0.5)
		"old_sign":
			var post: StandardMaterial3D = m.call("wood", Color(0.5, 0.35, 0.22))
			for x: float in [-0.35, 0.35]:
				box(root, Vector3(0.06, 0.9, 0.06), post, Vector3(x, 0.45, 0.02))
			var board := box(root, Vector3(0.9, 0.42, 0.04), m.call("wood", Color(0.2, 0.45, 0.75)), Vector3(0, 0.7, 0))
			for z: float in [-0.025, 0.025]:
				var label := text(board, "MABUHAY!\nFIESTA 1998", Vector3(0, 0, z), 0.0024, Color(1.0, 0.92, 0.4))
				if z > 0.0:
					label.rotation.y = PI
		"galvanized_yero":
			var sheet: StandardMaterial3D = m.call("metal", Color(0.82, 0.84, 0.86))
			var sheet_panel := box(root, Vector3(1.0, 1.3, 0.03), sheet, Vector3(0, 0.66, 0), Vector3(0.08, 0, 0.03))
			for i in 6:
				box(sheet_panel, Vector3(0.03, 1.3, 0.05), sheet, Vector3(-0.42 + i * 0.17, 0, 0))
		"bote":
			var glass := Mats.obj("plain", [Color(0.3, 0.55, 0.3), Color(0.45, 0.3, 0.12)][hash(root.get_instance_id()) % 2], 0.15)
			tube(root, 0.04, 0.04, 0.16, glass, Vector3(0, 0.04, 0), Vector3(0, 0, PI / 2.0))
			tube(root, 0.04, 0.015, 0.06, glass, Vector3(0.1, 0.04, 0), Vector3(0, 0, -PI / 2.0))
			tube(root, 0.014, 0.014, 0.05, glass, Vector3(0.15, 0.04, 0), Vector3(0, 0, PI / 2.0))
		"plastik":
			var pet := Mats.obj("plain", Color(0.75, 0.9, 0.95), 0.1)
			tube(root, 0.035, 0.035, 0.18, pet, Vector3(0, 0.035, 0), Vector3(0, 0, PI / 2.0))
			tube(root, 0.035, 0.012, 0.05, pet, Vector3(0.11, 0.035, 0), Vector3(0, 0, -PI / 2.0))
			tube(root, 0.014, 0.014, 0.03, Mats.obj("plain", [Color(0.9, 0.15, 0.15), Color(0.15, 0.5, 0.9), Color(0.95, 0.8, 0.1)][hash(root.get_instance_id()) % 3]), Vector3(0.15, 0.035, 0), Vector3(0, 0, PI / 2.0))
			box(root, Vector3(0.08, 0.072, 0.072), Mats.obj("plain", Color(0.9, 0.2, 0.2)), Vector3(-0.02, 0.035, 0))
		"lata":
			tube(root, 0.04, 0.04, 0.1, Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3(0, 0.05, 0))
			tube(root, 0.041, 0.041, 0.06, Mats.obj("plain", [Color(0.85, 0.15, 0.1), Color(0.95, 0.85, 0.2), Color(0.2, 0.5, 0.25)][hash(root.get_instance_id()) % 3]), Vector3(0, 0.05, 0))
		"alum":
			var can := box(root, Vector3(0.13, 0.035, 0.07), Mats.obj("metal", [Color(0.85, 0.1, 0.1), Color(0.15, 0.3, 0.8), Color(0.2, 0.7, 0.3)][hash(root.get_instance_id()) % 3]), Vector3(0, 0.02, 0))
			can.rotation.y = 0.6
		"bakal":
			var rust: StandardMaterial3D = Mats.obj("rust", Color(0.85, 0.8, 0.78))
			box(root, Vector3(0.6, 0.04, 0.4), rust, Vector3(0, 0.02, 0), Vector3(0, 0.3, 0.05))
			for i in 3:
				tube(root, 0.02, 0.02, 0.8, rust, Vector3(-0.1 + i * 0.1, 0.07 + i * 0.03, 0), Vector3(PI / 2.0, 0.5 * i, 0))
			box(root, Vector3(0.25, 0.2, 0.06), rust, Vector3(0.15, 0.12, 0.08), Vector3(0.2, 0, 0.6))
		"karton":
			var card := Mats.obj("fabric", Color(0.72, 0.55, 0.35))
			for i in 3:
				box(root, Vector3(0.7 - i * 0.05, 0.025, 0.5 - i * 0.04), card, Vector3(0, 0.013 + i * 0.026, 0), Vector3(0, i * 0.15, 0))
			box(root, Vector3(0.02, 0.09, 0.52), Mats.obj("plain", Color(0.85, 0.85, 0.8)), Vector3(0.1, 0.04, 0))
		"rusty_yero":
			var sheet: StandardMaterial3D = m.call("rust", Color(0.95, 0.9, 0.88))
			var sheet_panel := box(root, Vector3(1.0, 1.3, 0.03), sheet, Vector3(0, 0.66, 0), Vector3(0.08, 0, 0.03))
			for i in 6:
				box(sheet_panel, Vector3(0.03, 1.3, 0.05), sheet, Vector3(-0.42 + i * 0.17, 0, 0))
			for hole: Vector3 in [Vector3(0.2, 0.3, 0), Vector3(-0.25, -0.2, 0), Vector3(0.05, -0.45, 0)]:
				box(sheet_panel, Vector3(0.12, 0.1, 0.06), Mats.obj("plain", Color(0.08, 0.06, 0.05)), hole)
		"torn_cardboard":
			var cardboard: StandardMaterial3D = m.call("fabric", Color(0.75, 0.58, 0.38))
			box(root, Vector3(0.9, 1.0, 0.02), cardboard, Vector3(0, 0.55, 0), Vector3(0.05, 0, 0))
			prism(root, Vector3(0.3, 0.25, 0.02), cardboard, Vector3(0.3, 1.15, 0), Vector3(0, 0, 0.4))
			box(root, Vector3(0.35, 0.3, 0.025), Mats.obj("plain", Color(0.15, 0.1, 0.06)), Vector3(-0.2, 0.25, -0.005))
			text(root, "FRAGILE", Vector3(0.1, 0.7, -0.02), 0.0025, Color(0.5, 0.1, 0.05), Vector3(0, PI, 0))
		"monobloc":
			var plastic: StandardMaterial3D = m.call("plain", Color(0.95, 0.95, 0.93))
			box(root, Vector3(0.45, 0.04, 0.45), plastic, Vector3(0, 0.45, 0))
			box(root, Vector3(0.45, 0.45, 0.04), plastic, Vector3(0, 0.7, 0.22), Vector3(-0.15, 0, 0))
			for x: float in [-0.2, 0.2]:
				for z: float in [-0.2, 0.2]:
					box(root, Vector3(0.05, 0.45, 0.05), plastic, Vector3(x, 0.22, z), Vector3(z * 0.4, 0, -x * 0.4))
			box(root, Vector3(0.01, 0.3, 0.05), Mats.obj("plain", Color(0.3, 0.3, 0.3)), Vector3(0.05, 0.72, 0.2))
		"old_door":
			box(root, Vector3(0.8, 1.4, 0.05), m.call("wood", Color(0.55, 0.62, 0.7)), Vector3(0, 0.72, 0), Vector3(0.1, 0, 0))
			for y: float in [0.4, 1.0]:
				box(root, Vector3(0.6, 0.45, 0.06), m.call("wood", Color(0.5, 0.38, 0.25)), Vector3(0, y, 0.0), Vector3(0.1, 0, 0))
			ball(root, 0.03, Mats.obj("rust", Color(0.8, 0.7, 0.5)), Vector3(0.32, 0.72, -0.08))
		"bike_frame":
			var steel: StandardMaterial3D = m.call("metal", Color(0.8, 0.2, 0.15))
			for seg: Array in [[Vector3(-0.3, 0.3, 0), Vector3(0.1, 0.7, 0)], [Vector3(0.1, 0.7, 0), Vector3(0.4, 0.65, 0)], [Vector3(-0.3, 0.3, 0), Vector3(0.35, 0.3, 0)],
					[Vector3(0.35, 0.3, 0), Vector3(0.4, 0.65, 0)], [Vector3(0.4, 0.65, 0), Vector3(0.55, 0.15, 0.05)], [Vector3(-0.3, 0.3, 0), Vector3(-0.6, 0.15, 0)]]:
				rod(root, seg[0], seg[1], 0.025, steel)
			rod(root, Vector3(0.4, 0.65, 0), Vector3(0.38, 0.85, 0), 0.02, steel)
			box(root, Vector3(0.05, 0.03, 0.45), m.call("metal", Color(0.3, 0.3, 0.3)), Vector3(0.38, 0.86, 0))
		"window_frame":
			var frame: StandardMaterial3D = m.call("wood", Color(0.9, 0.88, 0.8))
			box(root, Vector3(0.8, 0.06, 0.06), frame, Vector3(0, 0.03, 0))
			box(root, Vector3(0.8, 0.06, 0.06), frame, Vector3(0, 0.97, 0))
			for x: float in [-0.37, 0.37]:
				box(root, Vector3(0.06, 1.0, 0.06), frame, Vector3(x, 0.5, 0))
			for i in 7:
				if i % 3 != 1:
					box(root, Vector3(0.68, 0.1, 0.01), Mats.obj("plain", Color(0.7, 0.85, 0.9), 0.2), Vector3(0, 0.15 + i * 0.12, 0), Vector3(0.5, 0, 0))
		"jerrycan":
			box(root, Vector3(0.3, 0.4, 0.18), m.call("plain", Color(0.35, 0.55, 0.8)), Vector3(0, 0.2, 0))
			box(root, Vector3(0.18, 0.06, 0.05), m.call("plain", Color(0.35, 0.55, 0.8)), Vector3(0, 0.43, 0))
			tube(root, 0.04, 0.04, 0.06, m.call("plain", Color(0.85, 0.8, 0.2)), Vector3(0.1, 0.43, 0))
		"battery":
			for i in 2:
				tube(root, 0.035, 0.035, 0.12, Mats.obj("metal", Color(0.15, 0.15, 0.15)), Vector3(i * 0.08 - 0.04, 0.06, 0))
				tube(root, 0.036, 0.036, 0.04, Mats.obj("metal", Color(0.9, 0.7, 0.1)), Vector3(i * 0.08 - 0.04, 0.1, 0))
		"brass_bell":
			var wood: StandardMaterial3D = m.call("wood", Color(0.55, 0.38, 0.22))
			for x: float in [-0.3, 0.3]:
				box(root, Vector3(0.08, 0.7, 0.08), wood, Vector3(x, 0.35, 0))
			box(root, Vector3(0.7, 0.08, 0.1), wood, Vector3(0, 0.68, 0))
			var brass: StandardMaterial3D = m.call("metal", Color(0.85, 0.65, 0.25))
			tube(root, 0.22, 0.1, 0.3, brass, Vector3(0, 0.48, 0), Vector3.ZERO, 12)
			ring(root, 0.23, 0.2, brass, Vector3(0, 0.33, 0))
		"capiz_window":
			var frame: StandardMaterial3D = m.call("wood", Color(0.45, 0.28, 0.15))
			box(root, Vector3(0.9, 1.1, 0.06), frame, Vector3(0, 0.6, 0))
			for row in 5:
				for col in 4:
					box(root, Vector3(0.18, 0.18, 0.02), m.call("tile", Color(1.0, 0.95, 0.82), 1.8), Vector3(-0.3 + col * 0.2, 0.2 + row * 0.2, -0.035))
		"carved_panel":
			var narra: StandardMaterial3D = m.call("wood", Color(0.62, 0.35, 0.2))
			box(root, Vector3(0.85, 1.1, 0.07), narra, Vector3(0, 0.6, 0))
			for i in 9:
				var a := TAU * i / 9.0
				box(root, Vector3(0.08, 0.22, 0.04), m.call("wood", Color(0.75, 0.48, 0.28)), Vector3(cos(a) * 0.25, 0.6 + sin(a) * 0.32, -0.05), Vector3(0, 0, a))
			ball(root, 0.09, m.call("wood", Color(0.8, 0.52, 0.3)), Vector3(0, 0.6, -0.05), 0.5)
		"jeep_mirrors":
			var chrome: StandardMaterial3D = m.call("metal", Color(0.92, 0.94, 0.98))
			tube(root, 0.02, 0.02, 0.6, chrome, Vector3(0, 0.3, 0))
			box(root, Vector3(0.7, 0.03, 0.03), chrome, Vector3(0, 0.6, 0))
			for x: float in [-0.35, 0.35]:
				tube(root, 0.13, 0.13, 0.04, chrome, Vector3(x, 0.72, 0), Vector3(PI / 2.0, 0, 0), 12)
				tube(root, 0.11, 0.11, 0.045, Mats.obj("plain", Color(0.7, 0.85, 1.0), 0.4), Vector3(x, 0.72, -0.005), Vector3(PI / 2.0, 0, 0), 12)
				for t in 3:
					box(root, Vector3(0.03, 0.18, 0.03), m.call("fabric", [Color(1, 0.2, 0.2), Color(1, 0.85, 0.2), Color(0.2, 0.5, 1)][t]), Vector3(x - 0.06 + t * 0.06, 0.5, 0))
		"old_radio":
			box(root, Vector3(0.5, 0.3, 0.18), m.call("wood", Color(0.5, 0.3, 0.2)), Vector3(0, 0.15, 0))
			box(root, Vector3(0.22, 0.2, 0.02), m.call("fabric", Color(0.85, 0.8, 0.65)), Vector3(-0.1, 0.15, -0.09))
			tube(root, 0.05, 0.05, 0.03, m.call("metal", Color(0.8, 0.75, 0.6)), Vector3(0.14, 0.17, -0.09), Vector3(PI / 2.0, 0, 0))
			tube(root, 0.008, 0.008, 0.5, m.call("metal", Color(0.85, 0.85, 0.85)), Vector3(0.2, 0.5, 0), Vector3(0, 0, -0.35))
		"speaker":
			box(root, Vector3(0.5, 0.85, 0.4), Mats.obj("fabric", Color(0.12, 0.12, 0.13)), Vector3(0, 0.43, 0))
			for y: float in [0.25, 0.6]:
				tube(root, 0.16, 0.12, 0.04, Mats.obj("plain", Color(0.25, 0.25, 0.27)), Vector3(0, y, -0.2), Vector3(PI / 2.0, 0, 0), 14)
				tube(root, 0.05, 0.05, 0.05, Mats.obj("metal", Color(0.6, 0.6, 0.62)), Vector3(0, y, -0.21), Vector3(PI / 2.0, 0, 0))
			box(root, Vector3(0.3, 0.04, 0.02), Mats.obj("plain", Color(0.2, 0.9, 0.4), 2.0), Vector3(0, 0.8, -0.21))
		"led_lights":
			for x: float in [-0.45, 0.45]:
				tube(root, 0.02, 0.02, 0.9, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(x, 0.45, 0))
			for i in 12:
				var t := i / 11.0
				var sag := sin(t * PI) * 0.18
				ball(root, 0.035, Mats.obj("plain", Color.from_hsv(fmod(i * 0.17, 1.0), 0.8, 1.0), 3.0), Vector3(-0.45 + t * 0.9, 0.85 - sag, 0))
				ball(root, 0.035, Mats.obj("plain", Color.from_hsv(fmod(i * 0.17 + 0.5, 1.0), 0.8, 1.0), 3.0), Vector3(-0.45 + t * 0.9, 0.55 - sag, 0))
		"solar_panel":
			tube(root, 0.03, 0.03, 0.55, m.call("metal", Color(0.6, 0.6, 0.62)), Vector3(0, 0.27, 0.05))
			var sheet_panel := box(root, Vector3(0.9, 0.04, 0.6), Mats.obj("metal", Color(0.12, 0.2, 0.45)), Vector3(0, 0.58, 0), Vector3(-0.5, 0, 0))
			for i in 3:
				box(sheet_panel, Vector3(0.9, 0.045, 0.01), Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3(0, 0, -0.15 + i * 0.15))
				box(sheet_panel, Vector3(0.01, 0.045, 0.6), Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3(-0.3 + i * 0.3, 0, 0))
		"disco_ball":
			tube(root, 0.02, 0.02, 0.8, m.call("metal", Color(0.6, 0.6, 0.62)), Vector3(0, 0.4, 0))
			var disco := ball(root, 0.22, Mats.obj("metal", Color(0.95, 0.95, 1.0), 1.5), Vector3(0, 0.9, 0))
			disco.add_to_group("spin")
			for i in 8:
				box(disco, Vector3(0.06, 0.06, 0.01), Mats.obj("plain", Color.from_hsv(i / 8.0, 0.6, 1.0), 2.5), Vector3(sin(TAU * i / 8.0) * 0.215, cos(i * 1.7) * 0.1, cos(TAU * i / 8.0) * 0.215), Vector3(0, TAU * i / 8.0, 0))
		"float_shell":
			for i in 4:
				box(root, Vector3(1.1, 0.05, 0.8), Mats.obj("wood", [Color(0.9, 0.2, 0.25), Color(1, 0.82, 0.15), Color(0.15, 0.35, 0.85), Color(0.95, 0.95, 0.92)][i]), Vector3(0, 0.03 + i * 0.06, 0), Vector3(0, i * 0.08, 0))
		"sampaguita":
			for i in 3:
				var garland := Node3D.new()
				garland.position = Vector3(0, 0.25 + i * 0.22, 0)
				root.add_child(garland)
				for b in 14:
					var a := TAU * b / 14.0
					ball(garland, 0.045, Mats.obj("fabric", Color(0.98, 0.98, 0.94), 0.3), Vector3(cos(a) * 0.25, sin(a * 2.0) * 0.02, sin(a) * 0.25))
			tube(root, 0.02, 0.02, 0.8, m.call("bamboo", Color(0.85, 0.7, 0.4)), Vector3(0, 0.4, 0))
		"gumamela", "bougainvillea", "marigold", "ilang_ilang", "waling_waling", "calachuchi", "mums":
			var look: Array = FLOWER_LOOKS[String(data.id)]
			tube(root, 0.16, 0.2, 0.28, Mats.obj("plain", look[0]), Vector3(0, 0.14, 0))
			var petal := Mats.obj("fabric", look[1], 0.3)
			var middle := Mats.obj("plain", look[2], 0.2)
			for i in 5:
				var a := TAU * i / 5.0
				var h := 0.55 + (i % 2) * 0.14
				var top := Vector3(cos(a) * 0.11, h, sin(a) * 0.11)
				tube(root, 0.012, 0.012, h - 0.25, Mats.obj("plain", Color(0.25, 0.55, 0.25)), Vector3(top.x * 0.6, (h + 0.25) / 2.0, top.z * 0.6))
				match look[3]:
					"star":
						for k in 5:
							var pa := TAU * k / 5.0
							box(root, Vector3(0.09, 0.02, 0.06), petal, top + Vector3(cos(pa) * 0.06, 0, sin(pa) * 0.06), Vector3(0.3, -pa, 0))
						ball(root, 0.025, middle, top + Vector3(0, 0.02, 0))
					"cluster":
						for k in 4:
							ball(root, 0.045, petal, top + Vector3(cos(k * 1.6) * 0.05, k * 0.02, sin(k * 1.6) * 0.05), 0.7)
					"ball":
						ball(root, 0.065, petal, top, 0.8)
						ball(root, 0.03, middle, top + Vector3(0, 0.04, 0))
					"droop":
						for k in 4:
							var pa := TAU * k / 4.0
							box(root, Vector3(0.02, 0.12, 0.03), petal, top + Vector3(cos(pa) * 0.04, -0.05, sin(pa) * 0.04), Vector3(cos(pa) * 0.4, 0, sin(pa) * 0.4))
					_:
						for k in 5:
							var pa := TAU * k / 5.0
							box(root, Vector3(0.08, 0.02, 0.11), petal, top + Vector3(cos(pa) * 0.05, 0, sin(pa) * 0.05), Vector3(0.4, -pa, 0))
						ball(root, 0.03, middle, top + Vector3(0, 0.02, -0.02))
		"orchids", "sunflowers", "roses", "anthurium":
			var pot_color: Color = {"orchids": Color(0.95, 0.95, 0.92), "sunflowers": Color(0.7, 0.4, 0.25), "roses": Color(0.75, 0.75, 0.78), "anthurium": Color(0.3, 0.3, 0.32)}[String(data.id)]
			tube(root, 0.16, 0.2, 0.28, Mats.obj("plain", pot_color), Vector3(0, 0.14, 0))
			var stems := 5 if String(data.id) != "sunflowers" else 3
			for i in stems:
				var a := TAU * i / stems
				var h := 0.55 + (i % 2) * 0.15 + (0.3 if String(data.id) == "sunflowers" else 0.0)
				var top := Vector3(cos(a) * 0.1, h, sin(a) * 0.1)
				tube(root, 0.012, 0.012, h - 0.25, Mats.obj("plain", Color(0.25, 0.55, 0.25)), Vector3(top.x * 0.6, (h + 0.25) / 2.0, top.z * 0.6))
				match String(data.id):
					"orchids":
						for p in 5:
							var pa := TAU * p / 5.0
							box(root, Vector3(0.07, 0.02, 0.1), Mats.obj("fabric", Color(0.8, 0.35, 0.75), 0.3), top + Vector3(cos(pa) * 0.05, 0, sin(pa) * 0.05), Vector3(0.4, -pa, 0))
					"sunflowers":
						var head := tube(root, 0.14, 0.14, 0.03, Mats.obj("fabric", Color(1.0, 0.8, 0.1), 0.3), top, Vector3(PI / 2.5, a, 0), 12)
						tube(head, 0.07, 0.07, 0.035, Mats.obj("plain", Color(0.35, 0.2, 0.1)), Vector3.ZERO, Vector3.ZERO, 10)
					"roses":
						ball(root, 0.06, Mats.obj("fabric", Color(0.85, 0.08, 0.15), 0.3), top)
					_:
						box(root, Vector3(0.14, 0.12, 0.02), Mats.obj("plain", Color(0.85, 0.1, 0.15), 0.3), top, Vector3(0.3, a, 0))
						tube(root, 0.012, 0.01, 0.1, Mats.obj("plain", Color(1, 0.9, 0.3)), top + Vector3(0, 0.05, -0.02), Vector3(-0.4, a, 0))
		"torotot":
			# A striped paper cone with a wooden mouthpiece.
			var cone := tube(root, 0.09, 0.015, 0.42, Mats.obj("fabric", Color(0.9, 0.15, 0.2)), Vector3(0, 0.1, 0), Vector3(-PI / 2.0, 0, 0), 10)
			for k in 3:
				tube(root, 0.075 - k * 0.022, 0.07 - k * 0.022, 0.04, Mats.obj("fabric", Color(1.0, 0.85, 0.2)), Vector3(0, 0.1, 0.12 - k * 0.12), Vector3(-PI / 2.0, 0, 0), 10)
			tube(root, 0.018, 0.018, 0.08, Mats.obj("wood", Color(0.8, 0.6, 0.35)), Vector3(0, 0.1, 0.25), Vector3(-PI / 2.0, 0, 0), 6)
			cone.name = "Cone"
		"cart_battery":
			box(root, Vector3(0.3, 0.2, 0.18), Mats.obj("plain", Color(0.12, 0.12, 0.13)), Vector3(0, 0.1, 0))
			box(root, Vector3(0.3, 0.03, 0.18), Mats.obj("plain", Color(0.85, 0.3, 0.1)), Vector3(0, 0.215, 0))
			for x: float in [-0.09, 0.09]:
				tube(root, 0.02, 0.02, 0.04, Mats.obj("plain", Color(0.85, 0.15, 0.15) if x > 0 else Color(0.15, 0.15, 0.15)), Vector3(x, 0.25, 0))
			text(root, "12V", Vector3(0, 0.1, -0.095), 0.0016, Color(1, 0.9, 0.3), Vector3(0, PI, 0))
		"gear_36", "gear_44", "gear_48":
			# A chainring and a sprocket on a little card.
			var teeth: Array = {"gear_36": [36, 18], "gear_44": [44, 17], "gear_48": [48, 15]}[String(data.id)]
			box(root, Vector3(0.5, 0.36, 0.02), Mats.obj("plain", Color(0.95, 0.95, 0.9)), Vector3(0, 0.18, 0.03))
			for k in 2:
				var cog := Node3D.new()
				cog.position = Vector3(-0.1 if k == 0 else 0.15, 0.2, 0)
				cog.rotation.y = PI / 2.0
				root.add_child(cog)
				_sprocket(cog, float(teeth[k]) / 300.0, floori(float(teeth[k]) / 3.0))
			text(root, "%dT x %dT" % teeth, Vector3(0, 0.04, 0.0), 0.0012, Color(0.1, 0.1, 0.15), Vector3(0, PI, 0))
		"brake_vbrake", "brake_mech_disc", "brake_hydro_disc", "brake_moto", "brake_car":
			var level := Workshop.brake_level_of(data.id)
			if level == 1:
				for x: float in [-0.08, 0.08]:
					box(root, Vector3(0.04, 0.24, 0.04), m.call("metal", Color(0.75, 0.75, 0.78)), Vector3(x, 0.12, 0), Vector3(0, 0, x * 2.0))
					box(root, Vector3(0.05, 0.05, 0.09), m.call("plain", Color(0.1, 0.1, 0.1)), Vector3(x * 0.8, 0.08, 0))
			else:
				var size := 0.1 + 0.025 * level
				tube(root, size, size, 0.02, m.call("metal", Color(0.8, 0.8, 0.82)), Vector3(0, size, 0), Vector3(PI / 2.0, 0, 0), 14)
				tube(root, size * 0.35, size * 0.35, 0.03, m.call("metal", Color(0.3, 0.3, 0.32)), Vector3(0, size, 0), Vector3(PI / 2.0, 0, 0), 10)
				box(root, Vector3(0.1, 0.08, 0.07), m.call("metal", Color(0.85, 0.15, 0.12) if level >= 4 else Color(0.25, 0.25, 0.28)), Vector3(0, size * 1.75, 0))
		"windshield":
			box(root, Vector3(0.7, 0.45, 0.02), m.call("plain", Color(0.7, 0.85, 0.95), 0.2), Vector3(0, 0.25, 0), Vector3(-0.2, 0, 0))
			box(root, Vector3(0.74, 0.04, 0.04), m.call("metal", Color(0.22, 0.22, 0.25)), Vector3(0, 0.03, 0))
		"headlight":
			tube(root, 0.13, 0.11, 0.14, m.call("metal", Color(0.22, 0.22, 0.25)), Vector3(0, 0.14, 0), Vector3(PI / 2.0, 0, 0), 12)
			tube(root, 0.11, 0.11, 0.02, m.call("plain", Color(1.0, 0.97, 0.8), 0.6), Vector3(0, 0.14, -0.075), Vector3(PI / 2.0, 0, 0), 12)
		"taillight":
			for x: float in [-0.12, 0.12]:
				box(root, Vector3(0.18, 0.1, 0.05), m.call("plain", Color(0.8, 0.08, 0.05), 0.4), Vector3(x, 0.06, 0))
		"shattered_glass":
			for k in 7:
				var a := TAU * k / 7.0
				box(root, Vector3(0.12, 0.01, 0.07), m.call("plain", Color(0.75, 0.88, 0.95), 0.1), Vector3(cos(a) * 0.15, 0.01 + k * 0.004, sin(a) * 0.12), Vector3(0, a * 1.7, 0.1))
		_:
			box(root, Vector3(0.4, 0.4, 0.4), m.call("plain", Color.MAGENTA), Vector3(0, 0.2, 0))
	return root


## Clothes on the ukay-ukay rack: a shirt on a hanger, shorts, a hat or shoes.
static func _clothes_model(root: Node3D, data: ScrapDef) -> Node3D:
	var item: Dictionary = Wardrobe.ITEMS.get(String(data.id), {})
	var mat := Mats.obj("fabric", item.get("color", Color.WHITE), 0.05)
	match item.get("slot", "shirt"):
		"shirt":
			box(root, Vector3(0.4, 0.42, 0.04), mat, Vector3(0, 0.45, 0))
			for x: float in [-0.25, 0.25]:
				box(root, Vector3(0.14, 0.16, 0.04), mat, Vector3(x, 0.58, 0), Vector3(0, 0, -signf(x) * 0.5))
			rod(root, Vector3(-0.2, 0.68, 0), Vector3(0.2, 0.68, 0), 0.01, Mats.obj("metal", Color(0.6, 0.6, 0.62)))
			rod(root, Vector3(0, 0.68, 0), Vector3(0, 0.78, 0), 0.01, Mats.obj("metal", Color(0.6, 0.6, 0.62)))
		"bottom":
			box(root, Vector3(0.34, 0.08, 0.04), mat, Vector3(0, 0.6, 0))
			for x: float in [-0.09, 0.09]:
				box(root, Vector3(0.15, 0.4 if item.get("style", "") == "pants" else 0.22, 0.04), mat, Vector3(x, 0.45 if item.get("style", "") == "pants" else 0.47, 0))
		"hat":
			tube(root, 0.15, 0.13, 0.12, mat, Vector3(0, 0.1, 0))
			box(root, Vector3(0.18, 0.02, 0.14), mat, Vector3(0, 0.05, -0.15))
		"shoes":
			for x: float in [-0.08, 0.08]:
				box(root, Vector3(0.12, 0.06, 0.26), mat, Vector3(x, 0.03, 0))
	return root


## Delivery goods: "ice" (a block in a sack), "water" (a 5-gallon jug) or
## "rice" (a 25-kilo sack). Origin at the base.
static func cargo(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Goods"
	match kind:
		"ice":
			box(root, Vector3(0.32, 0.24, 0.32), Mats.obj("tile", Color(0.85, 0.95, 1.0), 0.15), Vector3(0, 0.12, 0))
			box(root, Vector3(0.34, 0.1, 0.34), Mats.obj("fabric", Color(0.85, 0.82, 0.72)), Vector3(0, 0.05, 0))
		"water":
			tube(root, 0.14, 0.14, 0.38, Mats.obj("plain", Color(0.35, 0.65, 0.95), 0.1), Vector3(0, 0.19, 0), Vector3.ZERO, 10)
			tube(root, 0.05, 0.04, 0.06, Mats.obj("plain", Color(0.1, 0.35, 0.8)), Vector3(0, 0.41, 0), Vector3.ZERO, 8)
		_:
			box(root, Vector3(0.36, 0.22, 0.5), Mats.obj("fabric", Color(0.93, 0.9, 0.8)), Vector3(0, 0.11, 0))
			box(root, Vector3(0.37, 0.05, 0.51), Mats.obj("fabric", Color(0.15, 0.5, 0.2)), Vector3(0, 0.12, 0))
	return root


## The big woven basket (kaing) behind the driver's seat that holds
## delivery goods. Goods go in its "Cargo" child.
static func basket(body: Node3D, deck_top: float, length: float) -> Node3D:
	var weave := Mats.obj("bamboo", Color(0.78, 0.6, 0.35))
	var dark := Mats.obj("bamboo", Color(0.55, 0.4, 0.22))
	var root := Node3D.new()
	root.name = "Basket"
	root.position = Vector3(0, deck_top, 0.86 * length)
	body.add_child(root)
	box(root, Vector3(0.84, 0.04, 0.42), dark, Vector3(0, 0.02, 0))
	for side: float in [-1.0, 1.0]:
		box(root, Vector3(0.04, 0.36, 0.42), weave, Vector3(side * 0.42, 0.18, 0))
		box(root, Vector3(0.86, 0.36, 0.04), weave, Vector3(0, 0.18, side * 0.21))
	for y: float in [0.1, 0.2, 0.3]:
		box(root, Vector3(0.88, 0.025, 0.46), dark, Vector3(0, y, 0))
	var goods := Node3D.new()
	goods.name = "Cargo"
	goods.position.y = 0.04
	root.add_child(goods)
	return root


## Where cargo item `i` of `count` sits inside the basket (rows of three,
## stacked if they don't fit).
static func cargo_spot(i: int, count: int) -> Vector3:
	var row := i % 3
	var layer := floori(i / 3.0)
	var across := mini(count - layer * 3, 3)
	return Vector3((row - (across - 1) / 2.0) * 0.27, layer * 0.26, 0)


# --- Carts and floats ---

## How much wider (x) and longer (y) an extended chassis is. `size` is
## Workshop.size_code(): the length steps plus 10 x the width steps.
static func chassis_scale(size: int) -> Vector2:
	return Vector2(1.0 + 0.15 * floori(size / 10.0), 1.0 + 0.12 * (size % 10))


static func wheel_radius(level: int) -> float:
	return WHEEL_RADIUS[clampi(level, 0, 3)]


## Where a wheel sits (positive x side) on a cart of this size.
static func wheel_offset(level: int, size_level := 0) -> Vector2:
	var s := chassis_scale(size_level)
	return Vector2(WHEEL_X * s.x + TRACK_EXTRA[clampi(level, 0, 3)], WHEEL_Z * s.y)


## A wheel that visibly rolls: rotate the "wheel" node about X. Bright
## reflectors and thick spokes make the spin easy to see. `side` is -1 on
## the left so the rim's face points outward.
static func wheel(parent: Node3D, pos: Vector3, level: int, rims := &"", side := 1.0) -> Node3D:
	var hub := Node3D.new()
	hub.position = pos
	hub.add_to_group("wheel")
	parent.add_child(hub)
	var radius := wheel_radius(level)
	var width: float = TIRE_WIDTH[clampi(level, 0, 3)]
	var tire := Mats.obj("plain", Color(0.1, 0.1, 0.11))
	var flat := Vector3(0, 0, PI / 2.0)
	var face := side * width * 0.5
	match level:
		0:
			ring(hub, radius, radius - 0.07, tire, Vector3.ZERO, flat)
			ring(hub, radius - 0.06, radius - 0.09, Mats.obj("metal", Color(0.8, 0.8, 0.82)), Vector3.ZERO, flat)
			for i in 4:
				box(hub, Vector3(0.03, radius * 1.8, 0.03), Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3.ZERO, Vector3(PI * i / 4.0, 0, 0))
			box(hub, Vector3(0.05, 0.1, 0.06), Mats.obj("plain", Color(1.0, 0.4, 0.1), 1.2), Vector3(0, radius - 0.17, 0))
		1:
			ring(hub, radius, radius - 0.15, tire, Vector3.ZERO, flat)
			tube(hub, radius - 0.15, radius - 0.15, 0.1, Mats.obj("metal", Color(0.85, 0.82, 0.25)), Vector3.ZERO, flat, 12)
			for i in 3:
				box(hub, Vector3(0.12, (radius - 0.15) * 1.9, 0.07), Mats.obj("metal", Color(0.25, 0.25, 0.28)), Vector3.ZERO, Vector3(PI * i / 3.0, 0, 0))
			box(hub, Vector3(0.13, 0.08, 0.08), Mats.obj("plain", Color(0.9, 0.15, 0.15)), Vector3(0, radius - 0.2, 0))
		2:
			# Motorcycle tire: a round, narrow tread around a small rim.
			ring(hub, radius, radius - 0.12, tire, Vector3.ZERO, flat)
			var rim_r := radius - 0.11
			match rims:
				&"moto_mags":
					ring(hub, rim_r, rim_r - 0.03, Mats.obj("metal", Color(0.95, 0.75, 0.2)), Vector3.ZERO, flat)
					for i in 5:
						box(hub, Vector3(0.05, rim_r, 0.06), Mats.obj("plain", Color(0.1, 0.1, 0.1)), Vector3(face, 0, 0).rotated(Vector3.RIGHT, TAU * i / 5.0) + Vector3(0, rim_r * 0.5, 0).rotated(Vector3.RIGHT, TAU * i / 5.0), Vector3(TAU * i / 5.0, 0, 0))
					tube(hub, 0.06, 0.06, width, Mats.obj("metal", Color(0.95, 0.75, 0.2)), Vector3.ZERO, flat, 10)
				&"moto_chrome":
					var chrome := Mats.obj("metal", Color(0.95, 0.96, 1.0), 0.4)
					ring(hub, rim_r, rim_r - 0.035, chrome, Vector3.ZERO, flat)
					for i in 6:
						box(hub, Vector3(0.04, rim_r * 2.0, 0.035), chrome, Vector3(face * 0.6, 0, 0), Vector3(PI * i / 6.0, 0, 0))
				_:
					ring(hub, rim_r, rim_r - 0.025, Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3.ZERO, flat)
					for i in 8:
						box(hub, Vector3(0.015, rim_r * 2.0, 0.015), Mats.obj("metal", Color(0.8, 0.8, 0.82)), Vector3.ZERO, Vector3(PI * i / 8.0 + 0.1, 0, 0))
					box(hub, Vector3(0.05, 0.09, 0.06), Mats.obj("plain", Color(1.0, 0.4, 0.1), 1.2), Vector3(0, rim_r - 0.08, 0))
		_:
			# Car tire: a fat, square-shouldered tread around a big rim.
			tube(hub, radius, radius, width, tire, Vector3.ZERO, flat, 16)
			var rim_r := radius - 0.16
			match rims:
				&"car_alloy":
					var silver := Mats.obj("metal", Color(0.82, 0.84, 0.88))
					tube(hub, rim_r, rim_r, width + 0.01, Mats.obj("metal", Color(0.3, 0.3, 0.33)), Vector3.ZERO, flat, 16)
					for i in 5:
						box(hub, Vector3(0.03, rim_r * 0.95, 0.07), silver, Vector3(face + side * 0.01, 0, 0) + Vector3(0, rim_r * 0.5, 0).rotated(Vector3.RIGHT, TAU * i / 5.0), Vector3(TAU * i / 5.0, 0, 0))
					ring(hub, rim_r, rim_r - 0.03, silver, Vector3(face, 0, 0), flat)
				&"car_chrome":
					var chrome := Mats.obj("metal", Color(0.96, 0.97, 1.0), 0.5)
					tube(hub, rim_r, rim_r, width + 0.01, chrome, Vector3.ZERO, flat, 16)
					for i in 8:
						box(hub, Vector3(0.03, rim_r * 1.9, 0.03), Mats.obj("metal", Color(0.75, 0.78, 0.85)), Vector3(face + side * 0.012, 0, 0), Vector3(PI * i / 8.0, 0, 0))
				_:
					tube(hub, rim_r, rim_r, width + 0.01, Mats.obj("metal", Color(0.45, 0.46, 0.48)), Vector3.ZERO, flat, 14)
					for i in 4:
						box(hub, Vector3(0.03, 0.07, 0.07), Mats.obj("plain", Color(0.08, 0.08, 0.08)), Vector3(face + side * 0.005, 0, 0) + Vector3(0, rim_r * 0.6, 0).rotated(Vector3.RIGHT, TAU * i / 4.0))
					box(hub, Vector3(0.03, 0.08, 0.05), Mats.obj("plain", Color(1.0, 0.4, 0.1), 1.2), Vector3(face + side * 0.006, rim_r - 0.04, 0))
			tube(hub, 0.07, 0.07, width + 0.03, Mats.obj("metal", Color(0.7, 0.7, 0.72)), Vector3.ZERO, flat, 8)
	tube(hub, 0.05, 0.05, maxf(width, 0.1) + 0.06, Mats.obj("metal", Color(0.5, 0.5, 0.5)), Vector3.ZERO, flat)
	return hub


## Height of the deck top. Without wheels the cart rests on hollow blocks.
static func deck_height(wheels_on: bool) -> float:
	return 0.75 if wheels_on else 0.36


## Position of a slot's mount point on a cart at the origin.
static func mount_point(slot: SlotDef, wheels_on: bool, size_level := 0) -> Vector3:
	var s := chassis_scale(size_level)
	return Vector3(slot.local_pos.x * s.x, slot.local_pos.y + deck_height(wheels_on) - 0.75, slot.local_pos.z * s.y)


## The spot the crosshair looks for when choosing a mount point.
static func aim_point(slot: SlotDef, wheels_on: bool, size_level := 0) -> Vector3:
	var rise := StatCalculator.panel_rise(slot) / 2.0 if slot.socket == SlotDef.Socket.PANEL else 0.3
	return mount_point(slot, wheels_on, size_level) + Vector3(0, rise, 0)


## Centre and size of a wall or roof panel, in cart space.
static func panel_box(slot: SlotDef, wheels_on: bool, size_level := 0) -> AABB:
	var s := chassis_scale(size_level)
	var y0 := deck_height(wheels_on)
	var p := slot.local_pos
	if p.y > 1.5:
		var roof := Vector3(DECK_W * s.x + 0.15, 0.05, DECK_L * s.y + 0.05)
		return AABB(Vector3(-roof.x / 2.0, mount_point(slot, wheels_on, size_level).y, -roof.z / 2.0), roof)
	var rise := StatCalculator.panel_rise(slot)
	if absf(p.x) > 0.5:
		var z0 := -1.93 * s.y if p.z < 0.0 else 0.0
		var z1 := 0.0 if p.z < 0.0 else 1.62 * s.y
		var x := signf(p.x) * 0.93 * s.x
		return AABB(Vector3(x - 0.02, y0, z0), Vector3(0.04, rise, z1 - z0))
	var width := (DECK_W + 0.06) * s.x
	return AABB(Vector3(-width / 2.0, y0, p.z * s.y - 0.02), Vector3(width, rise, 0.04))


## A wall or roof cut from the item, in the item's own material and paint.
static func panel(slot: SlotDef, item: Dictionary, wheels_on: bool, size_level := 0) -> Node3D:
	var data: ScrapDef = item.scrap
	var state: int = item.get("state", SlotGrid.State.RAW)
	var tint: Color = item.get("tint", Color.WHITE)
	var looks := {
		"plywood": ["wood", Color(0.86, 0.68, 0.45)], "rusty_yero": ["rust", Color(0.95, 0.9, 0.88)],
		"galvanized_yero": ["metal", Color(0.82, 0.84, 0.86)], "sawali_panel": ["nipa", Color(0.85, 0.72, 0.48)],
		"torn_cardboard": ["fabric", Color(0.75, 0.58, 0.38)], "old_door": ["wood", Color(0.55, 0.62, 0.7)],
		"tarpaulin": ["fabric", Color(0.97, 0.97, 0.97)], "carved_panel": ["wood", Color(0.62, 0.35, 0.2)],
		"capiz_window": ["wood", Color(0.45, 0.28, 0.15)],
	}
	var look: Array = looks.get(String(data.id), ["wood", Color(0.7, 0.55, 0.4)])
	var lit := state == SlotGrid.State.PAINTED_LIT
	var mat := Mats.obj(look[0], finish(look[1], state, tint))
	var box_shape := panel_box(slot, wheels_on, size_level)
	var root := Node3D.new()
	root.name = String(slot.id)
	root.position = box_shape.get_center()
	var size := box_shape.size
	box(root, size, mat, Vector3.ZERO)
	# Panel axes: u runs the long way, v across it, n points out of the cart.
	var wall := size.y > 0.1
	var u := Vector3(0, 0, 1) if size.z >= size.x else Vector3(1, 0, 0)
	var n := Vector3.UP
	if wall:
		n = Vector3(signf(root.position.x), 0, 0) if size.x < size.z else Vector3(0, 0, signf(root.position.z) if root.position.z != 0.0 else -1.0)
	var v := Vector3.UP if wall else u.cross(n).abs()
	var length := size.dot(u)
	var across := size.dot(v)
	var dims := func(lu: float, lv: float, ln: float) -> Vector3:
		return u * lu + v * lv + n.abs() * ln
	match String(data.id):
		"rusty_yero", "galvanized_yero":
			# Corrugated ridges.
			var ridges := int(length / 0.16)
			for i in ridges:
				box(root, dims.call(0.025, across, 0.03), mat, u * (-length / 2.0 + (i + 0.5) * length / ridges) + n * 0.015)
			if data.id == &"rusty_yero":
				for k in 3:
					box(root, dims.call(0.1, 0.08, 0.035), Mats.obj("plain", Color(0.08, 0.06, 0.05)), u * (k - 1) * length * 0.3 + v * (k - 1) * across * 0.2 + n * 0.02)
		"tarpaulin":
			for k in 2:
				box(root, dims.call(length, 0.08, 0.03), Mats.obj("fabric", [Color(0.2, 0.45, 0.9), Color(0.95, 0.3, 0.6)][k]), v * (across * 0.35 - k * across * 0.7) + n * 0.01)
		"old_door":
			ball(root, 0.035, Mats.obj("rust", Color(0.8, 0.7, 0.5)), u * length * 0.35 + n * 0.04, 1.0)
		"capiz_window":
			var rows := 2 if wall else 3
			var cols := int(length / 0.22)
			for i in cols:
				for row in rows:
					var cell_at := u * (-length / 2.0 + (i + 0.5) * length / cols) + v * (row - (rows - 1) / 2.0) * across * 0.4 + n * 0.02
					box(root, dims.call(0.17, 0.17, 0.03), Mats.obj("tile", Color(1.0, 0.95, 0.82), 1.8 if lit else 0.5), cell_at)
		"carved_panel":
			for i in int(length / 0.35):
				box(root, dims.call(0.12, 0.12, 0.03), Mats.obj("wood", Color(0.78, 0.5, 0.3)), u * (-length / 2.0 + 0.2 + i * 0.35) + n * 0.02, n.abs() * PI / 4.0)
	return root


## The model for whatever is mounted in a slot, positioned on the cart.
static func part(slot: SlotDef, item: Dictionary, wheels_on: bool, size_level := 0) -> Node3D:
	if slot.socket == SlotDef.Socket.PANEL:
		return panel(slot, item, wheels_on, size_level)
	var node := scrap(item.scrap, item.get("state", SlotGrid.State.RAW), item.get("tint", Color.WHITE))
	node.name = String(slot.id)
	node.position = mount_point(slot, wheels_on, size_level)
	node.rotation.y = SOCKET_YAW[slot.socket]
	node.scale = Vector3.ONE * slot.fit_scale
	return node


## The bamboo-and-plywood kariton with everything screwed to it.
## Children: "Running" (wheels, steered by "Steer" nodes) stays on the
## ground, and "Deck" tilts in turns around the axle line. "Deck/Body"
## holds the seat, steering wheel ("SteeringWheel/Spin"), pedal crank
## ("Crank"), chain ("Chain") and the rider ("Driver", hidden).
## `look` comes from Workshop.cart_look(): size, rims, tires.
static func cart(grid: SlotGrid, wheels_on: bool, wheel_level := 0, covered := false, look := {}) -> Node3D:
	var size_level: int = look.get("size", 0)
	var rims: StringName = look.get("rims", &"")
	var s := chassis_scale(size_level)
	var root := Node3D.new()
	root.name = "CartModel"
	root.set_meta("battery", look.get("battery", false))
	root.set_meta("horn_id", look.get("horn_id", &""))
	root.set_meta("outfit", look.get("outfit", {}))
	var running := Node3D.new()
	running.name = "Running"
	root.add_child(running)
	var pivot := wheel_radius(wheel_level) if wheels_on else 0.3
	var deck := Node3D.new()
	deck.name = "Deck"
	deck.position.y = pivot
	root.add_child(deck)
	var body := Node3D.new()
	body.name = "Body"
	body.position.y = -pivot
	deck.add_child(body)
	var drop := deck_height(wheels_on) - 0.75
	var deck_top := 0.75 + drop
	var wood := Mats.obj("wood", Color(0.72, 0.5, 0.3))
	var new_wood := Mats.obj("wood", Color(0.86, 0.68, 0.45))
	var bamboo := Mats.obj("bamboo", Color(0.88, 0.76, 0.45))
	box(body, Vector3(DECK_W, 0.1, DECK_L * s.y), wood, Vector3(0, 0.7 + drop, 0))
	if size_level > 0:
		# Fresh planks bolted on each side of the old deck.
		var extra := DECK_W * (s.x - 1.0) / 2.0
		for side: float in [-1.0, 1.0]:
			box(body, Vector3(extra, 0.1, DECK_L * s.y), new_wood, Vector3(side * (DECK_W / 2.0 + extra / 2.0), 0.7 + drop, 0))
			for k in 4:
				ball(body, 0.025, Mats.obj("metal", Color(0.35, 0.35, 0.38)), Vector3(side * DECK_W / 2.0, deck_top + 0.01, -1.5 * s.y + k * s.y), 0.5)
	for x: float in [-0.92 * s.x, 0.92 * s.x]:
		tube(body, 0.06, 0.06, 4.0 * s.y, bamboo, Vector3(x, 0.64 + drop, 0), Vector3(PI / 2.0, 0, 0))
	for z: float in [-1.85 * s.y, 0.0, 1.85 * s.y]:
		tube(body, 0.05, 0.05, 1.9 * s.x, bamboo, Vector3(0, 0.62 + drop, z), Vector3(0, 0, PI / 2.0))
	# Push bar: two rails bolted to the rear corners of the deck, rising to a
	# handle, with braces back to the deck so it all reads as one frame.
	# With the shell on, the bar is bolted to the shell's back panel instead.
	var foot_z := (2.47 if covered else 1.7) * s.y
	var foot_y := deck_top - (0.25 if covered else 0.04)
	var grip_z := foot_z + 0.55
	for x: float in [-0.62, 0.62]:
		var foot := Vector3(x, foot_y, foot_z)
		var grip := Vector3(x, foot_y + 0.62, grip_z)
		rod(body, foot, grip, 0.035, bamboo)
		rod(body, Vector3(x, foot_y, foot_z - (0.0 if covered else 0.5)), foot.lerp(grip, 0.5), 0.025, bamboo)
		box(body, Vector3(0.12, 0.08, 0.12), Mats.obj("metal", Color(0.35, 0.35, 0.38)), foot)
		ball(body, 0.045, bamboo, grip)
	rod(body, Vector3(-0.66, foot_y + 0.62, grip_z), Vector3(0.66, foot_y + 0.62, grip_z), 0.04, bamboo)
	var licence: String = look.get("plate", "")
	var plate := box(body, Vector3(0.7, 0.18, 0.03), Mats.obj("plain", Color(0.95, 0.85, 0.2) if licence == "" else Color(0.97, 0.97, 0.97)), Vector3(0, 0.55 + drop, -1.97 * s.y))
	text(plate, "KAROSA" if licence == "" else licence, Vector3(0, 0, -0.02), 0.0025, Color(0.1, 0.15, 0.5) if licence == "" else Color(0.05, 0.4, 0.15), Vector3(0, PI, 0))
	var karosa_name: String = look.get("name", "")
	if karosa_name != "":
		# The registered name, painted on boards along both sides.
		for side: float in [-1.0, 1.0]:
			var board := box(body, Vector3(0.03, 0.2, 1.3), Mats.obj("wood", Color(0.95, 0.88, 0.6)), Vector3(side * (DECK_W * s.x / 2.0 + 0.03), 0.6 + drop, 0.9 * s.y))
			board.name = "NameBoard"
			text(board, karosa_name.to_upper(), Vector3(side * 0.02, 0, 0), 0.0022, Color(0.55, 0.08, 0.1), Vector3(0, side * PI / 2.0, 0))
	if look.get("sofa", false):
		_sofa(body, deck_top, s.y)
	basket(body, deck_top, s.y)
	var motor: StringName = look.get("motor", &"")
	if motor != &"" and wheels_on:
		var drive := scrap(Catalog.find(motor))
		drive.position = Vector3(-0.3 * s.x, wheel_radius(wheel_level) - 0.16, wheel_offset(wheel_level, size_level).y)
		running.add_child(drive)
	var tires: Array = look.get("tires", [1.0, 1.0, 1.0, 1.0])
	var at := wheel_offset(wheel_level, size_level)
	if wheels_on:
		var r := wheel_radius(wheel_level)
		var index := 0
		for z: float in [-at.y, at.y]:
			tube(running, 0.035, 0.035, at.x * 2.0 + 0.1, Mats.obj("metal", Color(0.45, 0.45, 0.45)), Vector3(0, r, z), Vector3(0, 0, PI / 2.0))
			for x: float in [-at.x, at.x]:
				# Each tire hangs in a "Tire" mount that squashes when it goes flat.
				var mount := Node3D.new()
				mount.name = "Tire%d" % index
				mount.add_to_group("tire")
				mount.set_meta("rest_y", r)
				mount.set_meta("radius", r)
				if z < 0.0:
					var steer := Node3D.new()
					steer.position = Vector3(x, 0, z)
					steer.add_to_group("steer")
					running.add_child(steer)
					steer.add_child(mount)
					mount.position = Vector3(0, r, 0)
				else:
					running.add_child(mount)
					mount.position = Vector3(x, r, z)
				wheel(mount, Vector3.ZERO, wheel_level, rims, signf(x))
				_brake_parts(mount, int(look.get("brake", 0)), r, signf(x))
				squash_tire(mount, float(tires[index]) if index < tires.size() else 1.0)
				index += 1
			# Struts from the axle up to the deck.
			for x: float in [-0.7 * s.x, 0.7 * s.x]:
				box(running, Vector3(0.06, 0.75 - r, 0.06), Mats.obj("metal", Color(0.4, 0.4, 0.42)), Vector3(x, (0.7 + r) / 2.0, z))
		# The drive sprocket on the rear axle turns with the wheels.
		var cog := Node3D.new()
		cog.name = "RearSprocket"
		cog.position = Vector3(0.16, r, at.y)
		cog.add_to_group("wheel")
		running.add_child(cog)
		_sprocket(cog, 0.08, 10)
	else:
		for x: float in [-0.7 * s.x, 0.7 * s.x]:
			for z: float in [-1.4 * s.y, 1.4 * s.y]:
				box(running, Vector3(0.4, 0.3, 0.2), Mats.obj("hollow_block", Color(0.8, 0.8, 0.78)), Vector3(x, 0.15, z))
	if covered:
		_shell(body, drop, wheels_on, s)
	_glass(body, look, deck_top, drop, s)
	_controls(body, root, deck_top, wheels_on, wheel_level, at.y, look.get("steering", &""))
	var roofed := not grid.placement(&"panel_roof").is_empty()
	var roof_z: Array[float] = []
	for slot in grid.chassis.slots:
		var placed := grid.placement(slot.id)
		if placed.is_empty():
			continue
		var node := part(slot, placed, wheels_on, size_level)
		body.add_child(node)
		match slot.socket:
			SlotDef.Socket.ROOF:
				roof_z.append(node.position.z)
			SlotDef.Socket.SIDE_L, SlotDef.Socket.SIDE_R:
				if not covered:
					box(body, Vector3(0.5, 0.08, 0.7), wood, node.position + Vector3(-signf(slot.local_pos.x) * 0.1, -0.04, 0))
			SlotDef.Socket.FRONT, SlotDef.Socket.TAIL:
				if not covered:
					box(body, Vector3(0.9 * slot.fit_scale, 0.08, 0.55), wood, node.position + Vector3(0, -0.04, signf(slot.local_pos.z) * -0.08))
			SlotDef.Socket.PLANTER:
				# A wooden flower box hung on the side of the deck.
				var planter := box(body, Vector3(0.34, 0.18, 0.5), Mats.obj("wood", Color(0.5, 0.33, 0.2)), node.position + Vector3(0, -0.02, 0))
				box(planter, Vector3(0.3, 0.02, 0.46), Mats.obj("dirt", Color(0.35, 0.25, 0.16)), Vector3(0, 0.09, 0))
				node.position.y += 0.06
	if look.get("float", false):
		_canopy(body, deck_top, drop, s, roofed)
	elif roofed or not roof_z.is_empty():
		# A bamboo canopy frame: corner posts, side rails and cross bars.
		var top := 2.2 + drop
		var corners := Vector2(0.9 * s.x, 1.85 * s.y)
		for x: float in [-corners.x, corners.x]:
			for z: float in [-corners.y, corners.y]:
				tube(body, 0.045, 0.045, top - deck_top, bamboo, Vector3(x, (top + deck_top) / 2.0, z))
			tube(body, 0.04, 0.04, corners.y * 2.0, bamboo, Vector3(x, top - 0.02, 0), Vector3(PI / 2.0, 0, 0))
		if not roofed:
			for z in roof_z:
				tube(body, 0.04, 0.04, corners.x * 2.0, bamboo, Vector3(0, top - 0.02, z), Vector3(0, 0, PI / 2.0))
				box(body, Vector3(0.5, 0.05, 0.5), wood, Vector3(0, top + 0.06, z))
	return root


## Brakes on a wheel: V-brake pads on the rim, or a steel rotor with a
## caliper on top (bigger and vented for motorcycle and car brakes).
static func _brake_parts(mount: Node3D, level: int, r: float, side: float) -> void:
	if level <= 0:
		return
	var dark := Mats.obj("metal", Color(0.2, 0.2, 0.22))
	var steel := Mats.obj("metal", Color(0.78, 0.78, 0.8), 0.0)
	if level == 1:
		for z: float in [-0.08, 0.08]:
			box(mount, Vector3(0.05, 0.08, 0.04), Mats.obj("plain", Color(0.1, 0.1, 0.1)), Vector3(0, r * 0.95, z))
		box(mount, Vector3(0.04, 0.04, 0.24), dark, Vector3(0, r * 1.02, 0))
		return
	var size: float = r * [0.0, 0.0, 0.4, 0.45, 0.5, 0.55][level]
	var rotor := tube(mount, size, size, 0.02, steel, Vector3(-side * 0.07, 0, 0), Vector3(0, 0, PI / 2.0), 14)
	rotor.name = "Rotor"
	var caliper := Color(0.85, 0.15, 0.12) if level >= 4 else Color(0.25, 0.25, 0.28)
	box(mount, Vector3(0.07, 0.09, 0.12), Mats.obj("metal", caliper), Vector3(-side * 0.07, size * 0.85, 0))


## A windshield in front of the driver, a headlight and red taillights.
## The lamps have names so free roam can light them.
static func _glass(body: Node3D, look: Dictionary, deck_top: float, drop: float, s: Vector2) -> void:
	var frame := Mats.obj("metal", Color(0.22, 0.22, 0.25))
	if look.get("windshield", false):
		var pane := StandardMaterial3D.new()
		pane.albedo_color = Color(0.7, 0.85, 0.95, 0.35)
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.roughness = 0.05
		pane.metallic = 0.4
		var shield := Node3D.new()
		shield.name = "Windshield"
		shield.position = Vector3(0, deck_top + 0.85, -0.98)
		shield.rotation.x = -0.25
		body.add_child(shield)
		var w := 1.05 * s.x
		box(shield, Vector3(w, 0.62, 0.02), pane, Vector3.ZERO)
		for x: float in [-w / 2.0, w / 2.0]:
			box(shield, Vector3(0.04, 0.66, 0.04), frame, Vector3(x, 0, 0))
		for y: float in [-0.32, 0.32]:
			box(shield, Vector3(w, 0.04, 0.04), frame, Vector3(0, y, 0))
		for x: float in [-w / 2.0, w / 2.0]:
			rod(body, Vector3(x, deck_top + 0.02, -1.08), shield.position + Vector3(x, -0.3, 0.05), 0.02, frame)
	if look.get("headlight", false):
		var lamp := Node3D.new()
		lamp.name = "Headlight"
		lamp.position = Vector3(0, 0.62 + drop, -1.99 * s.y - 0.08)
		body.add_child(lamp)
		tube(lamp, 0.13, 0.11, 0.14, frame, Vector3.ZERO, Vector3(PI / 2.0, 0, 0), 12)
		var glass := Mats.obj("plain", Color(1.0, 0.97, 0.8), 0.6)
		var lens := tube(lamp, 0.11, 0.11, 0.02, glass, Vector3(0, 0, -0.075), Vector3(PI / 2.0, 0, 0), 12)
		lens.name = "Lens"
		box(lamp, Vector3(0.05, 0.12, 0.05), frame, Vector3(0, -0.12, 0.02))
	if look.get("taillight", false):
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.7, 0.05, 0.05)
		red.emission_enabled = true
		red.emission = Color(1.0, 0.1, 0.05)
		red.emission_energy_multiplier = 0.2
		var tails := Node3D.new()
		tails.name = "Taillights"
		tails.set_meta("glow", red)
		body.add_child(tails)
		for x: float in [-0.78 * s.x, 0.78 * s.x]:
			box(tails, Vector3(0.18, 0.1, 0.05), red, Vector3(x, 0.6 + drop, 1.99 * s.y + 0.03))
			box(tails, Vector3(0.2, 0.12, 0.03), frame, Vector3(x, 0.6 + drop, 1.99 * s.y))


## The roofed float chassis: gold steel posts and a striped canopy roof
## that roof decorations can stand on.
static func _canopy(body: Node3D, deck_top: float, drop: float, s: Vector2, roofed: bool) -> void:
	var gold := Mats.obj("metal", Color(1.0, 0.8, 0.25), 0.1)
	var top := 2.2 + drop
	var corners := Vector2(0.92 * s.x, 1.88 * s.y)
	var frame := Node3D.new()
	frame.name = "Canopy"
	body.add_child(frame)
	for x: float in [-corners.x, corners.x]:
		for z: float in [-corners.y, corners.y]:
			tube(frame, 0.05, 0.05, top - deck_top, gold, Vector3(x, (top + deck_top) / 2.0, z), Vector3.ZERO, 8)
			ball(frame, 0.08, gold, Vector3(x, top + 0.06, z))
		tube(frame, 0.045, 0.045, corners.y * 2.0, gold, Vector3(x, top, 0), Vector3(PI / 2.0, 0, 0), 8)
	for z: float in [-corners.y, 0.0, corners.y]:
		tube(frame, 0.045, 0.045, corners.x * 2.0, gold, Vector3(0, top, z), Vector3(0, 0, PI / 2.0), 8)
	if not roofed:
		var stripes := 6
		for k in stripes:
			var w := corners.x * 2.0 / stripes
			box(frame, Vector3(w, 0.04, corners.y * 2.0 + 0.1), Mats.obj("fabric", Color(0.9, 0.15, 0.2) if k % 2 == 0 else Color(0.97, 0.97, 0.95)),
				Vector3(-corners.x + w * (k + 0.5), top + 0.03, 0))
		# Scalloped trim along the front and back.
		for side: float in [-1.0, 1.0]:
			for k in 8:
				prism(frame, Vector3(0.22, 0.14, 0.02), Mats.obj("fabric", Color(1.0, 0.82, 0.2)),
					Vector3(-corners.x + 0.13 + k * corners.x * 2.0 / 8.0, top - 0.08, side * (corners.y + 0.05)), Vector3(PI, 0, 0))


## Where a passenger sits on the sofa, as the Person's origin.
static func passenger_seat(wheels_on: bool, size_level := 0) -> Vector3:
	return Vector3(0, deck_height(wheels_on) - 0.1, 1.33 * chassis_scale(size_level).y)


## A passenger sofa made of rice sacks: two for the seat, three for the back.
static func _sofa(body: Node3D, deck_top: float, length: float) -> void:
	var sack := Mats.obj("fabric", Color(0.92, 0.9, 0.82))
	var stripe := Mats.obj("fabric", Color(0.2, 0.5, 0.25))
	var sofa := Node3D.new()
	sofa.name = "Sofa"
	sofa.position = Vector3(0, deck_top, 1.33 * length)
	body.add_child(sofa)
	for x: float in [-0.33, 0.33]:
		box(sofa, Vector3(0.64, 0.3, 0.46), sack, Vector3(x, 0.15, 0))
		box(sofa, Vector3(0.65, 0.05, 0.47), stripe, Vector3(x, 0.14, 0))
	for x: float in [-0.44, 0.0, 0.44]:
		box(sofa, Vector3(0.42, 0.52, 0.2), sack, Vector3(x, 0.52, 0.3), Vector3(0.14, 0, 0))
		ball(sofa, 0.12, sack, Vector3(x, 0.78, 0.33), 0.45)
		box(sofa, Vector3(0.43, 0.06, 0.21), stripe, Vector3(x, 0.55, 0.305), Vector3(0.14, 0, 0))


## A steering wheel in the XY plane of `spin`. Designs come from the tire shop.
static func steering_wheel(spin: Node3D, design: StringName) -> void:
	var dark := Mats.obj("metal", Color(0.2, 0.2, 0.22))
	var upright := Vector3(PI / 2.0, 0, 0)
	var spokes := 3
	var spoke_mat := dark
	var hub_color := Color(0.85, 0.15, 0.15)
	match design:
		&"wheel_racing":
			var red := Mats.obj("plain", Color(0.85, 0.08, 0.1), 0.2)
			for i in 11:
				var a := -2.1 + 4.2 * i / 10.0
				box(spin, Vector3(0.095, 0.045, 0.045), red, Vector3(sin(a), cos(a), 0) * 0.22, Vector3(0, 0, -a))
			box(spin, Vector3(0.36, 0.05, 0.045), Mats.obj("plain", Color(0.08, 0.08, 0.08)), Vector3(0, -0.13, 0))
			spoke_mat = Mats.obj("metal", Color(0.85, 0.85, 0.88))
			hub_color = Color(0.08, 0.08, 0.08)
		&"wheel_ship":
			var wood := Mats.obj("wood", Color(0.62, 0.4, 0.2))
			ring(spin, 0.215, 0.175, wood, Vector3.ZERO, upright)
			for i in 8:
				var a := TAU * i / 8.0
				box(spin, Vector3(0.022, 0.29, 0.022), wood, Vector3(sin(a), cos(a), 0) * 0.14, Vector3(0, 0, -a))
				ball(spin, 0.028, wood, Vector3(sin(a), cos(a), 0) * 0.28)
			spokes = 0
			hub_color = Color(0.85, 0.65, 0.25)
		&"wheel_chrome":
			var chrome := Mats.obj("metal", Color(0.96, 0.97, 1.0), 0.45)
			for i in 20:
				var a := TAU * i / 20.0
				ring(spin, 0.04, 0.022, chrome, Vector3(sin(a), cos(a), 0) * 0.215, Vector3(PI / 2.0 if i % 2 else 0.6, 0, -a))
			spoke_mat = chrome
			hub_color = Color(1.0, 0.8, 0.2)
		_:
			ring(spin, 0.235, 0.195, Mats.obj("plain", Color(0.12, 0.12, 0.13)), Vector3.ZERO, upright)
	for i in spokes:
		var a := TAU * i / 3.0 + PI
		box(spin, Vector3(0.035, 0.21, 0.022), spoke_mat, Vector3(sin(a), cos(a), 0) * 0.105, Vector3(0, 0, -a))
	tube(spin, 0.05, 0.05, 0.045, Mats.obj("plain", hub_color), Vector3.ZERO, upright, 10)
	# A marker on the rim makes the turning easy to see.
	box(spin, Vector3(0.06, 0.04, 0.05), Mats.obj("plain", Color(1.0, 0.8, 0.15), 0.3), Vector3(0, 0.215, 0))


## Shows how much air is in a tire: flat ones sag onto the road.
static func squash_tire(mount: Node3D, pressure: float) -> void:
	var p := clampf(pressure, 0.0, 1.0)
	var sag := lerpf(0.78, 1.0, smoothstep(0.0, 0.6, p))
	var r: float = mount.get_meta("radius", 0.45)
	mount.scale = Vector3(1.0 + (1.0 - sag) * 0.6, sag, 1.0)
	mount.position.y = float(mount.get_meta("rest_y", r)) - r * (1.0 - sag)


static func _sprocket(parent: Node3D, radius: float, teeth: int) -> void:
	var steel := Mats.obj("metal", Color(0.55, 0.55, 0.58))
	tube(parent, radius, radius, 0.02, steel, Vector3.ZERO, Vector3(0, 0, PI / 2.0), 12)
	for i in teeth:
		box(parent, Vector3(0.022, 0.03, 0.025), steel, Vector3(0, radius, 0).rotated(Vector3.RIGHT, TAU * i / teeth), Vector3(TAU * i / teeth, 0, 0))
	for i in 4:
		box(parent, Vector3(0.024, radius * 1.6, 0.02), Mats.obj("metal", Color(0.3, 0.3, 0.32)), Vector3.ZERO, Vector3(PI * i / 4.0, 0, 0))


## Seat, steering wheel, pedals and chain, plus the rider sitting on them.
static func _controls(body: Node3D, root: Node3D, deck_top: float, wheels_on: bool, wheel_level: int, rear_z: float, design := &"") -> void:
	var seat_wood := Mats.obj("wood", Color(0.55, 0.36, 0.2))
	var dark := Mats.obj("metal", Color(0.2, 0.2, 0.22))
	# A low wooden seat with a backrest.
	var seat := Node3D.new()
	seat.name = "Seat"
	body.add_child(seat)
	box(seat, Vector3(0.5, 0.07, 0.45), seat_wood, Vector3(0, deck_top + 0.3, 0.3))
	for x: float in [-0.2, 0.2]:
		for z: float in [0.12, 0.48]:
			box(seat, Vector3(0.05, 0.3, 0.05), seat_wood, Vector3(x, deck_top + 0.15, z))
	box(seat, Vector3(0.5, 0.5, 0.05), seat_wood, Vector3(0, deck_top + 0.58, 0.54), Vector3(-0.15, 0, 0))
	# Steering column from the deck up to the wheel, tilted toward the rider.
	var wheel_at := Vector3(0, deck_top + 0.82, -0.22)
	var column_foot := Vector3(0, deck_top + 0.04, -0.85)
	rod(body, column_foot, wheel_at, 0.025, dark)
	box(body, Vector3(0.16, 0.06, 0.16), dark, column_foot)
	# A karosa battery under the seat, wired to the horn.
	if root.get_meta("battery", false):
		var cell := scrap(Catalog.find(&"cart_battery"))
		cell.position = Vector3(0, deck_top, 0.3)
		cell.scale = Vector3.ONE * 0.9
		body.add_child(cell)
	# Your flashlight, clipped to the steering column like a bike light.
	# Shown only while it's on and you're riding.
	var lamp := flashlight()
	lamp.name = "Lamp"
	lamp.position = column_foot.lerp(wheel_at, 0.5) + Vector3(0, 0.0, -0.05)
	lamp.rotation.x = -0.12
	lamp.visible = false
	box(lamp, Vector3(0.07, 0.05, 0.04), dark, Vector3(0, -0.02, 0.04))
	body.add_child(lamp)
	var axis := (wheel_at - column_foot).normalized()
	var up := (Vector3.UP - axis * Vector3.UP.dot(axis)).normalized()
	var steering := Node3D.new()
	steering.name = "SteeringWheel"
	steering.position = wheel_at
	steering.basis = Basis(up.cross(axis), up, axis)
	body.add_child(steering)
	var spin := Node3D.new()
	spin.name = "Spin"
	steering.add_child(spin)
	steering_wheel(spin, design)
	if root.get_meta("horn_id", &"") == &"torotot":
		var toot := scrap(Catalog.find(&"torotot"))
		toot.name = "Torotot"
		toot.scale = Vector3.ONE * 0.7
		toot.position = Vector3(0.18, 0.0, 0.08)
		toot.rotation = Vector3(0, 0.3, 0)
		steering.add_child(toot)
	# Pedal crank: fixed gear, so it turns whenever the rear wheels do.
	var crank := Node3D.new()
	crank.name = "Crank"
	crank.position = Vector3(0, deck_top + 0.24, -0.42)
	body.add_child(crank)
	for x: float in [-0.08, 0.08]:
		box(body, Vector3(0.04, 0.24, 0.06), dark, Vector3(x, deck_top + 0.12, -0.42))
	tube(crank, 0.02, 0.02, 0.34, Mats.obj("metal", Color(0.6, 0.6, 0.62)), Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Arm%s" % ("L" if side < 0.0 else "R")
		arm.position = Vector3(side * 0.15, 0, 0)
		crank.add_child(arm)
		box(arm, Vector3(0.025, 0.13, 0.03), Mats.obj("metal", Color(0.75, 0.75, 0.78)), Vector3(0, -side * 0.065, 0))
		var pedal := box(arm, Vector3(0.1, 0.025, 0.07), Mats.obj("plain", Color(0.15, 0.15, 0.15)), Vector3(side * 0.05, -side * 0.13, 0))
		pedal.name = "Pedal"
	var front_cog := Node3D.new()
	front_cog.name = "Chainring"
	front_cog.position = Vector3(0.16, 0, 0)
	crank.add_child(front_cog)
	_sprocket(front_cog, 0.11, 14)
	if wheels_on:
		# The chain loops from the chainring down through a slot in the deck
		# to the sprocket on the rear axle. Its links slide along the loop.
		var r := wheel_radius(wheel_level)
		var path := _chain_loop(Vector3(0.16, crank.position.y, crank.position.z), 0.11, Vector3(0.16, r, rear_z), 0.08)
		root.set_meta("chain_path", path)
		var chain := Node3D.new()
		chain.name = "Chain"
		body.add_child(chain)
		var link_mat := Mats.obj("metal", Color(0.28, 0.28, 0.3))
		for i in 28:
			box(chain, Vector3(0.018, 0.018, 0.05), link_mat, Vector3.ZERO)
		box(body, Vector3(0.06, 0.012, 0.5), Mats.obj("plain", Color(0.05, 0.05, 0.05)), Vector3(0.16, deck_top + 0.003, 0.15))
	var rider := driver(root.get_meta("outfit", {}))
	rider.position = Vector3(0, deck_top + 0.36, 0.3)
	rider.visible = false
	body.add_child(rider)


## The chain as a closed loop: over the top of the front ring, back to the
## rear sprocket, around it and forward underneath.
static func _chain_loop(front: Vector3, front_r: float, rear: Vector3, rear_r: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 7:
		var a := PI / 2.0 - PI * i / 6.0
		pts.append(rear + Vector3(0, sin(a) * rear_r, cos(a) * rear_r))
	for i in 7:
		var a := -PI / 2.0 - PI * i / 6.0
		pts.append(front + Vector3(0, sin(a) * front_r, cos(a) * front_r))
	return pts


## You! Only seen while riding: a kid in a sando, shorts and a backwards cap.
## Joints: Torso, ArmL/ArmR with Forearm, LegL/LegR with Shin. The world
## bends them every frame so the hands hold the wheel and the feet pedal.
static func driver(outfit := {}) -> Node3D:
	var look: Dictionary = outfit if not outfit.is_empty() else Wardrobe.STARTER
	var skin_color: Color = Wardrobe.SKIN[int(look.get("skin", 1)) % Wardrobe.SKIN.size()]
	var skin := Mats.obj("plain", skin_color)
	var shirt := Mats.obj("fabric", Wardrobe.piece(look, "shirt").color)
	var shorts := Wardrobe.bottom_mat(look)
	var long_legs := Wardrobe.long_legs(look)
	var root := Node3D.new()
	root.name = "Driver"
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.rotation.x = -0.12
	root.add_child(torso)
	Wardrobe.shirt(torso, Vector3(0.4, 0.5, 0.24), Vector3(0, 0.27, 0), look)
	box(torso, Vector3(0.36, 0.14, 0.26), shorts, Vector3(0, 0.03, 0))
	var head := Node3D.new()
	head.name = "Head"
	torso.add_child(head)
	Wardrobe.head(head, 0.5, skin_color, look)
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		var arm := Node3D.new()
		arm.name = "Arm" + tag
		arm.position = Vector3(side * 0.25, 0.48, 0)
		torso.add_child(arm)
		box(arm, Vector3(0.11, 0.28, 0.11), skin, Vector3(0, -0.14, 0))
		if Wardrobe.sleeves(look):
			box(arm, Vector3(0.13, 0.14, 0.13), shirt, Vector3(0, -0.05, 0))
		var forearm := Node3D.new()
		forearm.name = "Forearm"
		forearm.position = Vector3(0, -0.28, 0)
		arm.add_child(forearm)
		box(forearm, Vector3(0.1, 0.27, 0.1), shirt if Wardrobe.piece(look, "shirt").style == "hoodie" else skin, Vector3(0, -0.135, 0))
		ball(forearm, 0.06, skin, Vector3(0, -0.28, 0))
		var leg := Node3D.new()
		leg.name = "Leg" + tag
		leg.position = Vector3(side * 0.1, 0, 0)
		root.add_child(leg)
		box(leg, Vector3(0.15, 0.46, 0.15), shorts, Vector3(0, -0.23, 0))
		var shin := Node3D.new()
		shin.name = "Shin"
		shin.position = Vector3(0, -0.46, 0)
		leg.add_child(shin)
		box(shin, Vector3(0.12, 0.44, 0.12), shorts if long_legs else skin, Vector3(0, -0.22, 0))
		box(shin, Vector3(0.13, 0.05, 0.24), Wardrobe.shoe_mat(look), Vector3(0, -0.45, -0.05))
	return root


## Bends the rider's arms to the steering wheel and legs to the pedals.
static func pose_driver(deck: Node3D, driver_node: Node3D, crank: Node3D, spin: Node3D, steer: float) -> void:
	var deck_basis := deck.global_basis.orthonormalized()
	var forward := -deck_basis.z
	var torso: Node3D = driver_node.get_node("Torso")
	torso.rotation.z = -steer * 0.25
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		# Hands at ten and two on the rim, turning with the wheel.
		var arm: Node3D = torso.get_node("Arm" + tag)
		var grip := spin.to_global(Vector3(side * sin(1.05) * 0.215, cos(1.05) * 0.215, 0.02))
		var elbow_pole := arm.global_position + deck_basis.x * side * 0.6 + Vector3.DOWN * 0.5 - forward * 0.3
		_two_bone(arm, arm.get_node("Forearm"), grip, elbow_pole, 0.28, 0.29)
		# Feet on the pedals; knees up and forward.
		var leg: Node3D = driver_node.get_node("Leg" + tag)
		var foot := (crank.get_node("Arm%s/Pedal" % tag) as Node3D).global_position + Vector3.UP * 0.03
		var knee_pole := leg.global_position + forward * 0.8 + Vector3.UP * 0.7
		_two_bone(leg, leg.get_node("Shin"), foot, knee_pole, 0.46, 0.46)


## Two-bone reach: points `upper` and `lower` (limbs that hang along -Y)
## so the end of `lower` lands on `target`, bending toward `pole`.
static func _two_bone(upper: Node3D, lower: Node3D, target: Vector3, pole: Vector3, l1: float, l2: float) -> void:
	var from := upper.global_position
	var to := target - from
	var d := clampf(to.length(), 0.05, l1 + l2 - 0.001)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var bend := pole - from
	bend = (bend - dir * bend.dot(dir)).normalized()
	var joint := from + dir * a + bend * h
	upper.global_basis = _limb_basis(joint - from, bend)
	lower.global_basis = _limb_basis(from + dir * d - joint, bend)


static func _limb_basis(along: Vector3, bend: Vector3) -> Basis:
	var y := -along.normalized()
	var z := (bend - y * bend.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


## Plywood panels that enclose the cart like a festival float, with a
## scalloped skirt, a wide ledge for the edge mounts and a sunburst backdrop.
static func _shell(body: Node3D, drop: float, wheels_on: bool, s := Vector2.ONE) -> void:
	var red := Mats.obj("wood", Color(0.85, 0.18, 0.22))
	var gold := Mats.obj("wood", Color(1.0, 0.8, 0.2))
	var blue := Mats.obj("wood", Color(0.15, 0.32, 0.8))
	var low := 0.12 if wheels_on else 0.02
	var top := 0.74 + drop
	var height := top - low
	var half := Vector2(1.36 * s.x, 2.45 * s.y)
	box(body, Vector3(half.x * 2.0 + 0.03, 0.06, half.y * 2.0), gold, Vector3(0, top - 0.03, 0))
	for side: float in [-1.0, 1.0]:
		box(body, Vector3(0.05, height, half.y * 2.0), red, Vector3(side * half.x, low + height / 2.0, 0))
		var balls := int(half.y * 2.0 / 0.42)
		for i in balls:
			ball(body, 0.12, Mats.obj("fabric", [Color(1, 1, 1), Color(1, 0.85, 0.2)][i % 2], 0.2), Vector3(side * (half.x + 0.03), top - 0.08, -half.y + 0.15 + i * 0.42), 0.8)
	for end: float in [-1.0, 1.0]:
		box(body, Vector3(half.x * 2.0 + 0.03, height, 0.05), blue, Vector3(0, low + height / 2.0, end * half.y))
	# Backdrop at the rear.
	var back := Node3D.new()
	back.position = Vector3(0, top, half.y - 0.15)
	body.add_child(back)
	box(back, Vector3(2.5, 1.9, 0.06), blue, Vector3(0, 0.95, 0))
	tube(back, 0.55, 0.55, 0.08, gold, Vector3(0, 1.2, -0.04), Vector3(PI / 2.0, 0, 0), 16)
	for i in 8:
		var a := TAU * i / 8.0
		prism(back, Vector3(0.25, 0.45, 0.06), gold, Vector3(sin(a) * 0.82, 1.2 + cos(a) * 0.82, -0.05), Vector3(0, 0, -a))
	for i in 3:
		prism(back, Vector3(0.3, 0.3, 0.06), Mats.obj("plain", Color(1, 0.9, 0.3), 0.8), Vector3(-0.9 + i * 0.9, 1.75, -0.05), Vector3(0, 0, PI))


## Bounding box of a model in its own space, for sizing it in your hand.
static func bounds(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[node, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var current: Node3D = entry[0]
		var xf: Transform3D = entry[1]
		if current is MeshInstance3D and current.mesh:
			var box_here: AABB = xf * current.mesh.get_aabb()
			out = box_here if first else out.merge(box_here)
			first = false
		for child in current.get_children():
			if child is Node3D:
				stack.append([child, xf * child.transform])
	return out


## A rival barangay's float for the parade.
## `level` grows each time you win: more props, lights and a taller
## centrepiece, so every fiesta's rivals look tougher.
static func rival_float(theme: int, banner: String, seed_value: int, level := 0) -> Node3D:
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
			wheel(root, Vector3(x, wheel_radius(1), z), 1)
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
	var count := mini(4 + level * 2, 12)
	for i in count:
		var sample: ScrapDef = Catalog.SCRAPS[rng.randi() % Catalog.SCRAPS.size()]
		var prop := scrap(sample, SlotGrid.State.PAINTED_LIT, Color.from_hsv(rng.randf(), 0.6, 1.0))
		var row := floori(i / 2.0)
		prop.position = Vector3(-0.85 if i % 2 else 0.85, 0.9, -2.0 + row * (4.0 / maxf(ceilf(count / 2.0) - 1.0, 1.0)))
		prop.scale = Vector3.ONE * 0.8
		body.add_child(prop)
	if level >= 1:
		# Glowing bulbs along both edges.
		for i in 10:
			for x: float in [-1.25, 1.25]:
				ball(body, 0.07, Mats.obj("plain", Color.from_hsv(float(i) / 10.0, 0.6, 1.0), 3.0), Vector3(x, 1.05, -2.3 + i * 0.5))
	if level >= 2:
		# A bamboo arch with a banner over the whole float.
		var arch_mat := Mats.obj("bamboo", Color(0.9, 0.78, 0.45))
		for z: float in [-1.6, 1.6]:
			for x: float in [-1.1, 1.1]:
				tube(body, 0.05, 0.05, 2.4 + level * 0.2, arch_mat, Vector3(x, 0.9 + (2.4 + level * 0.2) / 2.0, z))
		box(body, Vector3(2.4, 0.08, 3.4), Mats.obj("fabric", skirt_color.lightened(0.3)), Vector3(0, 3.3 + level * 0.2, 0))
	if level >= 3:
		# Fireworks-style spinners on top.
		for z: float in [-1.2, 1.2]:
			var star := Node3D.new()
			star.position = Vector3(0, 3.6 + level * 0.2, z)
			star.add_to_group("spin")
			body.add_child(star)
			for k in 6:
				box(star, Vector3(0.06, 0.5, 0.06), Mats.obj("plain", Color(1.0, 0.85, 0.2), 2.5), Vector3(0, 0.25, 0).rotated(Vector3.FORWARD, TAU * k / 6.0), Vector3(0, 0, -TAU * k / 6.0))
	var banner_board := box(body, Vector3(2.2, 0.45, 0.06), Mats.obj("fabric", Color(0.98, 0.96, 0.9)), Vector3(0, 1.25, -2.56))
	text(banner_board, banner, Vector3(0, 0, -0.04), 0.0035, Color(0.7, 0.1, 0.15), Vector3(0, PI, 0))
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


## A plastic flashlight pointing along -Z, with the lens at the front.
## "Lens" glows when it's on (see `light_flashlight`); a SpotLight3D put
## at "Beam" shines from the lens.
static func flashlight() -> Node3D:
	var root := Node3D.new()
	root.name = "Flashlight"
	var shell := Mats.obj("plain", Color(0.95, 0.75, 0.12))
	var grip := Mats.obj("plain", Color(0.12, 0.12, 0.13))
	tube(root, 0.026, 0.026, 0.17, shell, Vector3(0, 0, 0.02), Vector3(PI / 2.0, 0, 0), 10)
	for z: float in [0.04, 0.07, 0.1]:
		tube(root, 0.028, 0.028, 0.012, grip, Vector3(0, 0, z), Vector3(PI / 2.0, 0, 0), 10)
	tube(root, 0.029, 0.042, 0.06, shell, Vector3(0, 0, -0.09), Vector3(-PI / 2.0, 0, 0), 12)
	tube(root, 0.045, 0.045, 0.012, Mats.obj("metal", Color(0.8, 0.8, 0.82)), Vector3(0, 0, -0.122), Vector3(PI / 2.0, 0, 0), 12)
	var lens := tube(root, 0.038, 0.038, 0.006, Mats.obj("plain", Color(0.75, 0.75, 0.7)), Vector3(0, 0, -0.127), Vector3(PI / 2.0, 0, 0), 12)
	lens.name = "Lens"
	box(root, Vector3(0.016, 0.012, 0.03), Mats.obj("plain", Color(0.85, 0.12, 0.12)), Vector3(0, 0.028, -0.02))
	tube(root, 0.02, 0.02, 0.01, grip, Vector3(0, 0, 0.11), Vector3(PI / 2.0, 0, 0), 8)
	var beam := Node3D.new()
	beam.name = "Beam"
	beam.position = Vector3(0, 0, -0.14)
	root.add_child(beam)
	return root


## Makes the lens glow (on) or go dull (off).
static func light_flashlight(node: Node3D, on: bool) -> void:
	var lens := node.get_node_or_null("Lens") as MeshInstance3D
	if lens:
		lens.material_override = Mats.obj("plain", Color(1.0, 0.97, 0.8), 4.0) if on else Mats.obj("plain", Color(0.75, 0.75, 0.7))


# --- Night scares ---

## The White Lady: a pale woman in a long white dress, hair over her face.
static func white_lady() -> Node3D:
	var root := Node3D.new()
	root.name = "WhiteLady"
	var dress := Mats.obj("fabric", Color(0.95, 0.95, 0.98), 0.6)
	var skin := Mats.obj("plain", Color(0.85, 0.87, 0.9), 0.3)
	var hair := Mats.obj("plain", Color(0.02, 0.02, 0.03))
	tube(root, 0.42, 0.16, 1.4, dress, Vector3(0, 0.7, 0), Vector3.ZERO, 10)
	box(root, Vector3(0.36, 0.4, 0.22), dress, Vector3(0, 1.55, 0))
	box(root, Vector3(0.26, 0.3, 0.26), skin, Vector3(0, 1.95, 0))
	# Long black hair down the back and over the face.
	box(root, Vector3(0.32, 0.9, 0.12), hair, Vector3(0, 1.62, 0.12))
	for x: float in [-0.09, 0.0, 0.09]:
		box(root, Vector3(0.07, 0.55 + absf(x) * 2.0, 0.04), hair, Vector3(x, 1.8, -0.15))
	box(root, Vector3(0.3, 0.08, 0.3), hair, Vector3(0, 2.12, 0))
	for x: float in [-0.06, 0.06]:
		box(root, Vector3(0.035, 0.025, 0.02), Mats.obj("plain", Color(1, 0.2, 0.15), 4.0), Vector3(x, 1.98, -0.135))
	for side: float in [-1.0, 1.0]:
		box(root, Vector3(0.09, 0.7, 0.09), skin, Vector3(side * 0.24, 1.35, -0.18), Vector3(-1.1, 0, side * 0.15))
	return root


## The Kapre: a huge hairy tree giant with glowing eyes and a lit cigar.
static func kapre() -> Node3D:
	var root := Node3D.new()
	root.name = "Kapre"
	var fur := Mats.obj("fabric", Color(0.12, 0.08, 0.06))
	var dark := Mats.obj("bark", Color(0.18, 0.12, 0.08))
	for x: float in [-0.35, 0.35]:
		box(root, Vector3(0.4, 1.8, 0.4), dark, Vector3(x, 0.9, 0))
	box(root, Vector3(1.3, 1.5, 0.8), fur, Vector3(0, 2.5, 0))
	for i in 10:
		var a := TAU * i / 10.0
		box(root, Vector3(0.2, 0.7, 0.15), fur, Vector3(cos(a) * 0.6, 2.1 + sin(a * 3.0) * 0.2, sin(a) * 0.38), Vector3(0, -a, 0.2))
	box(root, Vector3(0.7, 0.7, 0.65), fur, Vector3(0, 3.55, -0.05))
	for x: float in [-0.16, 0.16]:
		box(root, Vector3(0.12, 0.07, 0.05), Mats.obj("plain", Color(1.0, 0.15, 0.05), 6.0), Vector3(x, 3.65, -0.38))
	for side: float in [-1.0, 1.0]:
		box(root, Vector3(0.3, 1.6, 0.3), fur, Vector3(side * 0.85, 2.3, -0.1), Vector3(0, 0, side * 0.2))
	var cigar := box(root, Vector3(0.06, 0.06, 0.3), Mats.obj("plain", Color(0.4, 0.25, 0.12)), Vector3(0.12, 3.4, -0.5))
	ball(cigar, 0.04, Mats.obj("plain", Color(1.0, 0.45, 0.1), 6.0), Vector3(0, 0, -0.16))
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0.12, 3.45, -0.68)
	var puff := BoxMesh.new()
	puff.size = Vector3.ONE * 0.12
	smoke.mesh = puff
	smoke.material_override = Mats.obj("plain", Color(0.55, 0.55, 0.55))
	smoke.amount = 20
	smoke.lifetime = 2.0
	smoke.direction = Vector3.UP
	smoke.initial_velocity_min = 0.2
	smoke.initial_velocity_max = 0.5
	smoke.gravity = Vector3(0, 0.3, 0)
	smoke.scale_amount_max = 2.5
	root.add_child(smoke)
	return root


## The Manananggal: an upper body on bat wings, flying with her legs left behind.
static func manananggal() -> Node3D:
	var root := Node3D.new()
	root.name = "Manananggal"
	var skin := Mats.obj("plain", Color(0.55, 0.45, 0.45))
	var wing := Mats.obj("fabric", Color(0.12, 0.05, 0.08))
	box(root, Vector3(0.4, 0.45, 0.25), skin, Vector3(0, 0, 0))
	box(root, Vector3(0.28, 0.3, 0.28), skin, Vector3(0, 0.4, 0))
	box(root, Vector3(0.32, 0.5, 0.1), Mats.obj("plain", Color(0.03, 0.02, 0.02)), Vector3(0, 0.35, 0.15))
	for x: float in [-0.07, 0.07]:
		box(root, Vector3(0.04, 0.03, 0.02), Mats.obj("plain", Color(1, 0.9, 0.2), 5.0), Vector3(x, 0.43, -0.145))
	box(root, Vector3(0.12, 0.04, 0.02), Mats.obj("plain", Color(0.9, 0.9, 0.85)), Vector3(0, 0.33, -0.145))
	for side: float in [-1.0, 1.0]:
		var flap := Node3D.new()
		flap.name = "Wing%s" % ("L" if side < 0.0 else "R")
		flap.position = Vector3(side * 0.2, 0.15, 0.05)
		root.add_child(flap)
		prism(flap, Vector3(1.3, 0.8, 0.03), wing, Vector3(side * 0.65, 0.1, 0), Vector3(0, 0, side * -0.3))
	for i in 3:
		tube(root, 0.03, 0.02, 0.4 + i * 0.1, Mats.obj("plain", Color(0.6, 0.08, 0.1)), Vector3(-0.08 + i * 0.08, -0.4 - i * 0.05, 0))
	return root
