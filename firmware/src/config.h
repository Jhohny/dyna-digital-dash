#pragma once
#include <stdint.h>

// ---------------------------------------------------------------------------
// Build mode. Set by platformio.ini (-DDEMO_MODE=1 or 0).
// 1 = generate a fake ride so the phone app can be tested without the bike.
// 0 = read the real inputs.
// ---------------------------------------------------------------------------
#ifndef DEMO_MODE
#define DEMO_MODE 1
#endif

// ---------------------------------------------------------------------------
// Pins (classic ESP32 DevKit, 30/38-pin). All bike inputs go through the
// divider + 3.3 V zener stage described in docs/project-plan.md.
// GPIO 34-39 are input-only and have NO internal pull-up, so only the
// divider-fed (high-active) signals live there.
// Avoid strapping pins 0, 2, 12, 15.
// ---------------------------------------------------------------------------
constexpr int PIN_SPEED    = 34;  // [65] white, pulse train
constexpr int PIN_RPM      = 35;  // [20] pin 7, 12 V pulse train
constexpr int PIN_LEFT     = 32;  // [20] pin 5, +12 V when on
constexpr int PIN_RIGHT    = 33;  // [20] pin 3, +12 V when on
constexpr int PIN_HIGHBEAM = 25;  // [20] pin 4, +12 V when on
constexpr int PIN_CEL      = 26;  // [20] pin 10, lamp drive (polarity: see below)
constexpr int PIN_SECURITY = 39;  // [20] pin 11, optional
constexpr int PIN_NEUTRAL  = 27;  // [20] pin 8, grounded in neutral (internal pull-up)
constexpr int PIN_OIL      = 13;  // [20] pin 9, grounded when pressure low (internal pull-up)

// Check engine polarity is unconfirmed. Verify with a meter, then set.
constexpr bool CEL_ACTIVE_HIGH = true;

// ---------------------------------------------------------------------------
// Calibration. PLACEHOLDERS: measure on the bike (project-plan phases 2 and 3).
// ---------------------------------------------------------------------------
constexpr float SPEED_PULSES_PER_KM = 2500.0f;  // CALIBRATE: roll the bike a known distance
constexpr float RPM_PULSES_PER_REV  = 1.0f;     // VERIFY against a known idle rpm

// Glitch filters: ignore edges closer together than this (microseconds).
constexpr uint32_t SPEED_MIN_PULSE_US = 100;
constexpr uint32_t RPM_MIN_PULSE_US   = 2000;

// Frequency is reported as 0 when no pulse arrived for this long (ms).
constexpr uint32_t PULSE_TIMEOUT_MS = 500;

// ---------------------------------------------------------------------------
// Timing
// ---------------------------------------------------------------------------
constexpr uint32_t NOTIFY_PERIOD_MS = 100;     // 10 Hz telemetry
constexpr uint32_t SAVE_PERIOD_MS   = 30000;   // flash write of odo/trip when changed
