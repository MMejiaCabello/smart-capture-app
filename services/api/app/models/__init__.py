"""
Pydantic models for the Smart Capture Platform API.
"""

from .schemas import (
    Document,
    DocumentPage,
    CaptureQuality,
    DocumentStatus,
    UploadStatus,
    CreateDocumentRequest,
    CreateDocumentResponse,
    AddPageRequest,
    AddPageResponse,
    SubmitDocumentResponse,
    ErrorResponse,
)

__all__ = [
    "Document",
    "DocumentPage",
    "CaptureQuality",
    "DocumentStatus",
    "UploadStatus",
    "CreateDocumentRequest",
    "CreateDocumentResponse",
    "AddPageRequest",
    "AddPageResponse",
    "SubmitDocumentResponse",
    "ErrorResponse",
]