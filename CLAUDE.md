# Karosa: project guide for Claude (Claude Code, claude.ai Projects)

This file is generated from `.kiro/steering/handoff.md` (the Kiro handoff) by `tools/make_ai_handoff.py`.
Edit the handoff, then rerun the script, so CLAUDE.md, GEMINI.md and the Kiro steering stay the same.

## Notes for this assistant
- Claude Code reads this file automatically from the repo root. In claude.ai, upload it to the Project's knowledge.
- Use the terminal tools to run Godot headless (see Testing and Sandbox notes). Use `gh` for pull requests.
- Keep answers short: the owner has a limited budget.
- The game: Godot 4.8 stable, GDScript only, art and sound made in code. Repo `Patrickuunn/Karosa`, branch from `main`, open PRs into `main`; the owner merges.
- Anything below that talks about Kiro (steering files, Kiro accounts) applies to you too: treat "the assistant" as you.

## Art style (owner-approved, keep it)

The owner approved the graphics in the PR #6 playtest and wants to keep them.

- Keep the blocky, low-poly models, pixel-art textures (`scripts/world/mats.gd`), colours, lighting and fonts.
- New content (vehicles, alleyways, rain, floats) should match this style.
- Do not restyle or move towards realism unless the owner asks.
- Fixing readability or overlap bugs is fine if the look stays the same.


## Working account (read first)
- The owner can't prompt in this chat any more. Future game changes are prompted in another Kiro account with more credits.
- That account must be a GitHub collaborator on `Patrickuunn/Karosa` (Write access). Until the owner adds it, the new session can't push.
- Branch from `main`. Open PRs against `main`. Merged PRs come from the owner.
- Keep this file short when updating it; the owner has limited tokens.

## Start here
Continue my game **Karosa** (`Patrickuunn/Karosa`, branch `main`). Read this, the other files in `.kiro/steering/` and the code before changing anything. Where this file and the code disagree, the code is right. Don't rebuild what exists. Ask me what to work on if I haven't said.

PR #19 (`feature/gp-classes-photo`: Grand Prix classes, fair speeds, pothole overtakes, smaller hitboxes, photo mode) is open. If it's merged, branch from `main`; if not, ask the owner first.

**Moving to Claude or Gemini:** `CLAUDE.md` and `GEMINI.md` in the repo root are generated from this file by `python tools/make_ai_handoff.py`. Rerun it after editing this file.

**The owner has limited tokens.** Be brief, avoid re-reading whole files, and don't start work that wasn't asked for.

Keep this file up to date at the end of every batch: what was added, the open PR, and what to playtest.

## The game
A Philippine fiesta float-parade and barangay life game. Godot 4.8 stable, GDScript only, about 20,500 lines. All art and sound are made in code. Zero budget. No AI models inside the game.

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
- **Cart:** 32 sockets (decorations incl. 4 roof corners, walls and roof, mirrors, 4 flower boxes), a fixed delivery basket behind the seat, fixie gears (4 levels), brakes (knees, then V-brakes, mechanical, hydraulic, motorcycle and car discs on the tire shop's brake rack), windshield, headlight (T while riding; battery, solar or overnight charge) and taillights that glow when braking, a longer (3 steps, E) and wider (2 steps, R) chassis with the wheels off, a bent axle (pulls right, straightened at the saw bench), the karosa's and team's permanent names (registry desk beside the permit window, painted on the cart sides, used in the parade and derby), wheels and rims, tire pressure and punctures, horn, three steering wheels, e-bike motor with solar panel, seal kit and waterproof parts, visible rider with fixed-gear pedals, first and third person.
- **Money:** recyclables and old things sold to Mang Berto (with confirmation), scrap pile at PHP 6 per kg, parade prizes, karosa passengers (permit, sofa, route line, fares), deliveries, daily requests, flood rescue (can decline), repair stall queue, night market on fiesta nights. Savings goals: bigger garage (PHP 1500), roofed float chassis (PHP 3000).
- **HUD:** Tab folds the top-left and top-right info panels to one line; the minimap stays and is square.
- **Storage shelf** in the house: 6 slots, upgrades to 10/15/20 (PHP 150/300/500). Stored parts show on the shelf.
- **Horns:** torotot (no battery), electric and jeepney horns need a Karosa Battery.
- **Curfew:** street pass-out randomly loses everything or only the most valuable thing; tanod: warning, then PHP 50 to 250 fines, reset each fiesta; can't pay = they keep your most valuable thing.
- **Flashlight (T):** held in your left hand on foot (the beam comes from its lens), clipped to the steering column while riding. Batteries from Fiesta Supply.
- **Weather and time:** rain, storms, lingering floods, neck-deep danger floods, road mud, short and long brownouts, curfew and tanod, no-curfew nights with dizziness.
- **Shops** restock daily with limited counts.
- **Parade:** five camera views (first person matches free roam), right-drag orbit, wheel zoom, judges, rivals, crowd. The cart's condition, flats and gears carry over; potholes can puncture; flats come home. Each fiesta picks a route (3 in `Town.ROUTES`), time of day and weather (`ParadeRun.pick_twist`, seeded by season). Rain: umbrellas and slick streets. Flood: everyone slower, a float ahead may stall and turn see-through so you can pass, non-waterproof motors drown. Rivals get bigger floats and scores per parade win (`parade_wins`, cap 6).
- **Soapbox Derby:** unlocks when any save has a parade-ready karosa. Entry form and waiver: pick the save's karosa and sign. Rivals' earlier runs play (click skips), the crew pushes, then a new random course each time (seeded): obstacles to swerve round, ramps and a drop with landing slopes, houses, tents and banderitas along the hill. Physics: gravity on the slope, rolling resistance, air drag, brakes from the save. Landings: hard (damage), bad (a part shakes loose in a scripted tumble, bent axle or burst tire), wreck (very hard, or bad on a bent axle) which throws the cart apart and shows the breakdown sheet. Results go to that save: condition, tires, axle; loose parts wait at the home carport (`Workshop.wreck`), glass shattered (Shattered Glass, Broken Mirror).
- **Traffic:** 6 AI karosas on the barangay grid (`traffic.gd`), right-hand lane, U-turn at street ends, one at a time through crossings (first come; together, the one on the right goes first), stop for you, your cart, people and each other, honk if you block them. Off at night and on parade day.
- **Canals:** 9 open stretches of roadside canal (missing grates) on the barangay streets; a wheel in one jolts the cart to a stop, damages it, may pop a tire or knock a part off. On foot you splash and slow down.
- **Rival names:** made-up barangay names each fiesta and derby (`rival_names.gd`).
- **Maps (PR #16):** chosen on the new-game screen, saved as `map_id`: Barangay Karosa, Baguio (Panagbenga), Bacolod (MassKara), Davao (Kadayawan). Same street grid and positions on all (every shop and job works); real street names, parade start/finish signs, landmarks (Burnham lake, Baguio Cathedral; Public Plaza bandstand, San Sebastian; People's Park durian dome, San Pedro Cathedral; Mt. Apo, Kanlaon), trees (pines), fields, fog, festival decorations along the route. `maps.gd`, landmarks at the end of `town.gd`.
- **Graphics (PR #16):** Settings > Graphics quality, Low (original) / Medium / High: MSAA, shadow distance and splits, ACES tonemap, saturation, contrast, bloom, rounder meshes (`Graphics.sides`), anisotropic textures, wet roads, more rain, post-process shader (`shaders/post_fx.gdshader`, CanvasLayer -1). Compatibility renderer kept.
- **Multiplayer beta (PR #16):** `scripts/net/net.gd`, ENet LAN, port 24680, 4 players, host's save is the world. Shared karosa build (`Net.cart_dict`/`apply_cart`), one driver, 4 seats, separate money with gifts, bedtime vote, clock and pickups synced, outfits, races. Guests don't save. Lobby in the main menu.
- **Karosa Grand Prix (PR #16):** `scripts/race/`: lap races on 3 street circuits of any map, AI rivals and network racers, hazards, random weather, prizes into the save, the winner's celebration (also in the derby).
- **Clothes (PR #16):** Ukay-ukay in the plaza block, 8 random pieces a day (`wardrobe.gd`), worn by your rider and avatar; people remodelled (rounded head, eyes, hair, hands, outfits).
- **Derby upgrades (PR #16):** intro wheels spin, cutscene music, rain and time of day, course dressed per map, potholes and broken road, random parts rattling loose above 45 km/h, every tire can burst, front/rear axle, suspension bounce, trophy and fireworks.
- **Traffic upgrades (PR #16):** own horns (torotot too), back up and U-turn out of jams, leave the road beyond 95 m and come back 45-80 m away out of the camera's view.
- **Animals (PR #16):** chickens and dogs are solid: they keep out of each other, people, walls, items and carts.
- **PR #17:** Grand Prix pause menu (Esc or the touch II button; multiplayer doesn't pause the tree); Grand Prix first person hides your head, mouse/touch look, steering wheel and front wheels turn. Cutscene cues now hold the background music (`Sfx.cue` holds "cue", `stop_cue` releases). Touch controls: autoload `TouchLayer` (`scripts/core/touch_controls.gd`) sends the same key events as the keyboard (joystick = WASD, buttons = action keys, right-side drag = look via `TouchControls.take_look()`), Controls menu: device picker and "Edit touch layout" (drag, Smaller/Bigger, see-through, reset), saved in Settings. Family story (`scripts/world/story.gd`): 5 cards with camera shots on new games (checkbox on the new-game screen), epilogue line on the first parade win. Story: Lolo Pedro built Bituin; Tatay and Nanay won three times; a typhoon wrecked it; Tatay works abroad and left a letter; he comes home on parade day.
- **PR #18:** festival maps renamed (Baguyo City / Panagbulak, Bakolod City / MaskaRa, Dabao City / Kadayawon; map ids are still baguio, bacolod, davao). The owner dropped the replica rule: each festival map has its own big provincial road shape and size (`Maps.ALL[id].ring` and `outer`; `Town.OUTER` is now a static var set by `Maps.use`): Baguyo mountain switchbacks (330 m), Bakolod long boulevards (320 m), Dabao coastal bays and a hairpin (340 m). Barangay Karosa is unchanged. The inner street grid stays the same on every map so every shop works. Derby hills per map (`DerbySim.course_points`: Baguyo switchbacks, Bakolod long and fast, Dabao wide S-bends; rain likelier in Baguyo and Dabao). The Grand Prix can race a festival map's provincial road (max 2 laps). Saves write a temp file and keep a `.bak` backup, and read falls back to it. Multiplayer races send the map and rival count. Touch has Skip, Home and Parade buttons.
- **PR #19:** Grand Prix classes (`RaceSim.CLASSES`): Pedal 8.5 m/s or E-bike 10.5 m/s, chosen by your karosa (a working motor = E-bike). Every rival is in your class; upgrades add at most +6%, AI skill gives 0.94-1.02. Rivals sometimes miss potholes (skill-based), so you can overtake. Bump box now 1.7 x 3.6 m. Photo mode, autoload `PhotoLayer` (`scripts/core/photo_mode.gd`): K, the corner icon or the touch Photo button freezes the game (not in multiplayer), hides the HUD; a free camera with WASD, Space/Shift, mouse, wheel zoom; click/Enter saves a PNG in user://photos; K/Esc leaves.
- **Music (PR #16):** cue tracks "transition" (day cards) and "cutscene" (derby and race intros), "race" loop.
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
All five passed with 0 debugger warnings at PR #19 (run_tests 290, parade 24, layout 59, net 14, world 225). Also run `godot --headless --script res://tests/net_tests.gd` (a real ENet host and guest in one process). `world_tests.gd` turns traffic off (`Traffic.enabled = false`); `run_tests.gd` tests it.

## Sandbox notes
- Godot isn't preinstalled. Download `Godot_v4.8-stable_linux.x86_64.zip` from the `godotengine/godot` release `4.8-stable` with `gh api` (header `Accept: application/octet-stream`) into `/projects/sandbox/.tools/`. Set `HOME=/projects/sandbox/.tools/home`.
- Run `godot --headless --check-only --script res://path.gd` on changed scripts first. A parse error makes `world_tests.gd` hang.
- Run long tests in the foreground with `timeout 280`. Background processes get killed. `/tmp` doesn't persist.
- Headless Godot doesn't print GDScript warnings. Listen on 127.0.0.1:6007, run with `--remote-debug tcp://127.0.0.1:6007`, and read the warning strings it sends (a small Python socket script that saves the printable strings works; warning codes are upper case like `SHADOWED_VARIABLE`).
- `gh pr` commands fail; use `gh api` REST. If `git push` fails on sign-in, retry once.
- The assistant cannot see the game. Visual checks need my screenshots.

## Not built yet
- Suspension system (requested for later).
- Traffic on the provincial road, and jeepneys, tricycles and motorcycles (only karosas drive the barangay grid now).
- Narrow alleyways in Barangay Karosa.
- Multiplayer still missing: accounts and sign-in, internet room codes (needs a relay such as noray or Epic Online Services), co-op parade, reconnecting, per-player shop stock across days, guests' own saves.
- Tipping, misaligned wheels. Bent axles exist (derby only causes them).
- itch.io web export (never tested).
- Real art, voice and music recordings.

## To playtest
From PR #19: Grand Prix fairness in both classes (can you catch up? too easy now?), bumping only when carts touch, photo mode everywhere (free roam, parade, derby, Grand Prix), where photos are saved on Windows (%APPDATA%\Godot\app_userdata\Karosa\photos).

From PR #18: each festival map's new road shape and size (performance on the bigger maps), the derby hill on each map, a Grand Prix on a provincial road, the new names.

From PR #17: Grand Prix pause and first person, cutscene music (the day tune should stop during derby/race intros and day cards), touch controls on a phone or touchscreen (needs an Android export: Godot > Editor > Manage Export Templates, then Project > Export > Android), the layout editor, the family story and the ending line after a first parade win.

From PR #16: each festival map (does it feel like the city?), the graphics levels and their frame rate, the ukay-ukay and outfits, the new faces, multiplayer on two PCs (host, join, seats, giving money, bedtime), the Grand Prix (too long? AI too easy?), derby breakage now that parts rattle loose at speed, the win celebration, traffic U-turns and despawning, solid chickens, the new music cues.

From PR #15: traffic (do they stop for you, take turns at crossings, get stuck?), the canals (too harsh? easy to see?), brakes in free roam (knees feel too weak?) and the derby, the headlight and taillights at night, the windshield, longer and wider chassis in the parade and derby, the registry and names on the cart, the derby entry form, intro, crew push, ramps and drops (too easy to wreck?), a wreck and rebuilding from the carport, random rival names.

From PR #13: the karosa permit wording; the flashlight in your hand (T) and on the steering column; Tab folding the panels and the square minimap; the storage shelf; the torotot and battery horns; tanod fines and street theft; parade routes, night parades, rain with umbrellas, floods with a stalled see-through float; tougher rivals after a win.

From PR #12: out of bounds on the provincial road (G and Unstuck), the tutorial and waking up in bed, deliveries (do things fall off too often?), the requests board, a flood rescue, the repair queue, a night market night, the garage and float chassis, gears, flower boxes and roof corners, the parade with a flat tire, save slots and Delete, Codes, the Soapbox Derby (is it fun? too easy?).

## Future plan: online racing (owner's wish, PR #19 prompt)
- **Online Karosa Grand Prix:** public races against other players over the internet, not only LAN. Needs room codes and matchmaking via a relay (noray, Epic Online Services, or Steam), and the sign-in plan above. The race already syncs racers through `Net.racer`; it needs per-class lobbies, a countdown that waits for everyone, and the host checking finish times.
- **Multiplayer Soapbox Derby and Grand Prix with friends:** the Grand Prix already works on LAN. The derby needs the same pattern: the host sends the course seed (`DerbySim` is seeded), everyone runs their own sim and sends (s, x, speed, done), and ghosts of the other karosas show on the hill. Wrecks only change each player's own save.
- Keep classes in online races (Pedal and E-bike) so nobody wins on upgrades alone.

## Next up (agreed order, not started)
Requested in the PR #18 prompt but not built (out of budget): fiesta career, family quests, float album, reputation and tips, derby practice course, real voice and music, money balance, Android export preset (needs export templates), more multiplayer sharing (traffic, shop stock, deliveries, passengers, storage, parade).
1. Balance the money (the owner had PHP 1747 on day 2 of 3). PR #15 only added sinks (brakes PHP 90-950, glass, chassis PHP 80-300 a step, axle PHP 120); income is unchanged.
2. Fiesta career (festival maps exist now).
3. Multiplayer next steps: accounts, room codes, co-op parade.
(Graphics settings, maps, clothes and a first multiplayer were built in PR #16.)

## Latest requests (not built)
- **Festival maps:** research the float parades, build replicas of places and routes, choose the map before playing (singleplayer and multiplayer), with every shop and mechanic present.
- **Characters:** less blocky but not realistic or human-like; unique and animated. They currently look like Paint the Town Red.

## Decisions and recommendations
- **Maps (assistant's call):** keep the home barangay for the whole playthrough (building, shops, jobs). Use the chosen festival map for the parade and derby only. Rebuilding every shop in every town multiplies the work and testing. Later option: a small fiesta plaza per town with a few stalls.
- **"Exact" replicas:** aim for recognisable, not exact: real street names, route shape and two or three landmarks per town, in the game's style. Street layouts from OpenStreetMap need attribution (ODbL). Avoid sponsor logos and official festival mascots.
- **Characters (suggestion):** a "carved wooden santo / vinyl toy" look: rounded blocks, bigger head, stubby limbs, painted faces that blink and change expression, squash-and-stretch animation. Make one test character for approval first. This relaxes `art-style.md` for characters only.
- **Falling props:** built as a scripted tumble (no physics joints, no collision change), keeping the "no per-prop ragdolls" rule. The derby now changes the chosen save, but only when you finish or wreck.
- **Sign-in (assistant's view):** use an existing service, never our own password store: Steam (if it goes on Steam), Epic Online Services (free, has login and relays), or a hosted backend such as Supabase or Firebase Auth with Google sign-in. The game only needs a player id and name; keep the LAN mode working without an account.
- **Festival maps:** kept on the same grid so every mechanic works everywhere; "replica" means real names, landmarks and start/end points, not exact geography. Verify routes before claiming accuracy.
- **Multiplayer (owner decided, PR #15 prompt):** up to 4 players; separate money, and any player can give another some of theirs; one shared karosa; the other 3 can sit in back seats, plus one passenger seat beside them when that happens; the day ends when everyone is in bed. Not started.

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
10. PR #19: Grand Prix classes and fairness, pothole overtakes, fixed hitboxes, photo mode, online plan in the handoff.
9. PR #18: asked for everything from the review, renamed maps (Dabao etc.), unique and huge road shapes for the 3 festival maps with the original kept, map-specific derby and Grand Prix. Built the maps, names, derby/Grand Prix per map and the review's safety fixes; the rest is listed under Next up.
8. Built in PR #17: Grand Prix pause and first-person fixes, cutscene-only music, mobile touch controls with an editor, the family storyline, CLAUDE.md and GEMINI.md for moving to Claude or Gemini.
7. Built in PR #16: multiplayer draft, derby win animation and physics (all-wheel bursts, rattling loose), festival maps with every shop, graphics settings with shaders and wet weather, derby intro wheels and music, derby potholes and broken road, clothes store and people remodel, solid chickens and dogs, traffic horns, U-turns and despawning, transition and cutscene music, the Karosa Grand Prix lap mode, bug check. The prompt isn't copied here.
6. Big batch, built in PR #15: AI karosas on the roads with right of way; naming your karosa and team; houses along the derby hill; Red Bull style obstacles, ramps and drops with bent axles, burst tires and wrecks that break the karosa apart into a breakdown menu; a contract to sign and a rivals' intro with the crew pushing; accurate downhill physics with knees as the only stock brake and buyable brakes up to car brakes; wreck parts waiting at home to rebuild, glass shattered; windshield, headlight and taillights; roadside canals; random rival barangay names; a longer or wider chassis; multiplayer decisions (above). The prompt itself isn't copied here to keep this file short.

## Ideas
- Declined: cart ads.
- Offered, not chosen yet: reputation and tips.

## Past batches (newest first)
- PR #19: Grand Prix classes, fair speeds, smaller bump boxes, photo mode.
- PR #18: map renames, unique big road shapes, per-map derby hills and Grand Prix road circuit, safe saves with backup, multiplayer race fix, touch skip buttons.
- PR #17: Grand Prix pause and first person, cutscene music, touch controls and layout editor, family story, CLAUDE.md / GEMINI.md.
- PR #16: maps (Baguio, Bacolod, Davao + original), graphics levels, multiplayer beta, Karosa Grand Prix, ukay-ukay and outfits, derby upgrades, traffic and animal fixes, new music cues.
- PR #15: traffic, derby rework (contract, intro, crew, random courses, ramps, drops, landings, wrecks saved to the karosa's save), brakes, glass parts and headlight, chassis length and width, karosa and team names, canals, random rival names.
- PR #13: trisikad renamed to karosa permit; a visible flashlight; foldable HUD panels and a square minimap; storage shelf; torotot and karosa battery; tanod fines and random street theft; parade route, time and weather twists, stalled see-through floats, tougher rivals after wins.
- PR #12: out-of-bounds teleport fix, Unstuck brings the cart, music pauses, parade keeps damage and matches free-roam first person, permit fee, codes, save slots, Soapbox Derby, gears, deliveries, requests board, flood rescue, repair stall, night market, savings goals, tutorial, flower boxes.
- PR #11: permit and passengers, steering wheels, mirrors, e-bike motor, floods, mud, no-curfew nights, junk hills.

## Review basis: graphics, ideas and multiplayer (assistant's answer)

~~~~markdown
## Graphics

**Keep the blocky characters, and make the quality setting change the rendering, not the art.** The blocky people, carts and town match each other. Smoother characters would clash unless everything else were remade, and that means real 3D modelling on a zero budget.

| Setting | Low (weak laptops) | Medium (about what you have now) | High |
|---|---|---|---|
| 3D resolution | 70% | 100% | 100% |
| Shadows | off | current | sharper, farther |
| Glow, edge smoothing | off | current | stronger |
| Crowd, rain, people | fewer | current | more |
| Extras | none | none | water reflections, wind in leaves, faces that blink |

I'd call your current look Medium and add a Low *below* it, since weak devices gain nothing if Low is what you have now.

Stay on the current "Compatibility" renderer for now. Effects such as [volumetric fog need Godot's Forward+ renderer](https://docs.godotengine.org/pl/4.x/tutorials/3d/volumetric_fog.html), and supporting two renderers means checking every visual twice. I haven't measured performance, so your frame rate in town and in the parade should come first.

## Making it last

Your screenshot shows PHP 1747 on day 2 of 3, enough to buy the garage. **Money comes too easily**, and more content won't feel rewarding until that's tighter.

My best ideas, in order:
1. **A fiesta career:** barangay, then town, province and a grand festival. Each has a theme inspired by Pahiyas, MassKara or Panagbenga, its own judges and tougher rivals, and unlocks parts.
2. **One-day mode:** "Isang Araw", with a set budget, one day to build, then the parade. This covers finishing the game in a day, while the career covers long play.
3. **Theme commissions:** a sponsor asks for an all-flower or recycled float and pays extra.
4. **A crew:** recruit neighbours who dance, lean or repair, and improve as you befriend them.
5. **Moving float parts:** spinning parols, waving figures, your choice of parade music.
6. **A float album:** a photo of every karosa you've paraded, with its score.
7. **More modes:** more derby courses, a delivery time trial, flood rescue survival, street games at the fiesta.

On the Mario Kart worry: keep the parade as a show, judged on your float and how you drive it. Put items, bumping and racing into the Derby.

## Multiplayer

This is the biggest thing you've asked for. The game has no network code, and it assumes one player, one backpack and one cart throughout. The main world script alone is about 3,000 lines.

**Design:** one player hosts, and their save is the shared world. The host's game decides everything, and the others send requests such as "I want to pick this up". That stops two people taking the same item.

**Connecting:**
- Start on the same Wi-Fi, or over a free virtual network such as Tailscale.
- Room codes over the internet need some go-between service. Options include [Epic Online Services, a hosted service, or a small server running noray](https://ziva.sh/blogs/godot-multiplayer-without-server). Steam's relay is another, but listing a game there costs a fee.

**Build order**, testing each stage before the next:
1. Separate the game rules from the single player's controls, with no visible change.
2. Two to four players walking around together.
3. Shared items, shops and money.
4. Riding together.
5. Co-op parade: one steers, one leans the crew, one performs.
6. Internet room codes and reconnecting.

**Preparing for breakage:**
- Give multiplayer its own save slot, so your default save can't be damaged, and keep backups.
- Block players whose game versions differ.
- Decide what happens when someone disconnects while carrying or driving.
- Test two copies automatically with fake lag and dropped messages.

**What I need you to decide:**
- How many players?
- Shared money or separate?
- One karosa or one each?
- Does everyone have to be in bed to end the day?

My suggestion is four players, shared money, one karosa, and a day that ends when everyone is in bed.

## What I'd do next

Merge PR #13 (still open) and playtest it. Then balance the money, add the graphics settings, and build the fiesta career. Start multiplayer after that, because every feature added later also has to work online.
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
