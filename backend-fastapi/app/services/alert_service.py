from sqlalchemy.orm import Session
from app.core.config import settings
from app.models.telemetry import Alert, Device, Telemetry
from app.schemas.telemetry import IoTTelemetryIn


class SafetyAlertService:
    @staticmethod
    def evaluate_and_record_alerts(db: Session, device: Device, payload: IoTTelemetryIn) -> str | None:
        """
        Evaluates safety compliance based on sensor signals:
        1. Checks for alcohol intoxication attempt.
        2. Checks for removing helmet during active motion.
        Persists alerts to the database and returns the primary alert type if triggered.
        """
        triggered_alert = None

        # 1. Alcohol Intoxication Check
        if payload.alcohol_detected or payload.alcohol_value > settings.ALCOHOL_ADC_THRESHOLD:
            triggered_alert = "DRUNK_ATTEMPT"
            alert = Alert(
                device_id=device.id,
                alert_type="DRUNK_ATTEMPT",
                severity="CRITICAL",
                alcohol_value=payload.alcohol_value,
                speed=payload.speed,
                latitude=payload.latitude,
                longitude=payload.longitude,
                details=(
                    f"Ignition locked due to alcohol detection! "
                    f"Reading: {payload.alcohol_value:.1f} (Threshold: {settings.ALCOHOL_ADC_THRESHOLD})"
                )
            )
            db.add(alert)

        # 2. Helmet Removed While Moving Check
        if not payload.helmet_worn and (payload.speed or 0.0) > settings.SPEED_HELMET_ALERT_THRESHOLD:
            triggered_alert = triggered_alert or "HELMET_REMOVED_WHILE_RIDING"
            alert = Alert(
                device_id=device.id,
                alert_type="HELMET_REMOVED_WHILE_RIDING",
                severity="HIGH",
                alcohol_value=payload.alcohol_value,
                speed=payload.speed,
                latitude=payload.latitude,
                longitude=payload.longitude,
                details=f"Helmet removed while bike in motion at {payload.speed:.1f} km/h!"
            )
            db.add(alert)

        return triggered_alert

    @staticmethod
    def determine_ignition_command(payload: IoTTelemetryIn) -> str:
        """
        Interlock safety enforcement logic:
        Motorcycle ignition is ONLY permitted if:
        1. Helmet is worn (IR proximity active)
        2. Rider is not drunk (Alcohol reading safe)
        """
        is_sober = (not payload.alcohol_detected) and (payload.alcohol_value <= settings.ALCOHOL_ADC_THRESHOLD)
        helmet_ok = payload.helmet_worn

        if helmet_ok and is_sober:
            return "ALLOW_IGNITION"
        else:
            return "LOCK_IGNITION"

