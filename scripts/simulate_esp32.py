"""
Smart Helmet & Motorcycle Interlock System - Hardware Telemetry Simulator
Simulates the ESP32 Bike Node transmitting data packets to the FastAPI backend.
"""

import time
import math
import random
import requests

API_URL = "http://127.0.0.1:8000/api/v1/iot/telemetry"

# Device Identifiers
HELMET_MAC = "24:6F:28:B2:1A:4C"
BIKE_MAC = "24:6F:28:B2:1B:5D"


def run_simulation():
    print("=" * 70)
    print(" Smart Helmet & Motorcycle Interlock System: Telemetry Simulator")
    print("=" * 70)
    print(f"Target API: {API_URL}")
    print(f"Helmet Node MAC: {HELMET_MAC}")
    print(f"Bike Node MAC:   {BIKE_MAC}")
    print("\nSimulating live ride with periodic safety tests (Press Ctrl+C to stop)...")

    # Base GPS Coordinates (e.g. Bangalore center: 12.9716, 77.5946)
    lat = 12.971598
    lng = 77.594562
    speed = 0.0
    step = 0

    while True:
        step += 1

        # Movement simulation
        lat += 0.00025 * math.cos(step * 0.15)
        lng += 0.00025 * math.sin(step * 0.15)
        speed = max(0.0, 30.0 + 12.0 * math.sin(step * 0.2))

        # Default: Safe conditions
        helmet_worn = True
        alcohol_detected = False
        alcohol_value = 110.0 + random.uniform(-10.0, 15.0)

        scenario_name = "NORMAL RIDE (SAFE)"

        # Scenario A: Drunk Driving Test (Steps 12 to 16)
        if 12 <= (step % 30) <= 16:
            scenario_name = "DRUNK DRIVING TEST (INFRACTION)"
            alcohol_detected = True
            alcohol_value = 750.0 + random.uniform(0.0, 50.0)

        # Scenario B: Helmet Removed While Moving (Steps 24 to 27)
        elif 24 <= (step % 30) <= 27:
            scenario_name = "HELMET REMOVED IN MOTION (INFRACTION)"
            helmet_worn = False

        # Calculate local interlock state
        ignition_locked = (not helmet_worn) or alcohol_detected

        payload = {
            "helmet_mac": HELMET_MAC,
            "bike_mac": BIKE_MAC,
            "helmet_worn": helmet_worn,
            "alcohol_detected": alcohol_detected,
            "alcohol_value": round(alcohol_value, 2),
            "ignition_locked": ignition_locked,
            "latitude": round(lat, 6),
            "longitude": round(lng, 6),
            "speed": round(speed, 1),
            "satellites": 8
        }

        try:
            resp = requests.post(API_URL, json=payload, timeout=3.0)
            if resp.status_code == 201:
                data = resp.json()
                cmd = data.get("ignition_command")
                alert = data.get("alert_triggered")
                print(f"[{step:03d}] [{scenario_name}]")
                print(f"      Sensors: Helmet={helmet_worn} | Alcohol={alcohol_value:.1f} ADC | Speed={speed:.1f} km/h")
                print(f"      Backend Decision: {cmd} | Alert: {alert or 'None'}")
                print(f"      GPS: ({lat:.5f}, {lng:.5f})")
                print("-" * 70)
            else:
                print(f"[ERROR] HTTP {resp.status_code}: {resp.text}")
        except Exception as e:
            print(f"[CONNECTION ERROR] Could not reach backend: {e}")

        time.sleep(1.5)


if __name__ == "__main__":
    run_simulation()

