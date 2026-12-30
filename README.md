# Karosa
Karosa is a multiplayer indie game prototype inspired by Philippine festival float parades, combining a constrained scrap-build phase, a crowd-hype parade run, and a downhill soapbox derby spin-off.

## Run

Open the folder in Godot 4.8 and press the Run button. Click inside the game window so it captures the mouse.

From the main menu choose **New Game**, then pick how many days you get before the parade (2 to 7). Short deadlines spawn more scrap and rarer finds each day. **Continue** picks up your saved game. Multiplayer and Soapbox Derby are locked for now.

The game saves by itself every minute, every morning, after the parade, and when you go to the main menu or quit. Pause > **Save game** saves right away. The save is `save.json` in Godot's user folder.

Explore Barangay Karosa in first person, and the winding provincial road around it. Collect scrap, saw and paint it at your workshop, and drill it onto your cart wherever you like. Pick up plastic bottles, glass bottles, tin and aluminum cans, scrap metal and karton in your sako, and sell them by the kilo to Mang Berto at the junk shop, then spend your pesos on better parts there, at Fiesta Supply (LED lights, speakers, solar panels, a float body shell) and at the Dangwa Flower Shop. Potholes, curbs, crashes and rough roads wear down your cart; repair it at the saw bench (it costs a little). Be home by 10 PM: if you pass out on the street you lose what you carry, and a tanod may take you to the outpost. Some nights there is a brownout, so keep batteries for your flashlight.

Your cart has 15 decoration spots plus 7 wall and roof spots: drill plywood, yero, sawali, cardboard, doors or tarpaulin onto the sides, front, back and roof to box it in like a car. Take the wheels off and hold E on the cart to extend the chassis (twice, PHP 80 then 150; any bigger and it wouldn't fit the streets). The Gulong & Mags Center sells motorcycle and car wheels and rims. Tires lose air and potholes can puncture them; Mang Dado at the vulcanizing shop patches them (PHP 40) and pumps them to the right pressure (PHP 5 a tire), never more. Fit a horn from Fiesta Supply (or an old jeepney horn from the junk shop, when he has one) to honk with Space. The junk shop and the flower shop put out different goods every morning. Some days it rains; storms bring wind, lightning and knee-deep street floods.

On parade day you drive your karosa through the barangay with the other floats, past the crowd and three judges' stands. Prize money carries over to the next fiesta.

### Controls

Press **O** in game to see every key. All keys can be changed in **Controls** (main menu or pause menu). A key that is already used is refused.

| Default key | Action |
|---|---|
| WASD, Shift, Space | Walk, run, jump |
| Mouse or arrow keys | Look |
| E | Pick up, buy, sell, sleep. Hold to saw, paint, drill or repair |
| R (hold) | Unscrew the part you aim at |
| F (hold) | Take the wheels off or put them back |
| G | Ride the cart, or get off it |
| Q | Drop the held item |
| B | Put the item away (bare hands). Press its number again to do the same |
| 1-5, mouse wheel | Choose a backpack item |
| M | Big map (the minimap is always on) |
| O | Show key binds |
| P | Skip to parade day (needs wheels and 3 parts) |
| U | Unstuck (press twice to go home) |
| T | Flashlight |
| H | Arrow pointing home |
| Space (riding) | Horn, once you've fitted one |
| Esc | Pause: Resume, Controls, Settings, Save game, Unstuck, Restart, Main menu |

In the parade: W/S speed, A/D steer, Z/X crew lean, Space perform for the judges, C camera, Esc pause.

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
- `scripts/parade/`: parade rules (`parade_sim.gd`), scene, and crowd.
- `data/`: chassis, scraps and synergies as `.tres` files you can edit in the Godot inspector.
