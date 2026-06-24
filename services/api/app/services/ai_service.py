"""
AI extraction service client.

Sends the GCS image URL to the configured AI endpoint so it can
extract structured information from the captured document image.

When AI_SERVICE_URL is empty the call is skipped (useful during
development before the AI service endpoint exists).
"""

import logging
from typing import Any, Dict, Optional

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)


class AIServiceClient:
    """HTTP client for the AI extraction service."""

    def call_extraction(
        self,
        image_url: str,
        document_id: str,
        page_number: int,
        document_type: str = "acta_itse",
    ) -> Optional[Dict[str, Any]]:
        """
        POST the image URL to the AI service and return the extracted data.

        Payload sent:
        {
            "image_url":     "https://storage.googleapis.com/...",
            "document_id":   "ITSE-2026-000123",
            "page_number":   1,
            "document_type": "acta_itse"
        }

        Returns the JSON response body, or None if the service is not
        configured or the call fails (non-blocking).
        """
        if not settings.AI_SERVICE_URL:
            logger.debug("AI_SERVICE_URL not set — skipping extraction call")
            return None

        payload = {
            "image_url":     image_url,
            "document_id":   document_id,
            "page_number":   page_number,
            "document_type": document_type,
        }

        headers = {"Content-Type": "application/json"}
        if settings.AI_SERVICE_API_KEY:
            headers["Authorization"] = f"Bearer {settings.AI_SERVICE_API_KEY}"

        try:
            with httpx.Client(timeout=settings.AI_SERVICE_TIMEOUT_SECONDS) as client:
                response = client.post(
                    settings.AI_SERVICE_URL,
                    json=payload,
                    headers=headers,
                )
                response.raise_for_status()
                result = response.json()
                logger.info(
                    f"AI extraction triggered for {document_id} / page {page_number}"
                )
                return result
        except httpx.TimeoutException:
            logger.warning(
                f"AI service timed out for {document_id} / page {page_number}"
            )
        except httpx.HTTPStatusError as e:
            logger.error(
                f"AI service HTTP error {e.response.status_code} "
                f"for {document_id} / page {page_number}: {e.response.text}"
            )
        except Exception as e:
            logger.error(f"AI service call failed: {e}")

        return None
