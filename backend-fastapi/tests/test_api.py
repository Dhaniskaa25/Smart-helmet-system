import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.main import app
from app.core.database import Base, get_db
from app.models.telemetry import User, Device

# In-memory SQLite with StaticPool ensures all connections share the same in-memory database
SQLALCHEMY_DATABASE_URL = "sqlite:///:memory:"
engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


app.dependency_overrides[get_db] = override_get_db


@pytest.fixture(autouse=True)
def setup_database():
    Base.metadata.create_all(bind=engine)
    db = TestingSessionLocal()
    # Seed user & device
    user = User(
        id=1,
        name="Test Rider",
        email="test@rider.io",
        phone="+123456789"
    )
    db.add(user)
    device = Device(
        id=1,
        user_id=1,
        device_name="Test Bike",
        helmet_mac="11:22:33:44:55:66",
        bike_mac="AA:BB:CC:DD:EE:FF",
        vehicle_plate="TEST-001"
    )
    db.add(device)
    db.commit()
    db.close()
    yield
    Base.metadata.drop_all(bind=engine)


client = TestClient(app)


def test_health_endpoints():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["status"] == "online"

    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"


def test_telemetry_safe_ride_allows_ignition():
    """Rider wears helmet and is sober -> Ignition should be ALLOWED."""
    payload = {
        "helmet_mac": "11:22:33:44:55:66",
        "bike_mac": "AA:BB:CC:DD:EE:FF",
        "helmet_worn": True,
        "alcohol_detected": False,
        "alcohol_value": 85.0,
        "ignition_locked": False,
        "latitude": 12.9716,
        "longitude": 77.5946,
        "speed": 0.0,
        "satellites": 8
    }
    response = client.post("/api/v1/iot/telemetry", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["success"] is True
    assert data["ignition_command"] == "ALLOW_IGNITION"
    assert data["alert_triggered"] is None


def test_telemetry_no_helmet_locks_ignition():
    """Rider is NOT wearing helmet -> Ignition must be LOCKED."""
    payload = {
        "helmet_mac": "11:22:33:44:55:66",
        "bike_mac": "AA:BB:CC:DD:EE:FF",
        "helmet_worn": False,
        "alcohol_detected": False,
        "alcohol_value": 40.0,
        "ignition_locked": True,
        "latitude": 12.9716,
        "longitude": 77.5946,
        "speed": 0.0,
        "satellites": 6
    }
    response = client.post("/api/v1/iot/telemetry", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["ignition_command"] == "LOCK_IGNITION"


def test_telemetry_drunk_rider_triggers_alert():
    """Rider has alcohol detected -> Ignition LOCKED and DRUNK_ATTEMPT alert created."""
    payload = {
        "helmet_mac": "11:22:33:44:55:66",
        "bike_mac": "AA:BB:CC:DD:EE:FF",
        "helmet_worn": True,
        "alcohol_detected": True,
        "alcohol_value": 620.0,  # Exceeds threshold (500)
        "ignition_locked": True,
        "latitude": 12.9716,
        "longitude": 77.5946,
        "speed": 0.0,
        "satellites": 7
    }
    response = client.post("/api/v1/iot/telemetry", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["ignition_command"] == "LOCK_IGNITION"
    assert data["alert_triggered"] == "DRUNK_ATTEMPT"

    # Verify alert logged in mobile API
    alert_resp = client.get("/api/v1/mobile/alerts/1")
    assert alert_resp.status_code == 200
    alerts = alert_resp.json()
    assert len(alerts) >= 1
    assert alerts[0]["alert_type"] == "DRUNK_ATTEMPT"


def test_mobile_status_and_recent_points():
    """Verify Flutter mobile app can query real-time status and breadcrumb points."""
    # Post initial telemetry
    payload = {
        "helmet_mac": "11:22:33:44:55:66",
        "bike_mac": "AA:BB:CC:DD:EE:FF",
        "helmet_worn": True,
        "alcohol_detected": False,
        "alcohol_value": 110.0,
        "ignition_locked": False,
        "latitude": 12.971598,
        "longitude": 77.594562,
        "speed": 28.5,
        "satellites": 9
    }
    post_resp = client.post("/api/v1/iot/telemetry", json=payload)
    assert post_resp.status_code == 201

    # Fetch status
    status_resp = client.get("/api/v1/mobile/status/1")
    assert status_resp.status_code == 200
    status_data = status_resp.json()
    assert status_data["helmet_worn"] is True
    assert status_data["speed"] == 28.5
    assert status_data["latitude"] == 12.971598

    # Fetch recent points for Leaflet map
    points_resp = client.get("/api/v1/mobile/telemetry/recent/1")
    assert points_resp.status_code == 200
    points = points_resp.json()
    assert len(points) >= 1
    assert points[-1]["latitude"] == 12.971598

