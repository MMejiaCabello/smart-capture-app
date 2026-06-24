"""
BigQuery service for persisting document page records with GCS URLs.
"""

import logging
from datetime import datetime, timezone
from typing import Optional

from google.cloud import bigquery
from google.cloud.exceptions import GoogleCloudError

from app.core.config import settings
from app.models.schemas import CaptureQuality

logger = logging.getLogger(__name__)

# Full table reference: project.dataset.table
_TABLE_ID = (
    f"{settings.BQ_PROJECT_ID}.{settings.BQ_DATASET}.{settings.BQ_TABLE}"
)

# Schema — must match the BigQuery table definition
_SCHEMA = [
    bigquery.SchemaField("document_id",           "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("store_id",              "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("store_name",            "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("municipality",          "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("captured_by",           "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("page_number",           "INTEGER",   mode="REQUIRED"),
    bigquery.SchemaField("filename",              "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("gcs_url",               "STRING",    mode="REQUIRED"),
    bigquery.SchemaField("document_detected",     "BOOL",      mode="NULLABLE"),
    bigquery.SchemaField("detection_confidence",  "FLOAT64",   mode="NULLABLE"),
    bigquery.SchemaField("is_complete",           "BOOL",      mode="NULLABLE"),
    bigquery.SchemaField("coverage",              "FLOAT64",   mode="NULLABLE"),
    bigquery.SchemaField("tilt_angle",            "FLOAT64",   mode="NULLABLE"),
    bigquery.SchemaField("is_tilted",             "BOOL",      mode="NULLABLE"),
    bigquery.SchemaField("sharpness_score",       "FLOAT64",   mode="NULLABLE"),
    bigquery.SchemaField("is_blurry",             "BOOL",      mode="NULLABLE"),
    bigquery.SchemaField("captured_at",           "TIMESTAMP", mode="NULLABLE"),
    bigquery.SchemaField("uploaded_at",           "TIMESTAMP", mode="REQUIRED"),
    bigquery.SchemaField("ai_status",             "STRING",    mode="NULLABLE"),
]


class BigQueryService:
    """Inserts document page records into BigQuery."""

    def __init__(self):
        self._client: Optional[bigquery.Client] = None

    def _get_client(self) -> bigquery.Client:
        if self._client is None:
            if settings.GCS_CREDENTIALS_PATH:
                self._client = bigquery.Client.from_service_account_json(
                    settings.GCS_CREDENTIALS_PATH,
                    project=settings.BQ_PROJECT_ID,
                )
            else:
                self._client = bigquery.Client(project=settings.BQ_PROJECT_ID)
        return self._client

    def ensure_table(self) -> None:
        """Create dataset and table if they don't exist (idempotent)."""
        client = self._get_client()

        dataset_ref = bigquery.Dataset(f"{settings.BQ_PROJECT_ID}.{settings.BQ_DATASET}")
        dataset_ref.location = settings.BQ_LOCATION
        client.create_dataset(dataset_ref, exists_ok=True)

        table = bigquery.Table(_TABLE_ID, schema=_SCHEMA)
        table.time_partitioning = bigquery.TimePartitioning(
            type_=bigquery.TimePartitioningType.DAY,
            field="uploaded_at",
        )
        client.create_table(table, exists_ok=True)
        logger.info(f"BigQuery table ready: {_TABLE_ID}")

    def insert_page_record(
        self,
        document_id: str,
        store_id: str,
        store_name: str,
        municipality: str,
        captured_by: str,
        page_number: int,
        filename: str,
        gcs_url: str,
        quality: CaptureQuality,
        captured_at: Optional[datetime] = None,
        ai_status: str = "pending",
    ) -> None:
        """Stream-insert a page record into BigQuery."""
        client = self._get_client()

        row = {
            "document_id":          document_id,
            "store_id":             store_id,
            "store_name":           store_name,
            "municipality":         municipality,
            "captured_by":          captured_by,
            "page_number":          page_number,
            "filename":             filename,
            "gcs_url":              gcs_url,
            "document_detected":    quality.document_detected,
            "detection_confidence": quality.detection_confidence,
            "is_complete":          quality.is_complete,
            "coverage":             quality.coverage,
            "tilt_angle":           quality.tilt_angle,
            "is_tilted":            quality.is_tilted,
            "sharpness_score":      quality.sharpness_score,
            "is_blurry":            quality.is_blurry,
            "captured_at":          captured_at.isoformat() if captured_at else None,
            "uploaded_at":          datetime.now(timezone.utc).isoformat(),
            "ai_status":            ai_status,
        }

        errors = client.insert_rows_json(_TABLE_ID, [row])
        if errors:
            raise GoogleCloudError(f"BigQuery insert errors: {errors}")

        logger.info(f"Inserted BigQuery record: {document_id} / page {page_number}")
