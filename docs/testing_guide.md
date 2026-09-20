# Smart Helmet & Motorcycle Interlock: Testing & Setup Guide

This guide walks you through setting up and testing the full end-to-end system: Backend, MySQL Database, Web Dashboard with Leaflet, Hardware Firmware, and Flutter Mobile Application.

---

## 1. Quick Start: FastAPI Backend & Automated Tests

The backend is built with Python 3 and FastAPI. It supports **MySQL** for production and **SQLite** for instant zero-configuration local development.

### Step 1: Activate Virtual Environment
Open a terminal in `backend-fastapi/`:
```bash
# Windows PowerShell
.\.venv\Scripts\Activate.ps1

# Or run directly via .venv python:
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8000
```

### Step 2: Run Automated Tests
Verify all safety rules, alert generation, and API endpoints:
```bash
.\.venv\Scripts\pytest.exe tests/test_api.py -v
```

### Step 3: Access Interactive API Documentation
Once started, visit:
- **Swagger UI**: [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)
- **ReDoc**: [http://127.0.0.1:8000/redoc](http://127.0.0.1:8000/redoc)

---

## 2. MySQL Database Setup (Production)

If you are running a local MySQL server:
1. Log into your MySQL CLI:
   ```bash
   mysql -u root -p
   ```
2. Execute the schema script:
   ```sql
   SOURCE d:/Projects/smart-helmet-system/backend-fastapi/database/schema.sql;
   ```
3. Update your `.env` file in `backend-fastapi/`:
   ```ini
   DATABASE_URL="mysql+pymysql://root:YOUR_PASSWORD@localhost:3306/smart_helmet_db"
   ```

---

## 3. Web Dashboard (Interactive Leaflet Map)

The Web Dashboard visualizes the motorcycle's live GPS location, polyline breadcrumbs, and real-time telemetry from the sensors.

1. Ensure the FastAPI backend is running on `http://127.0.0.1:8000`.
2. Open `web_dashboard/index.html` directly in any modern browser (Chrome, Edge, Firefox).
3. Click the **"Simulate Ride"** button in the top right to start a live simulation:
   - Watch the motorcycle marker navigate the map in real time.
   - Observe the breadcrumb trail being drawn.
   - Watch the safety indicators switch when drunk driving and helmet removal infractions are automatically injected!

---

## 4. Hardware Simulation via Python Script

To test the backend without physical ESP32 boards connected:
```bash
.\backend-fastapi\.venv\Scripts\python.exe scripts\simulate_esp32.py
```
This script acts as the ESP32 Bike Node, sending realistic sensor readings and GPS coordinates to the cloud backend.

---

## 5. ESP32 Firmware Flashing & Calibration

### When using 2 ESP32 Boards:
1. Mount the **Helmet Node** ESP32, IR sensor, MQ-3 sensor, LEDs, and buzzer on the helmet.
2. Flash `firmware/helmet_node/helmet_node.ino`.
3. Flash `firmware/bike_node/bike_node.ino` to the motorcycle's ESP32.
4. Set your phone hotspot credentials (`WIFI_SSID` and `WIFI_PASSWORD`) in `bike_node.ino`.
5. Point `BACKEND_API_URL` to your computer's local IP (e.g., `http://192.168.1.50:8000/api/v1/iot/telemetry`).

### When prototyping on 1 Benchtop ESP32:
- Flash `firmware/single_esp32_prototype/single_esp32_prototype.ino` with all sensors wired to the single board.

---

## 6. Flutter Mobile Application

1. Open `mobile_app/` in your IDE or terminal.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run on your connected device or emulator:
   ```bash
   flutter run
   ```
4. If testing on Android Emulator, change the backend URL to `http://10.0.2.2:8000` via the in-app settings dialog. If on a physical phone, set it to your computer's Wi-Fi LAN IP (e.g. `http://192.168.1.X:8000`).

