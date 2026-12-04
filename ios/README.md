# DynaDash iOS app (proof of concept)

SwiftUI app that connects to the ESP32 over Bluetooth LE, shows speed, rpm, indicators, odometer and trip, and logs rides to CSV. Protocol: [`docs/ble-protocol.md`](../docs/ble-protocol.md).

Status: written without a Mac or Xcode to compile against, so expect to fix a small compile error or two on first build.

## First build

You need a Mac with Xcode and an iPhone on iOS 16 or later.

1. `brew install xcodegen`
2. `cd ios/DynaDash && xcodegen generate && open DynaDash.xcodeproj`
3. In Xcode, select the DynaDash target, Signing & Capabilities, and pick your Apple ID as Team (Personal Team). If Xcode says the bundle identifier is taken, change `com.jhohny.dynadash` to something unique, also in `project.yml`.
4. iPhone: Settings > Privacy & Security > Developer Mode > on (the phone restarts).
5. Plug the iPhone in, pick it as the run destination, press Run.
6. First launch: Settings > General > VPN & Device Management > your Apple ID > Trust.
7. Allow Bluetooth when asked. Allow location only if you want GPS in the logs.

Bluetooth does not work in the iOS Simulator, test on the real phone.

## Weekly rebuild (free Apple account)

The app stops opening after 7 days. To renew it, plug the phone in, open the project in Xcode, press Run. Installing over the existing app keeps your saved logs and settings, as long as you do not delete the app first.

## Testing without the bike

Flash the firmware in demo mode (`pio run -e demo -t upload`). The app shows "DEMO DATA" and a looping fake ride.

## Logs

Start/Stop log is on the dash screen. Files are written to the app's `Documents/logs/` as `dash-YYYYMMDD-HHmmss.csv`, one row every 0.5 s, and appear in the Files app under On My iPhone > DynaDash. Copy them off the phone regularly, deleting the app deletes them.

Columns: `iso_time, speed_kmh, rpm, left, right, high_beam, neutral, oil_low, check_engine, security, odo_m, trip_m, esp_uptime_ms, gps_lat, gps_lon, gps_speed_kmh, gps_accuracy_m, demo`.

GPS speed next to the bike's pulse-derived speed is how you calibrate `SPEED_PULSES_PER_KM` in `firmware/src/config.h`: ride at a steady speed and compare the two columns.

## Limits of this PoC

- The log has gaps while Bluetooth is disconnected.
- The phone's clock is the only clock, so the ESP32 alone cannot timestamp anything.
- Background Bluetooth and location keep logging with the phone locked, but iOS can still stop an app under memory pressure.
