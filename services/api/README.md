# Smart Capture Platform API

A FastAPI-based backend service for municipal document capture and management.

## Features

- **Document Management**: Create, retrieve, and manage documents
- **Page Upload**: Add pages with quality metrics
- **Quality Assessment**: Capture quality metrics including sharpness, tilt, and completeness
- **Document Submission**: Finalize documents for processing
- **In-Memory Storage**: MVP implementation with in-memory storage

## Document ID Format

Documents are identified by IDs in format: `ITSE-YYYY-XXXXXX`
- `ITSE`: Fixed prefix
- `YYYY`: Current year
- `XXXXXX`: Sequential number (6 digits)

## Document Status Flow

1. **DRAFT** → Document is being created
2. **PENDING** → Document is awaiting processing
3. **COMPLETED** → Processing completed successfully
4. **FAILED** → Processing failed

## Quick Start

### Installation

```bash
# Create virtual environment
python -m venv venv

# Activate virtual environment
source venv/bin/activate  # Linux/Mac
# or
venv\Scripts\activate  # Windows

# Install dependencies
pip install -r requirements.txt
```

### Running the Application

```bash
# Development mode with auto-reload
uvicorn app.main:app --reload

# Production mode
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### Running Tests

```bash
# Run all tests
pytest

# Run with verbose output
pytest -v

# Run specific test file
pytest tests/test_api.py

# Run specific test class
pytest tests/test_api.py::TestDocumentCreation
```

## API Endpoints

### Health Check

```
GET /health
```

Response:
```json
{
  "status": "healthy"
}
```

### Create Document

```
POST /documents
```

Request:
```json
{
  "store_id": "STORE-123",
  "store_name": "Main Street Store",
  "municipality": "Springfield",
  "captured_by": "user_123",
  "notes": "Quarterly inventory report"
}
```

Response:
```json
{
  "document_id": "ITSE-2024-000001",
  "store_id": "STORE-123",
  "store_name": "Main Street Store",
  "municipality": "Springfield",
  "captured_by": "user_123",
  "captured_at": "2024-01-15T10:30:00Z",
  "status": "draft",
  "notes": "Quarterly inventory report",
  "pages": [],
  "submitted_at": null
}
```

### Get Document

```
GET /documents/{document_id}
```

### Add Page

```
POST /documents/{document_id}/pages
```

Request:
```json
{
  "page_number": 1,
  "filename": "document_page_1.jpg",
  "quality_metrics": {
    "sharpness_score": 0.95,
    "is_blurry": false,
    "tilt_angle": 2.5,
    "is_tilted": false,
    "is_complete": true,
    "document_detected": true
  }
}
```

### Get Pages

```
GET /documents/{document_id}/pages
```

### Submit Document

```
POST /documents/{document_id}/submit
```

Request:
```json
{
  "notes": "Final submission with all pages"
}
```

## Project Structure

```
.
├── app/
│   ├── __init__.py
│   ├── main.py              # FastAPI application entry point
│   ├── core/
│   │   ├── __init__.py
│   │   ├── config.py        # Application settings
│   │   └── logging.py       # Logging configuration
│   ├── models/
│   │   ├── __init__.py
│   │   └── schemas.py       # Pydantic models
│   ├── routers/
│   │   ├── __init__.py
│   │   └── documents.py     # API route handlers
│   └── services/
│       ├── __init__.py
│       └── document_service.py  # Business logic
├── tests/
│   ├── __init__.py
│   └── test_api.py          # API tests
├── requirements.txt
├── pytest.ini
├── .env.example
└── README.md
```

## Configuration

Configuration is managed through environment variables. Copy `.env.example` to `.env` and modify as needed:

| Variable | Description | Default |
|----------|-------------|---------|
| `APP_NAME` | Application name | Smart Capture Platform API |
| `APP_VERSION` | Application version | 1.0.0 |
| `DEBUG` | Debug mode | false |
| `HOST` | Server host | 0.0.0.0 |
| `PORT` | Server port | 8000 |
| `LOG_LEVEL` | Logging level | INFO |
| `DOCUMENT_ID_PREFIX` | Document ID prefix | ITSE |
| `MAX_PAGES_PER_DOCUMENT` | Maximum pages per document | 100 |

## API Documentation

When the server is running, you can access:
- **Swagger UI**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc
- **OpenAPI Schema**: http://localhost:8000/openapi.json

## License

Proprietary - Smart Capture Platform Team
