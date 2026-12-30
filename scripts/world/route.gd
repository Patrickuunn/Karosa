class_name Route
extends RefCounted
## A street path made of straight lines joined by circular arcs.
## Distance s runs along the path. Offset x is metres to the right of travel.

var length := 0.0
var _segments: Array[Dictionary] = []


## points are (x, z) street corners. radius rounds every corner.
func _init(points: PackedVector2Array, radius: float) -> void:
	var cursor := points[0]
	for i in range(1, points.size() - 1):
		var d0 := (points[i] - points[i - 1]).normalized()
		var d1 := (points[i + 1] - points[i]).normalized()
		var turn := d0.angle_to(d1)
		var cut := radius * tan(absf(turn) / 2.0)
		var arc_start := points[i] - d0 * cut
		_add_line(cursor, arc_start)
		var right := Vector2(-d0.y, d0.x)
		var right_turn := d0.cross(d1) > 0.0
		var centre := arc_start + (right if right_turn else -right) * radius
		var start_angle := (arc_start - centre).angle()
		var tangent := Vector2(-sin(start_angle), cos(start_angle))
		_segments.append({
			"arc": true, "s": length, "len": radius * absf(turn), "centre": centre, "radius": radius,
			"angle": start_angle, "dir": signf(tangent.dot(d0)), "curv": (1.0 if right_turn else -1.0) / radius,
		})
		length += radius * absf(turn)
		cursor = points[i] + d1 * cut
	_add_line(cursor, points[points.size() - 1])


func _add_line(a: Vector2, b: Vector2) -> void:
	var span := a.distance_to(b)
	if span < 0.001:
		return
	_segments.append({"arc": false, "s": length, "len": span, "from": a, "dir2": (b - a) / span, "curv": 0.0})
	length += span


func _segment_at(s: float) -> Dictionary:
	for segment in _segments:
		if s < segment.s + segment.len:
			return segment
	return _segments[_segments.size() - 1]


## Returns position, forward, right (all Vector3 on the ground) and curvature.
## Positive curvature bends right. Beyond either end the path runs straight.
func sample(s: float) -> Dictionary:
	var segment := _segments[0] if s < 0.0 else _segment_at(s)
	var u := s - float(segment.s)
	var pos: Vector2
	var dir: Vector2
	if segment.arc:
		u = clampf(u, 0.0, segment.len)
		var angle: float = segment.angle + segment.dir * u / segment.radius
		pos = segment.centre + Vector2(cos(angle), sin(angle)) * segment.radius
		dir = Vector2(-sin(angle), cos(angle)) * segment.dir
	else:
		pos = segment.from + segment.dir2 * u
		dir = segment.dir2
	var forward := Vector3(dir.x, 0, dir.y)
	return {
		"pos": Vector3(pos.x, 0, pos.y), "forward": forward, "right": Vector3(-dir.y, 0, dir.x),
		"curv": segment.curv if u >= 0.0 and u <= segment.len else 0.0, "yaw": atan2(-forward.x, -forward.z),
	}


func point(s: float, x := 0.0) -> Vector3:
	var at := sample(s)
	return at.pos + at.right * x


## Sharpest bend (absolute curvature) within the next `ahead` metres.
func max_curvature(s: float, ahead: float) -> float:
	var sharpest := 0.0
	var step := 0.0
	while step <= ahead:
		sharpest = maxf(sharpest, absf(sample(s + step).curv))
		step += 2.0
	return sharpest


## Distance along the route closest to a world point (coarse, for checks).
func nearest_s(world: Vector3) -> float:
	var best := 0.0
	var best_d := INF
	var s := 0.0
	while s <= length:
		var d := point(s).distance_squared_to(Vector3(world.x, 0, world.z))
		if d < best_d:
			best_d = d
			best = s
		s += 0.5
	return best
