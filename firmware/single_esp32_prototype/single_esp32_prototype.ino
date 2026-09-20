/*
 * ============================================================================
 * Smart Helmet System - Single ESP32 Benchtop Prototype
 * ============================================================================
 * Use this firmware if you are testing the entire system on a single ESP32
 * development board on your workbench before splitting into two wireless nodes.
 *
 * Pin Connections:
 *  - IR Sensor Out:        GPIO 18
 *  - MQ-3 Analog (A0):     GPIO 34 (ADC1)
 *  - MQ-3 Digital (D0):    GPIO 19
 *  - Green LED (Safe):     GPIO 21
 *  - Red LED / Buzzer:     GPIO 22
 *  - 5V Relay Module:      GPIO 23 (Ignition control)
 *  - NEO-6M GPS TX:        GPIO 16 (ESP32 RX2)
 *  - NEO-6M GPS RX:        GPIO 17 (ESP32 TX2)
 * ============================================================================
 */

#include <WiFi.h>
#include <HTTPClient.h>
#include <HardwareSerial.h>
#include <TinyGPSPlus.h>

// Pins
#define PIN_IR_SENSOR        18
#define PIN_MQ3_ANALOG       34
#define PIN_MQ3_DIGITAL      19
#define PIN_LED_GREEN        21
#define PIN_LED_RED          22
#define PIN_RELAY            23
#define PIN_GPS_RX           16
#define PIN_GPS_TX           17

#define IR_HEAD_DETECTED     LOW
#define ALCOHOL_THRESHOLD    500
#define RELAY_ON             HIGH
#define RELAY_OFF            LOW

// Wi-Fi Configuration
const char* WIFI_SSID     = "Your_WiFi_Name";
const char* WIFI_PASSWORD = "Your_WiFi_Password";
const char* BACKEND_URL   = "http://192.168.1.100:8000/api/v1/iot/telemetry";

TinyGPSPlus gps;
HardwareSerial gpsSerial(2);

bool ignitionLocked = true;
unsigned long lastSend = 0;

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("\n--- SMART HELMET SINGLE-ESP32 PROTOTYPE ---");

  pinMode(PIN_IR_SENSOR, INPUT_PULLUP);
  pinMode(PIN_MQ3_DIGITAL, INPUT);
  pinMode(PIN_LED_GREEN, OUTPUT);
  pinMode(PIN_LED_RED, OUTPUT);
  pinMode(PIN_RELAY, OUTPUT);

  digitalWrite(PIN_RELAY, RELAY_OFF);
  digitalWrite(PIN_LED_GREEN, LOW);
  digitalWrite(PIN_LED_RED, HIGH);

  gpsSerial.begin(9600, SERIAL_8N1, PIN_GPS_RX, PIN_GPS_TX);

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.printf("Connecting to %s", WIFI_SSID);
  int retry = 0;
  while (WiFi.status() != WL_CONNECTED && retry < 20) {
    delay(500);
    Serial.print(".");
    retry++;
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("\nConnected! IP: %s\n", WiFi.localIP().toString().c_str());
  } else {
    Serial.println("\nWi-Fi connection pending or offline.");
  }
}

void loop() {
  while (gpsSerial.available() > 0) {
    gps.encode(gpsSerial.read());
  }

  // 1. Read Sensors
  bool helmetWorn = (digitalRead(PIN_IR_SENSOR) == IR_HEAD_DETECTED);
  int mq3Value = analogRead(PIN_MQ3_ANALOG);
  bool alcoholDetected = (mq3Value >= ALCOHOL_THRESHOLD) || (digitalRead(PIN_MQ3_DIGITAL) == LOW);

  // 2. Hardware Interlock Rule
  if (helmetWorn && !alcoholDetected) {
    digitalWrite(PIN_RELAY, RELAY_ON);
    digitalWrite(PIN_LED_GREEN, HIGH);
    digitalWrite(PIN_LED_RED, LOW);
    ignitionLocked = false;
  } else {
    digitalWrite(PIN_RELAY, RELAY_OFF);
    digitalWrite(PIN_LED_GREEN, LOW);
    digitalWrite(PIN_LED_RED, HIGH);
    ignitionLocked = true;
  }

  // 3. Cloud Post every 1 second
  if (millis() - lastSend >= 1000) {
    lastSend = millis();

    float lat = gps.location.isValid() ? gps.location.lat() : 12.9716;
    float lng = gps.location.isValid() ? gps.location.lng() : 77.5946;
    float speed = gps.speed.isValid() ? gps.speed.kmph() : 0.0;
    int sats = gps.satellites.isValid() ? gps.satellites.value() : 0;

    Serial.printf("Status: [Helmet: %s] [Alcohol: %s (%d)] [Relay: %s] [Speed: %.1f km/h]\n",
      helmetWorn ? "WORN" : "OFF",
      alcoholDetected ? "DRUNK!" : "SAFE",
      mq3Value,
      ignitionLocked ? "LOCKED" : "UNLOCKED",
      speed
    );

    if (WiFi.status() == WL_CONNECTED) {
      HTTPClient http;
      http.begin(BACKEND_URL);
      http.addHeader("Content-Type", "application/json");

      String json = "{";
      json += "\"helmet_mac\":\"" + WiFi.macAddress() + "\",";
      json += "\"bike_mac\":\"" + WiFi.macAddress() + "\",";
      json += "\"helmet_worn\":" + String(helmetWorn ? "true" : "false") + ",";
      json += "\"alcohol_detected\":" + String(alcoholDetected ? "true" : "false") + ",";
      json += "\"alcohol_value\":" + String(mq3Value) + ",";
      json += "\"ignition_locked\":" + String(ignitionLocked ? "true" : "false") + ",";
      json += "\"latitude\":" + String(lat, 6) + ",";
      json += "\"longitude\":" + String(lng, 6) + ",";
      json += "\"speed\":" + String(speed, 2) + ",";
      json += "\"satellites\":" + String(sats);
      json += "}";

      http.POST(json);
      http.end();
    }
  }
}

