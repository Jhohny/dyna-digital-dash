# Firmware (PoC)

PlatformIO project for a classic ESP32 DevKit. Streams the dash data over BLE, see [`docs/ble-protocol.md`](../docs/ble-protocol.md).

```
pio run -e demo -t upload    # fake ride data, no bike needed
pio run -e bike -t upload    # reads the real inputs
pio device monitor
```

Pins and calibration constants are in `src/config.h`.

Placeholders you must replace before trusting the numbers:

- `SPEED_PULSES_PER_KM` (phase 2: roll the bike a measured distance, or compare with the app's GPS speed column)
- `RPM_PULSES_PER_REV` (phase 3: check against a known idle rpm)
- `CEL_ACTIVE_HIGH` (check the polarity of [20] pin 10 with a meter)

Not included yet: speed-signal regeneration on [20] pin 2 for the turn signal self-cancel, SD logging, display output.

Status: not compiled yet (the toolchain could not be downloaded where it was written). If a library API call fails, the pinned versions are in `platformio.ini`.
