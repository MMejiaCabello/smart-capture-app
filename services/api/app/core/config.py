"""
Configuration settings for the Smart Capture Platform API.
"""

import os
from typing import List


class Settings:
    """Application settings loaded from environment variables."""

    # App info
    APP_NAME: str = os.getenv("APP_NAME", "Smart Capture Platform API")
    APP_VERSION: str = os.getenv("APP_VERSION", "1.0.0")
    DEBUG: bool = os.getenv("DEBUG", "false").lower() == "true"

    # Server
    HOST: str = os.getenv("HOST", "0.0.0.0")
    PORT: int = int(os.getenv("PORT", "8000"))

    # CORS
    @property
    def CORS_ORIGINS(self) -> List[str]:
        origins = os.getenv("CORS_ORIGINS", "*")
        return origins.split(",") if origins != "*" else ["*"]

    # Storage (local)
    UPLOAD_DIR: str = os.getenv("UPLOAD_DIR", "./uploads")
    MAX_FILE_SIZE: int = int(os.getenv("MAX_FILE_SIZE", str(10 * 1024 * 1024)))  # 10MB

    # Logging
    LOG_LEVEL: str = os.getenv("LOG_LEVEL", "INFO")
    LOG_FORMAT: str = "%(asctime)s - %(name)s - %(levelname)s - %(message)s"

    # ── Google Cloud Storage ──────────────────────────────────────────────────
    GCS_PROJECT_ID: str = os.getenv("GCS_PROJECT_ID", "")
    GCS_BUCKET_NAME: str = os.getenv("GCS_BUCKET_NAME", "")
    GCS_PREFIX: str = os.getenv("GCS_PREFIX", "actas_itse")
    # Path to a service-account JSON key. Leave empty to use ADC.
    GCS_CREDENTIALS_PATH: str = os.getenv("GCS_CREDENTIALS_PATH", "")
    # Minutes until a signed URL expires. 0 = return public HTTPS URL instead.
    GCS_SIGNED_URL_EXPIRY_MINUTES: int = int(
        os.getenv("GCS_SIGNED_URL_EXPIRY_MINUTES", "0")
    )

    # ── BigQuery ──────────────────────────────────────────────────────────────
    BQ_PROJECT_ID: str = os.getenv("BQ_PROJECT_ID", os.getenv("GCS_PROJECT_ID", ""))
    BQ_DATASET: str = os.getenv("BQ_DATASET", "smart_capture")
    BQ_TABLE: str = os.getenv("BQ_TABLE", "document_pages")
    BQ_LOCATION: str = os.getenv("BQ_LOCATION", "US")

    # ── AI Extraction Service ─────────────────────────────────────────────────
    # Leave empty to disable (no endpoint yet). Set when the service is ready.
    AI_SERVICE_URL: str = os.getenv("AI_SERVICE_URL", "")
    AI_SERVICE_API_KEY: str = os.getenv("AI_SERVICE_API_KEY", "")
    AI_SERVICE_TIMEOUT_SECONDS: float = float(
        os.getenv("AI_SERVICE_TIMEOUT_SECONDS", "30")
    )


# Global settings instance
settings = Settings()
