class_name Scares
extends Node3D
## Night-time jumpscares from Philippine folklore. After you've walked a
## random distance at night there's a chance one appears: the White Lady
## lunges at your face, a Kapre laughs from the roadside, or a Manananggal
## swoops over your head. Turn them off in Settings.

const KINDS := ["white_lady", "kapre", "manananggal"]
## Metres of night walking between chances, and the odds each time.
const MIN_WALK := 110.0
const MAX_WALK := 260.0
const CHANCE := 0.55

var world: Node3D
## Tests set this to make the next chance a sure thing.
var force := ""
var walked := 0.0
var next_at := 0.0
var active: Node3D
var _last := Vector3.INF
var _shake := 0.0


func _ready() -> void:
	next_at = randf_range(MIN_WALK, MAX_WALK)


func step(delta: float) -> void:
	var cam: Camera3D = world.camera
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		cam.h_offset = randf_range(-1.0, 1.0) * 0.06 * _shake
		cam.v_offset = randf_range(-1.0, 1.0) * 0.06 * _shake
	elif cam.h_offset != 0.0:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	var ok: bool = (Settings.scares or force != "") and not world.driving and not world._busy and world.sky.is_night() and not world.hud.menu_open()
	var here: Vector3 = world.player.global_position
	if not ok or active != null:
		_last = here
		return
	if _last != Vector3.INF:
		walked += minf(Vector2(here.x - _last.x, here.z - _last.z).length(), 1.0)
	_last = here
	if force != "" or walked >= next_at:
		walked = 0.0
		next_at = randf_range(MIN_WALK, MAX_WALK)
		if force != "" or randf() < CHANCE:
			trigger(force if force != "" else KINDS[randi() % KINDS.size()])
			force = ""


func trigger(kind: String) -> void:
	var cam: Camera3D = world.camera
	var eye := cam.global_position
	var ahead := -cam.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	var ground := Vector3(eye.x, world.player.global_position.y, eye.z)
	match kind:
		"white_lady":
			# Lights flicker, then she's right there.
			active = MeshKit.white_lady()
			add_child(active)
			active.global_position = ground + ahead * 1.6 - Vector3(0, 0.3, 0)
			_face(active, eye)
			Sfx.play("sting", 2.0)
			Sfx.play("scream", 0.0, randf_range(0.9, 1.1))
			world.hud.scare_flash()
			_shake = 0.6
			var lunge := create_tween()
			lunge.tween_property(active, "global_position", ground + ahead * 0.55 - Vector3(0, 0.15, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			lunge.tween_interval(0.5)
			lunge.tween_callback(_vanish)
		"kapre":
			active = MeshKit.kapre()
			add_child(active)
			active.global_position = ground + ahead * 7.5 + ahead.cross(Vector3.UP) * 1.5
			_face(active, eye)
			Sfx.play("sting", -4.0, 0.8)
			Sfx.play("laugh", 0.0, randf_range(0.9, 1.05))
			_shake = 0.25
			var stare := create_tween()
			stare.tween_interval(2.4)
			stare.tween_callback(_vanish)
		_:
			# Swoops down from the dark and right over your head.
			active = MeshKit.manananggal()
			add_child(active)
			var from := ground + ahead * 12.0 + Vector3(0, 6.0, 0)
			var past := ground - ahead * 6.0 + Vector3(0, 2.4, 0)
			active.global_position = from
			_face(active, eye)
			Sfx.play("screech", 0.0)
			Sfx.play("sting", -2.0, 1.1)
			var swoop := create_tween()
			swoop.tween_property(active, "global_position", ground + ahead * 1.0 + Vector3(0, 1.9, 0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			swoop.tween_callback(func() -> void:
				world.hud.scare_flash()
				_shake = 0.5)
			swoop.tween_property(active, "global_position", past, 0.5)
			swoop.tween_callback(_vanish)
			var flap := create_tween().set_loops(8)
			for wing_name: String in ["WingL", "WingR"]:
				var wing: Node3D = active.get_node(wing_name)
				var dir := -1.0 if wing_name == "WingL" else 1.0
				flap.parallel().tween_property(wing, "rotation:z", dir * 0.7, 0.07)
			flap.tween_interval(0.07)
			for wing_name: String in ["WingL", "WingR"]:
				flap.parallel().tween_property(active.get_node(wing_name), "rotation:z", 0.0, 0.07)


func _face(node: Node3D, eye: Vector3) -> void:
	var to := Vector3(eye.x, node.global_position.y, eye.z)
	if node.global_position.distance_to(to) > 0.05:
		node.look_at(to, Vector3.UP)


func _vanish() -> void:
	if active == null:
		return
	var gone := active
	active = null
	var fade := create_tween()
	fade.tween_property(gone, "scale", Vector3(0.05, 1.4, 0.05), 0.25)
	fade.tween_callback(gone.queue_free)
