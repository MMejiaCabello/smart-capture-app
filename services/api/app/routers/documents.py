"""
Document API routes for Smart Capture Platform.
"""

import json
import logging
from datetime import datetime
from typing import Dict, List

from fastapi import APIRouter, File, Form, HTTPException, UploadFile, status

from app.models.schemas import (
    Document, DocumentPage, DocumentStatus, UploadStatus,
    CreateDocumentRequest, CreateDocumentResponse,
    AddPageResponse, SubmitDocumentResponse, ErrorResponse,
    CaptureQuality,
)
from app.services.document_service import DocumentService
from app.services.gcs_service import GCSService
from app.services.bigquery_service import BigQueryService
from app.services.ai_service import AIServiceClient

logger = logging.getLogger(__name__)
router = APIRouter()

document_service = DocumentService()
gcs_service      = GCSService()
bq_service       = BigQueryService()
ai_client        = AIServiceClient()


@router.post(
    "/documents",
    response_model=CreateDocumentResponse,
    status_code=status.HTTP_201_CREATED,
    responses={400: {"model": ErrorResponse}, 500: {"model": ErrorResponse}},
)
async def create_document(request: CreateDocumentRequest):
    """Create a new document (ITSE-YYYY-XXXXXX)."""
    try:
        document = document_service.create_document(
            store_id=request.store_id,
            store_name=request.store_name,
            municipality=request.municipality,
            captured_by=request.captured_by,
            notes=request.notes,
        )
        logger.info(f"Created document: {document.document_id}")
        return CreateDocumentResponse(document=document)
    except Exception as e:
        logger.error(f"Error creating document: {e}")
        raise HTTPException(status_code=500, detail="Failed to create document")


@router.get(
    "/documents/{document_id}",
    response_model=Document,
    responses={404: {"model": ErrorResponse}, 500: {"model": ErrorResponse}},
)
async def get_document(document_id: str):
    """Get a document by ID."""
    try:
        document = document_service.get_document(document_id)
        if not document:
            raise HTTPException(status_code=404, detail=f"Document {document_id} not found")
        return document
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error getting document {document_id}: {e}")
        raise HTTPException(status_code=500, detail="Failed to retrieve document")


@router.post(
    "/documents/{document_id}/pages",
    response_model=AddPageResponse,
    responses={
        404: {"model": ErrorResponse},
        400: {"model": ErrorResponse},
        500: {"model": ErrorResponse},
    },
)
async def add_page(
    document_id: str,
    file: UploadFile = File(..., description="Image file (JPEG/PNG)"),
    page_number: int = Form(..., ge=1),
    quality_metrics: str = Form(..., description="JSON string of CaptureQuality"),
):
    """
    Add a page to a document.

    Accepts multipart/form-data:
    - file            : image file
    - page_number     : int
    - quality_metrics : CaptureQuality as JSON string

    Flow:
    1. Upload image to GCS
    2. Insert record in BigQuery (with GCS URL)
    3. Trigger AI extraction (fire-and-don't-block if endpoint not set)
    """
    # ── Validate document exists ──────────────────────────────────────────────
    document = document_service.get_document(document_id)
    if not document:
        raise HTTPException(status_code=404, detail=f"Document {document_id} not found")

    # ── Parse quality_metrics ─────────────────────────────────────────────────
    try:
        quality = CaptureQuality(**json.loads(quality_metrics))
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Invalid quality_metrics: {e}")

    # ── Read image bytes ──────────────────────────────────────────────────────
    image_bytes = await file.read()
    content_type = file.content_type or "image/jpeg"
    filename = file.filename or f"pagina_{page_number}.jpg"

    # ── 1. Upload to GCS ──────────────────────────────────────────────────────
    try:
        gcs_url = gcs_service.upload_image(
            file_bytes=image_bytes,
            document_id=document_id,
            page_number=page_number,
            content_type=content_type,
        )
    except Exception as e:
        logger.error(f"GCS upload failed for {document_id}/page {page_number}: {e}")
        raise HTTPException(status_code=500, detail="Image upload to GCS failed")

    # ── 2. Insert record in BigQuery ──────────────────────────────────────────
    ai_status = "pending"
    try:
        bq_service.insert_page_record(
            document_id=document_id,
            store_id=document.store_id,
            store_name=document.store_name,
            municipality=document.municipality,
            captured_by=document.captured_by,
            page_number=page_number,
            filename=filename,
            gcs_url=gcs_url,
            quality=quality,
            captured_at=document.captured_at,
            ai_status=ai_status,
        )
    except Exception as e:
        logger.error(f"BigQuery insert failed for {document_id}/page {page_number}: {e}")
        # Non-fatal: continue, but log the error

    # ── 3. Trigger AI extraction (non-blocking) ───────────────────────────────
    ai_result = ai_client.call_extraction(
        image_url=gcs_url,
        document_id=document_id,
        page_number=page_number,
    )
    if ai_result:
        ai_status = "triggered"

    # ── Persist page in memory store ──────────────────────────────────────────
    page = DocumentPage(
        page_number=page_number,
        filename=filename,
        gcs_url=gcs_url,
        quality_metrics=quality,
        upload_status=UploadStatus.UPLOADED,
        uploaded_at=datetime.utcnow(),
    )
    updated_document = document_service.add_page(document_id, page)
    if not updated_document:
        raise HTTPException(status_code=500, detail="Failed to add page")

    logger.info(
        f"Page {page_number} added to {document_id} — GCS: {gcs_url} — AI: {ai_status}"
    )
    return AddPageResponse(page=page)


@router.get(
    "/documents/{document_id}/pages",
    response_model=List[DocumentPage],
    responses={404: {"model": ErrorResponse}, 500: {"model": ErrorResponse}},
)
async def get_pages(document_id: str):
    """Get all pages for a document."""
    try:
        document = document_service.get_document(document_id)
        if not document:
            raise HTTPException(status_code=404, detail=f"Document {document_id} not found")
        return document.pages
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error getting pages for document {document_id}: {e}")
        raise HTTPException(status_code=500, detail="Failed to retrieve pages")


@router.post(
    "/documents/{document_id}/submit",
    response_model=SubmitDocumentResponse,
    responses={
        404: {"model": ErrorResponse},
        400: {"model": ErrorResponse},
        500: {"model": ErrorResponse},
    },
)
async def submit_document(document_id: str):
    """Submit a document for processing (DRAFT → PENDING)."""
    try:
        document = document_service.get_document(document_id)
        if not document:
            raise HTTPException(status_code=404, detail=f"Document {document_id} not found")
        if not document.pages:
            raise HTTPException(status_code=400, detail="Cannot submit document with no pages")

        updated_document = document_service.submit_document(document_id)
        if not updated_document:
            raise HTTPException(status_code=500, detail="Failed to submit document")

        logger.info(f"Submitted document {document_id}")
        return SubmitDocumentResponse(document=updated_document)
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error submitting document {document_id}: {e}")
        raise HTTPException(status_code=500, detail="Failed to submit document")


@router.get(
    "/documents",
    response_model=List[Document],
    responses={500: {"model": ErrorResponse}},
)
async def list_documents():
    """List all documents."""
    try:
        return document_service.list_documents()
    except Exception as e:
        logger.error(f"Error listing documents: {e}")
        raise HTTPException(status_code=500, detail="Failed to list documents")
