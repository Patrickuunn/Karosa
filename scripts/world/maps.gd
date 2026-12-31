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
		"grass": Color(1, 1, 1), "trees": "tropical", "hills": Color(0.45, 0.62, 0.5), "fog": 1.0, "field": "rice", "landmarks": false,
	},
	"baguio": {
		"name": "Baguio City (Panagbenga)", "place": "BAGUIO CITY", "short": "BAGUIO", "festival": "Panagbenga Flower Festival",
		"blurb": "Pine trees, cool mist and flower floats down Session Road to Burnham Park.",
		"streets_x": ["Harrison Rd.", "Session Rd.", "Magsaysay Ave."], "streets_z": ["Gov. Pack Rd.", "Abanao St.", "Kayang St."],
		"hall": "BAGUIO CITY HALL", "welcome": "WELCOME TO BAGUIO\nSUMMER CAPITAL", "finish": "FINISH - MELVIN JONES GRANDSTAND",
		"routes": ["Session Road Grand Float Parade", "Harrison Road Flower Run", "Magsaysay Market Loop"],
		"start": "UPPER SESSION ROAD", "end": "BURNHAM PARK",
		"grass": Color(0.8, 0.95, 0.85), "trees": "pine", "hills": Color(0.25, 0.45, 0.35), "fog": 2.2, "field": "strawberry", "landmarks": true,
	},
	"bacolod": {
		"name": "Bacolod City (MassKara)", "place": "BACOLOD CITY", "short": "BACOLOD", "festival": "MassKara Festival",
		"blurb": "Smiling masks, lights on Lacson Street and the Public Plaza bandstand.",
		"streets_x": ["Araneta St.", "Lacson St.", "Burgos Ave."], "streets_z": ["Gatuslao St.", "San Sebastian St.", "Luzuriaga St."],
		"hall": "BACOLOD CITY HALL", "welcome": "WELCOME TO BACOLOD\nCITY OF SMILES", "finish": "FINISH - BACOLOD PUBLIC PLAZA",
		"routes": ["Lacson Street Electric Parade", "Plaza Mask Loop", "Araneta Street Run"],
		"start": "LACSON STREET", "end": "PUBLIC PLAZA",
		"grass": Color(1.0, 1.0, 0.85), "trees": "tropical", "hills": Color(0.4, 0.5, 0.45), "fog": 1.0, "field": "sugarcane", "landmarks": true,
	},
	"davao": {
		"name": "Davao City (Kadayawan)", "place": "DAVAO CITY", "short": "DAVAO", "festival": "Kadayawan Festival (Pamulak)",
		"blurb": "Flowers and fruit on San Pedro Street, Rizal Park and Mt. Apo on the horizon.",
		"streets_x": ["San Pedro St.", "C.M. Recto St.", "Bolton St."], "streets_z": ["Rizal St.", "Roxas Ave.", "Claveria St."],
		"hall": "DAVAO CITY HALL", "welcome": "MAAYONG PAG-ABOT\nDAVAO CITY", "finish": "FINISH - RIZAL PARK",
		"routes": ["Pamulak Floral Float Parade", "San Pedro Street Fruit Run", "Roxas Avenue Loop"],
		"start": "SAN PEDRO STREET", "end": "RIZAL PARK",
		"grass": Color(0.95, 1.0, 0.9), "trees": "tropical", "hills": Color(0.38, 0.55, 0.42), "fog": 1.1, "field": "banana", "landmarks": true,
	},
}

## The map being played (set from the save before the town is built).
static var current := "karosa"


static func use(id: String) -> void:
	current = id if ALL.has(id) else "karosa"


static func info(id := "") -> Dictionary:
	return ALL.get(id if id != "" else current, ALL.karosa)


static func get_value(key: String) -> Variant:
	return info()[key]


static func is_festival() -> bool:
	return current != "karosa"


static func route_name(variant: int) -> String:
	var names: Array = info().routes
	return names[clampi(variant, 0, names.size() - 1)]
