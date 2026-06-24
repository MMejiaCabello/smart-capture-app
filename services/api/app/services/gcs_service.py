"""
Google Cloud Storage service for image uploads.
"""

import logging
from datetime import timedelta
from typing import Optional

from google.cloud import storage
from google.cloud.exceptions import GoogleCloudError

from app.core.config import settings

logger = logging.getLogger(__name__)


class GCSService:
    """Handles image uploads to Google Cloud Storage."""

    def __init__(self):
        self._client: Optional[storage.Client] = None

    def _get_client(self) -> storage.Client:
        if self._client is None:
            if settings.GCS_CREDENTIALS_PATH:
                self._client = storage.Client.from_service_account_json(
                    settings.GCS_CREDENTIALS_PATH
                )
            else:
                # Uses Application Default Credentials (ADC)
                self._client = storage.Client(project=settings.GCS_PROJECT_ID)
        return self._client

    def upload_image(
        self,
        file_bytes: bytes,
        document_id: str,
        page_number: int,
        content_type: str = "image/jpeg",
    ) -> str:
        """
        Upload image bytes to GCS and return the object URL.

        Path: {GCS_PREFIX}/{document_id}/pagina_{page_number}.jpg
        Returns the GCS URL: gs://bucket/path or HTTPS public URL depending on config.
        """
        client = self._get_client()
        bucket = client.bucket(settings.GCS_BUCKET_NAME)

        ext = "jpg" if "jpeg" in content_type else content_type.split("/")[-1]
        blob_name = f"{settings.GCS_PREFIX}/{document_id}/pagina_{page_number}.{ext}"
        blob = bucket.blob(blob_name)

        blob.upload_from_string(file_bytes, content_type=content_type)
        logger.info(f"Uploaded image to GCS: {blob_name}")

        if settings.GCS_SIGNED_URL_EXPIRY_MINUTES > 0:
            url = blob.generate_signed_url(
                expiration=timedelta(minutes=settings.GCS_SIGNED_URL_EXPIRY_MINUTES),
                method="GET",
            )
        else:
            url = f"https://storage.googleapis.com/{settings.GCS_BUCKET_NAME}/{blob_name}"

        return url

    def delete_image(self, blob_name: str) -> None:
        """Delete a blob from GCS (used for rollback on errors)."""
        try:
            client = self._get_client()
            bucket = client.bucket(settings.GCS_BUCKET_NAME)
            bucket.blob(blob_name).delete()
            logger.info(f"Deleted GCS blob: {blob_name}")
        except GoogleCloudError as e:
            logger.warning(f"Could not delete GCS blob {blob_name}: {e}")
