"""
Tests for the Smart Capture Platform API endpoints.
"""

import pytest
from fastapi.testclient import TestClient
from app.main import app


@pytest.fixture
def client():
    """Create a test client for the FastAPI app."""
    return TestClient(app)


@pytest.fixture
def sample_document_data():
    """Sample document data for testing."""
    return {
        "store_id": "BOT-245",
        "store_name": "Inkafarma X",
        "municipality": "Miraflores",
        "captured_by": "usuario123",
        "notes": "Acta tomada durante visita municipal"
    }


@pytest.fixture
def sample_page_data():
    """Sample page data for testing."""
    return {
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
        }
    }


class TestHealthEndpoint:
    """Tests for the health endpoint."""
    
    def test_health_check(self, client):
        """Test health check endpoint."""
        response = client.get("/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "healthy"
        assert "version" in data


class TestDocumentEndpoints:
    """Tests for document endpoints."""
    
    def test_create_document(self, client, sample_document_data):
        """Test creating a new document."""
        response = client.post("/api/v1/documents", json=sample_document_data)
        assert response.status_code == 201
        data = response.json()
        assert "document" in data
        assert data["message"] == "Document created successfully"
        
        # Check document fields
        doc = data["document"]
        assert doc["store_id"] == sample_document_data["store_id"]
        assert doc["store_name"] == sample_document_data["store_name"]
        assert doc["municipality"] == sample_document_data["municipality"]
        assert doc["captured_by"] == sample_document_data["captured_by"]
        assert doc["notes"] == sample_document_data["notes"]
        assert doc["status"] == "draft"
        assert doc["pages"] == []
        
        # Check document ID format
        assert doc["document_id"].startswith("ITSE-")
    
    def test_create_document_validation_error(self, client):
        """Test creating a document with missing fields."""
        invalid_data = {
            "store_id": "BOT-245"
            # Missing required fields
        }
        response = client.post("/api/v1/documents", json=invalid_data)
        assert response.status_code == 422
    
    def test_get_document(self, client, sample_document_data):
        """Test getting a document by ID."""
        # First create a document
        create_response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = create_response.json()["document"]["document_id"]
        
        # Get the document
        response = client.get(f"/api/v1/documents/{doc_id}")
        assert response.status_code == 200
        data = response.json()
        assert data["document_id"] == doc_id
    
    def test_get_document_not_found(self, client):
        """Test getting a non-existent document."""
        response = client.get("/api/v1/documents/ITSE-2026-999999")
        assert response.status_code == 404
        assert "not found" in response.json()["detail"].lower()
    
    def test_list_documents(self, client, sample_document_data):
        """Test listing all documents."""
        # Create a document first
        client.post("/api/v1/documents", json=sample_document_data)
        
        response = client.get("/api/v1/documents")
        assert response.status_code == 200
        data = response.json()
        assert isinstance(data, list)
        assert len(data) >= 1


class TestPageEndpoints:
    """Tests for page endpoints."""
    
    def test_add_page(self, client, sample_document_data, sample_page_data):
        """Test adding a page to a document."""
        # Create a document first
        create_response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = create_response.json()["document"]["document_id"]
        
        # Add a page
        response = client.post(f"/api/v1/documents/{doc_id}/pages", json=sample_page_data)
        assert response.status_code == 200
        data = response.json()
        assert "page" in data
        assert data["message"] == "Page added successfully"
        
        # Check page fields
        page = data["page"]
        assert page["page_number"] == sample_page_data["page_number"]
        assert page["filename"] == sample_page_data["filename"]
        assert page["upload_status"] == "uploaded"
    
    def test_add_page_document_not_found(self, client, sample_page_data):
        """Test adding a page to a non-existent document."""
        response = client.post("/api/v1/documents/ITSE-2026-999999/pages", json=sample_page_data)
        assert response.status_code == 404
    
    def test_get_pages(self, client, sample_document_data, sample_page_data):
        """Test getting all pages for a document."""
        # Create a document and add a page
        create_response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = create_response.json()["document"]["document_id"]
        client.post(f"/api/v1/documents/{doc_id}/pages", json=sample_page_data)
        
        # Get pages
        response = client.get(f"/api/v1/documents/{doc_id}/pages")
        assert response.status_code == 200
        data = response.json()
        assert isinstance(data, list)
        assert len(data) == 1
        assert data[0]["page_number"] == sample_page_data["page_number"]


class TestSubmitEndpoint:
    """Tests for document submission."""
    
    def test_submit_document(self, client, sample_document_data, sample_page_data):
        """Test submitting a document."""
        # Create a document and add a page
        create_response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = create_response.json()["document"]["document_id"]
        client.post(f"/api/v1/documents/{doc_id}/pages", json=sample_page_data)
        
        # Submit the document
        response = client.post(f"/api/v1/documents/{doc_id}/submit")
        assert response.status_code == 200
        data = response.json()
        assert "document" in data
        assert data["message"] == "Document submitted successfully"
        assert data["document"]["status"] == "pending"
        assert "submitted_at" in data["document"]
    
    def test_submit_document_no_pages(self, client, sample_document_data):
        """Test submitting a document with no pages."""
        # Create a document without pages
        create_response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = create_response.json()["document"]["document_id"]
        
        # Try to submit
        response = client.post(f"/api/v1/documents/{doc_id}/submit")
        assert response.status_code == 400
        assert "no pages" in response.json()["detail"].lower()
    
    def test_submit_document_not_found(self, client):
        """Test submitting a non-existent document."""
        response = client.post("/api/v1/documents/ITSE-2026-999999/submit")
        assert response.status_code == 404


class TestDocumentIdFormat:
    """Tests for document ID generation."""
    
    def test_document_id_format(self, client, sample_document_data):
        """Test that document IDs follow the correct format."""
        response = client.post("/api/v1/documents", json=sample_document_data)
        doc_id = response.json()["document"]["document_id"]
        
        # Format: ITSE-YYYY-XXXXXX
        parts = doc_id.split("-")
        assert len(parts) == 3
        assert parts[0] == "ITSE"
        assert len(parts[1]) == 4  # Year
        assert len(parts[2]) == 6  # Sequential number
        assert parts[2].isdigit()
    
    def test_document_id_uniqueness(self, client, sample_document_data):
        """Test that document IDs are unique."""
        response1 = client.post("/api/v1/documents", json=sample_document_data)
        response2 = client.post("/api/v1/documents", json=sample_document_data)
        
        id1 = response1.json()["document"]["document_id"]
        id2 = response2.json()["document"]["document_id"]
        
        assert id1 != id2