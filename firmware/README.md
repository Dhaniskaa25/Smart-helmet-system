# Smart Helmet & Motorcycle Interlock Firmware Guide

This directory contains Arduino/ESP32 C++ firmware for the Smart Helmet system.

---

## 1. Directory Structure

- `helmet_node/`: Firmware for the ESP32 mounted inside the rider's helmet. Reads IR and MQ-3 sensors and transmits data wirelessly over ESP-NOW.
- `bike_node/`: Firmware for the ESP32 installed on the motorcycle. Receives ESP-NOW packets from the helmet, controls the 5V ignition interlock relay, reads NEO-6M GPS, and transmits telemetry to the FastAPI backend over Wi-Fi.
- `single_esp32_prototype/`: All-in-one benchtop prototype firmware for testing all sensors on a single ESP32 before building separate wireless modules.

---

## 2. Required Arduino IDE Libraries

Install these libraries via **Tools -> Manage Libraries...** in Arduino IDE:
1. **TinyGPSPlus** by Mikal Hart (for parsing NMEA sentences from the NEO-6M GPS module).
2. **ESP32 Board Package** (version 2.0.x or 3.0.x via Board Manager URL: `https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_index.json`).

---

## 3. Wiring Tables

### A. Helmet Node (ESP32)
| Component | Pin on Sensor | ESP32 Pin | Notes |
| :--- | :--- | :--- | :--- |
| **IR Obstacle Sensor** | VCC | 3.3V / 5V | Power |
| | GND | GND | Ground |
| | OUT | GPIO 18 | Digital head detection (LOW = Worn) |
| **MQ-3 Alcohol Sensor**| VCC | 5V (VIN) | Heater requires 5V |
| | GND | GND | Ground |
| | A0 (Analog Out) | GPIO 34 | ADC1 input (alcohol level) |
| | D0 (Digital Out)| GPIO 19 | Digital threshold trigger |
| **Status LEDs** | Green Anode (+) | GPIO 21 | Safe indicator (via 220Ω resistor) |
| | Red Anode (+) | GPIO 22 | Infraction indicator (via 220Ω resistor) |
| **Active Buzzer** | Positive (+) | GPIO 25 | Warning tone |
| | Negative (-) | GND | Ground |
| **Battery Power** | 3.7V LiPo | TP4056 -> VIN | 5V boost converter into ESP32 VIN |

### B. Bike Node (ESP32)
| Component | Pin on Module | ESP32 Pin | Notes |
| :--- | :--- | :--- | :--- |
| **5V Relay Module** | VCC | 5V (VIN) | Relay coil power |
| | GND | GND | Ground |
| | IN | GPIO 23 | Signal to switch motorcycle ignition |
| | COM / NO | Ignition Wire | Wired in series with motorcycle kill switch / starter relay |
| **NEO-6M GPS Module** | VCC | 3.3V or 5V | Power |
| | GND | GND | Ground |
| | TX | GPIO 16 (RX2)| Receives GPS NMEA sentences |
| | RX | GPIO 17 (TX2)| Transmits configuration commands |
| **Power Supply** | Motorcycle 12V | LM2596 Buck Converter | Steps 12V down to clean 5.0V for ESP32 VIN |

---

## 4. How to Find & Pair ESP32 MAC Addresses

1. Upload `helmet_node.ino` to the helmet ESP32 and open the Serial Monitor at 115200 baud.
2. Note the printed MAC address (e.g., `24:6F:28:B2:1A:4C`).
3. Upload `bike_node.ino` to the bike ESP32 and note its MAC address.
4. Replace `bikeNodeAddress` in `helmet_node.ino` with the bike ESP32 MAC address so ESP-NOW packets route directly to your bike.

---

## 5. Sensor Calibration

### MQ-3 Alcohol Gas Sensor:
- **Preheating**: The MQ-3 requires a pre-heating phase of 20–30 seconds on power-up so the internal SnO2 heating element stabilizes.
- **Baseline calibration**: In clean air, the analog ADC reading is typically between 200 and 450.
- **Threshold setting**: Set `ALCOHOL_THRESHOLD_ADC` (default `500`). When alcohol vapor (e.g. hand sanitizer or breath sample) is introduced, the ADC reading quickly spikes above 1000–3000, instantly triggering the lock and alarm.

### IR Sensor:
- Adjust the tiny potentiometer on the IR sensor board so that the indicator LED switches reliably only when an object (head) is within 2–5 cm of the sensor inside the helmet liner.

