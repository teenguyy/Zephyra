/*
  ZEPHYRA sensor pod firmware - ESP32-C3 Super Mini
  -------------------------------------------------
  Reads the GP2Y1014AU0F dust sensor and a DHT11 temperature/humidity sensor (and the battery,
  if USE_BATTERY is 1), and
  sends them to the ZEPHYRA app over Bluetooth Low Energy. How often it reads
  is set from the app (15 s to 10 min, default 30 s) and saved in flash.
  The app can also ask for a reading right now.

  Config characteristic (b7e10002) commands written by the app:
    0x01                 save the current dust output as the clean-air baseline
    0x02, lo, hi         set the reading interval in seconds (uint16, 15..600)
    0x03                 take a reading now and send it
  Reading the config characteristic returns the interval (uint16 seconds).

  Arduino IDE setup:
    - Board package: "esp32" by Espressif (Boards Manager)
    - Board: "ESP32C3 Dev Module", USB CDC On Boot: Enabled
    - Library: "DHT sensor library" by Adafruit (+ "Adafruit Unified Sensor")

  Solderless build (USE_BATTERY 0): a USB power bank plugs into the ESP32's USB-C port.
  Everything sits on a 170-point mini breadboard; the GP2Y gets 5 V from the ESP32 5V pin.

  Wiring (see the ZEPHYRA build doc):
    GPIO1  <- GP2Y Vo through a 10k/10k divider (halves the voltage)
    GPIO7  -> 1k -> 2N2222 base (10k base to GND); collector to GP2Y pin 3 (LED), emitter to GND
    GPIO0  <- (only with USE_BATTERY 1) battery + through a 100k/100k divider, 100 nF to GND
    GPIO10 <- DHT11 data (10k pull-up to 3.3 V; most DHT11 modules already have it)
    GPIO6  -> status LED (+ 330R)
  The GP2Y also needs 150R + 220uF on its LED supply and 5 V power.

  The dust index is indicative and uncalibrated. It is NOT PM2.5 or AQI.
*/

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <Preferences.h>
#include <DHT.h>

// ---------- pins ----------
#define PIN_DUST_VO     1
#define PIN_DUST_LED    7
#define PIN_BATT        0
#define PIN_DHT         10
#define PIN_STATUS_LED  6
#define DHT_TYPE        DHT11   // ZEPHYRA uses a DHT11 (change to DHT22 only if you swap the sensor)
#ifndef USE_BATTERY
#define USE_BATTERY     1       // 1 = LiPo + TP4056 + MT3608 build (ZEPHYRA default), battery % on GPIO0
                                // 0 = powered by a USB power bank (solderless build): no battery service
#endif

// ---------- Bluetooth contract (must match lib/ble_uuids.dart) ----------
#define DEVICE_NAME      "ZEPHYRA-POD"
#define ENV_SERVICE      "181A"
#define TEMP_CHAR        "2A6E"
#define HUM_CHAR         "2A6F"
#define BATT_SERVICE     "180F"
#define BATT_CHAR        "2A19"
#define DUST_SERVICE     "b7e10000-8d3c-4c2a-9a51-5a3e2f6d1000"
#define DUST_CHAR        "b7e10001-8d3c-4c2a-9a51-5a3e2f6d1000"
#define DUST_CFG_CHAR    "b7e10002-8d3c-4c2a-9a51-5a3e2f6d1000"

// ---------- settings ----------
const uint16_t INTERVAL_MIN_S = 15, INTERVAL_MAX_S = 600, INTERVAL_DEFAULT_S = 30;
const uint32_t BATT_EVERY_MS = 30000;
const float    MV_PER_UNIT   = 5.0;   // GP2Y datasheet: ~0.5 V per 0.1 mg/m3 -> ~5 mV per index unit

DHT dht(PIN_DHT, DHT_TYPE);
Preferences prefs;
BLEServer *server;
BLECharacteristic *chTemp, *chHum, *chDust, *chCfg, *chBatt = nullptr;
volatile bool connected = false;
volatile bool calibrateRequest = false;
volatile bool readNowRequest = false;
volatile uint16_t newIntervalS = 0;     // 0 = no change requested
volatile bool cfgDirty = false;         // a write replaced the readable value: put the interval back
uint16_t intervalS = INTERVAL_DEFAULT_S;
uint16_t baselineMv = 900;   // clean-air output, saved in flash
uint16_t lastMv = 0;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *s) override { connected = true; }
  void onDisconnect(BLEServer *s) override {
    connected = false;
    BLEDevice::startAdvertising();   // let the app reconnect
  }
};

class ConfigCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    auto v = c->getValue();
    cfgDirty = true;   // BLE stores the written bytes as the value; loop() restores the interval
    if (v.length() == 0) return;
    uint8_t cmd = (uint8_t)v[0];
    if (cmd == 0x01) calibrateRequest = true;
    else if (cmd == 0x02 && v.length() >= 3) newIntervalS = (uint8_t)v[1] | ((uint16_t)(uint8_t)v[2] << 8);
    else if (cmd == 0x03) readNowRequest = true;
  }
};

// One GP2Y reading = average of 25 LED pulses, following the datasheet timing.
uint16_t readDustMv() {
  uint32_t sum = 0;
  const int N = 25;
  for (int i = 0; i < N; i++) {
    digitalWrite(PIN_DUST_LED, HIGH);       // LED on (through the 2N2222)
    delayMicroseconds(280);
    sum += analogReadMilliVolts(PIN_DUST_VO);
    delayMicroseconds(40);
    digitalWrite(PIN_DUST_LED, LOW);        // LED off
    delayMicroseconds(9680);
  }
  return (uint16_t)((sum / N) * 2);         // undo the 1/2 divider
}

#if USE_BATTERY
uint8_t readBatteryPercent() {
  uint32_t mv = 0;
  for (int i = 0; i < 8; i++) mv += analogReadMilliVolts(PIN_BATT);
  mv = (mv / 8) * 2;                        // undo the 1/2 divider
  long pct = map((long)mv, 3300, 4200, 0, 100);   // rough Li-ion estimate
  return (uint8_t)constrain(pct, 0, 100);
}
#endif

void notify16(BLECharacteristic *c, uint16_t v) {
  uint8_t b[2] = { (uint8_t)(v & 0xFF), (uint8_t)(v >> 8) };
  c->setValue(b, 2);
  if (connected) c->notify();
}

void publishInterval() {
  uint8_t b[2] = { (uint8_t)(intervalS & 0xFF), (uint8_t)(intervalS >> 8) };
  chCfg->setValue(b, 2);
}

void takeReading() {
  float t = dht.readTemperature();   // the DHT library reuses the last value if asked again within 2 s
  float h = dht.readHumidity();
  if (!isnan(t)) notify16(chTemp, (uint16_t)(int16_t)lroundf(t * 100));
  if (!isnan(h)) notify16(chHum, (uint16_t)lroundf(h * 100));

  lastMv = readDustMv();
  uint16_t index = lastMv > baselineMv ? (uint16_t)((lastMv - baselineMv) / MV_PER_UNIT) : 0;
  uint8_t d[4] = { (uint8_t)(lastMv & 0xFF), (uint8_t)(lastMv >> 8),
                   (uint8_t)(index & 0xFF), (uint8_t)(index >> 8) };
  chDust->setValue(d, 4);
  if (connected) chDust->notify();

  Serial.printf("T=%.1fC H=%.0f%% dust=%umV index=%u every %us %s\n", t, h, lastMv, index, intervalS,
                connected ? "[connected]" : "");
}

BLECharacteristic *addNotifyChar(BLEService *svc, const char *uuid) {
  BLECharacteristic *c = svc->createCharacteristic(
      uuid, BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  c->addDescriptor(new BLE2902());
  return c;
}

void setup() {
  Serial.begin(115200);
  pinMode(PIN_DUST_LED, OUTPUT);
  digitalWrite(PIN_DUST_LED, LOW);
  pinMode(PIN_STATUS_LED, OUTPUT);
  analogSetAttenuation(ADC_11db);   // GPIO0/GPIO1 see up to ~2.1 V after the dividers
  dht.begin();

  prefs.begin("zephyra", false);
  baselineMv = prefs.getUShort("baseline", 900);
  intervalS = constrain(prefs.getUShort("interval", INTERVAL_DEFAULT_S), INTERVAL_MIN_S, INTERVAL_MAX_S);

  BLEDevice::init(DEVICE_NAME);
  server = BLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());

  BLEService *env = server->createService(ENV_SERVICE);
  chTemp = addNotifyChar(env, TEMP_CHAR);
  chHum = addNotifyChar(env, HUM_CHAR);
  env->start();

  BLEService *dust = server->createService(DUST_SERVICE);
  chDust = addNotifyChar(dust, DUST_CHAR);
  chCfg = dust->createCharacteristic(DUST_CFG_CHAR, BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_READ);
  chCfg->setCallbacks(new ConfigCallbacks());
  publishInterval();
  dust->start();

#if USE_BATTERY
  BLEService *batt = server->createService(BATT_SERVICE);
  chBatt = addNotifyChar(batt, BATT_CHAR);
  batt->start();
#endif

  BLEAdvertising *adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(ENV_SERVICE);
  adv->setScanResponse(true);
  BLEDevice::startAdvertising();
  Serial.println("ZEPHYRA pod advertising");
}

void loop() {
  static uint32_t lastRead = 0, lastBlink = 0;
#if USE_BATTERY
  static uint32_t lastBatt = 0;
#endif
  static bool ledState = false;
  uint32_t now = millis();

  if (calibrateRequest) {
    calibrateRequest = false;
    baselineMv = readDustMv();
    prefs.putUShort("baseline", baselineMv);
    Serial.printf("Clean-air baseline saved: %u mV\n", baselineMv);
  }

  if (cfgDirty && newIntervalS == 0) {
    cfgDirty = false;
    publishInterval();     // reading the config characteristic must always return the interval
  }

  if (newIntervalS != 0) {
    cfgDirty = false;
    intervalS = constrain((uint16_t)newIntervalS, INTERVAL_MIN_S, INTERVAL_MAX_S);
    newIntervalS = 0;
    prefs.putUShort("interval", intervalS);
    publishInterval();
    Serial.printf("Reading interval set to %u s\n", intervalS);
  }

  if (readNowRequest) {
    readNowRequest = false;
    lastRead = now;          // restart the interval from this manual reading
    takeReading();
  } else if (lastRead == 0 || now - lastRead >= (uint32_t)intervalS * 1000UL) {
    lastRead = now;
    takeReading();
  }

#if USE_BATTERY
  if (now - lastBatt >= BATT_EVERY_MS || lastBatt == 0) {
    lastBatt = now;
    uint8_t p = readBatteryPercent();
    chBatt->setValue(&p, 1);
    if (connected) chBatt->notify();
  }
#endif

  // status LED: solid when connected, slow blink while waiting for the app
  if (connected) {
    digitalWrite(PIN_STATUS_LED, HIGH);
  } else if (now - lastBlink >= 700) {
    lastBlink = now;
    ledState = !ledState;
    digitalWrite(PIN_STATUS_LED, ledState);
  }
  delay(10);
}
