/*
 * ============================================================================
 * Smart Helmet System - Motorcycle Bike Node (ESP32)
 * ============================================================================
 * Hardware Components:
 *  - ESP32 Development Board
 *  - 5V Relay Module (Controls ignition coil or electric starter circuit)
 *  - NEO-6M GPS Module (Connected to HardwareSerial UART2: RX2=16, TX2=17)
 *  - Status LED (GPIO 2 onboard)
 *  - Powered by 12V to 5V DC-DC Buck Converter from motorcycle battery
 *
 * Responsibilities:
 *  - Receives wireless telemetry from Helmet Node via ESP-NOW (<5ms latency)
 *  - Enforces local hardware interlock on motorcycle ignition relay
 *  - Parses GPS coordinates, speed, and time from NEO-6M
 *  - Posts consolidated telemetry to FastAPI Cloud Backend over Wi-Fi
 * ============================================================================
 */

#include <esp_now.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <HardwareSerial.h>
#include <TinyGPSPlus.h>

// ---------------------------------------------------------------------------
// PIN DEFINITIONS
// ---------------------------------------------------------------------------
#define PIN_RELAY            23    // Controls motorcycle ignition circuit
#define PIN_STATUS_LED       2     // Onboard LED indicator
#define PIN_GPS_RX           16    // ESP32 RX2 connects to GPS TX
#define PIN_GPS_TX           17    // ESP32 TX2 connects to GPS RX

// ---------------------------------------------------------------------------
// CONFIGURATION
// ---------------------------------------------------------------------------
// Relay logic: Many relay modules are ACTIVE-LOW (LOW turns on relay).
// Set to LOW if active-low, or HIGH if active-high.
#define RELAY_IGNITION_ON    HIGH
#define RELAY_IGNITION_OFF   LOW

// Wi-Fi Credentials (Connecting to rider's smartphone hotspot)
const char* WIFI_SSID     = "RiderPhoneHotspot";
const char* WIFI_PASSWORD = "HotspotPassword123";

// FastAPI Cloud Backend Telemetry Ingest URL
const char* BACKEND_API_URL = "http://192.168.4.1:8000/api/v1/iot/telemetry";

// Failsafe Timeout: If no packet received from helmet within 3 seconds, lock ignition
const unsigned long HELMET_PACKET_TIMEOUT_MS = 3000;

// ---------------------------------------------------------------------------
// DATA STRUCTURES
// ---------------------------------------------------------------------------
typedef struct struct_helmet_telemetry {
  char helmet_mac[18];
  bool helmet_worn;
  bool alcohol_detected;
  float alcohol_raw_adc;
  unsigned long timestamp_ms;
} struct_helmet_telemetry;

struct_helmet_telemetry latestHelmetData;
volatile bool newHelmetPacketReceived = false;
unsigned long lastHelmetPacketTime = 0;

// GPS Object and Serial Port
TinyGPSPlus gps;
HardwareSerial gpsSerial(2); // UART2

// State flags
bool currentIgnitionLocked = true;

// ---------------------------------------------------------------------------
// ESP-NOW RECEIVE CALLBACK
// ---------------------------------------------------------------------------
void onDataRecv(const uint8_t *mac, const uint8_t *incomingData, int len) {
  if (len == sizeof(latestHelmetData)) {
    memcpy(&latestHelmetData, incomingData, sizeof(latestHelmetData));
    newHelmetPacketReceived = true;
    lastHelmetPacketTime = millis();
  }
}

// ---------------------------------------------------------------------------
// HARDWARE RELAY CONTROL LOGIC
// ---------------------------------------------------------------------------
void updateIgnitionRelay(bool helmetWorn, bool alcoholDetected, bool helmetTimedOut) {
  // Motorcycle is ONLY allowed to run if:
  // 1. Helmet packet was received within timeout
  // 2. Helmet is worn
  // 3. Alcohol is NOT detected
  if (!helmetTimedOut && helmetWorn && !alcoholDetected) {
    // Permitted: Unlock Ignition
    digitalWrite(PIN_RELAY, RELAY_IGNITION_ON);
    digitalWrite(PIN_STATUS_LED, HIGH);
    currentIgnitionLocked = false;
  } else {
    // Interlock Engaged: Lock Ignition
    digitalWrite(PIN_RELAY, RELAY_IGNITION_OFF);
    digitalWrite(PIN_STATUS_LED, LOW);
    currentIgnitionLocked = true;
  }
}

// ---------------------------------------------------------------------------
// CLOUD BACKEND TRANSMISSION
// ---------------------------------------------------------------------------
void sendTelemetryToBackend(float lat, float lng, float speed, int sats) {
  if (WiFi.status() != WL_CONNECTED) {
    return; // Will retry next cycle
  }

  HTTPClient http;
  http.begin(BACKEND_API_URL);
  http.addHeader("Content-Type", "application/json");

  // Construct JSON Payload
  String jsonPayload = "{";
  jsonPayload += "\"helmet_mac\":\"" + String(latestHelmetData.helmet_mac) + "\",";
  jsonPayload += "\"bike_mac\":\"" + WiFi.macAddress() + "\",";
  jsonPayload += "\"helmet_worn\":" + String(latestHelmetData.helmet_worn ? "true" : "false") + ",";
  jsonPayload += "\"alcohol_detected\":" + String(latestHelmetData.alcohol_detected ? "true" : "false") + ",";
  jsonPayload += "\"alcohol_value\":" + String(latestHelmetData.alcohol_raw_adc, 2) + ",";
  jsonPayload += "\"ignition_locked\":" + String(currentIgnitionLocked ? "true" : "false") + ",";
  jsonPayload += "\"latitude\":" + (lat != 0.0 ? String(lat, 6) : "null") + ",";
  jsonPayload += "\"longitude\":" + (lng != 0.0 ? String(lng, 6) : "null") + ",";
  jsonPayload += "\"speed\":" + String(speed, 2) + ",";
  jsonPayload += "\"satellites\":" + String(sats);
  jsonPayload += "}";

  int httpResponseCode = http.POST(jsonPayload);
  if (httpResponseCode > 0) {
    Serial.printf("[HTTP] Telemetry POST Status: %d\n", httpResponseCode);
  } else {
    Serial.printf("[HTTP] Error sending POST: %s\n", http.errorToString(httpResponseCode).c_str());
  }
  http.end();
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("\n[BIKE NODE] Initializing Smart Motorcycle Control Unit...");

  // Initialize Pins
  pinMode(PIN_RELAY, OUTPUT);
  pinMode(PIN_STATUS_LED, OUTPUT);
  digitalWrite(PIN_RELAY, RELAY_IGNITION_OFF); // Locked by default
  digitalWrite(PIN_STATUS_LED, LOW);

  // Initialize GPS UART2 (9600 Baud for NEO-6M)
  gpsSerial.begin(9600, SERIAL_8N1, PIN_GPS_RX, PIN_GPS_TX);
  Serial.println("[BIKE NODE] GPS UART initialized on RX:16, TX:17");

  // Initialize Wi-Fi in dual mode (STA for ESP-NOW & AP connection)
  WiFi.mode(WIFI_AP_STA);
  Serial.print("[BIKE NODE] Bike MAC Address: ");
  Serial.println(WiFi.macAddress());

  // Connect to rider hotspot
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.print("[BIKE NODE] Connecting to Wi-Fi Hotspot: ");
  Serial.println(WIFI_SSID);

  // Initialize ESP-NOW
  if (esp_now_init() != ESP_OK) {
    Serial.println("[ERROR] Failed to initialize ESP-NOW!");
    return;
  }
  esp_now_register_recv_cb(onDataRecv);
  Serial.println("[BIKE NODE] ESP-NOW Receiver Active. Listening for Helmet Node...");
}

unsigned long lastCloudSync = 0;
const unsigned long CLOUD_SYNC_INTERVAL = 1000; // Push to cloud every 1 second

void loop() {
  // 1. Read & Feed GPS Data stream
  while (gpsSerial.available() > 0) {
    gps.encode(gpsSerial.read());
  }

  // 2. Check Helmet Connection Timeout
  bool helmetTimedOut = (millis() - lastHelmetPacketTime > HELMET_PACKET_TIMEOUT_MS);

  // 3. Local Interlock Enforcement
  updateIgnitionRelay(
    latestHelmetData.helmet_worn,
    latestHelmetData.alcohol_detected,
    helmetTimedOut
  );

  // 4. Periodically transmit telemetry to FastAPI Cloud
  if (millis() - lastCloudSync >= CLOUD_SYNC_INTERVAL) {
    lastCloudSync = millis();

    float lat = gps.location.isValid() ? gps.location.lat() : 0.0;
    float lng = gps.location.isValid() ? gps.location.lng() : 0.0;
    float speed = gps.speed.isValid() ? gps.speed.kmph() : 0.0;
    int sats = gps.satellites.isValid() ? gps.satellites.value() : 0;

    Serial.printf("[STATUS] Helmet: %s | Drunk: %s | Relay: %s | GPS: (%.4f, %.4f) | Speed: %.1f km/h\n",
      helmetTimedOut ? "DISCONNECTED" : (latestHelmetData.helmet_worn ? "WORN" : "REMOVED"),
      latestHelmetData.alcohol_detected ? "POSITIVE" : "NEGATIVE",
      currentIgnitionLocked ? "LOCKED" : "UNLOCKED",
      lat, lng, speed
    );

    sendTelemetryToBackend(lat, lng, speed, sats);
  }
}

