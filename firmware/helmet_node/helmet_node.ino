/*
 * ============================================================================
 * Smart Helmet System - Helmet Node (ESP32)
 * ============================================================================
 * Hardware Components:
 *  - ESP32 Development Board
 *  - IR Proximity / Obstacle Sensor (Detects head inside helmet)
 *  - MQ-3 Alcohol Gas Sensor (Detects breath alcohol concentration)
 *  - Status LEDs (Green = Safe/Worn, Red = Warning/Drunk)
 *  - Active Buzzer (Audible warning tone)
 *  - 3.7V LiPo Battery + TP4056 Charger Module
 *
 * Communication:
 *  - ESP-NOW Protocol: Direct peer-to-peer 2.4GHz radio to Bike Node
 *  - Zero dependency on internet or Wi-Fi routers
 * ============================================================================
 */

#include <esp_now.h>
#include <WiFi.h>

// ---------------------------------------------------------------------------
// PIN DEFINITIONS
// ---------------------------------------------------------------------------
#define PIN_IR_SENSOR        18    // Digital input from IR proximity sensor
#define PIN_MQ3_ANALOG       34    // ADC1 input for MQ-3 analog voltage
#define PIN_MQ3_DIGITAL      19    // Digital threshold pin from MQ-3 board
#define PIN_LED_GREEN        21    // Green LED: System ready & safe
#define PIN_LED_RED          22    // Red LED: Infraction / Drunk / No Helmet
#define PIN_BUZZER           25    // Active Buzzer for rider warnings

// ---------------------------------------------------------------------------
// CONFIGURATION & THRESHOLDS
// ---------------------------------------------------------------------------
// Most IR obstacle sensors output LOW when an object/head is close
const bool IR_HEAD_DETECTED_STATE = LOW;

// MQ-3 ADC calibration threshold (ESP32 12-bit ADC range: 0 - 4095)
// Values below 500 typically represent sober/clean air.
// Adjust this value based on ambient pre-heating and calibration.
const int ALCOHOL_THRESHOLD_ADC = 500;

// Broadcast MAC Address of the Bike Node (Replace with your Bike ESP32 MAC)
// Or use FF:FF:FF:FF:FF:FF for initial pairing broadcast
uint8_t bikeNodeAddress[] = {0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF};

// ---------------------------------------------------------------------------
// DATA PACKET STRUCTURE (Must match Bike Node struct)
// ---------------------------------------------------------------------------
typedef struct struct_helmet_telemetry {
  char helmet_mac[18];
  bool helmet_worn;
  bool alcohol_detected;
  float alcohol_raw_adc;
  unsigned long timestamp_ms;
} struct_helmet_telemetry;

struct_helmet_telemetry helmetData;
esp_now_peer_info_t peerInfo;

// Callback when ESP-NOW data is sent
void onDataSent(const uint8_t *mac_addr, esp_now_send_status_t status) {
  // Serial.print("ESP-NOW Send Status: ");
  // Serial.println(status == ESP_NOW_SEND_SUCCESS ? "Success" : "Failed");
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("\n[HELMET NODE] Initializing Smart Helmet Sensor Suite...");

  // Initialize GPIOs
  pinMode(PIN_IR_SENSOR, INPUT_PULLUP);
  pinMode(PIN_MQ3_DIGITAL, INPUT);
  pinMode(PIN_LED_GREEN, OUTPUT);
  pinMode(PIN_LED_RED, OUTPUT);
  pinMode(PIN_BUZZER, OUTPUT);

  digitalWrite(PIN_LED_GREEN, LOW);
  digitalWrite(PIN_LED_RED, LOW);
  digitalWrite(PIN_BUZZER, LOW);

  // Set Wi-Fi to Station mode for ESP-NOW
  WiFi.mode(WIFI_STA);
  String macStr = WiFi.macAddress();
  macStr.toCharArray(helmetData.helmet_mac, 18);
  Serial.print("[HELMET NODE] MAC Address: ");
  Serial.println(helmetData.helmet_mac);

  // Initialize ESP-NOW
  if (esp_now_init() != ESP_OK) {
    Serial.println("[ERROR] Failed to initialize ESP-NOW!");
    return;
  }
  esp_now_register_send_cb(onDataSent);

  // Register Peer (Bike Node)
  memcpy(peerInfo.peer_addr, bikeNodeAddress, 6);
  peerInfo.channel = 0;  
  peerInfo.encrypt = false;
  
  if (esp_now_add_peer(&peerInfo) != ESP_OK) {
    Serial.println("[WARNING] Failed to add peer. Retrying with broadcast...");
  }

  Serial.println("[HELMET NODE] Preheating MQ-3 sensor (10 seconds warm-up)...");
  // Quick preheat indication
  for (int i = 0; i < 5; i++) {
    digitalWrite(PIN_LED_GREEN, HIGH);
    digitalWrite(PIN_LED_RED, HIGH);
    delay(200);
    digitalWrite(PIN_LED_GREEN, LOW);
    digitalWrite(PIN_LED_RED, LOW);
    delay(200);
  }
  Serial.println("[HELMET NODE] Ready for active monitoring.");
}

void loop() {
  // 1. Read IR Sensor (Helmet Worn Status)
  int irReading = digitalRead(PIN_IR_SENSOR);
  bool isHelmetWorn = (irReading == IR_HEAD_DETECTED_STATE);

  // 2. Read MQ-3 Alcohol Sensor
  int mq3Adc = analogRead(PIN_MQ3_ANALOG);
  int mq3Digital = digitalRead(PIN_MQ3_DIGITAL);
  
  // Alcohol is considered detected if ADC exceeds threshold OR digital trigger fires
  bool isAlcoholDetected = (mq3Adc >= ALCOHOL_THRESHOLD_ADC) || (mq3Digital == LOW);

  // 3. Local Feedback & Safety Evaluation
  if (!isHelmetWorn) {
    // Helmet removed: Red LED ON, short reminder beep
    digitalWrite(PIN_LED_GREEN, LOW);
    digitalWrite(PIN_LED_RED, HIGH);
    digitalWrite(PIN_BUZZER, LOW);
  } else if (isAlcoholDetected) {
    // Drunk Rider: Red LED ON + Constant Alarm Buzzing
    digitalWrite(PIN_LED_GREEN, LOW);
    digitalWrite(PIN_LED_RED, HIGH);
    digitalWrite(PIN_BUZZER, HIGH); // Continuous warning
  } else {
    // All Safe: Green LED ON, Red & Buzzer OFF
    digitalWrite(PIN_LED_GREEN, HIGH);
    digitalWrite(PIN_LED_RED, LOW);
    digitalWrite(PIN_BUZZER, LOW);
  }

  // 4. Prepare Telemetry Payload
  helmetData.helmet_worn = isHelmetWorn;
  helmetData.alcohol_detected = isAlcoholDetected;
  helmetData.alcohol_raw_adc = (float)mq3Adc;
  helmetData.timestamp_ms = millis();

  // 5. Transmit packet to Bike Node via ESP-NOW
  esp_err_t result = esp_now_send(bikeNodeAddress, (uint8_t *) &helmetData, sizeof(helmetData));

  // Debug Output
  Serial.printf("[TELEMETRY] Helmet: %s | Alcohol: %s (ADC: %d) | Send: %s\n",
    isHelmetWorn ? "WORN" : "NOT WORN",
    isAlcoholDetected ? "DETECTED (DRUNK!)" : "CLEAN",
    mq3Adc,
    result == ESP_OK ? "OK" : "ERROR"
  );

  // 500ms transmission interval for real-time responsiveness
  delay(500);
}

