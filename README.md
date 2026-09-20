# Smart Helmet & Motorcycle Ignition Interlock IoT System

An end-to-end IoT safety system that prevents motorcycle ignition unless the rider is wearing their helmet and passes a blood-alcohol concentration (BAC) breath test. Real-time telemetry (helmet status, alcohol readings, ignition status, GPS speed, and coordinates) is transmitted to a cloud backend and visualized on a Flutter mobile app and an interactive Leaflet map.

---

## 1. System Architecture

```
[Helmet Unit]                             [Motorcycle Unit]
  - IR Sensor (GPIO 18)                     - NEO-6M GPS (RX2/TX2)
  - MQ-3 Alcohol Sensor (GPIO 34)           - 5V Ignition Relay (GPIO 23)
  - ESP32 (ESP-NOW Broadcast)               - ESP32 (ESP-NOW Receiver & WiFi)
         |                                           |
         +=========== ESP-NOW (<5ms) ===============>+
                                                     |
                                           HTTP POST (WiFi/Hotspot)
                                                     v
                                         [FastAPI Cloud Backend]
                                                     |
                                            MySQL Database
                                                     |
                         +---------------------------+---------------------------+
                         |                                                       |
                         v                                                       v
               [Flutter Mobile App]                                    [Web Leaflet Dashboard]
            (flutter_map / Leaflet OSM)                                (Leaflet.js / CartoDB)
```

---

## 2. Directory Structure

```
smart-helmet-system/
├── backend-fastapi/            # Production Python FastAPI REST Backend
│   ├── app/                    # API routes, models, schemas, and safety services
│   ├── database/schema.sql     # MySQL database creation & seed script
│   ├── tests/test_api.py       # Automated unit & integration tests (5/5 Passing)
│   ├── requirements.txt        # Backend dependencies
│   └── pytest.ini
├── backend-node/               # Alternative Node.js 14 Ingestion Service
│   ├── server.js               # Express + mysql2 service
│   └── package.json
├── firmware/                   # ESP32 C++ Arduino Firmware
│   ├── helmet_node/            # Helmet ESP32: IR + MQ-3 + ESP-NOW Transmitter
│   ├── bike_node/              # Bike ESP32: Relay Interlock + GPS + HTTP Client
│   ├── single_esp32_prototype/ # All-in-one benchtop prototype firmware
│   └── README.md               # Wiring tables, pinouts, and calibration steps
├── web_dashboard/              # Real-time Leaflet.js Web Tracking Dashboard
│   ├── index.html              # Modern dark-mode dashboard UI
│   ├── app.js                  # Live marker, polyline breadcrumbs, and simulator
│   └── style.css
├── mobile_app/                 # Flutter Cross-Platform Mobile Application
│   ├── lib/                    # Dashboard, flutter_map (Leaflet), Alerts, and API
│   └── pubspec.yaml
├── scripts/                    # Hardware simulator scripts
│   └── simulate_esp32.py       # Python script generating realistic ride scenarios
└── docs/                       # Engineering Documentation
    ├── circuit_diagrams.md     # Full schematics & motorcycle electrical wiring
    └── testing_guide.md        # Step-by-step test execution guide
```

---

## 3. Quick Start

### 1. Run Automated Backend Tests
```bash
cd backend-fastapi
.\.venv\Scripts\python.exe -m pytest -v
```

### 2. Start the FastAPI Server
```bash
cd backend-fastapi
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8000
```
- API Documentation: [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)

### 3. Open the Leaflet Web Dashboard
Simply open `web_dashboard/index.html` in your web browser. Click **"Simulate Ride"** to watch live vehicle tracking, telemetry dials, and safety interlock reactions!

### 4. Run Telemetry Hardware Simulator
```bash
.\backend-fastapi\.venv\Scripts\python.exe scripts\simulate_esp32.py
```
This pushes simulated real-time ESP32 frames to the server with alternating safe and infraction events.

### 5. Run Flutter Mobile App
```bash
cd mobile_app
flutter pub get
flutter run
```

