# 2002 Dyna FXD Digital Dash

> **Work in progress, unverified.** Pinouts and circuits here come from a service manual and are not yet
> confirmed on a real bike. This is automotive wiring: check everything with a meter, disconnect the battery
> when splicing, and use it at your own risk.

ESP32 board that replaces the stock speedometer on a 2002 Harley-Davidson Dyna FXD (Twin Cam 88).
It reads the original harness signals and streams speed, RPM, odometer, trip, indicators and
check engine status to a phone over Bluetooth Low Energy. The phone is the dash.

## Screenshots

The iPhone app running with simulated data: idle in neutral, left turn, redline, high beam.

<p>
  <img src="docs/screenshots/01-idle-neutral.png" width="23%" alt="Idle in neutral">
  <img src="docs/screenshots/02-left-turn.png" width="23%" alt="Left turn indicator">
  <img src="docs/screenshots/03-redline.png" width="23%" alt="Redline, red needle">
  <img src="docs/screenshots/04-high-beam.png" width="23%" alt="High beam indicator">
</p>

## Layout

| Path | What is in it |
| --- | --- |
| `docs/ble-protocol.md` | Bluetooth packet layout and control commands shared by the firmware and the app |
| `docs/project-plan.md` | Full plan: connector pinouts, signal handling, parts list, build phases, safety notes |
| `docs/decisions.md` | Running log of decisions, parts choices and open questions |
| `docs/wiring-diagram.png` / `.svg` | Block diagram of everything being connected (SVG is the editable source) |
| `docs/connector-20-pinout.png` / `.svg` | Pinout of the console connector [20] and speed sensor lead [65], with wire colors and what the new dash does with each |
| `docs/dash-circuit-schematic.png` / `.svg` | What each wire connects to on the bike, grouped by job, and where the new unit fits |
| `docs/stock-connector-20-pinout.png` / `.svg` | The same pinout for the stock bike: what the original console did with each wire |
| `docs/stock-circuit-schematic.png` / `.svg` | The stock circuit: what the original console was wired to, with no new unit |
| `docs/screenshots/` | Screenshots of the iPhone app (simulated ride data) |
| `photos/connectors/` | Photos of the console connector on the bike |
| `firmware/` | ESP32 PlatformIO project: reads the bike signals, keeps odometer and trip, streams data over BLE (demo mode included). See `firmware/README.md` |
| `ios/` | SwiftUI iPhone app (proof of concept): connects over BLE, shows the dash, logs rides to CSV. See `ios/README.md` |

## Status

- [ ] Parts ordered
- [ ] Phase 1: bench prototype
- [ ] Phase 2: power and speed sensor
- [ ] Phase 3: RPM and check engine
- [ ] Phase 4: speed output regeneration
- [ ] Phase 5: odometer, trip, calibration
- [ ] Phase 6: Bluetooth and phone app
- [ ] Phase 7: enclosure and mounting
- [ ] Phase 8: backup warning LED
- [ ] Phase 9: fault codes from the check engine flashes (manual jumper)

See `docs/project-plan.md` section 4 for what each phase involves.

## License

MIT, see `LICENSE`. No warranty.
Wiring information is based on the 2002 Dyna service manual. Not affiliated with or endorsed by Harley-Davidson.
