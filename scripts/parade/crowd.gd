class_name Crowd
extends Node3D
## Hundreds of spectators drawn with one MultiMesh per body part, so the
## parade crowd costs a handful of draw calls. Excitement follows your float.

const PARTS := {
	"legs": [Vector3(0.34, 0.85, 0.2), Vector3(0, 0.425, 0)],
	"torso": [Vector3(0.44, 0.58, 0.26), Vector3(0, 1.14, 0)],
	"head": [Vector3(0.3, 0.3, 0.3), Vector3(0, 1.6, 0)],
	"hair": [Vector3(0.32, 0.1, 0.32), Vector3(0, 1.77, 0)],
	"arm_l": [Vector3(0.12, 0.52, 0.12), Vector3(-0.29, 1.4, 0)],
	"arm_r": [Vector3(0.12, 0.52, 0.12), Vector3(0.29, 1.4, 0)],
	"flag": [Vector3(0.02, 0.22, 0.3), Vector3(0.29, 1.4, 0)],
}

## Each member: { pos, yaw, phase, scale, flag }.
var members: Array[Dictionary] = []
var hype_level := 0.3
var focus := Vector3.ZERO
var shock := 0.0
## Members further than this from the camera keep their last pose.
var camera_pos := Vector3.ZERO
var _first := true
var _meshes := {}
var _t := 0.0


func add_member(pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	members.append({"pos": pos, "yaw": yaw, "phase": rng.randf() * TAU, "scale": rng.randf_range(0.62, 1.05) if rng.randf() < 0.25 else rng.randf_range(0.92, 1.08),
		"flag": rng.randf() < 0.3, "skin": Person.SKIN[rng.randi() % Person.SKIN.size()], "shirt": Person.SHIRTS[rng.randi() % Person.SHIRTS.size()],
		"bottom": Person.BOTTOMS[rng.randi() % Person.BOTTOMS.size()], "flag_color": [Color(0.9, 0.15, 0.2), Color(0.15, 0.3, 0.85), Color(1, 0.82, 0.1)][rng.randi() % 3]})


func finalize() -> void:
	for part: String in PARTS:
		var mesh := BoxMesh.new()
		mesh.size = PARTS[part][0]
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = Mats.texture("fabric")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 0.95
		mesh.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = members.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)
		_meshes[part] = mm
		for i in members.size():
			var m := members[i]
			var c: Color = m.skin
			match part:
				"legs": c = m.bottom
				"torso": c = m.shirt
				"hair": c = Color(0.06, 0.05, 0.05)
				"flag": c = m.flag_color
			mm.set_instance_color(i, c)
	_update(0.0)


func _process(delta: float) -> void:
	_t += delta
	shock = maxf(shock - delta * 0.5, 0.0)
	_update(delta)


func _update(_delta: float) -> void:
	if _meshes.is_empty():
		return
	for i in members.size():
		var m := members[i]
		if not _first and m.pos.distance_squared_to(camera_pos) > 2500.0:
			continue
		var base := Transform3D(Basis(Vector3.UP, m.yaw).scaled(Vector3.ONE * m.scale), m.pos)
		var near := clampf(1.0 - m.pos.distance_to(focus) / 30.0, 0.0, 1.0)
		var e := clampf(hype_level * 0.6 + near * 0.8, 0.05, 1.0)
		var phase: float = m.phase
		var jump := absf(sin(_t * (4.0 + e * 5.0) + phase)) * 0.18 * e * near
		var lift := Vector3(0, jump, 0)
		var arm := 0.25 + e * 2.6 + sin(_t * 7.0 + phase) * 0.4 * e
		if shock > 0.0:
			arm = 2.9
			lift = Vector3.ZERO
		for part: String in PARTS:
			var offset: Vector3 = PARTS[part][1]
			var local := Transform3D(Basis(), offset + lift)
			if part == "arm_l" or part == "arm_r" or part == "flag":
				var side := -1.0 if part == "arm_l" else 1.0
				var swing := arm if part != "arm_l" else arm * (0.8 + 0.2 * sin(_t * 5.0 + phase))
				var shoulder := Vector3(offset.x, 1.66, 0) + lift
				var rot := Basis(Vector3.FORWARD, side * -swing)
				var length := 0.26
				local = Transform3D(rot, shoulder + rot * Vector3(0, -length, 0))
				if part == "flag":
					if not m.flag:
						local = Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
					else:
						local = Transform3D(rot, shoulder + rot * Vector3(0, -0.62, -0.1))
			_meshes[part].set_instance_transform(i, base * local)
	_first = false
