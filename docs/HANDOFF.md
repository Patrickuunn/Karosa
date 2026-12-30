# Karosa: handoff for a new session

Copy this whole file into the new conversation. It is a summary of the previous conversation, not a word-for-word transcript.

---

## 0. Message to the next assistant

I'm continuing work on my game **Karosa**. Read this brief, then read the repository (`Patrickuunn/Karosa`, branch `main`) before changing anything. Where this file and the code disagree, the code is right. Don't rebuild what already exists. Ask me what to work on first, or suggest an order from section 6.

## 1. Project and original brief

- **Title:** Karosa. A generalized Philippine festival float-parade identity, not tied to one city.
- **Pitch:** a Philippine-inspired float-parade party game and constrained scrap-build sim, with a downhill soapbox derby spin-off and extra modes.
- **Vibe:** chaotic crew energy: pacing, sway, showmanship, funny wipeouts. Inspired by Filipino games such as Bangkarera and Skyway Kamote, without copying them.
- **Budget:** zero-dollar, free tools only for the prototype.
- **No AI models or AI subscriptions inside the game itself.**
- **Engine:** Godot 4.8 stable. **Art:** Blender, Krita or GIMP. **Audio:** Audacity. **Version control:** Git and GitHub free tier.
- **Multiplayer:** local co-op, pass-and-play or async leaderboards first. Online later.
- **Launch:** itch.io web/desktop playtests first. No paid storefronts yet.

**Anti-bug design rules (non-negotiable)**
- No freeform 3D cutting or arbitrary physics attachment.
- Parts snap into fixed chassis sockets with hard caps.
- Discrete states (raw, sawn, painted) and synergy tags instead of mesh booleans.
- One validated prefab for runs, spring-damped sway and centre-of-mass mapping, no per-prop ragdolls.
- Breakaway props are cosmetic and don't change collision hulls mid-run.

**Original mode list:** Build phase; Parade (Flow, Integrity, Hype); Downhill Soapbox Derby (gravity, obstacles, weight trade-offs, tuck for tall rigs); Night/Lights Gauntlet (*Ilaw* Run); Relay/Baton Hand-Off; Clearance and Squeeze; Weather/Hazard Survival; Judge's Roast and Photo-Op Draft.

## 2. How I like to work

- I play in Godot on Windows and send screenshots. I'm on a tight deadline.
- I don't mind long tasks or token use. Do your best and finish what I ask.
- I like the raw, blocky indie look. I'll improve textures later.
- I merge the pull requests myself, then download `main` as a ZIP: https://github.com/Patrickuunn/Karosa/archive/refs/heads/main.zip
- I asked for guidance on which model to use. Advice given: strongest model for architecture, physics and reviews; mid-tier (Sonnet) for features and playtest fixes; fast model for small data edits.
- Explain what to click in plain steps. I'm new to Godot.

## 3. History

| PR | What it added |
|---|---|
| #1 | Data schema, chassis slots, stats, build screen |
| #2 | First parade run, roadmap |
| #3 | Walkable area, scavenging, crafting, cart, day cycle. I said I wanted an open world, not a menu that goes straight to the parade |
| #4 | Main menu, first-person view, 200 m barangay, parade on the streets, crowd, judges, procedural textures and sound |
| #5 | Fixed the dismount bug. Money, shops, key rebinding, maps, unstuck, restart, brightness, fonts, cart physics, road hazards |
| #6 | Recycling by weight, curfew and tanod, brownouts and flashlight, winding provincial road, solid people, fixes from a full code review |

All six are merged.

## 4. What the game has now

**Menu:** Singleplayer; Multiplayer and Soapbox Derby shown but locked; Controls; Settings (brightness, mouse sensitivity, fullscreen). New game asks for 2 to 7 days before the parade (default 3). Shorter deadlines give more and rarer scrap.

**Free roam (first person)**
- Barangay grid of three by three streets: houses, sari-sari stores, karinderya, panaderya, barangay hall, chapel, plaza with basketball court, tanod outpost, vulcanizing shop, graffiti walls, jeepneys, tricycles, lamps with tangled wires, kanal, signboards.
- Winding provincial road around it with houses and fields, joined by four roads with welcome arches.
- Roads have zebra crossings, gutters, drain grates, steel plates, manholes, rough patches and potholes.
- 5-slot backpack with a full warning. Saw bench, six paint colours, hand drill, each with animation and sound.
- Cart with 12 mount points and a see-through placement preview. Removable bicycle wheels, tricycle-wheel upgrade, float body shell.
- Riding the cart is third person: steering front wheels, rolling wheels, slight deck lean, crashes, curb jolts, condition bar, repairs that cost pesos.
- **Economy:** 20 kg sako for plastic and glass bottles, tin and aluminum cans, scrap metal and karton, sold by kilo and condition. Shops: Mang Berto's junk shop, Fiesta Supply (speaker, LED lights, solar panel, disco ball, shell, batteries), Dangwa Flower Shop. Starts with PHP 50. Parade prize money.
- Day and night, 9 PM warning, 10 PM curfew. Passing out on the street loses carried items; about half the time a tanod takes you to the outpost.
- Brownouts on some nights, flashlight with batteries.
- Solid residents who fall when the cart hits them; chickens and dogs.
- Minimap, big map with coordinates, arrow home, unstuck, restart with confirmation, rebindable keys.

**Parade:** intro flyover and countdown, steering along barangay streets, corners, potholes, crosswinds, Flow/Integrity/Hype, rival floats, marching band, about 400 spectators, three judges' stands, design scores (Spectacle, Variety, Craftsmanship, Floral), ranking and prize. The float breaks down at zero integrity; it doesn't tip over. Esc pauses with Resume or Give up.

**Default keys:** WASD, Shift, Space, mouse or arrows; E use; R unscrew; F wheels; G ride; Q drop; 1-5 items; M map; O key list; P skip to parade; U unstuck; T flashlight; H arrow home; Esc pause. Parade: Z/X crew lean, Space perform, C camera.

## 5. Code map

About 8,200 lines of GDScript.

| Path | Contents |
|---|---|
| `scripts/world/town.gd` | Whole map, buildings, roads, parade route, spawn spots |
| `scripts/world/world.gd` | First person, cart driving, shops, curfew, brownout, flashlight |
| `scripts/world/mesh_kit.gd` | All placeholder models |
| `scripts/world/workshop.gd` | Rules: backpack, sako, money, crafting, calendar |
| `scripts/world/hud.gd` | HUD, pause, maps |
| `scripts/world/person.gd`, `critter.gd`, `day_night.gd`, `mats.gd`, `static_batch.gd`, `route.gd`, `catalog.gd`, `judge_score.gd` | NPCs, lighting, textures, mesh batching, routes, item lists, scoring |
| `scripts/parade/` | `parade_sim.gd` (rules), `parade_run.gd` (scene), `crowd.gd` |
| `scripts/menu/`, `scripts/core/` | Menus, keys, settings, fonts, sound, run state |
| `scripts/data/`, `scripts/build/`, `data/` | Resource classes, slot grid, stats, 48 item `.tres` files and synergies |
| `tests/` | `run_tests`, `parade_tests`, `layout_tests`, `world_tests` |

Tests (all passed at PR #6):

```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/parade_tests.gd
godot --headless --script res://tests/layout_tests.gd
godot --headless --fixed-fps 60 --script res://tests/world_tests.gd
```

## 6. Not in the code yet

**Asked for and not built**
- **Traffic:** jeepneys, tricycles and motorcycles that drive the streets, stop when I cross and don't hit people, including worn-out vehicles. When vehicles exist, crashing into people should knock them down with the "aww".
- **Rain, rain physics and street flooding.**
- **Real voices and people sounds:** current sounds are made in code (a soft murmur and an "aww"). I found the earlier chatter annoying.
- **Ultra-realism, for later:** flat tyre, bent axle, misaligned wheel. Only with these should the cart be able to tip.
- **Soapbox derby mode:** should unlock once my float is fully built. It is permanently locked now.
- **Multiplayer.** No restart option in multiplayer.
- **Sign up and log in accounts.**
- **The other modes** in section 1 (*Ilaw* Run, Relay, Clearance and Squeeze, Weather Survival, Judge's Roast and Photo-Op).

**Partly done**
- **Alleyways:** I wanted narrow alleyways found only in Barangay Karosa. The barangay is still a grid of full-width streets, with no real eskinita.
- **Big festival floats:** the body shell encloses the cart, but there is no larger chassis.
- **Placement:** 12 fixed mount points, not free placement (follows the anti-bug rules).
- **Cutting and tools:** saw, paint and drill only.
- **Solid people:** walking into them works, but the cart passes through people below 1.2 m/s (`_update_people` in `world.gd`).
- **Physics:** people falling is a scripted animation. Crashes show a condition bar and red flash, with no visible dents.
- **Solar panel:** decoration only; it powers nothing.
- **Economy balance:** prices and earnings haven't been playtested.

**Gaps I may not have noticed**
- **No save file.** Closing the game loses the cart, money and days. Only settings and key bindings are saved.
- **No itch.io web export** has been set up or tested.
- **All art and audio are placeholders** generated in code. Plan: Blender or Blockbench `.glb` models, Krita textures, Audacity sounds.

**Suggested order:** playtest PR #6 and fix what I find; save files; narrow alleyways; traffic; rain and flooding; soapbox derby; itch.io web build; real art and audio; local multiplayer; accounts.

## 6b. Added after PR #7 (branch feature/cart-garage-weather)

Wall and roof panels (7 PANEL sockets) and 3 more decoration spots (22 slots); chassis extension with the wheels off (2 levels); tire shop with motorcycle and car wheels and rims; tire pressure, punctures and vulcanizing; horn only once fitted; seat, steering wheel, fixed-gear pedals and chain, and a visible rider while riding; bare hands (B); daily junk and flower stock with 7 new flowers; rain, storms, lightning and knee-deep floods (`scripts/world/weather.gd`); save file and Continue (`scripts/core/save_game.gd`); text bubbles; home roof, tied-up banderitas and zero debugger warnings.

## 7. Notes on the assistant's sandbox

- Headless Godot doesn't print GDScript warnings. To see them, run a small TCP listener on 127.0.0.1:6007, start Godot with `--remote-debug tcp://127.0.0.1:6007`, and pull the warning strings out of what it sends.
- Background processes (`nohup ... &`) get killed when the command returns. Run long tests in the foreground with `timeout 280`.
- If a script fails to parse, `world_tests.gd` waits forever. Run `godot --headless --check-only --script res://path.gd` first.

- The assistant has **not seen the game on a screen**. Visual checks depend on my screenshots. The last screenshots I sent were from before PR #6.
- Godot isn't preinstalled. It was downloaded with `gh api` from the `godotengine/godot` release `4.8-stable` (asset `Godot_v4.8-stable_linux.x86_64.zip`, header `Accept: application/octet-stream`) into `/projects/sandbox/.tools/`, outside the repo.
- `/tmp` did not persist between commands. Set `HOME` to a writable folder such as `/projects/sandbox/.tools/home` before running Godot.
- Only GitHub was reachable. `gh pr` commands fail; use `gh api` REST calls.
- Check whether the last PR was merged before pushing. If it was, start a new branch.
- Fonts in `assets/fonts` came from `google/fonts`, with licence files.
