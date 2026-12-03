# 2002 Dyna FXD Digital Dash

> **Work in progress, unverified.** Pinouts and circuits here come from a service manual and are not yet
> confirmed on a real bike. This is automotive wiring: check everything with a meter, disconnect the battery
> when splicing, and use it at your own risk.

ESP32 board that replaces the stock speedometer on a 2002 Harley-Davidson Dyna FXD (Twin Cam 88).
It reads the original harness signals and streams speed, RPM, odometer, trip, indicators and
check engine status to a phone over Bluetooth Low Energy. The phone is the dash.

## Layout

| Path | What is in it |
| --- | --- |
| `docs/project-plan.md` | Full plan: connector pinouts, signal handling, parts list, build phases, safety notes |
| `docs/decisions.md` | Running log of decisions, parts choices and open questions |
| `docs/wiring-diagram.png` / `.svg` | Block diagram of everything being connected (SVG is the editable source) |
| `docs/connector-20-pinout.png` / `.svg` | Pinout of the console connector [20] and speed sensor lead [65], with wire colors and what the new dash does with each |
| `docs/dash-circuit-schematic.png` / `.svg` | What each wire connects to on the bike, grouped by job, and where the new unit fits |
| `docs/stock-connector-20-pinout.png` / `.svg` | The same pinout for the stock bike: what the original console did with each wire |
| `docs/stock-circuit-schematic.png` / `.svg` | The stock circuit: what the original console was wired to, with no new unit |
| `photos/manual/` | Local only, not in the repo (copyrighted): photos of the 2002 Dyna service manual wiring diagrams, Appendix B |
| `photos/connectors/` | Photos of the console connector on the bike |
| `firmware/` | ESP32 sketches (empty so far) |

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

See `docs/project-plan.md` section 4 for what each phase involves.

## License

MIT, see `LICENSE`. No warranty.
The Harley-Davidson service manual pages are not included and are not covered; they belong to Harley-Davidson.
