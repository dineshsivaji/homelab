# HDD enclosure auto turn-on

MicroPython for an ESP32 that drives an optocoupler wired to the drive enclosure's power button.
It runs on the ESP32, not as a container.

| Script | Wiring |
|---|---|
| `esp32/turn_on_with_3_3v.py` | D4 and 3V3 side, D4 drives the optocoupler input |
| `esp32/turn_on_with_5v.py` | VIN (5 V) side, D4 sinks current |

The full wiring tables are in the comments at the top of each script.
