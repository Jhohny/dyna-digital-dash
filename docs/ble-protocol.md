# BLE protocol (PoC v1)

The ESP32 advertises as **DynaDash** and exposes one service.

| Item | UUID | Properties |
|---|---|---|
| Service | `7d2a0001-5c1b-4f1e-9a3b-d1a5b0a0d001` | |
| Telemetry | `7d2a0002-5c1b-4f1e-9a3b-d1a5b0a0d001` | Read, Notify (10 Hz) |
| Control | `7d2a0003-5c1b-4f1e-9a3b-d1a5b0a0d001` | Write |

## Telemetry packet

18 bytes, little-endian. Fits in the default 23-byte BLE MTU (20 byte payload), no negotiation needed.

| Offset | Type | Field | Notes |
|---|---|---|---|
| 0 | u8 | version | always `1`; the app ignores other versions |
| 1 | u8 | flags | see below |
| 2 | u16 | speed | 0.1 km/h units (`905` = 90.5 km/h) |
| 4 | u16 | rpm | |
| 6 | u32 | odometer | meters |
| 10 | u32 | trip | meters |
| 14 | u32 | uptime | ESP32 milliseconds since boot |

Flags:

| Bit | Meaning |
|---|---|
| 0 | left turn |
| 1 | right turn |
| 2 | high beam |
| 3 | neutral |
| 4 | oil pressure warning |
| 5 | check engine |
| 6 | security |
| 7 | demo data (simulated, not from the bike) |

## Control commands

Write one byte to the control characteristic.

| Byte | Action |
|---|---|
| `0x01` | reset trip to zero |

## Changing the packet

Bump `version`, keep old layouts decodable in the app, and update `Packet` in `firmware/src/main.cpp`, `Telemetry.swift` and this file together.
