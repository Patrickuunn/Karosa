class_name Fonts
extends RefCounted
## Fonts bundled in assets/fonts (Luckiest Guy and Permanent Marker under
## Apache 2.0, Fredoka under the SIL Open Font License).

static var _cache := {}


static func _load(path: String) -> Font:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


## Chunky fiesta lettering for titles, signs and cutscene cards.
static func display() -> Font:
	return _load("res://assets/fonts/LuckiestGuy-Regular.ttf")


## Spray-paint handwriting for graffiti.
static func marker() -> Font:
	return _load("res://assets/fonts/PermanentMarker-Regular.ttf")


## Rounded, readable text for the HUD and menus.
static func body() -> Font:
	return _load("res://assets/fonts/Fredoka-Variable.ttf")


## Applies the body font to every Control under `root`.
static func theme() -> Theme:
	if not _cache.has("theme"):
		var t := Theme.new()
		t.default_font = body()
		t.default_font_size = 18
		_cache["theme"] = t
	return _cache["theme"]
