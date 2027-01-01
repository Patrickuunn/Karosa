class_name Keys
extends RefCounted
## Rebindable controls. Every action has one physical key.
## Use Keys.held("ride") and Keys.is_event(event, "ride") instead of raw keys.

## [action, label, default key], in the order shown in the controls menu.
const ACTIONS := [
	["forward", "Walk / drive forward", KEY_W],
	["back", "Walk / drive back, brake", KEY_S],
	["left", "Walk / steer left", KEY_A],
	["right", "Walk / steer right", KEY_D],
	["run", "Run", KEY_SHIFT],
	["jump", "Jump / horn (once you fit one)", KEY_SPACE],
	["use", "Use (hold to saw, paint, drill)", KEY_E],
	["unscrew", "Unscrew a part (hold)", KEY_R],
	["wheels", "Wheels off / on (hold)", KEY_F],
	["ride", "Ride / get off the cart", KEY_G],
	["drop", "Drop held item", KEY_Q],
	["hands", "Put the item away (bare hands)", KEY_B],
	["map", "Big map", KEY_M],
	["binds", "Show key binds", KEY_O],
	["skip", "Skip to parade day", KEY_P],
	["unstuck", "Unstuck", KEY_U],
	["flashlight", "Flashlight on / off", KEY_T],
	["guide", "Arrow pointing home", KEY_H],
	["lean_left", "Parade: crew leans left", KEY_Z],
	["lean_right", "Parade: crew leans right", KEY_X],
	["perform", "Parade: perform for judges", KEY_SPACE],
	["camera", "Change camera (riding and parade)", KEY_C],
	["tutorial_skip", "Skip the whole tutorial", KEY_BACKSPACE],
	["panels", "Fold / open the info panels", KEY_TAB],
	["photo", "Photo mode (free camera, take pictures)", KEY_K],
]
## Actions that may share a key because they are never used at the same time.
const SHARED := [["jump", "perform"]]

static var bindings := {}


static func ensure() -> void:
	if bindings.is_empty():
		reset()


static func reset() -> void:
	bindings.clear()
	for row: Array in ACTIONS:
		bindings[row[0]] = row[2]


static func key(action: String) -> int:
	ensure()
	return bindings.get(action, KEY_NONE)


static func held(action: String) -> bool:
	return Input.is_physical_key_pressed(key(action))


static func axis(negative: String, positive: String) -> float:
	return (1.0 if held(positive) else 0.0) - (1.0 if held(negative) else 0.0)


static func is_event(event: InputEvent, action: String) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == key(action)


static func label(action: String) -> String:
	for row: Array in ACTIONS:
		if row[0] == action:
			return row[1]
	return action


static func key_name(action: String) -> String:
	var k := key(action)
	return "-" if k == KEY_NONE else OS.get_keycode_string(k)


static func _shares(a: String, b: String) -> bool:
	for pair: Array in SHARED:
		if a in pair and b in pair:
			return true
	return false


## The action already using this key, or "" if it is free for `action`.
static func conflict(action: String, new_key: int) -> String:
	ensure()
	for other: String in bindings:
		if other != action and bindings[other] == new_key and not _shares(action, other):
			return other
	return ""


## Returns "" on success, or why the key was refused.
static func rebind(action: String, new_key: int) -> String:
	if new_key in [KEY_ESCAPE, KEY_NONE]:
		return "That key is reserved."
	var other := conflict(action, new_key)
	if other != "":
		return "%s is already used for \"%s\"." % [OS.get_keycode_string(new_key), label(other)]
	bindings[action] = new_key
	Settings.save()
	return ""


## "[E]" style hint for prompts.
static func hint(action: String) -> String:
	return "[%s]" % key_name(action)
