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
