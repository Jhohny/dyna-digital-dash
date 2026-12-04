# 2002 Dyna FXD Digital Dash Project

A custom ESP32-based instrument that replaces the stock speedometer on a 2002 Harley-Davidson Dyna FXD (Twin Cam 88), reading the original harness signals and streaming speed, RPM, odometer, trip, indicators, and check engine status to a phone over Bluetooth Low Energy. The phone is the dash; the ESP32 has no screen and lives inside the headlight bucket.

## 1. What Comes Out of the Bike

The bike presents two things at the console: a 12-cavity Deutsch connector \[20\] with 11 wires, and a separate 3-wire lead from the transmission speed sensor \[65\]. Connector \[20\] is the main console connector; inside the stock console a short sub-harness split it out to the speedometer \[39\], tachometer \[108\], and indicator lamps \[21\]. With the console removed, the new dash plugs into \[20\] and \[65\] directly.

### Console connector \[20\] (harness side \[20A\], 12-cavity Deutsch, 11 wires)

Source: 2002 Dyna Service Manual, Appendix B, sheets 19010-01. Pin numbers are moulded on the plug; confirm the middle positions against the housing before wiring.

| Pin | Wire colour | Function | Polarity / type | Where it goes |
| --- | --- | --- | --- | --- |
| 1 | Orange/White (O/W) | Accessory power, switched +12 V, 15 A fuse | Power in | Feeds the new dash |
| 2 | White/Green (W/GN) | Speed signal output | Pulse OUT | TSSM pin 3, turn signal self-cancel |
| 3 | Brown (BN) | Right turn indicator | +12 V when active | TSSM pin 6 |
| 4 | White (W) | High beam indicator | +12 V when active | Headlamp hi beam |
| 5 | Violet (V) | Left turn indicator | +12 V when active | TSSM pin 5 |
| 6 | Orange (O) | Lamp power for neutral and oil | +12 V switched | Accessory fuse |
| 7 | Pink (PK) | Tachometer signal | 12 V pulse train | Ignition module |
| 8 | Tan (TN) | Neutral indicator | Grounded in neutral | Neutral switch \[131\] |
| 9 | Green/Yellow (GN/Y) | Oil pressure indicator | Grounded when pressure low | Oil pressure sender \[120\] |
| 10 | Black/Yellow (BK/Y) | Check engine lamp | Lamp drive from ECM | Ignition module |
| 11 | Brown/Violet (BN/V) | Security indicator | Lamp drive | TSSM pin 4 |
| 12 | Black (BK) | Ground | Power | Frame ground |

One cavity is empty on this bike; the exact assignments of pins 6 to 11 are hard to read on the printed sheet, so verify them by continuity against the component (for example tan to the neutral switch) before soldering.

### Speed sensor lead \[65\]

Part number 74420-94, mounted on the transmission. Three wires, run directly to the console: Red = +12 V in, White = sensor output (pulse), Black = ground. The stock speedometer powered the sensor, so the new dash must feed +12 V to the red wire for the sensor to work.

## 2. Signals the New Dash Will Use

Everything the dash needs arrives on connector \[20\] plus the three speed sensor wires. Each 12 V signal goes through its own protection stage before reaching a 3.3 V ESP32 pin.

| Signal | Source | Type | ESP32 handling |
| --- | --- | --- | --- |
| Switched 12 V | \[20\] pin 1, O/W | Power | Buck converter to 5 V, fused |
| Ground | \[20\] pin 12, BK | Power | Common ground |
| Speed | \[65\] White | Pulse train | Protected input, count pulses; calibrate against GPS |
| Speed sensor power | \[65\] Red | +12 V OUT | Supply from switched 12 V so the sensor works |
| Speed sensor ground | \[65\] Black | Ground | Common ground |
| Speed output | \[20\] pin 2, W/GN | Pulse OUT | Regenerate so the TSSM self-cancels turn signals |
| RPM | \[20\] pin 7, PK | 12 V pulse train | Protected input, count pulses |
| Check engine | \[20\] pin 10, BK/Y | Lamp drive | Protected input; confirm polarity with meter |
| Security | \[20\] pin 11, BN/V | Lamp drive | Protected input, optional |
| Right turn | \[20\] pin 3, BN | +12 V when active | Protected input, active-high |
| High beam | \[20\] pin 4, W | +12 V when active | Protected input, active-high |
| Left turn | \[20\] pin 5, V | +12 V when active | Protected input, active-high |
| Neutral | \[20\] pin 8, TN | Grounded in neutral | Protected input, active-low |
| Oil pressure | \[20\] pin 9, GN/Y | Grounded when low | Protected input, active-low; warn if active with engine running |
| Lamp power | \[20\] pin 6, O | +12 V switched | Not needed; was the lamp side of neutral and oil bulbs |

The stock console's trip reset switch is gone with it; add a push button to the new dash for trip reset and mode changes.

## 3. Parts List

### Core

- ESP32 development board (ESP32-WROOM-32 or ESP32-S3), Wi-Fi + Bluetooth
- No display: the phone is the dash. A board with a built-in screen (LilyGO T-Display) is handy for bench debugging but optional
- Automotive-rated 12 V to 5 V buck converter, 2 A minimum, with input protection
- Perfboard or a small custom PCB
- Waterproof enclosure, IP65 or better, with cable gland

### Input protection (one set per 12 V signal: speed, tach, check engine, security, and the five indicators, up to 10 channels)

- Optocoupler (PC817 or similar) with 2.2 kΩ input resistor, or
- Resistor divider (10 kΩ / 3.3 kΩ) plus 3.3 V zener and 100 nF capacitor
- TVS diode (SMBJ18A) on the 12 V input line
- 1 A fuse inline on the power feed

### Output

- Small N-channel MOSFET or transistor to drive the speed output on pin 7

### Optional

- GPS module (u-blox NEO-6M or NEO-M8N) for clock, heading, and speed calibration
- Ambient temperature sensor (DS18B20 or BME280)
- Voltage divider to monitor battery voltage
- Mating 12-way Deutsch DT connector for \[20\] and a 3-way for \[65\] to keep the harness unmodified

### Deutsch DT connector parts

The bike's \[20\] and \[65\] plugs are Deutsch DT series. Check which half the bike carries before ordering: a housing holding pins (male contacts) mates with a plug holding sockets, and vice versa. The parts below assume the bike side has sockets, which is the usual Harley arrangement; swap to the other row if not.

| Item | Part number | Notes |
| --- | --- | --- |
| 12-way receptacle, pins | DT04-12PA + W12P wedge | Mates with bike-side DT06-12SA (sockets). The A key matches \[20\] |
| 12-way plug, sockets | DT06-12SA + W12S wedge | Use instead if the bike side turns out to be pins |
| 3-way receptacle, pins | DT04-3P + W3P wedge | For the speed sensor lead \[65\] |
| 3-way plug, sockets | DT06-3S + W3S wedge | Use instead if the sensor side is pins |
| Pin contacts, 16 to 20 AWG | 0460-202-16141 | Solid, size 16 |
| Socket contacts, 16 to 20 AWG | 0462-201-16141 | Solid, size 16 |
| Cavity plugs | 114017 | Seal the unused cavity |
| Crimper | Deutsch HDT-48-00 (genuine) or a budget 4-indent clone | Genuine is about $300; clones are $30 to $60 and work well for a one-off |

Solid contacts are the ones Harley uses and need the 4-indent crimper. Stamped contacts (0460-215-16141 / 0462-209-16141) are cheaper and crimp with a cheap open-barrel tool, but are less robust under vibration.

### Tools

- Multimeter, soldering iron, heat shrink, crimper, USB cable for flashing

## 4. Build Plan

### Phase 1 — Bench prototype

1. Flash the ESP32 over USB with a simple sketch that counts pulses on two input pins and prints the frequency.
2. Simulate pulses with a push button or a signal generator; confirm counts are stable.
3. Print speed and RPM placeholders over the serial monitor.
4. Build and test the protection circuits on the bench with a 12 V supply.

### Phase 2 — Power and speed sensor

1. Wire ground (\[20\] pin 12) first, then switched 12 V (\[20\] pin 1) to the buck converter.
2. Feed +12 V to the sensor's red wire and ground to its black wire to bring the speed sensor back to life.
3. Read the speed pulse on the sensor's white wire through protection. Roll the bike by hand and watch the count.
4. Measure pulses per wheel revolution; store the constant.

### Phase 3 — RPM and check engine

1. Tap the pink tach wire on \[20\] pin 7 through protection; confirm a clean pulse at idle.
2. Determine pulses per revolution (typically one per spark on a two-cylinder, wasted-spark system means one pulse per revolution; verify with a known idle RPM).
3. Read the check engine line on \[20\] pin 10 and report the lamp state, then add the five indicator inputs (pins 3, 4, 5, 8, 9).

### Phase 4 — Speed output regeneration

1. Generate a pulse train on \[20\] pin 2 matching the stock speedometer output so the TSSM self-cancels the turn signals.
2. Verify self-cancelling works on a test ride.

### Phase 5 — Odometer, trip, and calibration

1. Accumulate distance from speed pulses; save to flash periodically.
2. Use a push button on the dash for trip reset and mode changes.
3. Calibrate the speed constant against GPS.

### Phase 6 — Bluetooth and phone app

1. Advertise speed, RPM, odometer, trip, voltage, and check engine over BLE at 5 to 10 Hz.
2. Prototype with an off-the-shelf BLE dashboard app.
3. Build a custom app (Flutter or React Native) with live gauges, ride logging to a map, and service reminders based on real mileage.

### Phase 7 — Enclosure and mounting

1. Pot or conformal-coat the board against vibration and moisture.
2. Mount the sealed board inside the headlight bucket; add a waterproof phone mount on the bars.
3. Use proper automotive connectors and strain relief.

### Phase 8 — Backup warning LED (later)

1. Add a small weatherproof LED on the bars, driven from an ESP32 pin, that lights for check engine even when no phone is connected.
2. Optionally blink it to show Bluetooth status, and use a second colour for low oil pressure.

### Phase 9 — Fault codes from the check engine flashes (later)

The bike is carbureted, so there is no fuel-injection computer, but the ignition control module still sets the check engine lamp and stores codes. On 2000 to 2003 big twins the codes are reported by flashing the lamp when a jumper is placed across the data link connector \[91\] with the key on (procedure from an owner forum post; confirm the exact terminals and timing in the 2002 service manual before trying it).

1. Measure the flash pattern on \[20\] pin 10 with the jumper installed, and write down the timing.
2. Decode the flashes in the firmware and send the code to the app.
3. Add the code table from the service manual (not yet checked for this bike).

Procedure for use: engine off, jumper in, key on, read the code in the app, then key off and remove the jumper before riding. The jumper stays manual; closing it from the ESP32 is deliberately not planned.

## 5. Safety and Gotchas

- The bike's electrical system can spike well above 12 V; never feed any harness wire directly to an ESP32 pin.
- Always wire ground first and disconnect the battery when splicing.
- With the stock speedometer removed, the check engine lamp only shows on the phone, so there is no warning when the phone is not connected; fault codes can be read by flashing the lamp with a jumper on the data link connector \[91\] (see Phase 9). Never ride with the jumper installed.
- The TSSM uses the speed signal on \[20\] pin 2 for turn signal cancelling; without it the signals will not self-cancel.
- Keep the stock \[20\] and \[65\] connectors intact by using mating plugs so the bike can be returned to original.
- Confirm the check engine lamp polarity (switched to ground vs switched to 12 V) with a meter before wiring the input.

## 6. Open Questions

- Pulses per revolution of the speed sensor (measure in Phase 2).
- Tach pulses per engine revolution (verify in Phase 3).
- Phone mount and charging: a bar mount with a USB feed from the same 5 V buck converter.
- Whether to add GPS from the start or later.
- Exact pin positions of pins 6 to 11 on \[20\]; verify by continuity before wiring.
