class_name Maps
extends RefCounted
## The maps you can play on. Each is chosen when you start a new game and
## kept in the save. Every map has the same street grid, so every shop,
## job and mechanic is in the same place, but the real festival towns get
## their own street names, landmarks, trees, hills, festival decorations,
## colours and parade route start and finish.
##
## The festival maps are recognisable replicas, not surveys: real street
## names, the parade's start and finish points and two or three landmarks,
## fitted to the game's grid (and shortened). See the handoff for sources.

const ORDER := ["karosa", "baguio", "bacolod", "davao"]

const ALL := {
	"karosa": {
		"name": "Barangay Karosa", "place": "BARANGAY KAROSA", "short": "BRGY. KAROSA", "festival": "Fiesta ng Barangay Karosa",
		"blurb": "The original barangay: home, shops and the provincial road.",
		"streets_x": ["Mabini St.", "Rizal St.", "Bonifacio St."], "streets_z": ["Luna Ave.", "Del Pilar St.", "Aguinaldo St."],
		"hall": "BARANGAY HALL - BRGY. KAROSA", "welcome": "MALIGAYANG PAGDATING\nBARANGAY KAROSA", "finish": "FINISH - FIESTA NG KAROSA",
		"routes": ["Plaza Loop", "South Barrio Loop", "Junk Yard Run"], "start": "", "end": "",
		"grass": Color(1, 1, 1), "trees": "tropical", "hills": Color(0.45, 0.62, 0.5), "fog": 1.0, "field": "rice", "landmarks": false, "outer": 215.0, "ring": [],
	},
	"baguio": {
		"name": "Baguyo City (Panagbulak)", "place": "BAGUYO CITY", "short": "BAGUYO", "festival": "Panagbulak Flower Festival",
		"blurb": "Pine trees, cool mist and flower floats down Session Road to Burnham Park.",
		"streets_x": ["Harrison Rd.", "Session Rd.", "Magsaysay Ave."], "streets_z": ["Gov. Pack Rd.", "Abanao St.", "Kayang St."],
		"hall": "BAGUYO CITY HALL", "welcome": "WELCOME TO BAGUYO\nCITY OF PINES", "finish": "FINISH - MELVIN JONES GRANDSTAND",
		"routes": ["Session Road Grand Float Parade", "Harrison Road Flower Run", "Magsaysay Market Loop"],
		"start": "UPPER SESSION ROAD", "end": "BURNHAM PARK",
		"grass": Color(0.8, 0.95, 0.85), "trees": "pine", "hills": Color(0.25, 0.45, 0.35), "fog": 2.2, "field": "strawberry", "landmarks": true, "outer": 330.0,
		# Mountain switchbacks: a long road that zig-zags up and down the hills.
		"ring": [Vector2(150, 30), Vector2(250, -20), Vector2(170, -110), Vector2(270, -190), Vector2(120, -270), Vector2(40, -170), Vector2(-60, -280),
			Vector2(-200, -230), Vector2(-150, -130), Vector2(-280, -60), Vector2(-210, 60), Vector2(-280, 170), Vector2(-130, 260), Vector2(-40, 160),
			Vector2(60, 280), Vector2(200, 240), Vector2(160, 130), Vector2(280, 90), Vector2(150, 30)],
	},
	"bacolod": {
		"name": "Bakolod City (MaskaRa)", "place": "BAKOLOD CITY", "short": "BAKOLOD", "festival": "MaskaRa Festival",
		"blurb": "Smiling masks, lights on Lacson Street and the Public Plaza bandstand.",
		"streets_x": ["Araneta St.", "Lacson St.", "Burgos Ave."], "streets_z": ["Gatuslao St.", "San Sebastian St.", "Luzuriaga St."],
		"hall": "BAKOLOD CITY HALL", "welcome": "WELCOME TO BAKOLOD\nCITY OF SMILES", "finish": "FINISH - BAKOLOD PUBLIC PLAZA",
		"routes": ["Lacson Street Electric Parade", "Plaza Mask Loop", "Araneta Street Run"],
		"start": "LACSON STREET", "end": "PUBLIC PLAZA",
		"grass": Color(1.0, 1.0, 0.85), "trees": "tropical", "hills": Color(0.4, 0.5, 0.45), "fog": 1.0, "field": "sugarcane", "landmarks": true, "outer": 320.0,
		# Wide boulevards: a big rounded square with long straights through the canefields.
		"ring": [Vector2(150, 0), Vector2(270, -40), Vector2(275, -270), Vector2(40, -280), Vector2(-270, -275), Vector2(-280, 0), Vector2(-275, 270),
			Vector2(0, 280), Vector2(270, 275), Vector2(265, 60), Vector2(150, 0)],
	},
	"davao": {
		"name": "Dabao City (Kadayawon)", "place": "DABAO CITY", "short": "DABAO", "festival": "Kadayawon Festival (Pamulak)",
		"blurb": "Flowers and fruit on San Pedro Street, Rizal Park and Mt. Apo on the horizon.",
		"streets_x": ["San Pedro St.", "C.M. Recto St.", "Bolton St."], "streets_z": ["Rizal St.", "Roxas Ave.", "Claveria St."],
		"hall": "DABAO CITY HALL", "welcome": "MAAYONG PAG-ABOT\nDABAO CITY", "finish": "FINISH - RIZAL PARK",
		"routes": ["Pamulak Floral Float Parade", "San Pedro Street Fruit Run", "Roxas Avenue Loop"],
		"start": "SAN PEDRO STREET", "end": "RIZAL PARK",
		"grass": Color(0.95, 1.0, 0.9), "trees": "tropical", "hills": Color(0.38, 0.55, 0.42), "fog": 1.1, "field": "banana", "landmarks": true, "outer": 340.0,
		# A coastal figure-of-eight feel: wide bays and a hairpin by the shore.
		"ring": [Vector2(150, 20), Vector2(230, 140), Vector2(140, 290), Vector2(-60, 220), Vector2(-150, 300), Vector2(-290, 200), Vector2(-200, 40),
			Vector2(-300, -120), Vector2(-160, -290), Vector2(30, -200), Vector2(150, -300), Vector2(290, -180), Vector2(200, -60), Vector2(290, 0), Vector2(150, 20)],
	},
}

## The map being played (set from the save before the town is built).
static var current := "karosa"


static func use(id: String) -> void:
	current = id if ALL.has(id) else "karosa"
	# Each map has its own size and provincial road shape.
	Town.OUTER = float(info().outer)


## The provincial road for this map (the original keeps its own).
static func ring() -> PackedVector2Array:
	var pts: Array = info().ring
	return PackedVector2Array(pts if not pts.is_empty() else Town.RING_POINTS)


static func info(id := "") -> Dictionary:
	return ALL.get(id if id != "" else current, ALL.karosa)


static func get_value(key: String) -> Variant:
	return info()[key]


static func is_festival() -> bool:
	return current != "karosa"


static func route_name(variant: int) -> String:
	var names: Array = info().routes
	return names[clampi(variant, 0, names.size() - 1)]
