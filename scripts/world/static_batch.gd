class_name StaticBatch
extends RefCounted
## Merges static geometry by material and map chunk, so the whole barangay
## costs a few hundred draw calls. Collision boxes go into one StaticBody3D.

const CHUNK := 40.0

var body := StaticBody3D.new()
## Footprints of everything solid, for spawn checks (x, z rectangles).
var solids: Array[Rect2] = []
var _surfaces := {}
static var _flip := 0


class Surface:
	var mat: Material
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func add(a: Vector3, b: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
		v.append(a)
		v.append(b)
		v.append(d)
		for i in 3:
			n.append(normal)
			c.append(color)


func _init() -> void:
	body.name = "TownCollision"
	if _flip == 0:
		_flip = _detect_winding()


## Godot's own BoxMesh tells us which triangle winding faces outward.
static func _detect_winding() -> int:
	var arrays := BoxMesh.new().get_mesh_arrays()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var i := PackedInt32Array([0, 1, 2])
	if arrays[Mesh.ARRAY_INDEX] != null:
		i = arrays[Mesh.ARRAY_INDEX]
	var face := (v[i[1]] - v[i[0]]).cross(v[i[2]] - v[i[0]])
	return 1 if face.dot(n[i[0]]) > 0.0 else -1


func _surface(mat: Material, at: Vector3) -> Surface:
	var key := "%d|%d|%d" % [mat.get_instance_id(), floori(at.x / CHUNK), floori(at.z / CHUNK)]
	if not _surfaces.has(key):
		var s := Surface.new()
		s.mat = mat
		_surfaces[key] = s
	return _surfaces[key]


func tri(s: Surface, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(normal) * _flip < 0.0:
		s.add(a, c, b, normal, color)
	else:
		s.add(a, b, c, normal, color)


func quad(s: Surface, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	tri(s, a, b, c, normal, color)
	tri(s, a, c, d, normal, color)


## A box centred on xform.origin. Set collide to block the player.
func box(xform: Transform3D, size: Vector3, mat: Material, color := Color.WHITE, collide := false) -> void:
	var s := _surface(mat, xform.origin)
	var h := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var centre := n * h[axis]
			quad(s, xform * (centre - u - w), xform * (centre + u - w), xform * (centre + u + w), xform * (centre - u + w),
				(xform.basis * n).normalized(), color)
	if collide:
		add_collision(xform, size)


## record: also remember the footprint for spawn checks (off for the ground).
func add_collision(xform: Transform3D, size: Vector3, record := true) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.transform = xform
	body.add_child(shape)
	if not record:
		return
	var h := size / 2.0
	var b := xform.basis
	var reach := Vector2(absf(b.x.x) * h.x + absf(b.z.x) * h.z, absf(b.x.z) * h.x + absf(b.z.z) * h.z)
	solids.append(Rect2(Vector2(xform.origin.x, xform.origin.z) - reach, reach * 2.0))


## Axis-aligned box from its centre position, optionally turned by yaw.
func cube(pos: Vector3, size: Vector3, mat: Material, color := Color.WHITE, collide := false, yaw := 0.0) -> void:
	box(Transform3D(Basis(Vector3.UP, yaw), pos), size, mat, color, collide)


## Box whose base sits at pos.y.
func block(pos: Vector3, size: Vector3, mat: Material, color := Color.WHITE, collide := false, yaw := 0.0) -> void:
	cube(pos + Vector3(0, size.y / 2.0, 0), size, mat, color, collide, yaw)


## Cylinder or cone along local Y, centred on xform.origin.
func cylinder(xform: Transform3D, bottom: float, top: float, height: float, mat: Material, color := Color.WHITE, sides := 8) -> void:
	sides = Graphics.sides(sides)
	var s := _surface(mat, xform.origin)
	var y0 := Vector3(0, -height / 2.0, 0)
	var y1 := Vector3(0, height / 2.0, 0)
	var slope := (bottom - top) / height
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var mid := (a0 + a1) / 2.0
		var n := (xform.basis * Vector3(cos(mid), slope, sin(mid))).normalized()
		quad(s, xform * (d0 * bottom + y0), xform * (d1 * bottom + y0), xform * (d1 * top + y1), xform * (d0 * top + y1), n, color)
		if top > 0.0:
			tri(s, xform * y1, xform * (d0 * top + y1), xform * (d1 * top + y1), (xform.basis * Vector3.UP).normalized(), color)
		if bottom > 0.0:
			tri(s, xform * y0, xform * (d1 * bottom + y0), xform * (d0 * bottom + y0), (xform.basis * Vector3.DOWN).normalized(), color)


## Upright cylinder whose base sits at pos.
func post(pos: Vector3, radius: float, height: float, mat: Material, color := Color.WHITE, sides := 8, collide := false) -> void:
	cylinder(Transform3D(Basis(), pos + Vector3(0, height / 2.0, 0)), radius, radius, height, mat, color, sides)
	if collide:
		add_collision(Transform3D(Basis(), pos + Vector3(0, height / 2.0, 0)), Vector3(radius * 2, height, radius * 2))


## Low-poly sphere (also squashed for canopies and shells).
func sphere(centre: Vector3, radius: Vector3, mat: Material, color := Color.WHITE, rings := 4, sides := 8) -> void:
	rings = Graphics.sides(rings)
	sides = Graphics.sides(sides)
	var s := _surface(mat, centre)
	for r in rings:
		var p0 := PI * r / rings - PI / 2.0
		var p1 := PI * (r + 1) / rings - PI / 2.0
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var pts := [
				Vector3(cos(p0) * cos(a0), sin(p0), cos(p0) * sin(a0)), Vector3(cos(p0) * cos(a1), sin(p0), cos(p0) * sin(a1)),
				Vector3(cos(p1) * cos(a1), sin(p1), cos(p1) * sin(a1)), Vector3(cos(p1) * cos(a0), sin(p1), cos(p1) * sin(a0)),
			]
			var mid: Vector3 = (pts[0] + pts[2]).normalized()
			quad(s, centre + pts[0] * radius, centre + pts[1] * radius, centre + pts[2] * radius, centre + pts[3] * radius,
				(mid / radius).normalized(), color)


## Gable roof: a triangular prism with its base at xform.origin.
## The ridge runs along local Z.
func gable(xform: Transform3D, width: float, rise: float, length: float, mat: Material, color := Color.WHITE) -> void:
	var s := _surface(mat, xform.origin)
	var hw := width / 2.0
	var hl := length / 2.0
	var l0 := xform * Vector3(-hw, 0, -hl)
	var r0 := xform * Vector3(hw, 0, -hl)
	var t0 := xform * Vector3(0, rise, -hl)
	var l1 := xform * Vector3(-hw, 0, hl)
	var r1 := xform * Vector3(hw, 0, hl)
	var t1 := xform * Vector3(0, rise, hl)
	quad(s, l0, t0, t1, l1, (xform.basis * Vector3(-rise, hw, 0)).normalized(), color)
	quad(s, r0, r1, t1, t0, (xform.basis * Vector3(rise, hw, 0)).normalized(), color)
	tri(s, l0, r0, t0, (xform.basis * Vector3.FORWARD).normalized(), color)
	tri(s, l1, t1, r1, (xform.basis * Vector3.BACK).normalized(), color)
	quad(s, l0, l1, r1, r0, (xform.basis * Vector3.DOWN).normalized(), color.darkened(0.3))


## A thin square tube through points, for wires and ropes.
func tube(points: PackedVector3Array, thickness: float, mat: Material, color := Color.WHITE) -> void:
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		if length < 0.001:
			continue
		var dir := (b - a) / length
		var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
		box(Transform3D(Basis.looking_at(dir, up), (a + b) / 2.0), Vector3(thickness, thickness, length + thickness * 0.5), mat, color)


## Sagging wire between two points. Wobble adds the tangled look.
func wire(a: Vector3, b: Vector3, sag: float, mat: Material, rng: RandomNumberGenerator, wobble := 0.0, thickness := 0.035) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var steps := maxi(4, int(a.distance_to(b) / 2.0))
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0)
		if i > 0 and i < steps and wobble > 0.0:
			p += Vector3(rng.randf_range(-wobble, wobble), rng.randf_range(-wobble, wobble), rng.randf_range(-wobble, wobble))
		pts.append(p)
	tube(pts, thickness, mat, Color(0.08, 0.08, 0.09))
	return pts


## A flat triangle (both faces), for bunting flags.
func flag(a: Vector3, b: Vector3, c: Vector3, mat: Material, color: Color) -> void:
	var s := _surface(mat, a)
	var n := (b - a).cross(c - a).normalized()
	tri(s, a, b, c, n, color)
	tri(s, a, c, b, -n, color)


func commit(parent: Node) -> void:
	for key: String in _surfaces:
		var node := MeshInstance3D.new()
		node.mesh = _to_mesh([_surfaces[key]])
		parent.add_child(node)
	if body.get_child_count() > 0:
		parent.add_child(body)
	else:
		# Nothing solid: free the unused body so it doesn't leak.
		body.free()
	_surfaces.clear()


## Everything added so far as one mesh with one surface per material.
## Used for small props such as crowd body parts.
func to_mesh() -> ArrayMesh:
	var merged := {}
	for key: String in _surfaces:
		var s: Surface = _surfaces[key]
		if not merged.has(s.mat):
			var copy := Surface.new()
			copy.mat = s.mat
			merged[s.mat] = copy
		var target: Surface = merged[s.mat]
		target.v.append_array(s.v)
		target.n.append_array(s.n)
		target.c.append_array(s.c)
	_surfaces.clear()
	return _to_mesh(merged.values())


func _to_mesh(surfaces: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s: Surface in surfaces:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.v
		arrays[Mesh.ARRAY_NORMAL] = s.n
		arrays[Mesh.ARRAY_COLOR] = s.c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, s.mat)
	return mesh


func is_blocked(point: Vector2, margin := 0.6) -> bool:
	for rect in solids:
		if rect.grow(margin).has_point(point):
			return true
	return false
