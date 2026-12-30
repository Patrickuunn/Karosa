# Karosa Roadmap

Status as of the barangay overhaul.

## Built and tested

- Main menu with Singleplayer. Multiplayer and Soapbox Derby are shown but locked.
- Barangay Karosa: a 200 m map with nine blocks, houses, sari-sari stores, karinderya, panaderya, junk shop, vulcanizing shop, barangay hall, chapel, basketball court, graffiti walls, jeepneys, tricycles, potholes, lampposts and tangled wires.
- First-person scavenging with a 5-slot backpack and a "backpack full" warning.
- Saw bench, six paint colours and hand-drill attachment, each with an animation and sound.
- 12 mount points on the cart with a ghost preview. Each spot has weight and type limits.
- Removable bicycle wheels and a tricycle-wheel upgrade from the vulcanizing shop.
- Day and night cycle with lit windows and street lamps, a 21:00 warning, curfew and three days to the fiesta.
- Parade on the barangay streets: steering, corners, potholes, crosswinds, a convoy of rival floats, a marching band, about 400 cheering spectators, three judges' stands and a results ranking.
- Sounds and music are generated in code.
- Money: sell bote, bakal and plastik at the junk shop; buy parts at the junk shop, Fiesta Supply and the Dangwa Flower Shop; prize money after each parade.
- Float body shell that encloses the cart like a festival float.
- Cart condition with a damage indicator; repair at the saw bench.
- Bicycle-model cart steering, rolling and steering wheels, gentle deck lean (no tipping), crashes, potholes, manholes and rough patches in free roam.
- People fall over when hit; chickens scatter.
- Rebindable keys, key-binds overlay, brightness setting, Unstuck, and Restart with confirmation (singleplayer only).
- Minimap and big map with live position.
- Pedestrian crossings, gutters with drain grates, an open kanal with footbridges, and signboards for every sign.
- Choose 2 to 7 days before the parade.
- A sako for recyclables sold by weight and condition (plastic, glass, tin, aluminum, bakal, karton), and a fuller junk yard.
- A wider map: a winding provincial road with houses, lamps, potholes and steel road plates, joined to the barangay by four roads with welcome arches.
- Curfew: pass out on the street and lose your things, or get caught by a tanod and wake at the outpost.
- Brownouts, a flashlight with batteries, and an arrow pointing home.
- Solid people who stop for you, fall over with an "aww" when hit, and soft murmuring nearby.
- Save slots (default save plus up to 7 deletable ones), gift codes, a first-day tutorial.
- Side jobs: deliveries, a daily requests board, flood rescue, a repair stall, a night market. Savings goals: a bigger garage and a roofed float chassis.
- Fixie gear upgrades, flower boxes and roof corner spots, a delivery basket.
- The parade keeps the cart's condition, flats and gears.
- Soapbox Derby, first version: a downhill time trial with the default save's karosa.
- Tests: `run_tests`, `parade_tests`, `layout_tests` and `world_tests`.

## Not built yet

| Area | Next step |
|---|---|
| Traffic | Jeepneys, tricycles and motorcycles on the streets that stop for pedestrians, including some worn-out ones |
| Rain and street flooding | Rain particles, wet-road grip, puddles that rise near the kanal and drains |
| Recorded voices | Replace the synthesised crowd chatter with Audacity recordings of Tagalog chatter, tindera calls and cheers |
| Ultra-realistic cart damage | Flat tyres, bent axles and misaligned wheels that pull the steering, and tipping over only when something breaks |
| Real art | Replace `MeshKit` models with Blender or Blockbench `.glb` files and `Mats` textures with painted ones |
| Real audio | Replace `Sfx` sounds with Audacity exports |
| Soapbox derby | More courses, a two-player race, ramps |
| Judges' roast and photo mode | Async showcase from the brief |
| Local multiplayer | Split-screen or pass-and-play after single-player feels good. No restart option there |
| Accounts | Sign up and log in, after multiplayer works. Needs a hosted backend |
| itch.io build | Web export (the renderer is already GL Compatibility) |

## Suggested order

1. Playtest and tune the parade (difficulty knobs are at the top of `parade_sim.gd`).
2. Save files and an itch.io web build.
3. Replace placeholder art and audio.
4. Soapbox derby.
5. Local multiplayer.
6. Accounts, after multiplayer works.

## Model guide

| Task | Model tier |
|---|---|
| Architecture, state machines, physics decisions | Strongest reasoning model (Opus-class) |
| Building features from a settled plan | Mid-tier coding model (Sonnet-class) |
| Data files, scene stubs, number tuning | Fast model (Haiku-class) |
| Reviewing a finished feature | Strongest reasoning model, once per feature |

## Tools

- **Godot 4.8:** engine.
- **Blender:** 3D models, exported as `.glb` for Godot.
- **Krita or GIMP:** UI, decals, icons.
- **Audacity:** sound.
- **GitHub and itch.io:** version control and playtest builds.

## Requested for a later update

- Suspension system for the karosa: visible springs, less shake and pothole damage.
