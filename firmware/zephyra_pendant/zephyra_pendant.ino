/*
  ZEPHYRA pendant firmware - ESP32-C3 Super Mini
  ----------------------------------------------
  Lets the ZEPHYRA app switch the pendant's ionizer on and off over Bluetooth,
  reports its state and battery, and enforces the safety rules ITSELF:

    * Boots with the ionizer OFF.
    * Every run has a time limit (max 30 min) and switches off by itself.
    * Switches off immediately if the phone disconnects.

  This firmware only switches the ion module's 12 V LOW-VOLTAGE INPUT through
  a logic-level MOSFET on the ground side. It never touches the high-voltage
  output. Do not open the sealed module. Do not run the ionizer while the
  pendant is worn until ozone has been measured.

  Arduino IDE setup:
    - Board package: "esp32" by Espressif
    - Board: "ESP32C3 Dev Module", USB CDC On Boot: Enabled

  Wiring (low-voltage side only; have it checked before first power-up):
    GPIO4 -> 100R -> MOSFET gate, plus 100k from gate to GND (keeps it off at boot)
    GPIO0 <- battery + through a 100k/100k divider
    No external LED. Status is shown on the ESP32-C3 Super Mini's own small blue LED (GPIO8):
      slow blink = waiting for the app, ON = connected, fast blink = ionizer running.
*/

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include "esp_system.h"

// ---------- pins ----------
#define PIN_ION_EN      4
#define PIN_BATT        0
#define PIN_ONBOARD_LED 8       // Super Mini's built-in blue LED, lights when the pin is LOW

// ---------- Bluetooth contract (must match lib/ble_uuids.dart) ----------
#define DEVICE_NAME     "ZEPHYRA-PND"
#define BATT_SERVICE    "180F"
#define BATT_CHAR       "2A19"
#define ION_SERVICE     "b7e10010-8d3c-4c2a-9a51-5a3e2f6d1000"
#define ION_STATE_CHAR  "b7e10011-8d3c-4c2a-9a51-5a3e2f6d1000"
#define ION_CMD_CHAR    "b7e10012-8d3c-4c2a-9a51-5a3e2f6d1000"

const uint8_t  MAX_RUN_MIN    = 30;
const uint32_t STATE_EVERY_MS = 5000;
const uint32_t BATT_EVERY_MS  = 30000;

enum IonState : uint8_t { ION_OFF = 0, ION_ON = 1, ION_LOCKED = 2 };

BLEServer *server;
BLECharacteristic *chState, *chCmd, *chBatt;
volatile bool connected = false;
volatile bool cmdPending = false;
volatile uint8_t cmdOn = 0, cmdMinutes = 0;
bool ionOn = false;
uint8_t bootFlag = 0;                    // 1 = last restart was a brownout (power dip)
uint32_t ionUntil = 0;

// Soft start: ramp the MOSFET on over ~300 ms with software PWM so the
// ion module's input capacitor does not pull the battery rail down and
// reset the ESP32 (brownout). Works on every ESP32 Arduino core version.
void softStartIon() {
  for (int duty = 5; duty <= 100; duty += 5) {
    for (int k = 0; k < 15; k++) {        // 15 x 1 ms per step
      digitalWrite(PIN_ION_EN, HIGH);
      delayMicroseconds(duty * 10);
      digitalWrite(PIN_ION_EN, LOW);
      delayMicroseconds((100 - duty) * 10);
    }
  }
  digitalWrite(PIN_ION_EN, HIGH);
}

void ionizer(bool on, uint8_t minutes) {
  uint32_t t0 = millis();                // time limit counts from the command
  if (on && !ionOn) softStartIon();
  ionOn = on;
  digitalWrite(PIN_ION_EN, on ? HIGH : LOW);
  ionUntil = on ? t0 + (uint32_t)minutes * 60000UL : 0;
  Serial.printf("Ionizer %s%s\n", on ? "ON for " : "OFF", on ? String(minutes).c_str() : "");
}

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *s) override { connected = true; }
  void onDisconnect(BLEServer *s) override {
    connected = false;
    cmdOn = 0;
    cmdMinutes = 0;
    cmdPending = true;                   // fail-safe: switch off when the phone leaves
    BLEDevice::startAdvertising();
  }
};

class CommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    auto v = c->getValue();
    if (v.length() < 1) return;
    cmdOn = (uint8_t)v[0];
    uint8_t m = v.length() > 1 ? (uint8_t)v[1] : 10;
    cmdMinutes = m < 1 ? 1 : (m > MAX_RUN_MIN ? MAX_RUN_MIN : m);
    cmdPending = true;
  }
};

uint8_t currentState() {
  return ionOn ? ION_ON : ION_OFF;
}

uint8_t minutesLeft() {
  if (!ionOn) return 0;
  int32_t ms = (int32_t)(ionUntil - millis());
  return ms <= 0 ? 0 : (uint8_t)((ms + 59999) / 60000);
}

void publishState() {
  uint8_t s[3] = { currentState(), minutesLeft(), bootFlag };
  chState->setValue(s, 3);
  if (connected) chState->notify();
}

void setLed(bool on) { digitalWrite(PIN_ONBOARD_LED, on ? LOW : HIGH); }

uint8_t readBatteryPercent() {
  uint32_t mv = 0;
  for (int i = 0; i < 8; i++) mv += analogReadMilliVolts(PIN_BATT);
  mv = (mv / 8) * 2;
  long pct = map((long)mv, 3300, 4200, 0, 100);
  return (uint8_t)constrain(pct, 0, 100);
}

void setup() {
  pinMode(PIN_ION_EN, OUTPUT);
  digitalWrite(PIN_ION_EN, LOW);         // OFF before anything else
  pinMode(PIN_ONBOARD_LED, OUTPUT);
  setLed(false);
  analogSetAttenuation(ADC_11db);        // GPIO0 sees up to ~2.1 V after the battery divider
  Serial.begin(115200);
  if (esp_reset_reason() == ESP_RST_BROWNOUT) {
    bootFlag = 1;
    Serial.println("Restarted after a BROWNOUT (power dip) - check the 5V diode / battery");
  }

  BLEDevice::init(DEVICE_NAME);
  server = BLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());

  BLEService *ion = server->createService(ION_SERVICE);
  chState = ion->createCharacteristic(ION_STATE_CHAR,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  chState->addDescriptor(new BLE2902());
  chCmd = ion->createCharacteristic(ION_CMD_CHAR,
      BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR);
  chCmd->setCallbacks(new CommandCallbacks());
  ion->start();

  BLEService *batt = server->createService(BATT_SERVICE);
  chBatt = batt->createCharacteristic(BATT_CHAR,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  chBatt->addDescriptor(new BLE2902());
  batt->start();

  BLEAdvertising *adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(ION_SERVICE);
  adv->setScanResponse(true);
  BLEDevice::startAdvertising();

  publishState();
  Serial.println("ZEPHYRA pendant advertising");
}

void loop() {
  static uint32_t lastState = 0, lastBatt = 0, lastBlink = 0;
  static uint8_t lastPublished = 255;
  static bool ledState = false;
  uint32_t now = millis();

  // Tell the app about a brownout restart for ~10 s after it connects, then clear it.
  static uint32_t connSince = 0;
  if (!connected) connSince = 0;
  else if (connSince == 0) connSince = now;
  else if (bootFlag && now - connSince > 10000) bootFlag = 0;

  if (cmdPending) {
    cmdPending = false;
    ionizer(cmdOn == 1, cmdMinutes);
    publishState();
  }

  // time limit
  if (ionOn && (int32_t)(now - ionUntil) >= 0) {
    ionizer(false, 0);
    publishState();
  }

  uint8_t s = currentState();
  if (s != lastPublished || now - lastState >= STATE_EVERY_MS) {
    lastState = now;
    lastPublished = s;
    publishState();
  }

  if (now - lastBatt >= BATT_EVERY_MS || lastBatt == 0) {
    lastBatt = now;
    uint8_t p = readBatteryPercent();
    chBatt->setValue(&p, 1);
    if (connected) chBatt->notify();
  }

  // onboard LED: fast blink = ionizer running, ON = connected, slow blink = waiting for the app
  uint32_t period = ionOn ? 150 : 700;
  if (now - lastBlink >= period) { lastBlink = now; ledState = !ledState; }
  setLed(ionOn ? ledState : (connected ? true : ledState));
  delay(10);
}
