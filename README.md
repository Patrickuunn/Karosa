# Karosa
Karosa is a multiplayer indie game prototype inspired by Philippine festival float parades, combining a constrained scrap-build phase, a crowd-hype parade run, and a downhill soapbox derby spin-off.

## Run

Open the folder in Godot 4.8 and press the Run button. Click inside the game window so it captures the mouse.

From the main menu choose **Singleplayer**. It lists your saved games (**Continue**) and starts new ones: pick how many days you get before the parade (2 to 7; short deadlines spawn more scrap and rarer finds each day) and whether to play the first-day tutorial. You always wake up in your bed. Multiplayer is locked for now.

**Saves:** your first game is the **default save** (`save.json` in Godot's user folder). It can't be deleted (Restart from Day 1 still works), and the Soapbox Derby uses its karosa. Later new games go in extra slots (`save_1.json` ...), up to 8 saves in all, and each extra save has a **Delete** button. The game saves by itself every minute, every morning, after the parade, and when you go to the main menu or quit. Pause > **Save game** saves right away.

**Tutorial:** a tour of every shop and place. Left-click for the next card, **Backspace** skips the whole tour (change it in Controls).

**Codes:** Main menu > **Codes**. Type a code and pick the save that gets it (each code works once per save). `KarosaSaDavao` gives PHP 500. Codes are listed in `scripts/core/codes.gd`.

**Soapbox Derby:** unlocks once your default save has a parade-ready karosa (wheels on, at least 3 parts). Race it down a hill road against three barangays: heavier carts roll faster, tall ones catch the wind, soft tires drag, and bends taken too fast put you in the hay bales (+2 s). W pushes off, S brakes, A/D steer, C changes camera. Only your best time is kept; the race never changes your save.

Explore Barangay Karosa in first person, and the winding provincial road around it. Collect scrap, saw and paint it at your workshop, and drill it onto your cart wherever you like. Pick up plastic bottles, glass bottles, tin and aluminum cans, scrap metal and karton in your sako, and sell them by the kilo to Mang Berto at the junk shop, then spend your pesos on better parts there, at Fiesta Supply (LED lights, speakers, solar panels, a float body shell) and at the Dangwa Flower Shop. Potholes, curbs, crashes and rough roads wear down your cart; repair it at the saw bench (it costs a little). Be home by 10 PM: if you pass out on the street you lose what you carry, and a tanod may take you to the outpost. Some nights there is a brownout, so keep batteries for your flashlight.

Your cart has 15 decoration spots plus 7 wall and roof spots: drill plywood, yero, sawali, cardboard, doors or tarpaulin onto the sides, front, back and roof to box it in like a car. Take the wheels off and hold E on the cart to extend the chassis (twice, PHP 80 then 150; any bigger and it wouldn't fit the streets). The Gulong & Mags Center sells motorcycle and car wheels and rims. Tires lose air and potholes can puncture them; Mang Dado at the vulcanizing shop patches them (PHP 40) and pumps them to the right pressure (PHP 5 a tire), never more. Fit a horn from Fiesta Supply (or an old jeepney horn from the junk shop, when he has one) to honk with Space. The junk shop and the flower shop put out different goods every morning. Some days it rains; storms bring wind, lightning and knee-deep street floods. Every shop restocks each morning with a random mix and only a few of each item; when they're gone, they're sold out until tomorrow. Ask Mang Berto for a sack to buy scrap from the pile at the back of the junk yard at P6 a kilo; pay at his booth and it's delivered to your yard. Nights are dark, and if you walk around long enough after dark a kapre, the White Lady or a manananggal may appear (turn this off in Settings). An original background song plays by day and a calmer one at night (Settings > Music volume). See `docs/ITEMS.md` for every item and where to get it.

**Earning pesos:** sell recyclables and old things to Mang Berto (you tick what to sell and confirm), climb the junk hills behind the junk yard for free finds, win the parade, or drive passengers. For passengers, file a request at the barangay hall's permit window (a filing fee of PHP 100 to 200, it changes by day), wait 2 to 3 minutes, then claim and sign the permit. Your karosa gets a plate and a rice-sack sofa; stop beside waiting passengers and follow the green line to their drop-off.

**Side jobs:**
- **Deliveries:** Aling Pacing's Bigasan at Yelo is down the south road past the rice fields. Park your cart there and she loads ice, water jugs or rice sacks into the big basket behind your seat for a store or eatery in the barangay (orange line). Potholes, crashes, curbs and fast corners can throw goods out: ice and jugs break, rice sacks can be picked up again. Nothing dropped = a 50% bonus. Ice melts, so be quick.
- **Requests board** beside the barangay hall: three new requests every morning (kilos of a recyclable, an item to find, something painted a colour).
- **Flood rescue:** in storm floods a stranded neighbour may ask for help. Say yes to ferry them to the barangay hall for PHP 150 to 260, or decline. Deep water can still break electrics and debris can puncture a tire.
- **Repair stall** at your yard fence: from 8 AM to 6 PM neighbours queue on the sidewalk with broken chairs and fans. Hold E at the stall to fix the one in front.
- **Night market** on the east road out of town: on fiesta nights (no curfew) it opens at 6 PM. Sell things you found, sawed and painted at your table (6 a night).

**Storage shelf (estante):** inside your house by the left wall. Press E at it to put spare parts from your backpack on it and take them back later. It starts with 6 slots; pay PHP 150, 300 and 500 for 10, 15 and 20.

**Horns:** the torotot (PHP 25, always at Fiesta Supply) works on its own. The electric horn and the old jeepney horn need a **Karosa Battery** (PHP 180, Fiesta Supply) fitted to the cart.

**Curfew:** pass out on the street and a thief takes either everything or only your most valuable thing (it's random). If the tanod catches you, the first time is a warning, then fines of PHP 50, 100, 150, 200 and at most 250, reset each fiesta. If you can't pay it all, they keep your most valuable thing.

**Savings goals:** the IPON board by your front door. A **bigger garage** (PHP 1500: faster tools, half-price bench repairs, tires keep their air overnight in it), then a **roofed float chassis** (PHP 3000: a canopy roof, more hype and a sturdier float in the parade, passengers pay 10% more).

**Upgrades:** three steering wheels at the tire shop, side mirrors, and an e-bike motor that runs off a solar panel. Floods can break a motor or panel unless you buy waterproof ones; a seal kit only lowers the risk. The tire shop's **GEARS** rack sells bigger fixie gears (36T x 18T, 44T x 17T, 48T x 15T), fitted one step at a time: each raises your top speed (+12%, +25%, +40%) but you push off a little slower. The cart also has four flower boxes on its sides (flowers only) and four more roof spots on the corners.

**Parade:** every fiesta picks one of three routes (Plaza Loop, South Barrio Loop, Junk Yard Run), a time (morning, afternoon, sunset or night) and the weather. In rain the crowd holds umbrellas and the street is slick; in a flood everyone crawls, a rival float may stall (it pulls to the curb and turns see-through so you can drive past), and an e-bike motor that isn't waterproof or sealed can drown. Each time you win, the rival barangays come back with bigger floats and higher scores. Your karosa goes to the parade the way it is. A worn cart is slower, flat tires pull to one side, thump and wear it down, and a pothole can puncture a tire mid-parade. Whatever state it finishes in comes home with you.

**Weather and nights:** flood water stays for hours and leaves mud behind. Severe storms flood neck-deep, and you have to leave the cart. Some nights have no curfew; if you don't sleep, you're dizzy the next day.

On parade day you drive your karosa through the barangay with the other floats, past the crowd and three judges' stands. Prize money carries over to the next fiesta.

### Controls

Press **O** in game to see every key. All keys can be changed in **Controls** (main menu or pause menu). A key that is already used is refused.

| Default key | Action |
|---|---|
| WASD, Shift, Space | Walk, run, jump |
| Mouse or arrow keys | Look |
| E | Pick up, buy, sell, sleep. Hold to saw, paint, drill or repair |
| R (hold) | Unscrew the part you aim at. With the wheels off and bare hands: widen the chassis (E lengthens it) |
| F (hold) | Take the wheels off or put them back |
| G | Ride the cart, or get off it |
| Q | Drop the held item |
| B | Put the item away (bare hands). Press its number again to do the same |
| 1-5, mouse wheel | Choose a backpack item |
| M | Big map (the minimap is always on) |
| O | Show key binds |
| P | Skip to parade day (needs wheels and 3 parts) |
| U | Unstuck: moves you to clear ground and brings your karosa if it's far away or stuck (press twice: you and the cart go home) |
| T | Flashlight: in your hand on foot, clipped to the steering column while riding. With a headlight fitted, T while riding works the headlight |
| H | Arrow pointing home |
| Space (riding) | Horn, once you've fitted one |
| C (riding) | Camera: behind the cart or first person from the seat |
| Backspace | Skip the whole tutorial |
| Tab | Fold or open the info panels (top left and top right). The minimap stays |
| Right mouse (riding, parade) | Hold and move the mouse to look all around |
| Esc | Pause: Resume, Controls, Settings, Save game, Unstuck, Restart, Main menu |

In the parade: W/S speed, A/D steer, Z/X crew lean, Space perform for the judges, C camera (chase, first person, high, side, front), hold right mouse to look around, mouse wheel to zoom, Esc pause. First person is the same seat view as riding in free roam: the mouse turns your head.

Soapbox Derby: sign the entry form (pick which save's karosa races), watch the rivals' runs (click or Space skips), hold W while your crew pushes, then A/D steer and S brake. C camera, Esc pause.

The music goes quiet in the pause menu and during fades to black.

## Tests

    godot --headless --import
    godot --headless --script res://tests/run_tests.gd
    godot --headless --script res://tests/parade_tests.gd
    godot --headless --script res://tests/layout_tests.gd
    godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

## Credits

Fonts in `assets/fonts`: Luckiest Guy and Permanent Marker (Apache License 2.0), Fredoka (SIL Open Font License 1.1). Licence files are included next to the fonts.

## Where things are

- `scripts/world/town.gd`: the whole barangay map, buildings and parade route.
- `scripts/world/mesh_kit.gd`: placeholder models for scraps, carts, floats and tools.
- `scripts/world/mats.gd`: pixel-art textures made in code. Swap in painted textures here.
- `scripts/core/sfx.gd`: sound effects and music made in code. Swap in Audacity exports here.
- `scripts/world/world.gd`: first-person free roam, shops, cart driving.
- `scripts/core/keys.gd`, `scripts/core/settings.gd`: rebindable keys and saved settings.
- `scripts/parade/`: parade rules (`parade_sim.gd`), scene, crowd and rival barangay names (`rival_names.gd`).
- `scripts/world/traffic.gd`: other karosas on the streets, with right of way at crossings.
- `scripts/derby/`: Soapbox Derby rules (`derby_sim.gd`: courses, ramps, landings) and scene (`derby_run.gd`: entry form, intro, wreck).
- `data/`: chassis, scraps and synergies as `.tres` files you can edit in the Godot inspector.
