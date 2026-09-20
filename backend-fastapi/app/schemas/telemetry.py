from datetime import datetime
from typing import Optional, List
from pydantic import BaseModel, Field, ConfigDict


# ---------------------------------------------------------------------------
# IoT Ingress Schemas (From ESP32)
# ---------------------------------------------------------------------------
class IoTTelemetryIn(BaseModel):
    helmet_mac: str = Field(..., description="MAC address of the Helmet ESP32 node")
    bike_mac: str = Field(..., description="MAC address of the Bike ESP32 node")
    helmet_worn: bool = Field(..., description="True if IR sensor detects head presence")
    alcohol_detected: bool = Field(..., description="True if MQ-3 detects alcohol above threshold")
    alcohol_value: float = Field(..., description="Raw ADC or calibrated BAC PPM reading")
    ignition_locked: bool = Field(..., description="True if relay is open/cut off, False if enabled")
    latitude: Optional[float] = Field(None, ge=-90.0, le=90.0, description="GPS Latitude")
    longitude: Optional[float] = Field(None, ge=-180.0, le=180.0, description="GPS Longitude")
    speed: Optional[float] = Field(0.0, ge=0.0, description="GPS Speed in km/h")
    satellites: Optional[int] = Field(0, ge=0, description="Satellite count")

    model_config = ConfigDict(
        json_schema_extra={
            "example": {
                "helmet_mac": "24:6F:28:B2:1A:4C",
                "bike_mac": "24:6F:28:B2:1B:5D",
                "helmet_worn": True,
                "alcohol_detected": False,
                "alcohol_value": 142.5,
                "ignition_locked": False,
                "latitude": 12.9716,
                "longitude": 77.5946,
                "speed": 34.5,
                "satellites": 7
            }
        }
    )


class IoTTelemetryResponse(BaseModel):
    success: bool
    telemetry_id: int
    ignition_command: str  # "ALLOW_IGNITION" or "LOCK_IGNITION"
    alert_triggered: Optional[str] = None
    server_time: datetime


# ---------------------------------------------------------------------------
# Mobile & Dashboard Egress Schemas (For Flutter & Leaflet)
# ---------------------------------------------------------------------------
class DeviceStatusOut(BaseModel):
    device_id: int
    device_name: str
    vehicle_plate: Optional[str]
    helmet_worn: bool
    alcohol_detected: bool
    alcohol_value: float
    ignition_locked: bool
    latitude: Optional[float]
    longitude: Optional[float]
    speed: float
    last_updated: datetime
    active_alerts_count: int

    model_config = ConfigDict(from_attributes=True)


class TelemetryPoint(BaseModel):
    id: int
    latitude: float
    longitude: float
    speed: float
    helmet_worn: bool
    alcohol_detected: bool
    ignition_locked: bool
    recorded_at: datetime

    model_config = ConfigDict(from_attributes=True)


class AlertOut(BaseModel):
    id: int
    device_id: int
    alert_type: str
    severity: str
    alcohol_value: Optional[float]
    speed: Optional[float]
    latitude: Optional[float]
    longitude: Optional[float]
    resolved: bool
    details: Optional[str]
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class TripOut(BaseModel):
    id: int
    device_id: int
    start_time: datetime
    end_time: Optional[datetime]
    start_latitude: Optional[float]
    start_longitude: Optional[float]
    end_latitude: Optional[float]
    end_longitude: Optional[float]
    max_speed: float
    average_speed: float
    distance_km: float
    drunk_infractions: int
    helmet_infractions: int
    is_completed: bool

    model_config = ConfigDict(from_attributes=True)

