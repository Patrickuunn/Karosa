class_name Codes
extends RefCounted
## Gift codes typed in Main menu > Codes. Codes ignore capitals and spaces,
## and each one works once per save.
##
## To add a code, put it in ACTIVE (in capitals, no spaces). "until" is the
## last day it works (YYYY-MM-DD), or "" for no end. After that day it says
## "expired". Move old codes to EXPIRED so players get the expired message
## instead of "wrong code".

const ACTIVE := {
	"KAROSASADAVAO": {"money": 500, "until": ""},
}
const EXPIRED: Array[String] = []


static func normalize(text: String) -> String:
	return text.strip_edges().to_upper().replace(" ", "")


## Checks a code. Returns { status, money, code } where status is "ok",
## "expired", "wrong" or "empty". `today` is "YYYY-MM-DD" (tests pass one).
static func check(text: String, today := "", active := ACTIVE, expired := EXPIRED) -> Dictionary:
	var code := normalize(text)
	if code == "":
		return {"status": "empty", "money": 0, "code": code}
	if code in expired:
		return {"status": "expired", "money": 0, "code": code}
	if not active.has(code):
		return {"status": "wrong", "money": 0, "code": code}
	var entry: Dictionary = active[code]
	var until: String = entry.get("until", "")
	var date := today if today != "" else Time.get_date_string_from_system()
	# ISO dates compare correctly as text.
	if until != "" and date > until:
		return {"status": "expired", "money": 0, "code": code}
	return {"status": "ok", "money": int(entry.get("money", 0)), "code": code}


## Redeems a code into save slot `n`, or keeps it for the next new game
## when there is no save yet (n = -1). Returns the message to show.
static func redeem(text: String, n: int) -> Dictionary:
	var result := check(text)
	match result.status:
		"empty":
			return {"ok": false, "text": "Type a code first."}
		"wrong":
			return {"ok": false, "text": "Wrong code. Check the spelling and try again."}
		"expired":
			return {"ok": false, "text": "That code has expired."}
	var code: String = result.code
	if n < 0:
		if Settings.pending_codes.has(code):
			return {"ok": false, "text": "You already used this code. It will be added to your next new game."}
		Settings.pending_codes[code] = result.money
		Settings.save()
		return {"ok": true, "text": "Code accepted! PHP %d will be added when you start a new game." % result.money}
	var data := SaveGame.read(n)
	if data.is_empty() or not data.has("shop"):
		return {"ok": false, "text": "That save can't be read."}
	var shop: Dictionary = data.shop
	var used: Array = shop.get("redeemed", [])
	if code in used:
		return {"ok": false, "text": "You already used this code in %s." % SaveGame.slot_name(n)}
	used.append(code)
	shop["redeemed"] = used
	shop["money"] = int(shop.get("money", 0)) + int(result.money)
	data["shop"] = shop
	if not SaveGame.write(data, n):
		return {"ok": false, "text": "Couldn't write the save. Try again."}
	# A game already loaded in memory for this slot gets the money too.
	if RunState.workshop and SaveGame.slot == n and not code in RunState.workshop.redeemed:
		RunState.workshop.money += int(result.money)
		RunState.workshop.redeemed.append(code)
	return {"ok": true, "text": "Code accepted! PHP %d added to %s (now PHP %d)." % [result.money, SaveGame.slot_name(n), shop.money]}
