class_name Critter
extends Node3D
## Chickens that peck and wander, and the odd sleeping aso (dog).

var home := Vector3.ZERO
var is_dog := false
var _goal := Vector3.ZERO
var _wait := 0.0
var _t := 0.0
var _head: Node3D
var _rng := RandomNumberGenerator.new()
var _flee := 0.0


## Chickens run off flapping; dogs jump up and trot away.
func scare(from: Vector3) -> void:
	if _flee > 0.0:
		return
	_flee = 1.6
	var away := global_position - from
	away.y = 0.0
	_goal = global_position + away.normalized() * 3.5
	_wait = 0.0


static func create(rng: RandomNumberGenerator, dog: bool) -> Critter:
	var c := Critter.new()
	c.is_dog = dog
	c._rng.seed = rng.randi()
	c._build()
	return c


func _build() -> void:
	_head = Node3D.new()
	add_child(_head)
	if is_dog:
		var fur := Mats.obj("fabric", Color(0.75, 0.6, 0.4))
		MeshKit.box(self, Vector3(0.35, 0.3, 0.8), fur, Vector3(0, 0.15, 0))
		_head.position = Vector3(0, 0.3, -0.45)
		MeshKit.box(_head, Vector3(0.3, 0.25, 0.3), fur, Vector3.ZERO)
		MeshKit.box(_head, Vector3(0.12, 0.12, 0.05), Mats.obj("plain", Color(0.1, 0.1, 0.1)), Vector3(0, -0.03, -0.17))
		return
	var feathers := Mats.obj("fabric", [Color(0.85, 0.45, 0.2), Color(0.95, 0.92, 0.85), Color(0.3, 0.25, 0.2)][_rng.randi() % 3])
	MeshKit.ball(self, 0.18, feathers, Vector3(0, 0.3, 0), 1.0)
	MeshKit.box(self, Vector3(0.05, 0.2, 0.2), feathers, Vector3(0, 0.42, 0.18), Vector3(-0.5, 0, 0))
	for x: float in [-0.06, 0.06]:
		MeshKit.box(self, Vector3(0.03, 0.15, 0.03), Mats.obj("plain", Color(0.9, 0.7, 0.2)), Vector3(x, 0.08, 0))
	_head.position = Vector3(0, 0.45, -0.15)
	MeshKit.ball(_head, 0.09, feathers, Vector3.ZERO)
	MeshKit.box(_head, Vector3(0.04, 0.08, 0.06), Mats.obj("plain", Color(0.9, 0.1, 0.1)), Vector3(0, 0.08, 0))
	MeshKit.box(_head, Vector3(0.04, 0.04, 0.08), Mats.obj("plain", Color(0.95, 0.75, 0.2)), Vector3(0, 0, -0.1))


func _process(delta: float) -> void:
	_t += delta
	if _flee > 0.0:
		_flee -= delta
		var run := _goal - position
		run.y = 0.0
		if run.length() > 0.2:
			position += run.normalized() * 5.0 * delta
			rotation.y = atan2(-run.x, -run.z)
		position.y = absf(sin(_t * 20.0)) * 0.35
		if _flee <= 0.0:
			position.y = 0.0
			_goal = home
		return
	if is_dog:
		_head.rotation.x = sin(_t * 0.7) * 0.1
		scale.y = 1.0 + sin(_t * 1.4) * 0.03
		return
	if _wait > 0.0:
		_wait -= delta
		_head.rotation.x = 0.9 if fmod(_t, 0.6) < 0.25 else 0.0
		return
	var to_goal := _goal - position
	to_goal.y = 0.0
	if to_goal.length() < 0.2:
		_goal = home + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
		_wait = _rng.randf_range(1.0, 4.0)
		return
	var step := to_goal.normalized() * 0.9 * delta
	position += step
	rotation.y = atan2(-step.x, -step.z)
	position.y = absf(sin(_t * 12.0)) * 0.03
