from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session
from sqlalchemy import desc

from app.core.database import get_db
from app.models.telemetry import Alert, Device, Telemetry
from app.schemas.telemetry import AlertOut, DeviceStatusOut, TelemetryPoint

router = APIRouter(prefix="/mobile", tags=["Mobile App & Dashboard REST API"])


@router.get("/status/{device_id}", response_model=DeviceStatusOut)
def get_device_realtime_status(
    device_id: int,
    db: Session = Depends(get_db)
):
    """
    Returns latest real-time status of the helmet, alcohol sensor, ignition, and GPS
    for display on the Flutter mobile app home dashboard.
    """
    device = db.query(Device).filter(Device.id == device_id).first()
    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device not found")

    latest_telemetry = (
        db.query(Telemetry)
        .filter(Telemetry.device_id == device_id)
        .order_by(desc(Telemetry.recorded_at))
        .first()
    )

    if not latest_telemetry:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No telemetry recorded yet for this device."
        )

    active_alerts_count = (
        db.query(Alert)
        .filter(Alert.device_id == device_id, Alert.resolved == False)
        .count()
    )

    return DeviceStatusOut(
        device_id=device.id,
        device_name=device.device_name,
        vehicle_plate=device.vehicle_plate,
        helmet_worn=latest_telemetry.helmet_worn,
        alcohol_detected=latest_telemetry.alcohol_detected,
        alcohol_value=latest_telemetry.alcohol_value,
        ignition_locked=latest_telemetry.ignition_locked,
        latitude=latest_telemetry.latitude,
        longitude=latest_telemetry.longitude,
        speed=latest_telemetry.speed,
        last_updated=latest_telemetry.recorded_at,
        active_alerts_count=active_alerts_count
    )


@router.get("/telemetry/recent/{device_id}", response_model=List[TelemetryPoint])
def get_recent_telemetry_points(
    device_id: int,
    limit: int = Query(50, ge=1, le=500),
    db: Session = Depends(get_db)
):
    """
    Fetches the recent GPS and telemetry coordinates for drawing
    live polylines and markers on the Leaflet map in Flutter or the Web Dashboard.
    """
    device = db.query(Device).filter(Device.id == device_id).first()
    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device not found")

    points = (
        db.query(Telemetry)
        .filter(Telemetry.device_id == device_id, Telemetry.latitude.isnot(None), Telemetry.longitude.isnot(None))
        .order_by(desc(Telemetry.recorded_at))
        .limit(limit)
        .all()
    )
    # Return in chronological order so polylines render from start to current position
    return list(reversed(points))


@router.get("/alerts/{device_id}", response_model=List[AlertOut])
def get_device_alerts(
    device_id: int,
    limit: int = Query(20, ge=1, le=100),
    db: Session = Depends(get_db)
):
    """
    Retrieves logged safety infractions (Drunk driving attempts, helmet removed while moving).
    """
    alerts = (
        db.query(Alert)
        .filter(Alert.device_id == device_id)
        .order_by(desc(Alert.created_at))
        .limit(limit)
        .all()
    )
    return alerts

