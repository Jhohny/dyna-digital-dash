# 2002 Dyna FXD Digital Dash

ESP32 board that replaces the stock speedometer on a 2002 Harley-Davidson Dyna FXD (Twin Cam 88).
It reads the original harness signals and streams speed, RPM, odometer, trip, indicators and
check engine status to a phone over Bluetooth Low Energy. The phone is the dash.

## Layout

| Path | What is in it |
| --- | --- |
| `docs/project-plan.md` | Full plan: connector pinouts, signal handling, parts list, build phases, safety notes |
| `docs/decisions.md` | Running log of decisions, parts choices and open questions |
| `docs/wiring-diagram.png` / `.svg` | Block diagram of everything being connected (SVG is the editable source) |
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
