"""
Document service for business logic and data storage.

For MVP: Uses in-memory storage.
Future: Can be replaced with database storage.
"""

import logging
from datetime import datetime
from typing import Dict, List, Optional
from app.models.schemas import Document, DocumentPage, DocumentStatus

logger = logging.getLogger(__name__)


class DocumentService:
    """
    Service for document operations.
    
    Handles document creation, retrieval, and updates.
    Uses in-memory storage for MVP.
    """
    
    def __init__(self):
        """Initialize the document service with empty storage."""
        # In-memory storage: document_id -> Document
        self._documents: Dict[str, Document] = {}
        self._counter = 0
        logger.info("DocumentService initialized with in-memory storage")
    
    def _generate_document_id(self) -> str:
        """
        Generate a unique document ID.
        
        Format: ITSE-YYYY-XXXXXX
        Example: ITSE-2026-000123
        
        Returns:
            str: Unique document ID
        """
        self._counter += 1
        year = datetime.utcnow().year
        return f"ITSE-{year}-{self._counter:06d}"
    
    def create_document(
        self,
        store_id: str,
        store_name: str,
        municipality: str,
        captured_by: str,
        notes: Optional[str] = None
    ) -> Document:
        """
        Create a new document.
        
        Args:
            store_id: Store identifier
            store_name: Store name
            municipality: Municipality name
            captured_by: User who captured the document
            notes: Optional notes
            
        Returns:
            Document: Created document
        """
        document_id = self._generate_document_id()
        
        document = Document(
            document_id=document_id,
            store_id=store_id,
            store_name=store_name,
            municipality=municipality,
            captured_by=captured_by,
            notes=notes,
            pages=[]
        )
        
        self._documents[document_id] = document
        logger.info(f"Created document {document_id}")
        
        return document
    
    def get_document(self, document_id: str) -> Optional[Document]:
        """
        Get a document by ID.
        
        Args:
            document_id: Document ID
            
        Returns:
            Document or None if not found
        """
        return self._documents.get(document_id)
    
    def add_page(self, document_id: str, page: DocumentPage) -> Optional[Document]:
        """
        Add a page to a document.
        
        Args:
            document_id: Document ID
            page: Page to add
            
        Returns:
            Updated document or None if not found
        """
        document = self._documents.get(document_id)
        if not document:
            return None
        
        # Check if page number already exists
        existing_pages = [p for p in document.pages if p.page_number == page.page_number]
        if existing_pages:
            # Replace existing page
            document.pages = [p for p in document.pages if p.page_number != page.page_number]
        
        document.pages.append(page)
        
        # Sort pages by page number
        document.pages.sort(key=lambda p: p.page_number)
        
        logger.info(f"Added page {page.page_number} to document {document_id}")
        return document
    
    def submit_document(self, document_id: str) -> Optional[Document]:
        """
        Submit a document for processing.
        
        Args:
            document_id: Document ID
            
        Returns:
            Updated document or None if not found
        """
        document = self._documents.get(document_id)
        if not document:
            return None
        
        document.status = DocumentStatus.PENDING
        document.submitted_at = datetime.utcnow()
        
        logger.info(f"Submitted document {document_id}")
        return document
    
    def list_documents(self) -> List[Document]:
        """
        List all documents.
        
        Returns:
            List of all documents
        """
        return list(self._documents.values())
    
    def delete_document(self, document_id: str) -> bool:
        """
        Delete a document.
        
        Args:
            document_id: Document ID
            
        Returns:
            True if deleted, False if not found
        """
        if document_id in self._documents:
            del self._documents[document_id]
            logger.info(f"Deleted document {document_id}")
            return True
        return False