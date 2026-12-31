class_name Settings
extends RefCounted
## Player preferences, saved to user://settings.cfg. Also remembers which
## save slot you played last, codes redeemed before you had a save, and
## your best Soapbox Derby time.

const PATH := "user://settings.cfg"

static var brightness := 1.0
static var mouse_scale := 1.0
static var music_volume := 0.6
## Night-time scares (kapre, white lady...). Can be turned off.
static var scares := true
## The save slot played last, so codes go to it by default.
static var last_slot := 0
## Codes redeemed while there was no save: { CODE: pesos }.
static var pending_codes := {}
## Best Soapbox Derby time in seconds (0 = never finished).
static var derby_best := 0.0
## The HUD info panels are folded to one line each.
static var hud_compact := false
## Graphics quality: 0 Low (original), 1 Medium, 2 High.
static var graphics := 0
## Touch controls (phones and tablets): on/off, how see-through, and the
## edited layout { id: [x, y, scale] } in screen fractions.
static var touch := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
static var touch_opacity := 0.8
static var touch_layout := {}
## The new-game story was seen at least once (it can be replayed from the new-game screen).
static var story_seen := false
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
	last_slot = clampi(int(cfg.get_value("game", "last_slot", 0)), 0, SaveGame.MAX_SLOTS - 1)
	var pending: Variant = cfg.get_value("game", "pending_codes", {})
	pending_codes = pending if pending is Dictionary else {}
	derby_best = maxf(float(cfg.get_value("derby", "best", 0.0)), 0.0)
	hud_compact = bool(cfg.get_value("video", "hud_compact", false))
	graphics = clampi(int(cfg.get_value("video", "graphics", 0)), 0, 2)
	touch = bool(cfg.get_value("input", "touch", touch))
	touch_opacity = clampf(float(cfg.get_value("input", "touch_opacity", 0.8)), 0.2, 1.0)
	var layout: Variant = cfg.get_value("input", "touch_layout", {})
	touch_layout = layout if layout is Dictionary else {}
	story_seen = bool(cfg.get_value("game", "story_seen", false))
	for row: Array in Keys.ACTIONS:
		Keys.bindings[row[0]] = int(cfg.get_value("keys", row[0], row[2]))


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("input", "mouse_scale", mouse_scale)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("game", "scares", scares)
	cfg.set_value("game", "last_slot", last_slot)
	cfg.set_value("game", "pending_codes", pending_codes)
	cfg.set_value("derby", "best", derby_best)
	cfg.set_value("video", "hud_compact", hud_compact)
	cfg.set_value("video", "graphics", graphics)
	cfg.set_value("input", "touch", touch)
	cfg.set_value("input", "touch_opacity", touch_opacity)
	cfg.set_value("input", "touch_layout", touch_layout)
	cfg.set_value("game", "story_seen", story_seen)
	for action: String in Keys.bindings:
		cfg.set_value("keys", action, Keys.bindings[action])
	cfg.save(PATH)


static func remember_slot(n: int) -> void:
	if n != last_slot:
		last_slot = n
		save()


## Hands over codes redeemed before the first save, once.
static func take_pending_codes() -> Dictionary:
	var out := pending_codes.duplicate()
	if not pending_codes.is_empty():
		pending_codes.clear()
		save()
	return out
