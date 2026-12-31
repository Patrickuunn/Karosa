class_name Celebration
extends Node3D
## The winner's moment, for the Soapbox Derby and the Karosa Grand Prix:
## confetti, fireworks, a gold trophy rising over the karosa, the crew
## jumping around it, and a camera that circles slowly. `won` false gives
## a smaller finish (confetti and the crew cheering).

var camera: Camera3D
var won := true
var _clock := 0.0
var _trophy: Node3D
var _fireworks_in := 0.3
var _rng := RandomNumberGenerator.new()
var _yaw := 0.0


## Starts a celebration at `at` (the karosa's position) facing `yaw`.
static func start(parent: Node3D, at: Vector3, yaw: float, cam: Camera3D, did_win: bool, crew: Array = []) -> Celebration:
	var c := Celebration.new()
	c.camera = cam
	c.won = did_win
	c._yaw = yaw
	parent.add_child(c)
	c.global_position = at
	c._build(crew)
	return c


func _build(crew: Array) -> void:
	_rng.seed = 7
	var confetti := CPUParticles3D.new()
	confetti.amount = 260 if won else 120
	confetti.lifetime = 4.0
	confetti.position = Vector3(0, 6.0, 0)
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = Vector3(5, 0.5, 5)
	confetti.gravity = Vector3(0, -1.6, 0)
	confetti.initial_velocity_min = 0.5
	confetti.initial_velocity_max = 2.0
	confetti.angular_velocity_min = -360.0
	confetti.angular_velocity_max = 360.0
	var flake := QuadMesh.new()
	flake.size = Vector2(0.12, 0.08)
	confetti.mesh = flake
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = mat
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	colors.colors = PackedColorArray([Color(1, 0.2, 0.3), Color(1, 0.85, 0.1), Color(0.2, 0.5, 1), Color(0.3, 0.9, 0.4), Color(1, 0.5, 0.9)])
	confetti.color_initial_ramp = colors
	add_child(confetti)
	for person in crew:
		if is_instance_valid(person):
			person.mood = Person.Mood.JUMP if won else Person.Mood.CHEER
			person.excitement = 1.0
	if not won:
		return
	# The trophy: a gold cup on a base with two handles.
	_trophy = Node3D.new()
	_trophy.position = Vector3(0, 1.5, 0)
	add_child(_trophy)
	var gold := Mats.obj("metal", Color(1.0, 0.8, 0.2), 0.4)
	MeshKit.box(_trophy, Vector3(0.5, 0.2, 0.5), Mats.obj("wood", Color(0.3, 0.18, 0.1)), Vector3(0, 0.1, 0))
	MeshKit.tube(_trophy, 0.08, 0.08, 0.35, gold, Vector3(0, 0.37, 0))
	MeshKit.tube(_trophy, 0.15, 0.32, 0.5, gold, Vector3(0, 0.8, 0), Vector3.ZERO, 14)
	for side: float in [-1.0, 1.0]:
		MeshKit.ring(_trophy, 0.13, 0.03, gold, Vector3(side * 0.34, 0.85, 0), Vector3(0, 0, PI / 2.0))
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.85, 0.4)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position = Vector3(0, 1.0, 0)
	_trophy.add_child(light)
	Sfx.play("fanfare", 2.0)


func _process(delta: float) -> void:
	_clock += delta
	if _trophy:
		_trophy.position.y = lerpf(1.5, 3.6, clampf(_clock / 2.0, 0.0, 1.0)) + sin(_clock * 2.0) * 0.08
		_trophy.rotation.y += delta * 1.5
	if won:
		_fireworks_in -= delta
		if _fireworks_in <= 0.0 and _clock < 14.0:
			_fireworks_in = _rng.randf_range(0.4, 0.9)
			_firework()
	if camera and is_instance_valid(camera):
		var angle := _yaw + _clock * 0.35
		var dist := 9.0 - minf(_clock, 3.0) * 0.6
		camera.global_position = global_position + Vector3(sin(angle) * dist, 3.2 + sin(_clock * 0.5) * 0.5, cos(angle) * dist)
		camera.look_at(global_position + Vector3(0, 1.6, 0))


func _firework() -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.amount = 90
	burst.lifetime = 1.6
	burst.explosiveness = 1.0
	burst.spread = 180.0
	burst.initial_velocity_min = 5.0
	burst.initial_velocity_max = 8.0
	burst.gravity = Vector3(0, -3.0, 0)
	burst.position = Vector3(_rng.randf_range(-14, 14), _rng.randf_range(14, 22), _rng.randf_range(-14, 14))
	var spark := SphereMesh.new()
	spark.radius = 0.08
	spark.height = 0.16
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.from_hsv(_rng.randf(), 0.8, 1.0)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 3.0
	spark.material = mat
	burst.mesh = spark
	add_child(burst)
	burst.emitting = true
	get_tree().create_timer(2.0).timeout.connect(burst.queue_free)
	Sfx.play("pop", -6.0, _rng.randf_range(0.5, 0.8))
