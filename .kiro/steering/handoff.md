# Karosa: handoff for a new session

## Start here
Continue my game **Karosa** (`Patrickuunn/Karosa`, branch `main`). Read this, the other files in `.kiro/steering/` and the code before changing anything. Where this file and the code disagree, the code is right. Don't rebuild what exists. Ask me what to work on if I haven't said.

PR #13 (karosa permit, flashlight, panels, shelf, horns, curfew penalties, parade twists; branch `feature/karosa-permit-flashlight`) was open when this was written. Check whether it is merged before branching. If it isn't, branch from `feature/karosa-permit-flashlight`.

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

## Ideas
- Declined: cart ads.
- Offered, not chosen yet: reputation and tips.

## Past batches (newest first)
- PR #13: trisikad renamed to karosa permit; a visible flashlight; foldable HUD panels and a square minimap; storage shelf; torotot and karosa battery; tanod fines and random street theft; parade route, time and weather twists, stalled see-through floats, tougher rivals after wins.
- PR #12: out-of-bounds teleport fix, Unstuck brings the cart, music pauses, parade keeps damage and matches free-roam first person, permit fee, codes, save slots, Soapbox Derby, gears, deliveries, requests board, flood rescue, repair stall, night market, savings goals, tutorial, flower boxes.
- PR #11: permit and passengers, steering wheels, mirrors, e-bike motor, floods, mud, no-curfew nights, junk hills.
