"""
Pydantic models for the Smart Capture Platform API.
"""

from datetime import datetime
from enum import Enum
from typing import List, Optional, Dict, Any
from pydantic import BaseModel, Field, ConfigDict


class DocumentStatus(str, Enum):
    """Document processing status."""
    DRAFT = "draft"
    PENDING = "pending"
    COMPLETED = "completed"
    FAILED = "failed"


class UploadStatus(str, Enum):
    """Page upload status."""
    PENDING = "pending"
    UPLOADED = "uploaded"
    FAILED = "failed"


class CaptureQuality(BaseModel):
    """Quality metrics for a captured page."""
    model_config = ConfigDict(json_schema_extra={
        "example": {
            "document_detected": True,
            "detection_confidence": 0.95,
            "is_complete": True,
            "coverage": 0.85,
            "missing_edges": [],
            "tilt_angle": 2.5,
            "is_tilted": False,
            "tilt_severity": "slight",
            "sharpness_score": 85.0,
            "is_blurry": False
        }
    })
    
    document_detected: bool = Field(..., description="Whether a document was detected")
    detection_confidence: float = Field(..., ge=0, le=1, description="Detection confidence (0-1)")
    is_complete: bool = Field(..., description="Whether document is fully in frame")
    coverage: float = Field(..., ge=0, le=1, description="Frame coverage ratio (0-1)")
    missing_edges: List[str] = Field(default=[], description="List of missing edges")
    tilt_angle: float = Field(..., ge=0, description="Tilt angle in degrees")
    is_tilted: bool = Field(..., description="Whether document is tilted beyond threshold")
    tilt_severity: str = Field(default="none", description="Tilt severity: none, slight, severe")
    sharpness_score: float = Field(..., ge=0, le=100, description="Sharpness score (0-100)")
    is_blurry: bool = Field(..., description="Whether image is too blurry")


class DocumentPage(BaseModel):
    """A page within a document."""
    model_config = ConfigDict(json_schema_extra={
        "example": {
            "page_number": 1,
            "filename": "pagina_1.jpg",
            "quality_metrics": {
                "document_detected": True,
                "detection_confidence": 0.95,
                "is_complete": True,
                "coverage": 0.85,
                "missing_edges": [],
                "tilt_angle": 2.5,
                "is_tilted": False,
                "tilt_severity": "slight",
                "sharpness_score": 85.0,
                "is_blurry": False
            },
            "upload_status": "uploaded",
            "uploaded_at": "2026-03-27T10:15:00"
        }
    })
    
    page_number: int = Field(..., ge=1, description="Page number (1-indexed)")
    filename: str = Field(..., description="Filename of the page image")
    gcs_url: Optional[str] = Field(default=None, description="GCS URL of the stored image")
    quality_metrics: CaptureQuality = Field(..., description="Quality metrics for this page")
    upload_status: UploadStatus = Field(default=UploadStatus.PENDING)
    uploaded_at: Optional[datetime] = None


class Document(BaseModel):
    """A document with metadata and pages."""
    model_config = ConfigDict(json_schema_extra={
        "example": {
            "document_id": "ITSE-2026-000123",
            "store_id": "BOT-245",
            "store_name": "Inkafarma X",
            "municipality": "Miraflores",
            "captured_by": "usuario123",
            "captured_at": "2026-03-27T10:15:00",
            "status": "draft",
            "notes": "Acta tomada durante visita municipal",
            "pages": [],
            "submitted_at": None
        }
    })
    
    document_id: str = Field(..., description="Unique document ID (ITSE-YYYY-XXXXXX)")
    store_id: str = Field(..., description="Store identifier")
    store_name: str = Field(..., description="Store name")
    municipality: str = Field(..., description="Municipality name")
    captured_by: str = Field(..., description="User who captured the document")
    captured_at: datetime = Field(default_factory=datetime.utcnow)
    status: DocumentStatus = Field(default=DocumentStatus.DRAFT)
    notes: Optional[str] = Field(default=None, description="Optional notes")
    pages: List[DocumentPage] = Field(default=[])
    submitted_at: Optional[datetime] = None


# Request/Response models
class CreateDocumentRequest(BaseModel):
    """Request to create a new document."""
    store_id: str = Field(..., min_length=1)
    store_name: str = Field(..., min_length=1)
    municipality: str = Field(..., min_length=1)
    captured_by: str = Field(..., min_length=1)
    notes: Optional[str] = None


class CreateDocumentResponse(BaseModel):
    """Response after creating a document."""
    document: Document
    message: str = "Document created successfully"


class AddPageRequest(BaseModel):
    """Request to add a page to a document."""
    page_number: int = Field(..., ge=1)
    filename: str = Field(..., min_length=1)
    quality_metrics: CaptureQuality


class AddPageResponse(BaseModel):
    """Response after adding a page."""
    page: DocumentPage
    message: str = "Page added successfully"


class SubmitDocumentResponse(BaseModel):
    """Response after submitting a document."""
    document: Document
    message: str = "Document submitted successfully"


class ErrorResponse(BaseModel):
    """Error response model."""
    detail: str
    error_code: Optional[str] = None