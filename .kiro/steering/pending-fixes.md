# Pending fixes (owner's request)

The owner asked for these to be done **together with their next requests**. Do them in the next session that changes game code, without waiting to be asked again. Delete each item from this file once it is fixed and merged.

Keep the current look (see `art-style.md`). Line numbers are from `main` at PR #7; confirm them before editing.

## 1. Home roof is turned the wrong way
`_home()` in `scripts/world/town.gd` (about line 457) calls `b.gable(at(house, Vector3(0, 3.2, 0)), 8.0, 1.8, 11.2, ...)`.
The house is 10 wide (X) by 7 deep (Z), but the roof is 8 wide by 11.2 long. It overhangs about 2 m front and back and leaves about 1 m of each side uncovered.
`house()` passes `PI / 2.0` to `at()` for its gable roofs; the home roof is missing it. Also check that the gable ends look closed afterwards.

## 2. Banderitas float in the sky
`_parade_dressing()` in `scripts/world/town.gd` (about line 381) strings them 5.6 m up between two points beside the road, with nothing holding either end.
Attach both ends to something visible: existing lampposts or utility poles where they line up, otherwise a bamboo pole in the same blocky style at each end.
New poles must not block the cart, the parade route or shop entrances. Check other hanging decorations for the same problem.

## 3. Godot debugger: 34 warnings (no errors among them)
From the owner's Debugger > Errors tab. Locations marked "likely" come from a text search.

| Count | Warning | Where |
|---|---|---|
| 11 | Integer division, decimal part discarded | several scripts; find each one. Keep the same results (`floori`, or divide by a float only where a fraction is wanted) |
| 5 | Parameter `name` shadows `Node.name` | `scripts/core/sfx.gd` (`play`, `loop`, `set_loop_volume`, `stream`, `_make`) |
| 2 | Parameter `condition` shadows a class variable | `workshop.gd` `recyclable_value`, `add_to_sack` |
| 2 | Local `w` shadows function `w` | likely `town.gd` (about lines 180, 1255) |
| 1 | `show` shadows `CanvasItem.show` | `settings_panel.gd:41` |
| 1 | `sign` has a built-in function's name | `mesh_kit.gd:632` |
| 1 | `house` shadows function `house` | `town.gd:442` |
| 1 | `gap` declared but unused | likely `town.gd:1043` |
| 1 | `colors` declared but unused | likely `town.gd:1211` |
| 1 | Standalone ternary, value discarded | likely `town.gd`; check what it was meant to do |
| 1 | `mini` has a built-in function's name | `hud.gd:431` |
| 1 | `p` declared below in the parent block | find it |
| 1 | `_chatter_timer` unused | `world.gd:69` |
| 1 | `scale` shadows `Node3D.scale` | `world.gd:417` |
| 1 | `basis` shadows `Node3D.basis` | `world.gd:860` |
| 3 | `worth`, `lines`, `slot` declared below in the parent block | `world.gd` |

Run all four test suites afterwards, and ask the owner to check that the Debugger list is empty.

## Noticed in screenshots, not yet approved
Ask the owner before fixing these:
- Shop price tags cover part of the red sign's lettering.
- Action prompts (thin white text) are hard to read over pale ground.
- The "Vulcanizing" minimap label runs past the right edge.
- Held banderitas poles stick up into the middle of the view.

Saving and a Continue button were proposed as the next feature; the owner has not confirmed it.
