import os
from typing import List, Union
from pydantic import AnyHttpUrl, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    PROJECT_NAME: str = "Smart Helmet & Motorcycle Interlock System"
    API_V1_STR: str = "/api/v1"
    
    # Database: Default to MySQL, fallback to SQLite for local development
    DATABASE_URL: str = os.getenv(
        "DATABASE_URL", 
        "sqlite:///./smart_helmet.db"  # Defaults to local SQLite if MySQL is not configured
    )
    
    # CORS
    CORS_ORIGINS: List[str] = ["*"]

    # IoT Safety Thresholds
    ALCOHOL_ADC_THRESHOLD: float = 500.0  # MQ-3 analog threshold
    HELMET_CHECK_REQUIRED: bool = True
    SPEED_HELMET_ALERT_THRESHOLD: float = 10.0  # km/h

    model_config = SettingsConfigDict(
        env_file=".env", 
        env_file_encoding="utf-8", 
        case_sensitive=True,
        extra="allow"
    )


settings = Settings()

