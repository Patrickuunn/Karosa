class_name Mats
extends RefCounted
## Procedural pixel-art textures and shared materials.
## To use painted textures later, load an image file in _make_image() instead.

const SIZE := 64
## Metres covered by one copy of each texture when mapped in world space.
const TILE := {
	"plain": 1.0, "grass": 3.0, "asphalt": 4.0, "sidewalk": 2.0, "dirt": 3.0,
	"concrete": 3.0, "hollow_block": 1.6, "brick": 1.6, "plaster": 2.5, "wood": 2.0,
	"bamboo": 1.5, "nipa": 2.0, "roof": 2.0, "tile": 1.2, "fabric": 1.5, "court": 4.0,
	"metal": 2.0, "foliage": 2.0, "bark": 1.5, "rust": 2.0, "rice": 4.0,
}

static var _images := {}
static var _materials := {}
static var window_glow: StandardMaterial3D
static var bulb: StandardMaterial3D


## World-space material for merged town geometry. Vertex colour tints it.
static func world(tex: String, double_sided := false) -> StandardMaterial3D:
	var key := "w|%s|%s" % [tex, double_sided]
	if not _materials.has(key):
		var m := _base(tex)
		m.vertex_color_use_as_albedo = true
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / float(TILE.get(tex, 2.0))
		if double_sided:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = m
	return _materials[key]


## Object-space material for things that move (scraps, carts, people).
static func obj(tex: String, color := Color.WHITE, glow := 0.0) -> StandardMaterial3D:
	var key := "o|%s|%s|%s" % [tex, color.to_html(), glow]
	if not _materials.has(key):
		var m := _base(tex)
		m.albedo_color = color
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / float(TILE.get(tex, 2.0)) * 2.0
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_materials[key] = m
	return _materials[key]


static func ghost(ok: bool) -> StandardMaterial3D:
	var key := "ghost|%s" % ok
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.3, 1.0, 0.45, 0.45) if ok else Color(1.0, 0.3, 0.25, 0.45)
		_materials[key] = m
	return _materials[key]


## Windows and street bulbs share one material each so DayNight can light
## every one of them by changing a single value.
static func night_materials() -> void:
	if window_glow:
		return
	window_glow = StandardMaterial3D.new()
	window_glow.albedo_color = Color(0.16, 0.2, 0.27)
	window_glow.vertex_color_use_as_albedo = true
	window_glow.emission_enabled = true
	window_glow.emission = Color(1.0, 0.78, 0.45)
	window_glow.emission_energy_multiplier = 0.0
	window_glow.roughness = 0.2
	bulb = StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.93, 0.75)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.85, 0.55)
	bulb.emission_energy_multiplier = 0.3


static func texture(tex: String) -> ImageTexture:
	if not _images.has(tex):
		_images[tex] = ImageTexture.create_from_image(_make_image(tex))
	return _images[tex]


static func _base(tex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	if tex == "metal":
		m.metallic = 0.45
		m.roughness = 0.5
	return m


# --- Texture painting ---

static func _make_image(tex: String) -> Image:
	var img := Image.create(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tex)
	match tex:
		"grass": _speckle(img, rng, Color(0.36, 0.56, 0.24), 0.07, [Color(0.45, 0.66, 0.28), Color(0.27, 0.45, 0.18)], 0.25)
		"rice": _stripes_rice(img, rng)
		"asphalt": _asphalt(img, rng)
		"sidewalk": _tiles(img, rng, Color(0.66, 0.63, 0.58), Color(0.48, 0.46, 0.43), 32, 32, false)
		"dirt": _speckle(img, rng, Color(0.52, 0.4, 0.27), 0.06, [Color(0.62, 0.52, 0.4), Color(0.4, 0.3, 0.2)], 0.12)
		"concrete": _speckle(img, rng, Color(0.66, 0.65, 0.62), 0.04, [Color(0.56, 0.55, 0.52)], 0.08)
		"hollow_block": _tiles(img, rng, Color(0.64, 0.63, 0.6), Color(0.48, 0.47, 0.45), 32, 16, true)
		"brick": _tiles(img, rng, Color(0.66, 0.33, 0.22), Color(0.78, 0.74, 0.68), 16, 8, true)
		"plaster": _plaster(img, rng)
		"wood": _wood(img, rng)
		"bamboo": _bamboo(img, rng)
		"nipa": _nipa(img, rng)
		"roof": _corrugated(img, rng)
		"tile": _tiles(img, rng, Color(0.93, 0.92, 0.88), Color(0.7, 0.7, 0.68), 16, 16, false)
		"fabric": _fabric(img, rng)
		"court": _speckle(img, rng, Color(0.3, 0.55, 0.42), 0.03, [Color(0.36, 0.6, 0.47)], 0.05)
		"metal": _brushed(img, rng)
		"foliage": _speckle(img, rng, Color(0.2, 0.45, 0.18), 0.08, [Color(0.32, 0.6, 0.25), Color(0.12, 0.3, 0.1)], 0.35)
		"bark": _bark(img, rng)
		"rust": _speckle(img, rng, Color(0.55, 0.3, 0.16), 0.08, [Color(0.68, 0.42, 0.2), Color(0.38, 0.2, 0.12)], 0.3)
		_: img.fill(Color.WHITE)
	img.generate_mipmaps()
	return img


static func _jitter(c: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var j := rng.randf_range(-amount, amount)
	return Color(clampf(c.r + j, 0, 1), clampf(c.g + j, 0, 1), clampf(c.b + j, 0, 1))


static func _speckle(img: Image, rng: RandomNumberGenerator, base: Color, amount: float, dots: Array, chance: float) -> void:
	for y in SIZE:
		for x in SIZE:
			var c := _jitter(base, rng, amount)
			if rng.randf() < chance:
				c = _jitter(dots[rng.randi() % dots.size()], rng, amount * 0.5)
			img.set_pixel(x, y, c)


static func _asphalt(img: Image, rng: RandomNumberGenerator) -> void:
	_speckle(img, rng, Color(0.27, 0.27, 0.29), 0.04, [Color(0.36, 0.36, 0.37), Color(0.2, 0.2, 0.21)], 0.2)
	for crack in 3:
		var p := Vector2i(rng.randi() % SIZE, rng.randi() % SIZE)
		for step in 40:
			img.set_pixel(posmod(p.x, SIZE), posmod(p.y, SIZE), Color(0.14, 0.14, 0.15))
			p += Vector2i(rng.randi_range(-1, 1), rng.randi_range(0, 1) if crack % 2 else rng.randi_range(-1, 1))
			if rng.randf() < 0.5:
				p.x += 1


static func _tiles(img: Image, rng: RandomNumberGenerator, face: Color, mortar: Color, w: int, h: int, offset: bool) -> void:
	for y in SIZE:
		@warning_ignore("integer_division")
		var row := y / h
		for x in SIZE:
			@warning_ignore("integer_division")
			var shifted := x + (w / 2 if offset and row % 2 else 0)
			var on_line := y % h == 0 or shifted % w == 0
			@warning_ignore("integer_division")
			var shade := float(hash(Vector2i(shifted / w, row)) % 7) * 0.012
			var c := _jitter(face.darkened(shade), rng, 0.025)
			img.set_pixel(x, y, _jitter(mortar, rng, 0.02) if on_line else c)


static func _plaster(img: Image, rng: RandomNumberGenerator) -> void:
	_speckle(img, rng, Color(0.93, 0.92, 0.89), 0.025, [Color(0.85, 0.84, 0.8)], 0.08)
	for stain in 4:
		var centre := Vector2(rng.randf() * SIZE, rng.randf() * SIZE)
		var radius := rng.randf_range(4, 10)
		for y in SIZE:
			for x in SIZE:
				var d := Vector2(x, y).distance_to(centre)
				if d < radius:
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.05 * (1.0 - d / radius)))


static func _wood(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		@warning_ignore("integer_division")
		var plank := y / 8
		var tone := Color(0.56, 0.38, 0.22).darkened(float(hash(plank) % 5) * 0.04)
		for x in SIZE:
			var grain := sin((x + plank * 13) * 0.35 + sin(y * 0.9) * 1.5) * 0.04
			var c := _jitter(tone.lightened(grain), rng, 0.02)
			if y % 8 == 0:
				c = Color(0.25, 0.16, 0.1)
			img.set_pixel(x, y, c)


static func _bamboo(img: Image, rng: RandomNumberGenerator) -> void:
	for x in SIZE:
		var pole := x % 8
		var edge := pole == 0 or pole == 7
		for y in SIZE:
			@warning_ignore("integer_division")
			var node := (y + (x / 8) * 7) % 22 < 2
			var c := Color(0.78, 0.68, 0.38)
			if edge:
				c = Color(0.55, 0.45, 0.22)
			elif node:
				c = Color(0.6, 0.5, 0.26)
			elif pole == 2:
				c = c.lightened(0.12)
			img.set_pixel(x, y, _jitter(c, rng, 0.02))


static func _nipa(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		for x in SIZE:
			@warning_ignore("integer_division")
			var strand := (x + y / 2) % 3 == 0
			var row_shadow := y % 8 < 2
			var c := Color(0.64, 0.52, 0.32)
			if strand:
				c = c.darkened(0.12)
			if row_shadow:
				c = c.darkened(0.3)
			img.set_pixel(x, y, _jitter(c, rng, 0.04))


static func _corrugated(img: Image, rng: RandomNumberGenerator) -> void:
	for x in SIZE:
		var ridge := 0.82 + sin(x * TAU / 8.0) * 0.12
		for y in SIZE:
			img.set_pixel(x, y, _jitter(Color(ridge, ridge, ridge), rng, 0.015))
	for spot in 10:
		var centre := Vector2(rng.randf() * SIZE, rng.randf() * SIZE)
		var radius := rng.randf_range(2, 6)
		for y in SIZE:
			for x in SIZE:
				if Vector2(x, y).distance_to(centre) < radius * rng.randf_range(0.7, 1.0):
					img.set_pixel(x, y, _jitter(Color(0.62, 0.36, 0.2), rng, 0.05))


static func _fabric(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		for x in SIZE:
			var weave := 0.9 + (0.05 if (x + y) % 2 else 0.0) - (0.06 if y % 16 < 2 else 0.0)
			img.set_pixel(x, y, _jitter(Color(weave, weave, weave), rng, 0.015))


static func _brushed(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		var line := rng.randf_range(-0.05, 0.05)
		for x in SIZE:
			var c := 0.62 + line + rng.randf_range(-0.015, 0.015)
			img.set_pixel(x, y, Color(c, c, c * 1.03))


static func _bark(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		for x in SIZE:
			var ring := y % 6 == 0
			var c := Color(0.48, 0.38, 0.27).darkened(0.25 if ring else 0.0)
			img.set_pixel(x, y, _jitter(c, rng, 0.04))


static func _stripes_rice(img: Image, rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		for x in SIZE:
			@warning_ignore("integer_division")
			var row := (y / 4) % 2 == 0
			var c := Color(0.5, 0.68, 0.25) if row else Color(0.42, 0.6, 0.22)
			if rng.randf() < 0.15:
				c = Color(0.62, 0.72, 0.3)
			img.set_pixel(x, y, _jitter(c, rng, 0.03))
