"""
Pytest configuration and fixtures for Smart Capture Platform API tests.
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