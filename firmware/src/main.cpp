// Dyna digital dash, PoC firmware.
// Reads speed / rpm pulses and the indicator lines, keeps odometer + trip,
// and streams an 18-byte packet over BLE notifications (see docs/ble-protocol.md).
//
// Not in this PoC yet: speed-signal regeneration on [20] pin 2 for the turn
// signal self-cancel (project-plan phase 4).

#include <Arduino.h>
#include <NimBLEDevice.h>
#include <Preferences.h>
#include "config.h"

// ---- BLE identifiers (must match the iOS app) ------------------------------
static const char *SERVICE_UUID   = "7d2a0001-5c1b-4f1e-9a3b-d1a5b0a0d001";
static const char *TELEMETRY_UUID = "7d2a0002-5c1b-4f1e-9a3b-d1a5b0a0d001";
static const char *CONTROL_UUID   = "7d2a0003-5c1b-4f1e-9a3b-d1a5b0a0d001";
static const char *DEVICE_NAME    = "DynaDash";

// ---- Packet (little-endian, 18 bytes) --------------------------------------
enum Flags : uint8_t {
  F_LEFT     = 1 << 0,
  F_RIGHT    = 1 << 1,
  F_HIGHBEAM = 1 << 2,
  F_NEUTRAL  = 1 << 3,
  F_OIL      = 1 << 4,  // oil pressure warning active
  F_CEL      = 1 << 5,  // check engine lamp active
  F_SECURITY = 1 << 6,
  F_DEMO     = 1 << 7,  // data is simulated
};

#pragma pack(push, 1)
struct Packet {
  uint8_t  version;     // always 1
  uint8_t  flags;       // Flags
  uint16_t speed_dkmh;  // 0.1 km/h
  uint16_t rpm;
  uint32_t odo_m;       // meters
  uint32_t trip_m;      // meters
  uint32_t uptime_ms;
};
#pragma pack(pop)
static_assert(sizeof(Packet) == 18, "Packet must be 18 bytes");

// ---- State ------------------------------------------------------------------
static Preferences prefs;
static NimBLECharacteristic *telemetryChar = nullptr;

static uint32_t odoMeters = 0;
static uint32_t tripMeters = 0;
static float distRemainder = 0;  // sub-meter accumulator
static volatile bool tripResetRequested = false;
static bool dirty = false;

// ---- Pulse channels (real mode) --------------------------------------------
struct PulseChannel {
  volatile uint32_t count = 0;
  volatile uint32_t lastUs = 0;
  volatile uint32_t periodUs = 0;
  uint32_t minUs;
  explicit PulseChannel(uint32_t m) : minUs(m) {}
};

static PulseChannel speedCh(SPEED_MIN_PULSE_US);
static PulseChannel rpmCh(RPM_MIN_PULSE_US);

static inline void IRAM_ATTR onPulse(PulseChannel &c) {
  uint32_t now = micros();
  uint32_t dt = now - c.lastUs;
  if (dt < c.minUs) return;
  c.periodUs = dt;
  c.lastUs = now;
  c.count++;
}
static void IRAM_ATTR isrSpeed() { onPulse(speedCh); }
static void IRAM_ATTR isrRpm() { onPulse(rpmCh); }

static float frequencyHz(const PulseChannel &c) {
  uint32_t period = c.periodUs;
  uint32_t last = c.lastUs;
  if (period == 0) return 0;
  if ((uint32_t)(micros() - last) > PULSE_TIMEOUT_MS * 1000UL) return 0;
  return 1e6f / (float)period;
}

// ---- BLE callbacks ----------------------------------------------------------
class ServerCb : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer *) override { Serial.println("BLE: connected"); }
  void onDisconnect(NimBLEServer *) override {
    Serial.println("BLE: disconnected, advertising again");
    NimBLEDevice::getAdvertising()->start();
  }
};

class ControlCb : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic *c) override {
    std::string v = c->getValue();
    if (!v.empty() && (uint8_t)v[0] == 0x01) tripResetRequested = true;  // 0x01 = reset trip
  }
};

static void startBle() {
  NimBLEDevice::init(DEVICE_NAME);
  NimBLEServer *server = NimBLEDevice::createServer();
  server->setCallbacks(new ServerCb());

  NimBLEService *svc = server->createService(SERVICE_UUID);
  telemetryChar = svc->createCharacteristic(
      TELEMETRY_UUID, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);
  NimBLECharacteristic *ctrl =
      svc->createCharacteristic(CONTROL_UUID, NIMBLE_PROPERTY::WRITE);
  ctrl->setCallbacks(new ControlCb());
  svc->start();

  NimBLEAdvertising *adv = NimBLEDevice::getAdvertising();
  adv->addServiceUUID(SERVICE_UUID);
  adv->setScanResponse(true);
  adv->start();
}

// ---- Demo ride --------------------------------------------------------------
// 90 s loop: stand still, pull away, cruise, brake, stop. Indicators cycle.
static void demoSample(float &speedKmh, float &rpm, uint8_t &flags) {
  const float t = (millis() % 90000UL) / 1000.0f;
  if (t < 8)       speedKmh = 0;
  else if (t < 35) speedKmh = (t - 8) / 27.0f * 90.0f;
  else if (t < 60) speedKmh = 90.0f - (t - 35) * 0.4f;
  else if (t < 80) speedKmh = 80.0f * (80.0f - t) / 20.0f;
  else             speedKmh = 0;

  rpm = speedKmh < 1 ? 900 : 1300 + speedKmh * 50.0f;

  flags = F_DEMO;
  if (speedKmh < 1) flags |= F_NEUTRAL;
  if (fmodf(t, 20.0f) > 14.0f && fmodf(t, 1.0f) < 0.5f) flags |= F_LEFT;
  if (fmodf(t, 40.0f) > 30.0f && fmodf(t, 1.0f) < 0.5f) flags |= F_RIGHT;
  if (t > 40 && t < 55) flags |= F_HIGHBEAM;
}

// ---- Real inputs ------------------------------------------------------------
static void realSample(float &speedKmh, float &rpm, uint8_t &flags) {
  speedKmh = frequencyHz(speedCh) * 3600.0f / SPEED_PULSES_PER_KM;
  rpm = frequencyHz(rpmCh) * 60.0f / RPM_PULSES_PER_REV;

  flags = 0;
  if (digitalRead(PIN_LEFT)) flags |= F_LEFT;
  if (digitalRead(PIN_RIGHT)) flags |= F_RIGHT;
  if (digitalRead(PIN_HIGHBEAM)) flags |= F_HIGHBEAM;
  if (digitalRead(PIN_SECURITY)) flags |= F_SECURITY;
  if (digitalRead(PIN_CEL) == (CEL_ACTIVE_HIGH ? HIGH : LOW)) flags |= F_CEL;
  if (digitalRead(PIN_NEUTRAL) == LOW) flags |= F_NEUTRAL;  // grounded in neutral
  if (digitalRead(PIN_OIL) == LOW) flags |= F_OIL;          // grounded when low
}

static void setupInputs() {
  pinMode(PIN_SPEED, INPUT);
  pinMode(PIN_RPM, INPUT);
  pinMode(PIN_LEFT, INPUT);
  pinMode(PIN_RIGHT, INPUT);
  pinMode(PIN_HIGHBEAM, INPUT);
  pinMode(PIN_CEL, INPUT);
  pinMode(PIN_SECURITY, INPUT);
  pinMode(PIN_NEUTRAL, INPUT_PULLUP);
  pinMode(PIN_OIL, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(PIN_SPEED), isrSpeed, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_RPM), isrRpm, RISING);
}

// ---- Arduino ----------------------------------------------------------------
void setup() {
  Serial.begin(115200);
  prefs.begin("dash", false);
  odoMeters = prefs.getUInt("odo", 0);
  tripMeters = prefs.getUInt("trip", 0);
  Serial.printf("Dyna dash PoC (%s). odo=%lu m trip=%lu m\n",
                DEMO_MODE ? "DEMO" : "BIKE", (unsigned long)odoMeters,
                (unsigned long)tripMeters);
#if !DEMO_MODE
  setupInputs();
#endif
  startBle();
}

void loop() {
  static uint32_t lastTick = 0;
  static uint32_t lastSave = 0;
  static uint32_t lastSpeedCount = 0;
  static uint32_t lastPrint = 0;

  const uint32_t now = millis();
  if (now - lastTick < NOTIFY_PERIOD_MS) return;
  const float dt = (now - lastTick) / 1000.0f;
  lastTick = now;

  if (tripResetRequested) {
    tripResetRequested = false;
    tripMeters = 0;
    dirty = true;
  }

  float speedKmh = 0, rpm = 0;
  uint8_t flags = 0;
  float addMeters = 0;

#if DEMO_MODE
  demoSample(speedKmh, rpm, flags);
  addMeters = speedKmh / 3.6f * dt;
#else
  realSample(speedKmh, rpm, flags);
  uint32_t c = speedCh.count;
  addMeters = (float)(c - lastSpeedCount) * 1000.0f / SPEED_PULSES_PER_KM;
  lastSpeedCount = c;
#endif

  distRemainder += addMeters;
  if (distRemainder >= 1.0f) {
    uint32_t whole = (uint32_t)distRemainder;
    distRemainder -= whole;
    odoMeters += whole;
    tripMeters += whole;
    dirty = true;
  }

  if (dirty && now - lastSave >= SAVE_PERIOD_MS) {
    prefs.putUInt("odo", odoMeters);
    prefs.putUInt("trip", tripMeters);
    lastSave = now;
    dirty = false;
  }

  Packet p;
  p.version = 1;
  p.flags = flags;
  p.speed_dkmh = (uint16_t)constrain(speedKmh * 10.0f, 0.0f, 65535.0f);
  p.rpm = (uint16_t)constrain(rpm, 0.0f, 65535.0f);
  p.odo_m = odoMeters;
  p.trip_m = tripMeters;
  p.uptime_ms = now;

  telemetryChar->setValue((uint8_t *)&p, sizeof(p));
  telemetryChar->notify();

  if (now - lastPrint >= 1000) {
    lastPrint = now;
    Serial.printf("%.1f km/h  %u rpm  flags=0x%02X  odo=%lu m  trip=%lu m\n", speedKmh,
                  p.rpm, flags, (unsigned long)odoMeters, (unsigned long)tripMeters);
  }
}
