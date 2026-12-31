class_name Graphics
extends RefCounted
## Graphics quality: Low is the original look; Medium and High add
## sharper shadows, smoother edges, stronger colours and contrast, bloom,
## rounder models (more sides on round parts), wet roads in the rain and a
## post-process pass (sharpen, colour grade, vignette, grain).
## Settings.graphics: 0 Low, 1 Medium, 2 High.

const NAMES := ["Low (original)", "Medium", "High"]
const POST_SHADER := preload("res://shaders/post_fx.gdshader")

## Per level: [msaa, shadow distance, shadow splits, shadow atlas, saturation, contrast, glow, bloom,
## sharpen, vignette, grain, model detail].
const LEVELS := [
	{"msaa": Viewport.MSAA_2X, "shadow": 70.0, "splits": 2, "atlas": 4096, "sat": 1.12, "contrast": 1.0, "glow": 0.6, "bloom": 0.05,
		"sharpen": 0.0, "vignette": 0.0, "grain": 0.0, "detail": 1.0, "rain": 1.0},
	{"msaa": Viewport.MSAA_4X, "shadow": 110.0, "splits": 4, "atlas": 4096, "sat": 1.22, "contrast": 1.06, "glow": 0.8, "bloom": 0.1,
		"sharpen": 0.28, "vignette": 0.16, "grain": 0.0, "detail": 1.5, "rain": 1.4},
	{"msaa": Viewport.MSAA_8X, "shadow": 170.0, "splits": 4, "atlas": 8192, "sat": 1.3, "contrast": 1.1, "glow": 1.0, "bloom": 0.16,
		"sharpen": 0.45, "vignette": 0.24, "grain": 0.018, "detail": 2.0, "rain": 1.8},
]

static var _post: ShaderMaterial


static func level() -> int:
	return clampi(Settings.graphics, 0, LEVELS.size() - 1)


static func info() -> Dictionary:
	return LEVELS[level()]


## More sides on round meshes at higher quality.
static func sides(base: int) -> int:
	return maxi(base, roundi(base * float(info().detail)))


## Sets up the environment, sun, viewport and post-process for the quality
## level. `day_night` is the scene's DayNight.
static func apply(day_night: Node3D) -> void:
	var q := info()
	var env: Environment = day_night.get("env")
	var sun: DirectionalLight3D = day_night.get("sun")
	var vp := day_night.get_viewport()
	if vp:
		vp.msaa_3d = q.msaa
	RenderingServer.directional_shadow_atlas_set_size(int(q.atlas), true)
	sun.directional_shadow_max_distance = q.shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.5 if level() == 0 else 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if level() == 0 else Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05 if level() == 0 else 1.12
	env.tonemap_white = 1.0 if level() == 0 else 6.0
	env.glow_intensity = q.glow
	env.glow_bloom = q.bloom
	env.adjustment_saturation = q.sat
	env.adjustment_contrast = q.contrast
	var filter := BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if level() == 0 else BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	for key: String in Mats._materials:
		var m: StandardMaterial3D = Mats._materials[key]
		m.texture_filter = filter
	if level() == 0:
		for tex: String in ["asphalt", "concrete", "sidewalk"]:
			var m := Mats.world(tex)
			m.roughness = 0.95
			m.metallic_specular = 0.5
			m.albedo_color = Color.WHITE
	_add_post(day_night, q)


static func _add_post(day_night: Node3D, q: Dictionary) -> void:
	var old := day_night.get_node_or_null("PostFX")
	if old:
		old.free()
	if level() == 0:
		_post = null
		return
	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	# Over the 3D view, under the HUD and menus.
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = POST_SHADER
	_post.set_shader_parameter("sharpen", q.sharpen)
	_post.set_shader_parameter("vignette", q.vignette)
	_post.set_shader_parameter("grain", q.grain)
	_post.set_shader_parameter("saturation", 1.04)
	_post.set_shader_parameter("contrast", 1.03)
	_post.set_shader_parameter("tint", Vector3(1.03, 1.0, 0.96))
	rect.material = _post
	layer.add_child(rect)
	day_night.add_child(layer)


## Rain makes the roads dark and shiny (Medium and High) and softens the
## screen edges. Called by the weather every frame.
static func set_wet(rain: float, night: float) -> void:
	if level() == 0:
		return
	var wet := clampf(rain * 1.4, 0.0, 1.0)
	for tex: String in ["asphalt", "concrete", "sidewalk"]:
		var m := Mats.world(tex)
		m.roughness = lerpf(0.95, 0.22, wet)
		m.metallic_specular = lerpf(0.5, 1.0, wet)
		m.albedo_color = Color.WHITE.darkened(0.28 * wet)
	if _post:
		_post.set_shader_parameter("wet", wet * 0.8)
		# Evenings are warmer, nights cooler.
		_post.set_shader_parameter("tint", Vector3(1.03, 1.0, 0.96).lerp(Vector3(0.95, 0.98, 1.06), night))


## How many rain drops to draw, relative to Low.
static func rain_scale() -> float:
	return info().rain
