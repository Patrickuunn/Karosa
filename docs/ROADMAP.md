# Karosa Roadmap

Status as of the parade run (PR #2).

## Built and tested

- Chassis slots, scrap placement rules, and stat calculation (CoM, height, tip angle, hype, integrity, synergies).
- Build screen with dropdowns and live stats.
- Parade run with sway, flow, integrity, hype, judge zones, road events, and falling props.
- Headless tests: `tests/run_tests.gd` and `tests/parade_tests.gd`.

## Not built yet

| Area | Request | Next step |
|---|---|---|
| Scrap workshop | Randomized scraps, cutting and tool use, attaching parts to a frame | Scrap spawn table, tool actions as state changes (no mesh booleans) |
| Starter cart | Frame with bicycle wheels, removable, upgradable, cannot move when removed | Cart as a separate chassis with wheel sockets |
| Attachment | Screw scrap onto the cart with a hand drill | Drill as a timed action that places a part |
| Day and night | Deadline, cutscene before parade, forced sleep at night, skip option | Clock and day state machine, then a bed interaction |
| Game modes menu | Parade, downhill soapbox derby (unlocked after a full build), camera options | Menu scene and mode unlock flags |
| Derby | Gravity, clearance, tuck for tall rigs | Reuse CoM and height data from `StatCalculator` |
| Judges | Score design, plus challenge criteria from the design brief | Judge scoring function over `BuildStats` |
| Multiplayer | Local co-op first, then online | Godot high-level multiplayer (ENet) after the single-player loop is fun |
| Accounts | Sign up and log in | Deferred. Needs a hosted backend (for example, Supabase or Firebase free tiers) |
| Art and audio | Filipino indie look, animations, textures | Blender for models, Krita or GIMP for 2D, Audacity for sound |

## Suggested order

1. Scrap workshop and cart attachment (one loop: find scrap, cut, attach, drive).
2. Day and night, with the parade deadline.
3. Judge scoring and results.
4. Derby mode.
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
