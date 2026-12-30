class_name Settings
extends RefCounted
## Player preferences, saved to user://settings.cfg.

const PATH := "user://settings.cfg"

static var brightness := 1.0
static var mouse_scale := 1.0
static var music_volume := 0.6
## Night-time scares (kapre, white lady...). Can be turned off.
static var scares := true
static var _loaded := false


static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	Keys.reset()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	brightness = clampf(cfg.get_value("video", "brightness", 1.0), 0.5, 1.6)
	mouse_scale = clampf(cfg.get_value("input", "mouse_scale", 1.0), 0.3, 3.0)
	music_volume = clampf(cfg.get_value("audio", "music_volume", 0.6), 0.0, 1.0)
	scares = bool(cfg.get_value("game", "scares", true))
	for row: Array in Keys.ACTIONS:
		Keys.bindings[row[0]] = int(cfg.get_value("keys", row[0], row[2]))


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("input", "mouse_scale", mouse_scale)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("game", "scares", scares)
	for action: String in Keys.bindings:
		cfg.set_value("keys", action, Keys.bindings[action])
	cfg.save(PATH)
