from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.models.telemetry import Device, Telemetry, User
from app.schemas.telemetry import IoTTelemetryIn, IoTTelemetryResponse
from app.services.alert_service import SafetyAlertService

router = APIRouter(prefix="/iot", tags=["IoT Device Ingestion"])


@router.post("/telemetry", response_model=IoTTelemetryResponse, status_code=status.HTTP_201_CREATED)
def receive_iot_telemetry(
    payload: IoTTelemetryIn,
    db: Session = Depends(get_db)
):
    """
    Primary ingestion endpoint for the ESP32 Bike Node:
    - Verifies device MAC addresses (auto-provisions demo device if brand new)
    - Enforces safety interlock rules (Helmet worn + Alcohol safe)
    - Records telemetry (IR, MQ-3, GPS coordinates, Speed)
    - Records real-time safety alerts if thresholds breached
    - Returns server decision back to ESP32
    """
    now = datetime.now(timezone.utc)

    # 1. Lookup Device or auto-provision for rapid prototyping
    device = db.query(Device).filter(
        (Device.bike_mac == payload.bike_mac) | (Device.helmet_mac == payload.helmet_mac)
    ).first()

    if not device:
        # Create a default user if none exists
        demo_user = db.query(User).first()
        if not demo_user:
            demo_user = User(
                name="Smart Rider",
                email="rider@iot.local",
                phone="+1000000000"
            )
            db.add(demo_user)
            db.flush()

        device = Device(
            user_id=demo_user.id,
            device_name="Connected Smart Bike",
            helmet_mac=payload.helmet_mac,
            bike_mac=payload.bike_mac,
            vehicle_plate="IOT-HELMET-01"
        )
        db.add(device)
        db.flush()

    # 2. Evaluate Ignition Safety Command
    ignition_cmd = SafetyAlertService.determine_ignition_command(payload)
    is_locked = (ignition_cmd == "LOCK_IGNITION")

    # 3. Evaluate and persist any safety alerts
    alert_type = SafetyAlertService.evaluate_and_record_alerts(db, device, payload)

    # 4. Save Telemetry Log
    telemetry_entry = Telemetry(
        device_id=device.id,
        helmet_worn=payload.helmet_worn,
        alcohol_detected=payload.alcohol_detected,
        alcohol_value=payload.alcohol_value,
        ignition_locked=is_locked,
        latitude=payload.latitude,
        longitude=payload.longitude,
        speed=payload.speed or 0.0,
        satellites=payload.satellites or 0,
        recorded_at=now
    )
    db.add(telemetry_entry)
    db.commit()
    db.refresh(telemetry_entry)

    return IoTTelemetryResponse(
        success=True,
        telemetry_id=telemetry_entry.id,
        ignition_command=ignition_cmd,
        alert_triggered=alert_type,
        server_time=now
    )

