# Karosa
Karosa is a multiplayer indie game prototype inspired by Philippine festival float parades, combining a constrained scrap-build phase, a crowd-hype parade run, and a downhill soapbox derby spin-off.

## Run

Open the folder in Godot 4.8 and press the Run button.

Find scrap around the barangay, saw it, paint it, screw it onto your cart, and be ready by parade day.

| Key | Action |
|---|---|
| WASD | Walk or drive |
| Q / C, right-drag | Turn camera |
| E | Pick up, sleep; hold to saw, paint, drill |
| R | Unscrew the nearest part |
| F | Remove or fit the wheels |
| G | Get on or off the cart |
| 1-4 | Select a backpack item |
| P | Skip to parade day |

In the parade: W/S speed, A/D balance, Space perform.

Tests:

    godot --headless --import
    godot --headless --script res://tests/run_tests.gd
    godot --headless --script res://tests/parade_tests.gd
    godot --headless --fixed-fps 60 --script res://tests/world_tests.gd
