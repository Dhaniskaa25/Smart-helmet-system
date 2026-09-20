import os
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

from app.core.config import settings
from app.core.database import Base, engine, SessionLocal
from app.models.telemetry import User, Device
from app.api.routes_iot import router as iot_router
from app.api.routes_mobile import router as mobile_router
from app.api.routes_trips import router as trips_router


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Initialize database tables on startup
    Base.metadata.create_all(bind=engine)
    
    # Auto-seed default user & device for instant testing
    db = SessionLocal()
    try:
        user = db.query(User).first()
        if not user:
            user = User(
                name="Alex Rider",
                email="alex@smarthelmet.io",
                phone="+1555123456",
                emergency_contact_name="Sarah Rider",
                emergency_contact_phone="+1555654321",
                blood_group="A+"
            )
            db.add(user)
            db.commit()
            db.refresh(user)

        device = db.query(Device).first()
        if not device:
            device = Device(
                user_id=user.id,
                device_name="Yamaha Smart MT-15",
                helmet_mac="24:6F:28:B2:1A:4C",
                bike_mac="24:6F:28:B2:1B:5D",
                vehicle_plate="KA-05-SM-2026",
                is_active=True
            )
            db.add(device)
            db.commit()
    finally:
        db.close()

    yield


app = FastAPI(
    title=settings.PROJECT_NAME,
    version="1.0.0",
    description="IoT Smart Helmet & Motorcycle Ignition Interlock System REST API",
    lifespan=lifespan
)

# CORS configuration for Web Dashboard & Flutter Web/Mobile
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount API Routers
app.include_router(iot_router, prefix=settings.API_V1_STR)
app.include_router(mobile_router, prefix=settings.API_V1_STR)
app.include_router(trips_router, prefix=settings.API_V1_STR)


# Mount Web Dashboard (Leaflet.js Frontend)
dashboard_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "web_dashboard"))
if os.path.exists(dashboard_dir):
    app.mount("/dashboard", StaticFiles(directory=dashboard_dir, html=True), name="dashboard")


@app.get("/", tags=["Health"])
def root():
    return {
        "status": "online",
        "system": settings.PROJECT_NAME,
        "docs_url": "/docs",
        "dashboard_url": "/dashboard/",
        "api_v1": settings.API_V1_STR
    }


@app.get("/health", tags=["Health"])
def health_check():
    return {"status": "healthy"}

