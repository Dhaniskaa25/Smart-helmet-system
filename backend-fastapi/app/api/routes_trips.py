from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy import desc

from app.core.database import get_db
from app.models.telemetry import Device, Trip
from app.schemas.telemetry import TripOut

router = APIRouter(prefix="/trips", tags=["Trip History & Analytics"])


@router.get("/{device_id}", response_model=List[TripOut])
def list_device_trips(
    device_id: int,
    db: Session = Depends(get_db)
):
    """
    Returns historical trips for the smart bike, including distance traveled,
    speed metrics, and safety violations recorded during each ride.
    """
    device = db.query(Device).filter(Device.id == device_id).first()
    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device not found")

    trips = (
        db.query(Trip)
        .filter(Trip.device_id == device_id)
        .order_by(desc(Trip.start_time))
        .all()
    )
    return trips

