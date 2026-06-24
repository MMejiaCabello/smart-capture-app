# Smart Capture Platform - API Contracts

> 📡 RESTful API documentation for the Smart Capture Platform

---

## Table of Contents

- [Base URL](#base-url)
- [Authentication](#authentication)
- [Content Types](#content-types)
- [Endpoints Overview](#endpoints-overview)
- [Health Endpoints](#health-endpoints)
- [Image Endpoints](#image-endpoints)
- [Document Endpoints](#document-endpoints)
- [Data Models](#data-models)
- [Error Codes](#error-codes)
- [Rate Limiting](#rate-limiting)

---

## Base URL

```
Development: http://localhost:8000
Production:  https://api.smartcapture.example.com
```

### API Versioning

All endpoints are prefixed with the API version:

```
/api/v1/...
```

---

## Authentication

> ⚠️ **Note**: The current MVP version does not implement authentication. Future versions will include JWT-based authentication.

### Planned Authentication (Future)

```http
Authorization: Bearer <jwt_token>
```

---

## Content Types

| Content Type | Usage |
|--------------|-------|
| `application/json` | Standard API requests/responses |
| `multipart/form-data` | File uploads |
| `image/*` | Image file responses |

---

## Endpoints Overview

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/` | API info and documentation links |
| `GET` | `/health` | Health check |
| `POST` | `/api/v1/images/upload` | Upload an image |
| `GET` | `/api/v1/images/{image_id}` | Retrieve an image |
| `POST` | `/api/v1/images/{image_id}/process` | Process an image |
| `DELETE` | `/api/v1/images/{image_id}` | Delete an image |
| `POST` | `/documents` | Create a new document |
| `GET` | `/documents/{document_id}` | Get document details |
| `POST` | `/documents/{document_id}/pages` | Add a page to document |
| `GET` | `/documents/{document_id}/pages` | Get all pages |
| `POST` | `/documents/{document_id}/submit` | Submit document |

---

## Health Endpoints

### Get API Info

Returns basic information about the API.

```http
GET /
```

**Response (200 OK)**

```json
{
  "name": "Smart Capture API",
  "version": "1.0.0",
  "docs": "/docs"
}
```

---

### Health Check

Check if the API is running and healthy.

```http
GET /health
```

**Response (200 OK)**

```json
{
  "status": "healthy",
  "timestamp": "2024-01-15T10:30:00Z",
  "service": "smart-capture-api",
  "version": "1.0.0"
}
```

**Fields**

| Field | Type | Description |
|-------|------|-------------|
| `status` | string | Health status (`healthy`, `degraded`, `unhealthy`) |
| `timestamp` | string | ISO 8601 timestamp |
| `service` | string | Service identifier |
| `version` | string | API version |

---

## Image Endpoints

### Upload Image

Upload an image file to the server.

```http
POST /api/v1/images/upload
Content-Type: multipart/form-data
```

**Request Body**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `file` | File | Yes | Image file (jpg, png, gif, bmp, webp) |

**Example Request (cURL)**

```bash
curl -X POST "http://localhost:8000/api/v1/images/upload" \
  -H "Content-Type: multipart/form-data" \
  -F "file=@document.jpg"
```

**Response (201 Created)**

```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "filename": "550e8400-e29b-41d4-a716-446655440000.jpg",
  "original_name": "document.jpg",
  "size": 1024567,
  "url": "/uploads/550e8400-e29b-41d4-a716-446655440000.jpg",
  "thumbnail_url": "/uploads/550e8400-e29b-41d4-a716-446655440000_thumb.jpg",
  "status": "uploaded",
  "created_at": "2024-01-15T10:30:00Z"
}
```

**Fields**

| Field | Type | Description |
|-------|------|-------------|
| `id` | string | Unique image identifier (UUID) |
| `filename` | string | Stored filename |
| `original_name` | string | Original filename from client |
| `size` | integer | File size in bytes |
| `url` | string | URL to access the full image |
| `thumbnail_url` | string | URL to thumbnail version |
| `status` | string | Upload status |
| `created_at` | string | ISO 8601 timestamp |

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `400` | `INVALID_FILE_TYPE` | File type not allowed |
| `413` | `FILE_TOO_LARGE` | File exceeds 10MB limit |
| `500` | `UPLOAD_FAILED` | Server error during upload |

---

### Get Image

Retrieve an uploaded image file.

```http
GET /api/v1/images/{image_id}
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `image_id` | string | UUID of the image |

**Example Request**

```bash
curl "http://localhost:8000/api/v1/images/550e8400-e29b-41d4-a716-446655440000"
```

**Response (200 OK)**

Returns the image file with appropriate `Content-Type` header.

```
Content-Type: image/jpeg
Content-Length: 1024567

<binary image data>
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `IMAGE_NOT_FOUND` | Image ID does not exist |

---

### Process Image

Apply processing operations to an uploaded image.

```http
POST /api/v1/images/{image_id}/process
Content-Type: application/json
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `image_id` | string | UUID of the image |

**Request Body**

```json
{
  "options": {
    "resize": {
      "width": 800,
      "height": 600
    },
    "format": "jpeg",
    "quality": 85,
    "grayscale": false,
    "sharpen": true
  }
}
```

**Options**

| Option | Type | Description |
|--------|------|-------------|
| `resize` | object | Resize to specified width/height |
| `format` | string | Convert to format: `jpeg`, `png`, `webp` |
| `quality` | integer | JPEG quality (1-100) |
| `grayscale` | boolean | Convert to grayscale |
| `sharpen` | boolean | Apply sharpening filter |
| `blur` | integer | Apply Gaussian blur (kernel size) |

**Example Request**

```bash
curl -X POST "http://localhost:8000/api/v1/images/550e8400-e29b-41d4-a716-446655440000/process" \
  -H "Content-Type: application/json" \
  -d '{
    "options": {
      "resize": {"width": 800, "height": 600},
      "format": "jpeg",
      "quality": 85
    }
  }'
```

**Response (200 OK)**

```json
{
  "image_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "completed",
  "result": {
    "original_width": 1920,
    "original_height": 1080,
    "width": 800,
    "height": 600,
    "format": "jpeg",
    "channels": 3,
    "operations": ["resize", "format_conversion"],
    "processed_path": "/uploads/550e8400-e29b-41d4-a716-446655440000_processed.jpg"
  },
  "processed_at": "2024-01-15T10:31:00Z"
}
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `IMAGE_NOT_FOUND` | Image ID does not exist |
| `500` | `PROCESSING_FAILED` | Error during image processing |

---

### Delete Image

Delete an uploaded image and its thumbnail.

```http
DELETE /api/v1/images/{image_id}
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `image_id` | string | UUID of the image |

**Example Request**

```bash
curl -X DELETE "http://localhost:8000/api/v1/images/550e8400-e29b-41d4-a716-446655440000"
```

**Response (204 No Content)**

Empty response on success.

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `IMAGE_NOT_FOUND` | Image ID does not exist |

---

## Document Endpoints

### Create Document

Create a new document with generated ID.

```http
POST /documents
Content-Type: application/json
```

**Request Body**

```json
{
  "store_id": "STORE-123",
  "store_name": "Main Street Store",
  "municipality": "Springfield",
  "captured_by": "user_123",
  "notes": "Quarterly inventory report"
}
```

**Fields**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `store_id` | string | Yes | Store identifier |
| `store_name` | string | Yes | Store name |
| `municipality` | string | Yes | Municipality/location |
| `captured_by` | string | Yes | User ID who captured |
| `notes` | string | No | Additional notes |

**Example Request**

```bash
curl -X POST "http://localhost:8000/documents" \
  -H "Content-Type: application/json" \
  -d '{
    "store_id": "STORE-123",
    "store_name": "Main Street Store",
    "municipality": "Springfield",
    "captured_by": "user_123",
    "notes": "Quarterly inventory report"
  }'
```

**Response (201 Created)**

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

**Fields**

| Field | Type | Description |
|-------|------|-------------|
| `document_id` | string | Generated ID (format: `ITSE-YYYY-XXXXXX`) |
| `store_id` | string | Store identifier |
| `store_name` | string | Store name |
| `municipality` | string | Municipality |
| `captured_by` | string | User who captured |
| `captured_at` | string | ISO 8601 timestamp |
| `status` | string | Document status (`draft`, `pending`, `completed`) |
| `notes` | string | Additional notes |
| `pages` | array | List of document pages |
| `submitted_at` | string | ISO 8601 timestamp (null if not submitted) |

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `422` | `VALIDATION_ERROR` | Invalid request data |
| `500` | `CREATE_FAILED` | Server error during creation |

---

### Get Document

Retrieve a document by its ID.

```http
GET /documents/{document_id}
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `document_id` | string | Document identifier |

**Example Request**

```bash
curl "http://localhost:8000/documents/ITSE-2024-000001"
```

**Response (200 OK)**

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
  "pages": [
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
      },
      "upload_status": "uploaded",
      "uploaded_at": "2024-01-15T10:30:00Z"
    }
  ],
  "submitted_at": null
}
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `DOCUMENT_NOT_FOUND` | Document ID does not exist |

---

### Add Page

Add a page to an existing document.

```http
POST /documents/{document_id}/pages
Content-Type: application/json
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `document_id` | string | Document identifier |

**Request Body**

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

**Fields**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `page_number` | integer | Yes | Page number (1-indexed) |
| `filename` | string | Yes | Image filename |
| `quality_metrics` | object | Yes | Quality analysis results |

**Quality Metrics Fields**

| Field | Type | Description |
|-------|------|-------------|
| `sharpness_score` | float | Sharpness score (0.0 - 1.0) |
| `is_blurry` | boolean | Whether image is blurry |
| `tilt_angle` | float | Tilt angle in degrees |
| `is_tilted` | boolean | Whether document is tilted |
| `is_complete` | boolean | Whether document is fully in frame |
| `document_detected` | boolean | Whether document was detected |

**Example Request**

```bash
curl -X POST "http://localhost:8000/documents/ITSE-2024-000001/pages" \
  -H "Content-Type: application/json" \
  -d '{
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
  }'
```

**Response (201 Created)**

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
  },
  "upload_status": "uploaded",
  "uploaded_at": "2024-01-15T10:30:00Z"
}
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `DOCUMENT_NOT_FOUND` | Document ID does not exist |
| `400` | `INVALID_STATUS` | Document not in draft status |
| `409` | `PAGE_EXISTS` | Page number already exists |
| `422` | `VALIDATION_ERROR` | Invalid quality metrics |

---

### Get Pages

Retrieve all pages for a document.

```http
GET /documents/{document_id}/pages
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `document_id` | string | Document identifier |

**Example Request**

```bash
curl "http://localhost:8000/documents/ITSE-2024-000001/pages"
```

**Response (200 OK)**

```json
[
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
    },
    "upload_status": "uploaded",
    "uploaded_at": "2024-01-15T10:30:00Z"
  },
  {
    "page_number": 2,
    "filename": "document_page_2.jpg",
    "quality_metrics": {
      "sharpness_score": 0.88,
      "is_blurry": false,
      "tilt_angle": 1.0,
      "is_tilted": false,
      "is_complete": true,
      "document_detected": true
    },
    "upload_status": "uploaded",
    "uploaded_at": "2024-01-15T10:32:00Z"
  }
]
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `DOCUMENT_NOT_FOUND` | Document ID does not exist |

---

### Submit Document

Finalize and submit a document for processing.

```http
POST /documents/{document_id}/submit
Content-Type: application/json
```

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| `document_id` | string | Document identifier |

**Request Body (Optional)**

```json
{
  "notes": "Final submission notes"
}
```

**Fields**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `notes` | string | No | Additional submission notes |

**Example Request**

```bash
curl -X POST "http://localhost:8000/documents/ITSE-2024-000001/submit" \
  -H "Content-Type: application/json" \
  -d '{
    "notes": "Final submission with all pages"
  }'
```

**Response (200 OK)**

```json
{
  "document_id": "ITSE-2024-000001",
  "store_id": "STORE-123",
  "store_name": "Main Street Store",
  "municipality": "Springfield",
  "captured_by": "user_123",
  "captured_at": "2024-01-15T10:30:00Z",
  "status": "pending",
  "notes": "Quarterly inventory report. Final submission with all pages",
  "pages": [...],
  "submitted_at": "2024-01-15T11:00:00Z"
}
```

**Error Responses**

| Status | Code | Description |
|--------|------|-------------|
| `404` | `DOCUMENT_NOT_FOUND` | Document ID does not exist |
| `400` | `NO_PAGES` | Document has no pages |
| `400` | `ALREADY_SUBMITTED` | Document already submitted |

---

## Data Models

### DocumentStatus

```typescript
enum DocumentStatus {
  DRAFT = "draft",           // Document being created
  PENDING = "pending",       // Submitted, awaiting processing
  COMPLETED = "completed",   // Processing complete
  ERROR = "error"            // Processing error
}
```

### UploadStatus

```typescript
enum UploadStatus {
  PENDING = "pending",       // Upload queued
  UPLOADED = "uploaded",     // Successfully uploaded
  FAILED = "failed"          // Upload failed
}
```

### Document

```typescript
interface Document {
  document_id: string;           // Format: ITSE-YYYY-XXXXXX
  store_id: string;
  store_name: string;
  municipality: string;
  captured_by: string;
  captured_at: string;           // ISO 8601
  status: DocumentStatus;
  notes: string | null;
  pages: DocumentPage[];
  submitted_at: string | null;   // ISO 8601
}
```

### DocumentPage

```typescript
interface DocumentPage {
  page_number: number;
  filename: string;
  quality_metrics: QualityMetrics;
  upload_status: UploadStatus;
  uploaded_at: string;           // ISO 8601
}
```

### QualityMetrics

```typescript
interface QualityMetrics {
  sharpness_score: number;       // 0.0 - 1.0
  is_blurry: boolean;
  tilt_angle: number;            // Degrees
  is_tilted: boolean;
  is_complete: boolean;
  document_detected: boolean;
}
```

### ImageResponse

```typescript
interface ImageResponse {
  id: string;                    // UUID
  filename: string;
  original_name: string;
  size: number;                  // Bytes
  url: string;
  thumbnail_url: string | null;
  status: string;
  created_at: string;            // ISO 8601
}
```

### ImageProcessRequest

```typescript
interface ImageProcessRequest {
  options: {
    resize?: {
      width: number;
      height: number;
    };
    format?: "jpeg" | "png" | "webp";
    quality?: number;            // 1-100
    grayscale?: boolean;
    sharpen?: boolean;
    blur?: number;               // Kernel size
  };
}
```

### ImageProcessResponse

```typescript
interface ImageProcessResponse {
  image_id: string;
  status: string;
  result: {
    original_width: number;
    original_height: number;
    width: number;
    height: number;
    format: string;
    channels: number;
    operations: string[];
    processed_path: string;
  };
  processed_at: string;          // ISO 8601
}
```

### HealthResponse

```typescript
interface HealthResponse {
  status: string;
  timestamp: string;             // ISO 8601
  service: string;
  version: string;
}
```

---

## Error Codes

### HTTP Status Codes

| Status | Meaning | Description |
|--------|---------|-------------|
| `200` | OK | Request successful |
| `201` | Created | Resource created successfully |
| `204` | No Content | Success, no body returned |
| `400` | Bad Request | Invalid request parameters |
| `401` | Unauthorized | Authentication required |
| `403` | Forbidden | Permission denied |
| `404` | Not Found | Resource not found |
| `409` | Conflict | Resource conflict (e.g., duplicate) |
| `413` | Payload Too Large | File exceeds size limit |
| `422` | Unprocessable Entity | Validation error |
| `500` | Internal Server Error | Server error |
| `503` | Service Unavailable | Service temporarily unavailable |

### Error Response Format

```json
{
  "detail": "Error message description",
  "code": "ERROR_CODE",
  "timestamp": "2024-01-15T10:30:00Z",
  "path": "/documents/ITSE-2024-000001"
}
```

### Error Codes Reference

| Code | Description | HTTP Status |
|------|-------------|-------------|
| `INVALID_FILE_TYPE` | File extension not allowed | 400 |
| `FILE_TOO_LARGE` | File exceeds maximum size (10MB) | 413 |
| `UPLOAD_FAILED` | Server error during upload | 500 |
| `IMAGE_NOT_FOUND` | Image ID does not exist | 404 |
| `PROCESSING_FAILED` | Error during image processing | 500 |
| `VALIDATION_ERROR` | Request validation failed | 422 |
| `CREATE_FAILED` | Document creation failed | 500 |
| `DOCUMENT_NOT_FOUND` | Document ID does not exist | 404 |
| `INVALID_STATUS` | Invalid document status for operation | 400 |
| `PAGE_EXISTS` | Page number already exists | 409 |
| `NO_PAGES` | Document has no pages | 400 |
| `ALREADY_SUBMITTED` | Document already submitted | 400 |

---

## Rate Limiting

> ⚠️ **Note**: Rate limiting is planned for future versions.

### Planned Limits

| Endpoint | Limit |
|----------|-------|
| General API | 100 requests/minute |
| Image Upload | 10 uploads/minute |
| Document Creation | 20 documents/minute |

### Rate Limit Headers

```http
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1642245600
```

---

## OpenAPI/Swagger Documentation

Interactive API documentation is available when running the server:

```
http://localhost:8000/docs     # Swagger UI
http://localhost:8000/redoc    # ReDoc
```

---

*For more information, see the [Architecture](architecture.md) and [Local Setup](local-setup.md) documentation.*
