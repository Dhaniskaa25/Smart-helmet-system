from datetime import datetime, timezone
from sqlalchemy import (
    Column,
    Integer,
    BigInteger,
    String,
    Float,
    Boolean,
    DateTime,
    ForeignKey,
    Text,
)
from sqlalchemy.orm import relationship
from app.core.database import Base


def utc_now():
    return datetime.now(timezone.utc)


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    name = Column(String(100), nullable=False)
    email = Column(String(100), unique=True, nullable=False, index=True)
    phone = Column(String(20), nullable=False)
    emergency_contact_name = Column(String(100), nullable=True)
    emergency_contact_phone = Column(String(20), nullable=True)
    blood_group = Column(String(10), nullable=True)
    created_at = Column(DateTime, default=utc_now)

    devices = relationship("Device", back_populates="user", cascade="all, delete-orphan")


class Device(Base):
    __tablename__ = "devices"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    device_name = Column(String(100), default="My Smart Bike")
    helmet_mac = Column(String(32), unique=True, nullable=False, index=True)
    bike_mac = Column(String(32), unique=True, nullable=False, index=True)
    vehicle_plate = Column(String(32), nullable=True)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=utc_now)

    user = relationship("User", back_populates="devices")
    telemetry_logs = relationship("Telemetry", back_populates="device", cascade="all, delete-orphan")
    alerts = relationship("Alert", back_populates="device", cascade="all, delete-orphan")
    trips = relationship("Trip", back_populates="device", cascade="all, delete-orphan")


class Telemetry(Base):
    __tablename__ = "telemetry"

    # with_variant(Integer, "sqlite") guarantees auto-increment in SQLite and BigInteger in MySQL
    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    device_id = Column(Integer, ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    
    # Helmet & Alcohol Status
    helmet_worn = Column(Boolean, nullable=False)
    alcohol_detected = Column(Boolean, nullable=False)
    alcohol_value = Column(Float, nullable=False)
    ignition_locked = Column(Boolean, nullable=False)
    
    # GPS Telemetry
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    speed = Column(Float, default=0.0)
    satellites = Column(Integer, default=0)
    
    recorded_at = Column(DateTime, default=utc_now, index=True)

    device = relationship("Device", back_populates="telemetry_logs")


class Alert(Base):
    __tablename__ = "alerts"

    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    device_id = Column(Integer, ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    alert_type = Column(String(50), nullable=False)
    severity = Column(String(20), default="HIGH")
    alcohol_value = Column(Float, nullable=True)
    speed = Column(Float, nullable=True)
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    resolved = Column(Boolean, default=False)
    details = Column(Text, nullable=True)
    created_at = Column(DateTime, default=utc_now, index=True)

    device = relationship("Device", back_populates="alerts")


class Trip(Base):
    __tablename__ = "trips"

    id = Column(BigInteger().with_variant(Integer, "sqlite"), primary_key=True, autoincrement=True)
    device_id = Column(Integer, ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True)
    start_time = Column(DateTime, default=utc_now, nullable=False)
    end_time = Column(DateTime, nullable=True)
    start_latitude = Column(Float, nullable=True)
    start_longitude = Column(Float, nullable=True)
    end_latitude = Column(Float, nullable=True)
    end_longitude = Column(Float, nullable=True)
    max_speed = Column(Float, default=0.0)
    average_speed = Column(Float, default=0.0)
    distance_km = Column(Float, default=0.0)
    drunk_infractions = Column(Integer, default=0)
    helmet_infractions = Column(Integer, default=0)
    is_completed = Column(Boolean, default=False)
    created_at = Column(DateTime, default=utc_now)

    device = relationship("Device", back_populates="trips")

