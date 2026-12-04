# Decisions and open items

## Decisions so far

- **Display:** none. The phone is the dash; the ESP32 sits in the headlight bucket and streams over BLE.
- **Connector:** the bike's console plug is connector [20], a 12-cavity Deutsch with 11 wires. The speed
  sensor is a separate 3-wire lead [65]. Build mating Deutsch plugs so the harness stays unmodified.
- **Board:** ELEGOO ESP32 3-pack, EL-SM-012 (USB-C, 4 MB flash). One for the bench, one for the bike, one spare.
  The listing's "A33 ARM Cortex A7 Quad Core" line is a catalogue error; it is a dual-core ESP32.
- **Wire:** 18 AWG stranded, automotive grade.
- **Perfboard:** 7 x 9 cm, double-sided, plated holes, 2.54 mm pitch, plus female pin headers so the ESP32 can be swapped.
- **Zener diodes:** any through-hole 3.3 V part (1N4728A, BZX55C3V3, BZX79C3V3, 1N5226B, 1N746A). 0.5 W types
  suit the low-current inputs better than 1 W. Two kits looked at were rejected because they contain no 3.3 V part.
- **TVS diodes:** P6KE18A (through-hole), bought by part number rather than from an assortment kit.
- **Crimper:** a budget 4-indent Deutsch clone is fine for a one-off; the genuine HDT-48-00 is about $300.

## Shopping list (protection and power)

- 3.3 V zener diodes, about 10
- 100 nF ceramic capacitors ("104"), about 10
- PC817 optocouplers, DIP-4, about 5
- P6KE18A TVS diodes, 2 or more
- 12 V to 5 V automotive buck converter, 3 A
- 7 x 9 cm perfboard, female pin headers, heat shrink, Deutsch DT parts (see plan)

## Open items

- Verify pins 6 to 11 on connector [20] by continuity before wiring; the printed diagram is hard to read there.
- Check whether the bike side of [20] and [65] holds pins or sockets before ordering Deutsch housings.
- Measure speed sensor pulses per wheel revolution (phase 2).
- Verify tach pulses per engine revolution (phase 3).
- Confirm check engine lamp polarity with a meter. A Buell manual of the same period says the ECM grounds the lamp through the BK/Y wire; if the Dyna is the same, pin 10 needs a pull-up input like neutral and oil, not the 12 V divider.
- Fault codes: confirm in the 2002 service manual how to read them from the check engine lamp flashes (data link connector [91] jumper terminals, timing) and get the code table.
- Decide on GPS from the start or later.
- Three loose wires seen at the console (white, black, orange) were never conclusively identified; trace them before wiring anything.
