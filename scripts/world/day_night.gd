class_name DayNight
extends Node3D
## Sun, sky, fog and street lights for any hour of the day.

const LIT_LAMPS := 14

var hour := 9.0
## Street lights near this node are switched on at night.
var focus: Node3D
var lamps: Array[OmniLight3D] = []
var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var env := Environment.new()
var sky_mat := ProceduralSkyMaterial.new()
var _lamp_timer := 0.0
var _night := 0.0
## During a brownout the street lamps and windows go dark.
var brownout := false
## Rain clouds, 0 (clear) to 1 (storm): a grey sky, weaker sun, more fog.
var overcast := 0.0
## Lightning flash, 0 to 1. Fades by itself.
var flash := 0.0


func _ready() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.rotation_degrees = Vector3(-60, -140, 0)
	add_child(moon)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_density = 0.004
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_brightness = Settings.brightness
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	Graphics.apply(self)
	apply(hour)


func _process(delta: float) -> void:
	env.adjustment_brightness = Settings.brightness + flash * 0.9
	if flash > 0.0:
		flash = maxf(flash - delta * 4.0, 0.0)
	_lamp_timer -= delta
	if _lamp_timer <= 0.0:
		_lamp_timer = 0.5
		_update_lamps()


## Daylight from 0 (night) to 1 (full day).
static func daylight(h: float) -> float:
	return clampf(minf(h - 5.0, 19.5 - h) / 2.5, 0.0, 1.0)


func apply(h: float) -> void:
	# Hours past 24 are the small hours of a no-curfew night.
	h = fmod(h, 24.0)
	hour = h
	var day := daylight(h)
	var dusk := clampf(1.0 - absf(h - 18.0) / 2.0, 0.0, 1.0) + clampf(1.0 - absf(h - 6.5) / 1.5, 0.0, 1.0)
	_night = 1.0 - day
	# The sun rises in the east (+x) and sets in the west.
	var arc := clampf((h - 6.0) / 12.5, -0.1, 1.1) * PI
	sun.rotation = Vector3(-sin(arc) * 1.2 - 0.12, PI / 2.0 + 0.35, 0)
	sun.light_energy = 1.25 * day * (1.0 - 0.75 * overcast)
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.6, 0.35), clampf(dusk, 0, 1))
	sun.visible = day > 0.01
	moon.light_energy = (0.03 if brownout else 0.1) * _night
	moon.visible = _night > 0.01
	var top_day := Color(0.28, 0.55, 0.92)
	var top_night := Color(0.008, 0.012, 0.04)
	var horizon_day := Color(0.72, 0.84, 0.95)
	var horizon_dusk := Color(1.0, 0.55, 0.3)
	var horizon_night := Color(0.025, 0.03, 0.08)
	var cloud := Color(0.42, 0.45, 0.5).lerp(top_night, _night)
	sky_mat.sky_top_color = top_night.lerp(top_day, day).lerp(cloud, overcast * 0.85)
	var horizon := horizon_night.lerp(horizon_day, day).lerp(horizon_dusk, clampf(dusk, 0, 1) * 0.8 * (1.0 - overcast))
	horizon = horizon.lerp(cloud.lightened(0.15), overcast * 0.8)
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon.darkened(0.2)
	sky_mat.ground_bottom_color = Color(0.1, 0.12, 0.1).lerp(Color(0.3, 0.35, 0.28), day)
	sky_mat.sun_angle_max = 20.0
	# Nights are dark: street lamps, windows and your flashlight matter.
	env.ambient_light_energy = (0.04 if brownout and _night > 0.5 else 0.1) + 0.9 * day * (1.0 - 0.35 * overcast)
	env.ambient_light_sky_contribution = 0.85
	env.fog_light_color = horizon
	# Baguio's mountain air is misty; the lowland maps are clearer.
	env.fog_density = (0.003 + 0.006 * _night + 0.011 * overcast) * float(Maps.info().fog)
	if Mats.window_glow:
		Mats.window_glow.emission_energy_multiplier = 0.0 if brownout else 1.6 * clampf(_night * 1.4 - 0.2, 0.0, 1.0)
		Mats.bulb.emission_energy_multiplier = 0.0 if brownout else 0.3 + 4.0 * _night
	_update_lamps()


func is_night() -> bool:
	return _night > 0.5


func _update_lamps() -> void:
	if lamps.is_empty():
		return
	var on := _night > 0.35 and not brownout
	var centre := focus.global_position if focus and focus.is_inside_tree() else Vector3.ZERO
	var order := lamps.duplicate()
	order.sort_custom(func(a: OmniLight3D, c: OmniLight3D) -> bool:
		return a.position.distance_squared_to(centre) < c.position.distance_squared_to(centre))
	for i in order.size():
		order[i].visible = on and i < LIT_LAMPS


## Colour the maps are tinted with at this hour, and what to call it.
static func map_tint(h: float) -> Array:
	h = fmod(h, 24.0)
	var keys := [[0.0, Color(0.3, 0.35, 0.6)], [5.0, Color(0.3, 0.35, 0.6)], [6.5, Color(1.0, 0.85, 0.75)], [9.0, Color(1.0, 1.0, 1.0)],
		[12.0, Color(1.05, 1.02, 0.9)], [16.0, Color(1.1, 0.95, 0.75)], [18.0, Color(1.0, 0.6, 0.45)], [19.5, Color(0.45, 0.4, 0.7)],
		[21.0, Color(0.3, 0.35, 0.6)], [24.0, Color(0.3, 0.35, 0.6)]]
	var tint := Color.WHITE
	for i in keys.size() - 1:
		if h >= keys[i][0] and h <= keys[i + 1][0]:
			tint = (keys[i][1] as Color).lerp(keys[i + 1][1], (h - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
			break
	var label := "Night" if h >= 19.5 or h < 5.5 else "Evening" if h >= 17.0 else "Afternoon" if h >= 12.0 else "Morning"
	return [tint, label]
