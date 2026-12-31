# Karosa: handoff for a new session

## Start here
Continue my game **Karosa** (`Patrickuunn/Karosa`, branch `main`). Read this, the other files in `.kiro/steering/` and the code before changing anything. Where this file and the code disagree, the code is right. Don't rebuild what exists. Ask me what to work on if I haven't said.

PR #13 is merged. Branch from `main`. No game code has changed since PR #13.

**The owner has limited tokens.** Be brief, avoid re-reading whole files, and don't start work that wasn't asked for.

Keep this file up to date at the end of every batch: what was added, the open PR, and what to playtest.

## The game
A Philippine fiesta float-parade and barangay life game. Godot 4.8 stable, GDScript only, about 15,000 lines. All art and sound are made in code. Zero budget. No AI models inside the game.

Design rules: parts snap into fixed sockets with hard caps; no freeform cutting or physics attachment; no per-prop ragdolls; breakaway props don't change collision.

## How I work
- I play on Windows and send screenshots. I'm new to Godot, so give click-by-click steps.
- I send large batches. Build everything in them.
- I merge the pull requests myself, then download https://github.com/Patrickuunn/Karosa/archive/refs/heads/main.zip
- Keep the current blocky look (`.kiro/steering/art-style.md`).

## What's in the game
- **Menu:** Singleplayer (list of saves with Continue and Delete; new game asks 2 to 7 days and whether to play the tutorial), Soapbox Derby (unlocks when the default save has a parade-ready karosa), Controls, Settings (brightness, mouse, music volume, night scares, fullscreen), Codes (`KarosaSaDavao` = PHP 500, once per save). Multiplayer is locked. Autosave and a Save game button.
- **Saves:** slot 0 is the default save (`save.json`), never deletable; extra slots `save_1.json` to `save_7.json` can be deleted. Max 8.
- **First day:** you wake up in bed; optional tutorial tour of every place (left-click next, Backspace skips).
- **World:** first-person barangay and provincial road, shops (junk, Fiesta Supply, flowers, tires with a gear rack), vulcanizing, barangay hall permit window (the **karosa permit**, never "trisikad"; fee PHP 100 to 200) and requests board, Aling Pacing's delivery depot (south road), night market (east road), repair stall at home, savings board, junk hills, minimap with time-of-day colours, people who chat and say "excuse me po", day and night music, night scares (White Lady, Kapre, Manananggal).
- **Cart:** 32 sockets (decorations incl. 4 roof corners, walls and roof, mirrors, 4 flower boxes), a fixed delivery basket behind the seat, fixie gears (4 levels), chassis extension, wheels and rims, tire pressure and punctures, horn, three steering wheels, e-bike motor with solar panel, seal kit and waterproof parts, visible rider with fixed-gear pedals, first and third person.
- **Money:** recyclables and old things sold to Mang Berto (with confirmation), scrap pile at PHP 6 per kg, parade prizes, karosa passengers (permit, sofa, route line, fares), deliveries, daily requests, flood rescue (can decline), repair stall queue, night market on fiesta nights. Savings goals: bigger garage (PHP 1500), roofed float chassis (PHP 3000).
- **HUD:** Tab folds the top-left and top-right info panels to one line; the minimap stays and is square.
- **Storage shelf** in the house: 6 slots, upgrades to 10/15/20 (PHP 150/300/500). Stored parts show on the shelf.
- **Horns:** torotot (no battery), electric and jeepney horns need a Karosa Battery.
- **Curfew:** street pass-out randomly loses everything or only the most valuable thing; tanod: warning, then PHP 50 to 250 fines, reset each fiesta; can't pay = they keep your most valuable thing.
- **Flashlight (T):** held in your left hand on foot (the beam comes from its lens), clipped to the steering column while riding. Batteries from Fiesta Supply.
- **Weather and time:** rain, storms, lingering floods, neck-deep danger floods, road mud, short and long brownouts, curfew and tanod, no-curfew nights with dizziness.
- **Shops** restock daily with limited counts.
- **Parade:** five camera views (first person matches free roam), right-drag orbit, wheel zoom, judges, rivals, crowd. The cart's condition, flats and gears carry over; potholes can puncture; flats come home. Each fiesta picks a route (3 in `Town.ROUTES`), time of day and weather (`ParadeRun.pick_twist`, seeded by season). Rain: umbrellas and slick streets. Flood: everyone slower, a float ahead may stall and turn see-through so you can pass, non-waterproof motors drown. Rivals get bigger floats and scores per parade win (`parade_wins`, cap 6).
- **Soapbox Derby:** downhill time trial with the default save's karosa vs three rivals; best time in settings.
- **Fixes in PR #12 (merged):** getting off or pressing Unstuck on the provincial road no longer sends you home (an old bound only allowed the barangay); Unstuck brings the cart if it's far or stuck; the map edge is clamped; falling through sends you to your last safe spot; music pauses in menus and fades.
- Every item and where to get it: `docs/ITEMS.md`. Controls: `README.md`.

## Code map
| Path | Contents |
|---|---|
| `scripts/world/world.gd` | Free roam, driving, shops, prompts, floods, saving. Very large |
| `scripts/world/town.gd` | Map, buildings, hills, parade route, spawn spots |
| `scripts/world/mesh_kit.gd` | All models, cart, rider posing |
| `scripts/world/workshop.gd` | Rules and save data (no rendering) |
| `scripts/world/passengers.gd`, `popups.gd` | Karosa jobs and routes; permit, selling, board, rescue and savings forms |
| `scripts/world/deliveries.gd`, `requests.gd`, `rescue.gd`, `repairs.gd`, `night_market.gd` | Side jobs |
| `scripts/world/tutorial.gd` | First-day tour |
| `scripts/derby/` | Soapbox Derby rules and scene |
| `scripts/world/weather.gd`, `day_night.gd`, `scares.gd` | Rain, flood, mud, sky, night scares |
| `scripts/world/hud.gd`, `catalog.gd` | HUD and maps, item lists and daily stock |
| `scripts/parade/` | Parade rules, scene, crowd |
| `scripts/core/` | Save slots, settings, keys, codes, sounds and music, fonts |
| `data/` | Chassis, items, synergies (`.tres`) |

## Testing
```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/parade_tests.gd
godot --headless --script res://tests/layout_tests.gd
godot --headless --fixed-fps 60 --script res://tests/world_tests.gd
```
All four passed with 0 debugger warnings at PR #13 (run_tests 235 checks, parade 24, layout 49, world 187).

## Sandbox notes
- Godot isn't preinstalled. Download `Godot_v4.8-stable_linux.x86_64.zip` from the `godotengine/godot` release `4.8-stable` with `gh api` (header `Accept: application/octet-stream`) into `/projects/sandbox/.tools/`. Set `HOME=/projects/sandbox/.tools/home`.
- Run `godot --headless --check-only --script res://path.gd` on changed scripts first. A parse error makes `world_tests.gd` hang.
- Run long tests in the foreground with `timeout 280`. Background processes get killed. `/tmp` doesn't persist.
- Headless Godot doesn't print GDScript warnings. Listen on 127.0.0.1:6007, run with `--remote-debug tcp://127.0.0.1:6007`, and read the warning strings it sends.
- `gh pr` commands fail; use `gh api` REST. If `git push` fails on sign-in, retry once.
- The assistant cannot see the game. Visual checks need my screenshots.

## Not built yet
- Suspension system (requested for later).
- Traffic (moving jeepneys, tricycles, motorcycles that stop for people).
- Narrow alleyways in Barangay Karosa.
- Multiplayer, accounts, the other parade modes. Derby is a first version (one course).
- Tipping, bent axles, misaligned wheels.
- itch.io web export (never tested).
- Real art, voice and music recordings.

## To playtest
From PR #13: the karosa permit wording; the flashlight in your hand (T) and on the steering column; Tab folding the panels and the square minimap; the storage shelf; the torotot and battery horns; tanod fines and street theft; parade routes, night parades, rain with umbrellas, floods with a stalled see-through float; tougher rivals after a win.

From PR #12: out of bounds on the provincial road (G and Unstuck), the tutorial and waking up in bed, deliveries (do things fall off too often?), the requests board, a flood rescue, the repair queue, a night market night, the garage and float chassis, gears, flower boxes and roof corners, the parade with a flat tire, save slots and Delete, Codes, the Soapbox Derby (is it fun? too easy?).

## Next up (agreed order, not started)
1. Balance the money (the owner had PHP 1747 on day 2 of 3).
2. Graphics settings.
3. Fiesta career and festival maps.
4. Character redesign, derby rework, karosa naming.
5. Multiplayer last, because every later feature must also work online.

## Latest requests (not built)
- **Festival maps:** research the float parades, build replicas of places and routes, choose the map before playing (singleplayer and multiplayer), with every shop and mechanic present.
- **Derby:** randomized maps, obstacles and challenges, good looking. Fast crashes or falls off a ramp can shake loose props off (ragdoll-like) even without a broken axle or flat; the fallen props are found in that karosa's save.
- **Choose which save's karosa to race** on the paper form before the derby.
- **Name your karosa** somewhere in the map; the name is permanent.
- **Characters:** less blocky but not realistic or human-like; unique and animated. They currently look like Paint the Town Red.

## Decisions and recommendations
- **Maps (assistant's call):** keep the home barangay for the whole playthrough (building, shops, jobs). Use the chosen festival map for the parade and derby only. Rebuilding every shop in every town multiplies the work and testing. Later option: a small fiesta plaza per town with a few stalls.
- **"Exact" replicas:** aim for recognisable, not exact: real street names, route shape and two or three landmarks per town, in the game's style. Street layouts from OpenStreetMap need attribution (ODbL). Avoid sponsor logos and official festival mascots.
- **Characters (suggestion):** a "carved wooden santo / vinyl toy" look: rounded blocks, bigger head, stubby limbs, painted faces that blink and change expression, squash-and-stretch animation. Make one test character for approval first. This relaxes `art-style.md` for characters only.
- **Falling props** conflicts with the design rule "no per-prop ragdolls". Do a scripted tumble (no physics joints, no collision change), which gives the same look. Today the derby never changes a save; this will.

## Float parade research (web, not exhaustive: there is no complete list)
| Festival | Where | When | Map idea / known route |
|---|---|---|---|
| Panagbenga | Baguio | Feb (grand float parade late Feb / early Mar) | Flower floats; Session Road, Harrison Road |
| Kadayawan (Pamulak) | Davao City | Aug | Floral floats; C.M. Recto, Rizal, San Pedro streets |
| MassKara | Bacolod | Oct | Electric float parade at night, masks |
| Sinulog | Cebu City | Third Sunday of Jan | Street dancing and floats; verify route |
| Dinagyang / Ati-Atihan | Iloilo / Kalibo | Jan | Mainly dancing; verify floats |
| Pahiyas | Lucban, Quezon | May | Harvest-decorated houses, kiping |
| Higantes | Angono, Rizal | Nov | Giant papier-mache figures |
| Giant Lantern | San Fernando, Pampanga | Dec | Giant parol; night theme |
| Penafrancia | Naga | Sep | Religious procession; treat respectfully or skip |

Sources: https://pia.gov.ph/news/mindanao/dr/thousands-witness-kadayawans-indak-indak-and-pamulak-festivities/ , https://www.gmanetwork.com/regionaltv/features/113156/panagbenga-2026-draws-crowds-to-baguio-streets/story/ , https://suroy.ph/cultural-festivals-philippines/ . Verify dates and routes again before building a map. Suggested first maps: Baguio, Bacolod, Davao.

## Conversation so far
1. Original brief and big batch: out-of-bounds fix, unstuck with cart, music, parade damage and first person, permit fee, codes, gears, derby, save slots, side jobs, savings goals, tutorial, bug sweep. Built in PR #12.
2. Karosa permit rename, visible flashlight, this steering handoff. PR #13.
3. Foldable panels and square map, storage shelf, tanod fines, horns, parade twists and tougher rivals, random street theft. PR #13.
4. Asked (no changes) about graphics, ideas and multiplayer. The full answer is below.
5. Asked (no changes) for this compilation, parade maps, derby rework, naming, characters.

## Ideas
- Declined: cart ads.
- Offered, not chosen yet: reputation and tips.

## Past batches (newest first)
- PR #13: trisikad renamed to karosa permit; a visible flashlight; foldable HUD panels and a square minimap; storage shelf; torotot and karosa battery; tanod fines and random street theft; parade route, time and weather twists, stalled see-through floats, tougher rivals after wins.
- PR #12: out-of-bounds teleport fix, Unstuck brings the cart, music pauses, parade keeps damage and matches free-roam first person, permit fee, codes, save slots, Soapbox Derby, gears, deliveries, requests board, flood rescue, repair stall, night market, savings goals, tutorial, flower boxes.
- PR #11: permit and passengers, steering wheels, mirrors, e-bike motor, floods, mud, no-curfew nights, junk hills.

## Review basis: graphics, ideas and multiplayer (assistant's answer)

~~~~markdown
Found 10 search result(s):

[
  {
    "title": "Overview of renderers — Godot Engine (latest) documentation in English",
    "url": "https://docs.godotengine.org/en/latest/tutorials/rendering/renderers.html",
    "snippet": "The Compatibility renderer runs on the OpenGL driver. The Forward+ and Mobile renderers run on RenderingDevice, which can use Vulkan, Direct3D 12, or Metal as a rendering driver.](",
    "publishedDate": null,
    "id": "1",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Internal rendering architecture — Godot Engine (4.4) documentation in English",
    "url": "https://docs.godotengine.org/en/4.4/contributing/development/core_and_modules/internal_rendering_architecture.html",
    "snippet": "Godot's renderers are built entirely on OpenGL and RenderingDevice, which is our abstraction over Vulkan/Direct3D 12/Metal.\nRendering methods\nForward+\nThis is a forward renderer that uses a clustered approach to lighting.\nClustered lighting uses a compute shader to group lights into a 3D frustum aligned grid. Then, at render time, pixels can lookup what lights affect the grid cell they are in and only run light calculations for lights that might affect that pixel.",
    "publishedDate": null,
    "id": "2",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Internal rendering architecture — Godot Engine (4.2) documentation in English",
    "url": "https://docs.godotengine.org/en/4.2/contributing/development/core_and_modules/internal_rendering_architecture.html",
    "snippet": "Clustered lighting uses a compute shader to group lights into a 3D frustum aligned grid. Then, at render time, pixels can lookup what lights affect the grid cell they are in and only run light calculations for lights that might affect that pixel.",
    "publishedDate": null,
    "id": "3",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Internal rendering architecture — Godot Engine (4.3) documentation in English",
    "url": "https://docs.godotengine.org/en/4.3/contributing/development/core_and_modules/internal_rendering_architecture.html",
    "snippet": "Mobile GPUs have a very different architecture compared to desktop GPUs due to their unique constraints around battery usage, heat, and overall bandwidth limitations of reading and writing data. Compute shaders also have very limited support or aren't supported at all.",
    "publishedDate": null,
    "id": "4",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "https://raw.githubusercontent.com/jame581/GodotPrompter/HEAD/skills/rendering-pipeline/SKILL.md",
    "url": "https://raw.githubusercontent.com/jame581/GodotPrompter/HEAD/skills/rendering-pipeline/SKILL.md",
    "snippet": "Project-level rendering decisions: which renderer runs where, how the lighting is built for it, how edges are smoothed, what resolution 3D renders at, and how to measure the result. All examples target Godot 4.3+ with no deprecated APIs. GDScript is shown first, then C#.\nThis skill picks the strategy; **3d-essentials** holds the per-node recipes (materials, light properties, GI setup, fog, decals).\n> **Related skills:** **3d-essentials** for materials, lights, environment and GI node setup, **2d-essentials** for 2D lights and shadows, **shader-basics** for post-processing, compositor effects and the Shader Baker, **godot-optimization** for profiling CPU/GPU bottlenecks, **web-export** for the Compatibility-only browser target.\n---\n## 1. Pick the Renderer First\nThe renderer decides which lighting features exist at all, so choose it before building the look.\n| Renderer | `rendering_method` | Use for | Missing compared to Forward+ |\n|---|---|---|---|\n| **Forward+** | `forward_plus` | Desktop and console, high-end visuals | —",
    "publishedDate": null,
    "id": "5",
    "domain": "raw.githubusercontent.com",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Is Godot Good for 3D? What Godot 4.8 Can Do (2026)",
    "url": "https://godotawesome.com/is-godot-good-for-3d/",
    "snippet": "No. Mobile and Compatibility do not support SDFGI, VoxelGI or volumetric fog.",
    "publishedDate": 1797206400000,
    "id": "6",
    "domain": "godotawesome.com",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Godot 3d Rendering (Grade A) - Claude Skill",
    "url": "https://www.skillsdirectory.com/skills/el4cteo-godot-3d-rendering",
    "snippet": "3D look in Godot 4.7 - renderer choice (Forward+/Mobile/Compatibility matrix), Environment (AgX, glow, fog, SSAO/SSR/SDFGI), lights incl. AreaLight3D, GI (SDFGI, VoxelGI, LightmapGI), HDR output, materials, glTF/Blender import suffixes, LOD and occlusion culling.",
    "publishedDate": 1795302065000,
    "id": "7",
    "domain": "skillsdirectory.com",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "Volumetric fog and fog volumes — Dokumentacja Godot Engine (4.x) w języku polskim",
    "url": "https://docs.godotengine.org/pl/4.x/tutorials/3d/volumetric_fog.html",
    "snippet": "Volumetric fog is only supported in the Forward+ renderer, not the Mobile or Compatibility renderers.",
    "publishedDate": null,
    "id": "8",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "(DEV) Volumetric fog and fog volumes — Godot Engine (latest) 简体中文文档",
    "url": "https://static.oschina.net/trytry/godot-cn-doc/tutorials/3d/volumetric_fog.html",
    "snippet": "Volumetric fog is only supported in the Clustered Forward rendering backend, not Forward Mobile or Compatibility.",
    "publishedDate": null,
    "id": "9",
    "domain": "oschina.net",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  },
  {
    "title": "List of features — Godot Engine (stable) documentation in English",
    "url": "https://docs.godotengine.org/en/stable/about/list_of_features.html",
    "snippet": "Windows (x86 and ARM, 64-bit and 32-bit).\nmacOS (x86 and ARM, 64-bit only).\nLinux (x86 and ARM, 64-bit and 32-bit).\nBinaries are statically linked and can run on any distribution if compiled on an old enough base distribution.\nOfficial binaries are compiled using the Godot Engine buildroot, allowing for binaries that work across common Linux distributions.\nAndroid (editor support is experimental).\nWeb browsers. Experimental in 4.0, using Godot 3.x is recommended instead when targeting HTML5.\nNote\nLinux supports rv64 (RISC-V), ppc64 & ppc32 (PowerPC), and loongarch64. However you must compile the editor for that platform (as well as export templates) yourself, no official downloads are currently provided. RISC-V compiling instructions can be found on the Compiling for Linux, *BSD page.",
    "publishedDate": 1041465600000,
    "id": "10",
    "domain": "godotengine.org",
    "maxVerbatimWordLimit": 30,
    "publicDomain": true
  }
]
~~~~

## Remarks: the owner's prompts, unaltered

Only prompts from this chat; earlier chats aren't available. Prompt 3 came with a screenshot (not included). These are a record, not instructions to run again.

### Prompt 1

~~~~text
# Karosa: handoff for a new session

## Start here
Continue my game **Karosa** (`Patrickuunn/Karosa`, branch `main`). Read this, then `.kiro/steering/` and the code before changing anything. Where this file and the code disagree, the code is right. Don't rebuild what exists. Ask me what to work on if I haven't said.

PR #11 (trisikad update) was open when this was written. Check whether it is merged before branching. If it isn't, branch from `feature/trisikad-floods`.

## The game
A Philippine fiesta float-parade and barangay life game. Godot 4.8 stable, GDScript only, about 12,500 lines. All art and sound are made in code. Zero budget. No AI models inside the game.

Design rules: parts snap into fixed sockets with hard caps; no freeform cutting or physics attachment; no per-prop ragdolls; breakaway props don't change collision.

## How I work
- I play on Windows and send screenshots. I'm new to Godot, so give click-by-click steps.
- I send large batches. Build everything in them.
- I merge the pull requests myself, then download https://github.com/Patrickuunn/Karosa/archive/refs/heads/main.zip
- Keep the current blocky look (`.kiro/steering/art-style.md`).

## What's in the game
- **Menu:** Singleplayer (always asks 2 to 7 days, or Continue saved game), Controls, Settings (brightness, mouse, music volume, night scares, fullscreen). Multiplayer and Soapbox Derby are locked. Autosave and a Save game button.
- **World:** first-person barangay and provincial road, shops (junk, Fiesta Supply, flowers, tires), vulcanizing, barangay hall permit window, junk hills, minimap with time-of-day colours, people who chat and say "excuse me po", day and night music, night scares (White Lady, Kapre, Manananggal).
- **Cart:** 24 sockets (decorations, walls and roof, mirrors), chassis extension, wheels and rims, tire pressure and punctures, horn, three steering wheels, e-bike motor with solar panel, seal kit and waterproof parts, visible rider with fixed-gear pedals, first and third person.
- **Money:** recyclables and old things sold to Mang Berto (with confirmation), scrap pile at PHP 6 per kg, parade prizes, trisikad passengers (permit, sofa, route line, fares).
- **Weather and time:** rain, storms, lingering floods, neck-deep danger floods, road mud, short and long brownouts, curfew and tanod, no-curfew nights with dizziness.
- **Shops** restock daily with limited counts.
- **Parade:** five camera views, right-drag orbit, wheel zoom, judges, rivals, crowd.
- Every item and where to get it: `docs/ITEMS.md`. Controls: `README.md`.

## Code map
| Path | Contents |
|---|---|
| `scripts/world/world.gd` | Free roam, driving, shops, prompts, floods, saving. Very large |
| `scripts/world/town.gd` | Map, buildings, hills, parade route, spawn spots |
| `scripts/world/mesh_kit.gd` | All models, cart, rider posing |
| `scripts/world/workshop.gd` | Rules and save data (no rendering) |
| `scripts/world/passengers.gd`, `popups.gd` | Trisikad jobs and routes, permit and selling forms |
| `scripts/world/weather.gd`, `day_night.gd`, `scares.gd` | Rain, flood, mud, sky, night scares |
| `scripts/world/hud.gd`, `catalog.gd` | HUD and maps, item lists and daily stock |
| `scripts/parade/` | Parade rules, scene, crowd |
| `scripts/core/` | Save, settings, keys, sounds and music, fonts |
| `data/` | Chassis, items, synergies (`.tres`) |

## Testing
```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/parade_tests.gd
godot --headless --script res://tests/layout_tests.gd
godot --headless --fixed-fps 60 --script res://tests/world_tests.gd
```
All four passed with 0 debugger warnings at PR #11.

## Sandbox notes
- Godot isn't preinstalled. Download `Godot_v4.8-stable_linux.x86_64.zip` from the `godotengine/godot` release `4.8-stable` with `gh api` (header `Accept: application/octet-stream`) into `/projects/sandbox/.tools/`. Set `HOME=/projects/sandbox/.tools/home`.
- Run `godot --headless --check-only --script res://path.gd` on changed scripts first. A parse error makes `world_tests.gd` hang.
- Run long tests in the foreground with `timeout 280`. Background processes get killed. `/tmp` doesn't persist.
- Headless Godot doesn't print GDScript warnings. Listen on 127.0.0.1:6007, run with `--remote-debug tcp://127.0.0.1:6007`, and read the warning strings it sends.
- `gh pr` commands fail; use `gh api` REST. If `git push` fails on sign-in, retry once.
- The assistant cannot see the game. Visual checks need my screenshots.

## Not built yet
- Suspension system (requested for later).
- Traffic (moving jeepneys, tricycles, motorcycles that stop for people).
- Narrow alleyways in Barangay Karosa.
- Soapbox Derby, multiplayer, accounts, the other parade modes.
- Tipping, bent axles, misaligned wheels.
- itch.io web export (never tested).
- Real art, voice and music recordings.

## To playtest from PR #11
Permit and passengers (are fares fair?), steering wheel in first person, mirrors, e-bike motor, potholes, deep floods, mud, a no-curfew night, the junk hills.

## Ideas I was offered but haven't chosen
Delivery jobs, a daily requests board, flood rescue, cart ads, repair side jobs, a night market stall, reputation and tips, a savings goal (bigger garage or float chassis), a first-day tutorial. Suggested first: delivery jobs and the requests board.

My prompt:

can you fix the issue where when i went out of bounds i got teleported back to home randomly out of nowhere without the karosa when i went out of the map and when i pressed g to dismount, and when i pressed unstuck the car is still not there with me, can you have the unstuck button so that if the car is not with me i can teleport the car back to me somehow? and prevent that teleport from me from bugging also?

also when i pause the game the music is still playing in the background, can we have the music off during the transitions? and the pause menu also?

also can we have the same camera setup in the first person view in the parade from the camera setup when you build the karosa and use it? and have the character like the player still in the cart and the steering wheel and everything also? also if the karosa has encountered a flat or is damaged, keep it that way and have the same mechanics for the parade like that, so the player has to manage the parade with the flat tire and such of the karosa or the condition which makes it tougher

also when filing for a request to be able to pickup passengers, can you add that there would be a fee for it which would be like 100 to 200 plus or something? as a trade off for this, can we add a code tab in the main menu and have a portion where people can input codes, and the code i want that would work as an input now is "KarosaSaDavao" which grants the player 500 php in game money, and for people who try to input random codes it would prompt as wrong code or for expired codes in the future, it would be expired code and such what what

also can we have a way where we can upgrade the gear ratio for our karosa like in fixie there are gear ratios, and if we upgrade we can gradually increase our speed to make way for faster navigation?

also i wonder how is the soapbox derby mode currently, i recently said that I want it to be open if the player has an already saved game file with a karosa in it present with the minimum limit for the parade to start, and this saved game would be the default save, and this default save can never be deleted, while the next incoming saves when the user decides to have a new game, those have an option to delete just in case there would be someone who wants to have many saved games which might crash the game, which in hindsight there should be a way to be able to delete it.


1. Delivery jobs: carry ice, water jugs or rice sacks for the sari-sari stores, paid more if nothing falls off.
2. Daily requests board at the barangay hall, such as "bring 3 kg of aluminum" or "find a capiz window".
3. Flood rescue: ferry stranded neighbours during storms for a high fare and some risk.
4. Cart ads: shops pay you to carry their tarpaulin around town.
5. Repair side jobs at your saw bench for neighbours' broken chairs and fans.
6. Night market stall on no-curfew nights to sell things you've painted.

i like these ideas for suggestions, but do number 1 as a priority and have the items in a large basket found in the middle behind the driver seat, as a trade of the cart should have an option that it could be enclosed and items can be stacked on the roof for design like flowers and such and some flowers can be planted in the sides also if you want the karosa to be fully floral, number 2, could add that which resets every day, add number 3, but have the option to decline if you dont want to, ignore number 4, i like the idea for number 5, but have a small and mini stall in the house where certain people can wait with their broken chairs and fans and some people randomized in number also to queue up in the sidewalk as a line, and add number 6 but the night market stall should be located elsewhere like somewhere that there are no stuffs around yet, i want to balance out the usage of the map

lets add A money goal, such as a bigger garage or a roofed float chassis, so savings have a purpose, and also a Short tutorial for our first day, since the game now has many systems, and have an option to skip tutorial, in the tutorial every shop should be introduced, and what you can do, and every left click of the mouse skips that certain portion, but a keyboard key bind idk yet would be the overall skip for the tutorial, and the player wakes up in the bed of his house first thing of the game


can you check for any more bugs, and take your time by checking every single one like each and every single function that the player can do, especially when driving, and limit test the game also and fix all the bugs and what is necessary?
~~~~

### Prompt 2

~~~~text
i love the overall mechanics of the game so far, but can you change the instead of trisikad permit it would be karosa permit? so change trisikad to karosa, and have an actual flashlight on the hand when you press T for flashlight, and not just the flashlight working so it will look visually correct

after this, can you create a handoff markdown steering file for me to continue the chat and conversation to the next and new conversation?
~~~~

### Prompt 3

~~~~text
there should be a way where we can minimize these menus in the top right and the top left excluding the map only, but have the map as square and not rectangle

also have a inventory chest option or like a shelf in the house of the player where they can store their unused part there instead of it laying all around in the floor and should be limited by slots, and be on an upgrade basis to expand more slots

also, the game should have a penalty system if you get caught by the tanod which increases over time after a warning but have it probably max of 200 plus pesos or what what, since there are many ways to earn money now

also, add a torotot as a horn for the karosa, and the other horn would only work if the karosa has a battery already attached to it

also since we are upgrading our karosa over time, when we click the take and proceed button if we won, can we maximize so that the next competition the other karosa on the parade are much more improved so we could have a better and tougher competition? and also add different twists in the parade portion like maybe change the routes randomized, also the weather and what cycle is it if its in day or afternoon or night, and if its raining, have the people cheering in the background with umbrellas, and if its flooding, have all the karosa struggle to move, and some with no waterproof motor, if they decide to die over time, we should always have a way to get around them, or maybe make them invisible for some time so we can pass through them, i love the parade, but through my ideas i think im slowly turning it into mario kart, or i dont know, but i love all of it, from graphics, to mechanics, and such

can you also change that if you pass out in the street it is randomized that sometimes you lose all of your stuffs, and there are also times that you lose only the most valuable one, and keep the rest
~~~~

### Prompt 4

~~~~text
I have a question, and through this question i want you to not make any changes yet, what do you think, should i keep the low poly graphics of the game in terms of the character? or should we add nicer graphics shader for higher graphics looking setting? i am thinking of adding low to high graphics ranging on the performance of the device, while our current graphics now is at low and there would be better graphics for medium and even better for high

also what are more suggestions and improvements you can think of my game? and maybe more game modes or what what we can add in floats in general like to make the game playable in a longer day scale without it being and making it feel boring and such or you can complete the game in a day, give me all your best suggestions and ideas

also, what do we need for the multiplayer mode, wherein people can connect with each other through a server by a room and they can all play with the same game file and interact with everything? i expect a lot of bugs in multiplayer and a lot of things to break so we should prepare for the worst for that
~~~~

### Prompt 5

~~~~text
perfect, store all that in memory and have it ready in the steering handoff file for later, since i have limited tokens here, this would be my review basis 

I have some more ideas to add:

Do you know all the places in the philippines that has float parades? can you research more about them?

and after that, how about we have replicas of the places like the exact places and routes where the float parades occurs? and have the option to choose maps before playing like when you play in singleplayer or in multiplayer? i am confused however if i should have that map available only when the parade starts or i will use that map for the whole playthrough like when you build the karosa and such, you decide which is better, if we use the map for the parade like this one i suggested in this prompt, we have to incorporate all the shops and mechanics of it with different positions on which where it may fit on different maps, and we have to alter some other buildings or places for that purpose which should be not that noticeable, so there will still be junkshop, and everything still present in every map

the soapbox derby map should also change along with the obstacles and the challenges with it, they should be randomized though, and it should look nice, there should be that if the karosa goes so fast and crashes or falls of the ramp fast, but not suffer a broken axle or a flat tire, the loose props of the karosa would fall down itself like a ragdoll, and have these things found in the save where the karosa is located.

because we have many saves, we should have the option to pick which karosa we use for the soapbox derby, before we begin, so that should be present in the paper where we get to choose which karosa we use, there should be an option to name your karosa somewhere in the map, and that would be the permanent name of the karosa

i love the character models of how low poly it is and blocky, but can we somehow improve them and make them less blocky but also not realistic like they are very human like, i saw many games already that focus on making the characters look so human like but animated still, and i want to be unique, currently the characters look okay and look like the characters i would see in paint the town red


for this whole prompt, dont make any changes yet, can you compile all of our whole conversation so far, and also compile all of the prompts i made here and the prompts earlier, dont alter them, copy them and add them to the remarks section of the steering handoff file, generate me all of this in the steering file and submit me a ready to be copied steering file here, i only have 15 remaining tokens, use tokens wisely while maintaining doing your best.
~~~~
