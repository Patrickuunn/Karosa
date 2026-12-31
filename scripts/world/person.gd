class_name Person
extends Node3D
## A barangay resident made of simple shapes, with a few looping animations.

enum Mood { IDLE, WALK, WAVE, CHEER, SIT, JUMP, SWEEP, TALK }

## A walker just got stuck behind someone (the player) on the sidewalk.
signal blocked(person: Person)

## Physics layer for people: the player bumps into them, the cart doesn't
## (the cart knocks them over instead).
const LAYER_PEOPLE := 4

## Walkers stop when one of these is right in front of them.
static var blockers: Array[Node3D] = []

const SKIN := [Color(0.55, 0.38, 0.26), Color(0.66, 0.47, 0.33), Color(0.76, 0.56, 0.4), Color(0.47, 0.32, 0.22)]
const SHIRTS := [Color(0.95, 0.95, 0.95), Color(0.9, 0.2, 0.25), Color(0.15, 0.35, 0.8), Color(1.0, 0.8, 0.15),
	Color(0.25, 0.65, 0.35), Color(0.95, 0.5, 0.7), Color(0.98, 0.55, 0.15), Color(0.3, 0.3, 0.35)]
const BOTTOMS := [Color(0.2, 0.22, 0.35), Color(0.12, 0.12, 0.14), Color(0.45, 0.35, 0.25), Color(0.35, 0.45, 0.65)]

var mood := Mood.IDLE
## Walkers loop through these points.
var path: PackedVector3Array = []
var speed := 1.3
## Walk on the spot (for crew moving with a float).
var marching := false
var excitement := 0.5
var _phase := 0.0
var _target := 0
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _torso: Node3D
var _base_y := 0.0
## Seconds left lying on the ground after being knocked over.
var down := 0.0
var _fall_dir := Vector3.FORWARD
var _resume_mood := Mood.IDLE
var _blocked := false
var _body: AnimatableBody3D
var _shape: CollisionShape3D
## The clothes this person wears (see Wardrobe).
var outfit_worn := {}


static func create(rng: RandomNumberGenerator, mood_value: Mood, child := false, outfit := {}) -> Person:
	var p := Person.new()
	p.mood = mood_value
	p._phase = rng.randf() * TAU
	p.speed = rng.randf_range(1.0, 1.6)
	p._build(rng, child, outfit)
	return p


func _limb(parent: Node3D, size: Vector3, color: Color, pivot: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = pivot
	parent.add_child(joint)
	MeshKit.box(joint, size, Mats.obj("fabric", color), Vector3(0, -size.y / 2.0, 0))
	return joint


## Rounded head with eyes and hair, a shirt with details, hands, shorts or
## long pants and footwear, from an outfit (random if empty).
func _build(rng: RandomNumberGenerator, child: bool, outfit := {}) -> void:
	var look: Dictionary = outfit if not outfit.is_empty() else Wardrobe.random_outfit(rng)
	outfit_worn = look
	var skin: Color = SKIN[int(look.get("skin", rng.randi() % SKIN.size())) % SKIN.size()]
	_torso = Node3D.new()
	_torso.position.y = 0.85
	add_child(_torso)
	Wardrobe.shirt(_torso, Vector3(0.42, 0.55, 0.24), Vector3(0, 0.27, 0), look)
	MeshKit.box(_torso, Vector3(0.43, 0.06, 0.25), Wardrobe.bottom_mat(look), Vector3(0, 0.02, 0))
	Wardrobe.head(_torso, 0.52, skin, look)
	var sleeve: StandardMaterial3D = Mats.obj("fabric", Wardrobe.piece(look, "shirt").color)
	var long_legs := Wardrobe.long_legs(look)
	for side: float in [-1.0, 1.0]:
		var arm := _limb(_torso, Vector3(0.11, 0.5, 0.11), skin, Vector3(side * 0.28, 0.52, 0))
		if Wardrobe.sleeves(look):
			MeshKit.box(arm, Vector3(0.14, 0.18, 0.14), sleeve, Vector3(0, -0.07, 0))
		MeshKit.ball(arm, 0.07, Mats.obj("plain", skin), Vector3(0, -0.52, 0))
		var leg := _limb(self, Vector3(0.14, 0.85, 0.14), skin, Vector3(side * 0.11, 0.85, 0))
		MeshKit.box(leg, Vector3(0.16, 0.8 if long_legs else 0.4, 0.16), Wardrobe.bottom_mat(look), Vector3(0, -0.4 if long_legs else -0.2, 0))
		MeshKit.box(leg, Vector3(0.16, 0.07, 0.25), Wardrobe.shoe_mat(look), Vector3(0, -0.83, -0.04))
		if side < 0:
			_arm_l = arm
			_leg_l = leg
		else:
			_arm_r = arm
			_leg_r = leg
	if rng.randf() < 0.25 and mood != Mood.WALK:
		# A little paper flag to wave.
		MeshKit.tube(_arm_r, 0.01, 0.01, 0.4, Mats.obj("wood", Color(0.7, 0.5, 0.3)), Vector3(0, -0.55, -0.1), Vector3(PI / 2, 0, 0))
		MeshKit.box(_arm_r, Vector3(0.01, 0.14, 0.2), Mats.obj("fabric", [Color(0.9, 0.15, 0.2), Color(0.15, 0.3, 0.8), Color(1, 0.8, 0.1)][rng.randi() % 3]), Vector3(0, -0.5, -0.36))
	if child:
		scale = Vector3.ONE * 0.62
	_add_body()


func _add_body() -> void:
	_body = AnimatableBody3D.new()
	_body.collision_layer = LAYER_PEOPLE
	_body.collision_mask = 0
	_body.sync_to_physics = false
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	_shape.shape = capsule
	_shape.position.y = 0.85
	_body.add_child(_shape)
	add_child(_body)


## A barangay tanod: navy shirt, yellow vest, cap and a flashlight.
static func create_tanod(rng: RandomNumberGenerator) -> Person:
	var p := create(rng, Mood.IDLE)
	for child in p._torso.get_children():
		if child is MeshInstance3D and child.position.y > 0.85:
			child.queue_free()
	MeshKit.box(p._torso, Vector3(0.44, 0.4, 0.26), Mats.obj("fabric", Color(1.0, 0.82, 0.1)), Vector3(0, 0.33, 0))
	MeshKit.box(p._torso, Vector3(0.43, 0.12, 0.27), Mats.obj("fabric", Color(0.1, 0.15, 0.35)), Vector3(0, 0.1, 0))
	MeshKit.box(p._torso, Vector3(0.33, 0.1, 0.33), Mats.obj("fabric", Color(0.1, 0.15, 0.35)), Vector3(0, 0.9, 0))
	MeshKit.box(p._torso, Vector3(0.3, 0.03, 0.18), Mats.obj("fabric", Color(0.1, 0.15, 0.35)), Vector3(0, 0.86, -0.22))
	var label := MeshKit.text(p._torso, "TANOD", Vector3(0, 0.33, 0.14), 0.0022, Color(0.1, 0.15, 0.35))
	label.outline_size = 0
	var torch := MeshKit.tube(p._arm_r, 0.035, 0.045, 0.2, Mats.obj("metal", Color(0.2, 0.2, 0.2)), Vector3(0, -0.5, -0.1), Vector3(PI / 2.0, 0, 0))
	torch.name = "Torch"
	return p


## Knocks the person over, away from `from`. They get up after a few seconds.
func knock_down(from: Vector3, force := 1.0) -> bool:
	if down > 0.0:
		return false
	if _shape:
		_shape.set_deferred("disabled", true)
	_resume_mood = mood if mood != Mood.WALK else Mood.WALK
	down = 3.5
	var away := global_position - from
	away.y = 0.0
	_fall_dir = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var tween := create_tween().set_parallel(true)
	var face := atan2(_fall_dir.x, _fall_dir.z)
	tween.tween_property(self, "rotation", Vector3(-PI / 2.0 + 0.1, face, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "global_position", global_position + _fall_dir * (0.8 + force) + Vector3(0, 0.2, 0), 0.35)
	for limb: Node3D in [_arm_l, _arm_r]:
		tween.tween_property(limb, "rotation", Vector3(0, 0, randf_range(-2.5, 2.5)), 0.3)
	return true


func _get_up() -> void:
	if _shape:
		_shape.set_deferred("disabled", false)
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "position:y", _base_y, 0.6)
	for limb: Node3D in [_arm_l, _arm_r, _leg_l, _leg_r]:
		tween.parallel().tween_property(limb, "rotation", Vector3.ZERO, 0.4)


func _process(delta: float) -> void:
	_phase += delta
	if down > 0.0:
		down -= delta
		if down <= 0.0:
			_get_up()
		return
	if mood == Mood.WALK:
		_walk(delta)
		return
	var t := _phase
	var e := excitement
	match mood:
		Mood.IDLE, Mood.TALK:
			_arm_l.rotation.x = sin(t * 0.8) * 0.05
			_arm_r.rotation.x = sin(t * 3.0) * 0.4 if mood == Mood.TALK else -sin(t * 0.8) * 0.05
			_torso.rotation.y = sin(t * 0.4) * 0.15
		Mood.WAVE:
			_arm_r.rotation = Vector3(0, 0, 2.6 + sin(t * 6.0) * 0.4)
			_arm_l.rotation.x = 0.1
		Mood.CHEER:
			var bounce := absf(sin(t * (4.0 + e * 4.0))) * 0.08 * (0.3 + e)
			position.y = _base_y + bounce
			_arm_l.rotation.z = -2.2 - sin(t * 7.0) * 0.4 * e
			_arm_r.rotation.z = 2.2 + sin(t * 7.0 + 1.0) * 0.4 * e
		Mood.SIT:
			# Thighs forward from a lowered hip, as if on a bench.
			_leg_l.position.y = 0.45
			_leg_r.position.y = 0.45
			_leg_l.rotation.x = PI / 2.0
			_leg_r.rotation.x = PI / 2.0
			_torso.position.y = 0.45
			position.y = _base_y
			_arm_r.rotation.x = -0.8 + sin(t * 1.5) * 0.3
		Mood.JUMP:
			position.y = _base_y + absf(sin(t * 3.0)) * 0.5
			_arm_r.rotation.z = 2.8
		Mood.SWEEP:
			_torso.rotation.x = -0.35
			_arm_l.rotation.x = -0.8 + sin(t * 3.0) * 0.5
			_arm_r.rotation.x = -0.8 + sin(t * 3.0) * 0.5


func _walk(delta: float) -> void:
	if path.size() < 2:
		var swing_in_place := sin(_phase * 6.0) * 0.5 if marching else 0.0
		_leg_l.rotation.x = swing_in_place
		_leg_r.rotation.x = -swing_in_place
		_arm_l.rotation.x = -swing_in_place * 0.6
		_arm_r.rotation.x = swing_in_place * 0.6
		return
	var goal := path[_target]
	var to_goal := Vector3(goal.x - position.x, 0, goal.z - position.z)
	if to_goal.length() < 0.4:
		_target = (_target + 1) % path.size()
		return
	var step := to_goal.normalized() * speed * delta
	# Stop and wait if someone is standing right in the way.
	for other in blockers:
		if is_instance_valid(other) and other.is_inside_tree():
			var gap := other.global_position - global_position
			gap.y = 0.0
			if gap.length() < 1.1 and gap.dot(step) > 0.0:
				if not _blocked:
					_blocked = true
					blocked.emit(self)
				_leg_l.rotation.x = 0.0
				_leg_r.rotation.x = 0.0
				rotation.y = lerp_angle(rotation.y, atan2(-gap.x, -gap.z), 4.0 * delta)
				return
	_blocked = false
	position += step
	rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 6.0 * delta)
	var swing := sin(_phase * speed * 5.0) * 0.6
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.7
	_arm_r.rotation.x = swing * 0.7
	position.y = _base_y + absf(cos(_phase * speed * 5.0)) * 0.04


func place(at: Vector3, facing: float) -> void:
	position = at
	_base_y = at.y
	rotation.y = facing
