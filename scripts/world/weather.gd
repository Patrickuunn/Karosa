class_name Weather
extends Node3D
## Rain, storms and street flooding in free roam.
## Each day gets a plan (clear, rain or storm, and when). Rain falls around
## the player; a storm adds wind, lightning and a flood that rises to knee
## depth (half a cart wheel) across the barangay, then drains away.

enum Kind { CLEAR, RAIN, STORM }

const NAMES := ["Clear", "Rain", "Storm"]
## Knee-deep: about half the height of a cart wheel.
const FLOOD_DEPTH := 0.45
## Some storms are severe: the water climbs toward neck level, never higher.
const DANGER_DEPTH := 0.8
const MAX_DEPTH := 1.4
const SEVERE_CHANCE := 0.3
## In-game hours for a storm flood to reach full depth.
const FLOOD_RISE_HOURS := 1.2
## The water stays long after the rain: metres drained per in-game hour.
const FLOOD_DRAIN_PER_HOUR := 0.07
## In-game hours for the mud on the roads to wash away once the water is gone.
const MUD_HOURS := 20.0
const MUD_PATCHES := 650
const RAIN_CHANCE := 0.30
const STORM_CHANCE := 0.15

## Today's plan.
var kind := Kind.CLEAR
var start_hour := 0.0
var end_hour := 0.0
## How hard it is raining now, 0 to 1.
var rain := 0.0
## Height of the flood water above the road, in metres.
var flood := 0.0
## How high today's storm will push the water.
var depth_goal := FLOOD_DEPTH
## Mud left on the roads, 0 to 1.
var mud := 0.0
var wind := Vector3.ZERO
var sky: DayNight
var focus: Node3D
var _light_drops := CPUParticles3D.new()
var _heavy_drops := CPUParticles3D.new()
var _splashes := CPUParticles3D.new()
var _water := MeshInstance3D.new()
var _water_mat := StandardMaterial3D.new()
var _thunder_in := 6.0
var _time := 0.0
var _mud := MultiMeshInstance3D.new()
var _mud_mat := StandardMaterial3D.new()


## The weather for a day. The same day always gets the same weather.
static func plan(day: int, seasons: int, parade_day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, seasons, parade_day, 1717])
	var roll := rng.randf()
	var what := Kind.STORM if roll < STORM_CHANCE else Kind.RAIN if roll < STORM_CHANCE + RAIN_CHANCE else Kind.CLEAR
	var start := rng.randf_range(9.0, 16.5)
	var hours := rng.randf_range(3.0, 5.5) if what == Kind.STORM else rng.randf_range(1.5, 4.0)
	var deep := FLOOD_DEPTH
	if what == Kind.STORM and rng.randf() < SEVERE_CHANCE:
		deep = rng.randf_range(0.95, MAX_DEPTH)
	return {"kind": what, "start": start, "end": minf(start + hours, 21.5), "depth": deep}


func _ready() -> void:
	for drops: CPUParticles3D in [_light_drops, _heavy_drops]:
		var streak := BoxMesh.new()
		streak.size = Vector3(0.012, 0.5, 0.012)
		drops.mesh = streak
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.78, 0.84, 0.95, 0.45)
		drops.material_override = mat
		drops.local_coords = false
		drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		drops.emission_box_extents = Vector3(16, 0.5, 16)
		drops.direction = Vector3.DOWN
		drops.spread = 3.0
		drops.gravity = Vector3.ZERO
		drops.initial_velocity_min = 20.0
		drops.initial_velocity_max = 26.0
		drops.lifetime = 0.75
		drops.particle_flag_align_y = true
		drops.emitting = false
		add_child(drops)
	_light_drops.amount = roundi(700 * Graphics.rain_scale())
	_heavy_drops.amount = roundi(1100 * Graphics.rain_scale())
	var dot := BoxMesh.new()
	dot.size = Vector3(0.08, 0.01, 0.08)
	_splashes.mesh = dot
	var splash_mat := StandardMaterial3D.new()
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.albedo_color = Color(0.85, 0.9, 1.0, 0.55)
	_splashes.material_override = splash_mat
	_splashes.local_coords = false
	_splashes.amount = 160
	_splashes.lifetime = 0.25
	_splashes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_splashes.emission_box_extents = Vector3(9, 0.02, 9)
	_splashes.direction = Vector3.UP
	_splashes.spread = 40.0
	_splashes.initial_velocity_min = 0.4
	_splashes.initial_velocity_max = 1.0
	_splashes.gravity = Vector3(0, -6, 0)
	_splashes.scale_amount_min = 0.6
	_splashes.scale_amount_max = 1.4
	_splashes.emitting = false
	add_child(_splashes)
	# Murky brown flood water over the whole map.
	var plane := PlaneMesh.new()
	plane.size = Vector2(Town.OUTER * 2.0 + 30.0, Town.OUTER * 2.0 + 30.0)
	_water.mesh = plane
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.albedo_color = Color(0.36, 0.33, 0.24, 0.78)
	_water_mat.roughness = 0.12
	_water_mat.metallic_specular = 0.7
	var ripples := NoiseTexture2D.new()
	ripples.seamless = true
	ripples.width = 128
	ripples.height = 128
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	ripples.noise = noise
	_water_mat.albedo_texture = ripples
	_water_mat.uv1_scale = Vector3(60, 60, 1)
	_water.material_override = _water_mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.name = "FloodWater"
	_water.visible = false
	add_child(_water)
	_build_mud()


func _build_mud() -> void:
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	_mud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mud_mat.albedo_color = Color(0.3, 0.22, 0.13, 0.0)
	_mud_mat.roughness = 0.6
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = patch
	many.instance_count = MUD_PATCHES
	var dice := RandomNumberGenerator.new()
	dice.seed = 555
	for i in MUD_PATCHES:
		var road: float = Town.STREETS[dice.randi() % Town.STREETS.size()]
		var across := road + dice.randf_range(-Town.ROAD_HALF, Town.ROAD_HALF)
		var along := dice.randf_range(-Town.EXTENT, Town.EXTENT)
		var at := Vector3(across, 0.045 + i * 0.000005, along) if i % 2 else Vector3(along, 0.045 + i * 0.000005, across)
		var size := Vector3(dice.randf_range(0.5, 2.6), 1.0, dice.randf_range(0.4, 1.6))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled_local(size), at))
	_mud.multimesh = many
	_mud.material_override = _mud_mat
	_mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mud.visible = false
	add_child(_mud)


## The water and mud that are left after a night's sleep.
func overnight() -> void:
	flood *= 0.5
	if flood < 0.06:
		flood = 0.0
	mud = maxf(mud - 0.35, 0.0) if flood == 0.0 else 1.0
	rain = 0.0


## Sets today's plan and clears yesterday's water.
func set_plan(today: Dictionary, keep_flood := false) -> void:
	kind = int(today.get("kind", Kind.CLEAR)) as Kind
	start_hour = float(today.get("start", 0.0))
	end_hour = float(today.get("end", 0.0))
	depth_goal = clampf(float(today.get("depth", FLOOD_DEPTH)), 0.0, MAX_DEPTH)
	if not keep_flood:
		flood = 0.0
		rain = 0.0


func to_dict() -> Dictionary:
	return {"kind": kind, "start": start_hour, "end": end_hour, "depth": depth_goal, "rain": rain, "flood": flood, "mud": mud}


## A line for the morning news, or "" on a clear day.
func forecast() -> String:
	match kind:
		Kind.RAIN:
			return "PAGASA: Rain expected around %d:00 today. Wet karton sells for less!" % int(start_hour)
		Kind.STORM:
			if depth_goal > DANGER_DEPTH:
				return "PAGASA RED WARNING: A severe storm around %d:00. Floods may reach neck-deep. Stay near high ground!" % int(start_hour)
			return "PAGASA STORM WARNING: Heavy rain and wind around %d:00. Streets may flood knee-deep!" % int(start_hour)
	return ""


## Rain strength the plan calls for at this hour.
func target_rain(hour: float) -> float:
	if kind == Kind.CLEAR or hour < start_hour or hour > end_hour:
		return 0.0
	var ramp := clampf((hour - start_hour) / 0.4, 0.0, 1.0) * clampf((end_hour - hour) / 0.4, 0.0, 1.0)
	return ramp * (1.0 if kind == Kind.STORM else 0.55)


func is_storm() -> bool:
	return kind == Kind.STORM and rain > 0.5


## Water depth over the ground at a point.
func depth_at(p: Vector3) -> float:
	return maxf(flood - Town.surface_height(Vector2(p.x, p.z)), 0.0)


## Called every physics frame. `hours` is in-game time that passed.
func step(delta: float, hour: float, hours: float) -> void:
	_time += delta
	rain = move_toward(rain, target_rain(hour), delta * 0.12)
	var storm := kind == Kind.STORM
	if storm and rain > 0.7 and flood <= depth_goal:
		flood = minf(flood + depth_goal * hours / FLOOD_RISE_HOURS, depth_goal)
	elif rain < 0.5:
		flood = maxf(flood - FLOOD_DRAIN_PER_HOUR * hours, 0.0)
	flood = minf(flood, MAX_DEPTH)
	if flood > 0.08:
		mud = 1.0
	else:
		mud = maxf(mud - hours / MUD_HOURS, 0.0)
	_mud.visible = mud > 0.01
	_mud_mat.albedo_color.a = 0.8 * mud
	var gust := 0.7 + 0.3 * sin(_time * 0.9) * sin(_time * 0.37)
	wind = Vector3(7.0, 0, 3.0) * rain * gust if storm else Vector3(1.0, 0, 0.5) * rain
	if sky:
		sky.overcast = clampf(rain * 1.3, 0.0, 1.0)
		Graphics.set_wet(maxf(rain, mud * 0.4), 1.0 - DayNight.daylight(hour))
	var centre := focus.global_position if focus and focus.is_inside_tree() else Vector3.ZERO
	var down := (Vector3.DOWN * 22.0 + wind * 1.4).normalized()
	for drops: CPUParticles3D in [_light_drops, _heavy_drops]:
		drops.global_position = centre + Vector3(0, 13.0, 0) - down * 2.0 + wind * 0.4
		drops.direction = down
	_light_drops.emitting = rain > 0.04
	_heavy_drops.emitting = rain > 0.6
	_splashes.emitting = rain > 0.15
	_splashes.global_position = Vector3(centre.x, maxf(flood, Town.surface_height(Vector2(centre.x, centre.z))) + 0.02, centre.z)
	_water.visible = flood > 0.01
	_water.position.y = flood
	_water_mat.uv1_offset += Vector3(wind.x + 0.3, wind.z + 0.2, 0) * delta * 0.0015
	# Sound: rain hiss, storm wind, and thunder a moment after each flash.
	Sfx.loop("rain", rain > 0.02, -30.0)
	Sfx.set_loop_volume("rain", lerpf(-28.0, -6.0, rain))
	Sfx.loop("wind", storm and rain > 0.3, -30.0)
	Sfx.set_loop_volume("wind", lerpf(-26.0, -10.0, rain * gust))
	if storm and rain > 0.6:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			_thunder_in = randf_range(7.0, 18.0)
			if sky:
				sky.flash = 1.0
			get_tree().create_timer(randf_range(0.3, 1.8)).timeout.connect(Sfx.play.bind("thunder", -2.0, randf_range(0.8, 1.1)))


func stop_sounds() -> void:
	Sfx.loop("rain", false)
	Sfx.loop("wind", false)
