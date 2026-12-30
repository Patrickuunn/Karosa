# Karosa
Karosa is a multiplayer indie game prototype inspired by Philippine festival float parades, combining a constrained scrap-build phase, a crowd-hype parade run, and a downhill soapbox derby spin-off.

## Run

Open the folder in Godot 4.8 and press the Run button. Click inside the game window so it captures the mouse.

From the main menu, choose **Singleplayer**. Multiplayer and Soapbox Derby are locked for now.

You have three days before the fiesta. Explore Barangay Karosa in first person, collect scrap, saw and paint it at your workshop, then drill it onto your cart wherever you like. On parade day you drive your karosa through the barangay with the other floats, past the crowd and three judges' stands.

### Free roam

| Key | Action |
|---|---|
| WASD, Shift, Space | Walk, run, jump |
| Mouse or arrow keys | Look |
| E | Pick up, sleep. Hold to saw, paint and drill |
| R (hold) | Unscrew the part you aim at |
| F (hold) | Take the wheels off or put them back |
| G | Ride the cart (third person), Space honks |
| 1-5, mouse wheel | Choose a backpack item |
| Q | Drop the held item |
| M | Map |
| P | Skip to parade day (needs wheels and 3 parts) |
| H, Esc | Hide help, pause |

At 21:00 you are warned to go home. At 22:00 you pass out and wake at 9:00 the next day.

### Parade

| Key | Action |
|---|---|
| W/S | Speed up, brake |
| A/D | Steer around potholes and corners |
| Q/E | Crew leans left/right to steady the float |
| Space | Perform for the judges (more hype, more sway) |
| C | Change camera |

## Tests

    godot --headless --import
    godot --headless --script res://tests/run_tests.gd
    godot --headless --script res://tests/parade_tests.gd
    godot --headless --script res://tests/layout_tests.gd
    godot --headless --fixed-fps 60 --script res://tests/world_tests.gd

## Where things are

- `scripts/world/town.gd`: the whole barangay map, buildings and parade route.
- `scripts/world/mesh_kit.gd`: placeholder models for scraps, carts, floats and tools.
- `scripts/world/mats.gd`: pixel-art textures made in code. Swap in painted textures here.
- `scripts/core/sfx.gd`: sound effects and music made in code. Swap in Audacity exports here.
- `scripts/world/world.gd`: first-person free roam.
- `scripts/parade/`: parade rules (`parade_sim.gd`), scene, and crowd.
- `data/`: chassis, scraps and synergies as `.tres` files you can edit in the Godot inspector.
