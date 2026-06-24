# Smart Capture Platform - System Architecture

> 📸 A comprehensive mobile capture solution with intelligent quality analysis

---

## Table of Contents

- [Overview](#overview)
- [High-Level Architecture](#high-level-architecture)
- [Component Diagram](#component-diagram)
- [Mobile App Architecture](#mobile-app-architecture)
- [Backend Architecture](#backend-architecture)
- [Quality Engine Design](#quality-engine-design)
- [Data Flow for Document Capture](#data-flow-for-document-capture)
- [Extension Points for Future Document Types](#extension-points-for-future-document-types)

---

## Overview

The **Smart Capture Platform** is a full-stack solution designed for intelligent document capture and processing. It consists of:

- **Mobile Application (Flutter)**: Cross-platform iOS/Android app for capturing documents with real-time quality feedback
- **Backend API (FastAPI)**: High-performance Python API for image processing, storage, and document management
- **Quality Engine (OpenCV)**: Computer vision-based analysis for document detection, blur detection, tilt analysis, and completeness checking

### Key Features

| Feature | Description |
|---------|-------------|
| 📱 Real-time Capture | Live camera preview with quality indicators |
| 🔍 Document Detection | Automatic document boundary detection |
| 📊 Quality Analysis | Blur, tilt, and completeness checking |
| 💾 Document Management | Multi-page document creation and submission |
| 🌐 RESTful API | Full-featured API for integration |
| 🧪 Comprehensive Testing | Unit and integration test coverage |

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           SMART CAPTURE PLATFORM                            │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌──────────────────────┐                    ┌──────────────────────────┐  │
│  │   MOBILE APP         │                    │   BACKEND API            │  │
│  │   (Flutter)          │◄───── HTTP/JSON ──►│   (FastAPI + Python)     │  │
│  │                      │                    │                          │  │
│  │  • Camera Preview    │                    │  • Image Upload          │  │
│  │  • Quality Overlay   │                    │  • Document Management   │  │
│  │  • Capture Control   │                    │  • Image Processing      │  │
│  │  • Document Forms    │                    │  • Quality Analysis      │  │
│  └──────────────────────┘                    └──────────────────────────┘  │
│           │                                              │                  │
│           │                                              │                  │
│           ▼                                              ▼                  │
│  ┌──────────────────────┐                    ┌──────────────────────────┐  │
│  │   Device Storage     │                    │   File Storage           │  │
│  │   (Local Cache)      │                    │   (Uploads Directory)    │  │
│  └──────────────────────┘                    └──────────────────────────┘  │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Component Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              COMPONENT DIAGRAM                               │
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                              MOBILE APPLICATION                              │
│                                  (Flutter)                                   │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         PRESENTATION LAYER                           │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐               │   │
│  │  │ HomeScreen   │  │CaptureScreen │  │GalleryScreen │               │   │
│  │  │              │  │              │  │              │               │   │
│  │  │ • Doc List   │  │ • Camera     │  │ • Review     │               │   │
│  │  │ • Create Doc │  │ • Overlay    │  │ • Approve    │               │   │
│  │  │ • Navigate   │  │ • Capture    │  │ • Submit     │               │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘               │   │
│  │                                                                     │   │
│  │  ┌─────────────────────────────────────────────────────────────┐   │   │
│  │  │                    WIDGETS                                   │   │   │
│  │  │  • CameraPreviewWidget    • DocumentOverlay                 │   │   │
│  │  │  • QualityIndicators      • GuidanceMessage                 │   │   │
│  │  └─────────────────────────────────────────────────────────────┘   │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                          BUSINESS LAYER                              │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐               │   │
│  │  │ ApiService   │  │CaptureService│  │DocumentModel │               │   │
│  │  │              │  │              │  │              │               │   │
│  │  │ • HTTP Calls │  │ • Camera     │  │ • State      │               │   │
│  │  │ • Upload     │  │ • Quality    │  │ • Validation │               │   │
│  │  │ • Error Hand │  │ • Capture    │  │ • Serialize  │               │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘               │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                           DATA LAYER                                 │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐               │   │
│  │  │  Document    │  │CaptureQuality│  │   Shared     │               │   │
│  │  │   Model      │  │   Model      │  │Preferences   │               │   │
│  │  │              │  │              │  │              │               │   │
│  │  │ • Pages      │  │ • Sharpness  │  │ • Settings   │               │   │
│  │  │ • Metadata   │  │ • Tilt       │  │ • Cache      │               │   │
│  │  │ • Status     │  │ • Blur       │  │ • Auth       │               │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘               │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘

                                    │
                                    │ HTTP/REST API
                                    │ (JSON)
                                    ▼

┌─────────────────────────────────────────────────────────────────────────────┐
│                              BACKEND API                                     │
│                          (FastAPI + Python)                                  │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         API LAYER                                    │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐               │   │
│  │  │   Health     │  │   Images     │  │  Documents   │               │   │
│  │  │   Router     │  │   Router     │  │   Router     │               │   │
│  │  │              │  │              │  │              │               │   │
│  │  │ GET /health  │  │ POST /upload │  │ POST /docs   │               │   │
│  │  │              │  │ GET /{id}    │  │ GET /{id}    │               │   │
│  │  │              │  │ DELETE /{id} │  │ POST /submit │               │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘               │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                       SERVICE LAYER                                  │   │
│  │  ┌──────────────────────────┐  ┌──────────────────────────┐         │   │
│  │  │    DocumentService       │  │    ImageProcessor        │         │   │
│  │  │                          │  │                          │         │   │
│  │  │ • create_document()      │  │ • create_thumbnail()     │         │   │
│  │  │ • add_page()             │  │ • process()              │         │   │
│  │  │ • submit_document()      │  │ • get_image_info()       │         │   │
│  │  │ • get_document()         │  │ • resize/convert         │         │   │
│  │  └──────────────────────────┘  └──────────────────────────┘         │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         CORE LAYER                                   │   │
│  │  ┌──────────────────────────┐  ┌──────────────────────────┐         │   │
│  │  │    QualityEngine         │  │      Config              │         │   │
│  │  │                          │  │                          │         │   │
│  │  │ • detectDocument()       │  │ • Settings               │         │   │
│  │  │ • checkCompleteness()    │  │ • Environment            │         │   │
│  │  │ • calculateSkew()        │  │ • Logging                │         │   │
│  │  │ • calculateBlur()        │  │ • Exceptions             │         │   │
│  │  │ • canCapture()           │  │                          │         │   │
│  │  │ • getGuidanceMessage()   │  │                          │         │   │
│  │  └──────────────────────────┘  └──────────────────────────┘         │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        STORAGE LAYER                                 │   │
│  │  ┌──────────────────────────┐  ┌──────────────────────────┐         │   │
│  │  │    File System           │  │    (Future: Database)    │         │   │
│  │  │                          │  │                          │         │   │
│  │  │ /uploads/                │  │ • PostgreSQL             │         │   │
│  │  │   ├── {uuid}.jpg         │  │ • MongoDB                │         │   │
│  │  │   ├── {uuid}_thumb.jpg   │  │ • Document Store         │         │   │
│  │  │                          │  │                          │         │   │
│  │  └──────────────────────────┘  └──────────────────────────┘         │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Mobile App Architecture

The Flutter mobile application follows a **layered architecture** pattern:

### Layer Structure

```
┌─────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                        │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │   Screens   │ │   Widgets   │ │   Themes    │            │
│  │             │ │             │ │             │            │
│  │ • Home      │ │ • Camera    │ │ • Colors    │            │
│  │ • Capture   │ │ • Overlay   │ │ • Typography│            │
│  │ • Gallery   │ │ • Indicators│ │ • Components│            │
│  │ • Settings  │ │ • Messages  │ │             │            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
├─────────────────────────────────────────────────────────────┤
│                     BUSINESS LAYER                           │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │  Services   │ │   BLoC      │ │  Providers  │            │
│  │             │ │             │ │             │            │
│  │ • ApiService│ │ • States    │ │ • DI        │            │
│  │ • Capture   │ │ • Events    │ │ • Context   │            │
│  │ • Upload    │ │ • Handlers  │ │ • Access    │            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
├─────────────────────────────────────────────────────────────┤
│                       DATA LAYER                             │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │   Models    │ │  Local DB   │ │  Constants  │            │
│  │             │ │             │ │             │            │
│  │ • Document  │ │ • Shared    │ │ • API URLs  │            │
│  │ • Page      │ │   Prefs     │ │ • Strings   │            │
│  │ • Quality   │ │ • File      │ │ • Dimensions│            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
└─────────────────────────────────────────────────────────────┘
```

### Key Components

| Component | Path | Responsibility |
|-----------|------|----------------|
| `main.dart` | `lib/main.dart` | App entry point, theme configuration |
| `HomeScreen` | `lib/screens/home_screen.dart` | Document list, navigation hub |
| `CaptureScreen` | `lib/screens/capture_screen.dart` | Camera preview, capture controls |
| `ApiService` | `lib/services/api_service.dart` | HTTP client, API communication |
| `Document` Model | `lib/models/document.dart` | Document data structure |
| `Constants` | `lib/utils/constants.dart` | App-wide constants, theme |

### Dependencies

```yaml
# Core dependencies
camera: ^0.10.5+5          # Camera access
http: ^1.1.0               # HTTP requests
flutter_bloc: ^8.1.3       # State management
provider: ^6.1.1           # Dependency injection
path_provider: ^2.1.1      # File system access
shared_preferences: ^2.2.2 # Local storage
permission_handler: ^11.0.1 # Permissions
```

---

## Backend Architecture

The FastAPI backend follows a **modular architecture** with clear separation of concerns:

### Project Structure

```
services/api/
├── app/
│   ├── __init__.py
│   ├── main.py                 # FastAPI application entry
│   │
│   ├── core/                   # Core utilities
│   │   ├── __init__.py
│   │   ├── config.py           # Configuration settings
│   │   ├── exceptions.py       # Custom exceptions
│   │   ├── logging.py          # Logging configuration
│   │   └── quality_engine.py   # Image quality analysis
│   │
│   ├── models/                 # Data models
│   │   ├── __init__.py
│   │   └── schemas.py          # Pydantic schemas
│   │
│   ├── routers/                # API endpoints
│   │   ├── __init__.py
│   │   ├── health.py           # Health check endpoint
│   │   ├── images.py           # Image upload/processing
│   │   └── documents.py        # Document management
│   │
│   └── services/               # Business logic
│       ├── __init__.py
│       ├── document_service.py # Document operations
│       └── image_processor.py  # Image processing
│
├── tests/                      # Test suite
│   ├── __init__.py
│   ├── conftest.py             # Pytest fixtures
│   ├── test_api.py             # API endpoint tests
│   ├── test_images.py          # Image endpoint tests
│   └── test_quality_engine.py  # Quality engine tests
│
├── requirements.txt            # Python dependencies
└── .env                        # Environment variables
```

### Router Structure

```python
# Example: routers/images.py structure
router = APIRouter(prefix="/images")

@router.post("/upload", response_model=ImageResponse)
async def upload_image(file: UploadFile = File(...)):
    """Upload an image file."""
    ...

@router.post("/{image_id}/process", response_model=ImageProcessResponse)
async def process_image(image_id: str, request: ImageProcessRequest):
    """Process an uploaded image."""
    ...

@router.get("/{image_id}")
async def get_image(image_id: str):
    """Get an image file."""
    ...

@router.delete("/{image_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_image(image_id: str):
    """Delete an image."""
    ...
```

---

## Quality Engine Design

The **Quality Engine** is the core computer vision component that analyzes captured images in real-time.

### Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           QUALITY ENGINE                                     │
│                         (OpenCV + NumPy)                                     │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                      QUALITY CHECKS                                  │   │
│  │                                                                      │   │
│  │  ┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐  │   │
│  │  │  detectDocument │    │checkCompleteness│    │  calculateSkew  │  │   │
│  │  │                 │    │                 │    │                 │  │   │
│  │  │ • Edge Detect   │    │ • Margin Check  │    │ • Angle Calc    │  │   │
│  │  │ • Contour Find  │    │ • Coverage      │    │ • Severity      │  │   │
│  │  │ • Corner Order  │    │ • Missing Edges │    │ • Classification│  │   │
│  │  └─────────────────┘    └─────────────────┘    └─────────────────┘  │   │
│  │                                                                      │   │
│  │  ┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐  │   │
│  │  │  calculateBlur  │    │   canCapture    │    │getGuidanceMsg   │  │   │
│  │  │                 │    │                 │    │                 │  │   │
│  │  │ • Laplacian     │    │ • All Checks    │    │ • Priority      │  │   │
│  │  │ • Variance      │    │ • Combined      │    │ • Spanish       │  │   │
│  │  │ • Threshold     │    │ • Boolean       │    │ • Messages      │  │   │
│  │  └─────────────────┘    └─────────────────┘    └─────────────────┘  │   │
│  │                                                                      │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                    CONFIGURATION                                     │   │
│  │                                                                      │   │
│  │  QualityThresholds (Configurable)                                   │   │
│  │  ├── detection_confidence_threshold: 0.5                            │   │
│  │  ├── completeness_margin_ratio: 0.05                                │   │
│  │  ├── tilt_angle_threshold: 5.0°                                     │   │
│  │  └── blur_score_threshold: 30.0                                     │   │
│  │                                                                      │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Quality Metrics

| Metric | Function | Threshold | Description |
|--------|----------|-----------|-------------|
| **Document Detection** | `detectDocument()` | 50% confidence | Detects document boundaries using edge detection |
| **Completeness** | `checkCompleteness()` | 85% coverage | Checks if document edges are within frame |
| **Tilt/Skew** | `calculateSkew()` | 5° threshold | Calculates rotation angle of document |
| **Blur** | `calculateBlur()` | 30 variance | Uses Laplacian variance to detect blur |
| **Capture Ready** | `canCapture()` | All pass | Returns true when all conditions are met |

### Guidance Messages (Spanish)

| Priority | Condition | Message |
|----------|-----------|---------|
| 1 | Not detected | `"ubica el documento dentro del marco"` |
| 2 | Low confidence | `"acércate un poco"` |
| 3 | Not complete | `"faltan bordes del documento"` |
| 4 | Tilted | `"endereza el documento"` |
| 5 | Blurry | `"la imagen está borrosa"` |
| 6 | All pass | `"listo para capturar"` |

### Usage Example

```python
from app.core.quality_engine import analyzeImage, QualityThresholds
import cv2

# Load image
image = cv2.imread('document.jpg')

# Analyze with default thresholds
result = analyzeImage(image)

# Check results
if result['can_capture']:
    print("Ready to capture!")
else:
    print(f"Issue: {result['guidance']}")

# Access metrics
metrics = result['quality_metrics']
print(f"Blur score: {metrics['blur_score']}")
print(f"Tilt angle: {metrics['tilt_angle']}°")
print(f"Coverage: {metrics['coverage'] * 100}%")

# Use custom thresholds
custom_thresholds = QualityThresholds(
    blur_score_threshold=50.0,  # Stricter blur check
    tilt_angle_threshold=3.0    # Stricter tilt check
)
result = analyzeImage(image, custom_thresholds)
```

---

## Data Flow for Document Capture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    DOCUMENT CAPTURE DATA FLOW                                │
└─────────────────────────────────────────────────────────────────────────────┘

┌──────────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│   START      │────►│ CREATE DOC   │────►│  CAPTURE     │────►│   REVIEW     │
│              │     │              │     │              │     │              │
│ User opens   │     │ POST /docs   │     │ Camera +     │     │ Review       │
│ mobile app   │     │ Store info   │     │ Quality      │     │ pages        │
└──────────────┘     └──────────────┘     └──────────────┘     └──────────────┘
                                                                      │
                                                                      │
                              ┌───────────────────────────────────────┘
                              │
                              ▼
┌──────────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│   SUCCESS    │◄────│  SUBMIT      │◄────│  APPROVE     │◄────│ ADD MORE?    │
│              │     │              │     │              │     │              │
│ Document     │     │ POST /submit │     │ User         │     │ Yes/No       │
│ submitted    │     │ Upload files │     │ approves     │     │              │
└──────────────┘     └──────────────┘     └──────────────┘     └──────────────┘

DETAILED FLOW:
==============

1. CREATE DOCUMENT
   ───────────────
   Mobile App                              Backend API
   ──────────                              ───────────
   ┌─────────────┐    POST /documents      ┌─────────────┐
   │ Form Data   │ ──────────────────────► │  Validate   │
   │ - store_id  │  {                      │  Create ID  │
   │ - store_name│    "store_id": "...",   │  (ITSE-...) │
   │ - municipal │    "store_name": "...", │  Save       │
   │ - captured_ │    ...                  │  Return doc │
   └─────────────┘  }                      └─────────────┘
                           ◄──────────────
                           { "document_id": "ITSE-2024-000001", ... }

2. CAPTURE PAGE
   ────────────
   Mobile App                              Backend API
   ──────────                              ───────────
   ┌─────────────┐                         ┌─────────────┐
   │ Camera      │ ── Real-time analysis ─►│ Quality     │
   │ Preview     │    (frame by frame)     │ Engine      │
   │             │                         │ (OpenCV)    │
   │ Quality     │ ◄─ Guidance message ─── │             │
   │ Overlay     │    (Spanish)            │             │
   └─────────────┘                         └─────────────┘
         │
         │ User taps capture
         ▼
   ┌─────────────┐    POST /images/upload   ┌─────────────┐
   │ Image File  │ ───────────────────────► │ Save file   │
   └─────────────┘  (multipart/form-data)   │ Generate    │
                           ◄──────────────  │ thumbnail   │
                           { image_id, url } └─────────────┘

3. ADD PAGE TO DOCUMENT
   ────────────────────
   Mobile App                              Backend API
   ──────────                              ───────────
   ┌─────────────┐    POST /documents/{id}/pages  ┌─────────────┐
   │ Page Data   │ ─────────────────────────────► │ Validate    │
   │ - page_num  │  {                              │ Add page    │
   │ - filename  │    "page_number": 1,           │ Update doc  │
   │ - quality   │    "filename": "...",          │ Return page │
   │   metrics   │    "quality_metrics": {...}    │             │
   └─────────────┘  }                              └─────────────┘

4. SUBMIT DOCUMENT
   ────────────────
   Mobile App                              Backend API
   ──────────                              ───────────
   ┌─────────────┐    POST /documents/{id}/submit  ┌─────────────┐
   │ Submit Req  │ ──────────────────────────────► │ Validate    │
   │             │  { "notes": "..." }              │ Check pages │
   └─────────────┘                                 │ Update      │
                           ◄─────────────────────  │ status      │
                           { "status": "pending",   │ Process     │
                             "submitted_at": ... } │ queue       │
                                                   └─────────────┘
```

---

## Extension Points for Future Document Types

The platform is designed with extensibility in mind. Here are the key extension points:

### 1. New Document Types

```python
# Add new document type in models/schemas.py
class DocumentType(str, Enum):
    INVOICE = "invoice"
    RECEIPT = "receipt"
    CONTRACT = "contract"
    ID_CARD = "id_card"
    # Add new types here
    PASSPORT = "passport"
    LICENSE = "license"

# Extend Document model
class Document(BaseModel):
    document_id: str
    document_type: DocumentType = DocumentType.INVOICE  # New field
    # ... existing fields
```

### 2. Custom Quality Profiles

```python
# Create document-specific quality profiles in quality_engine.py
QUALITY_PROFILES = {
    "default": DEFAULT_THRESHOLDS,
    "id_card": QualityThresholds(
        detection_confidence_threshold=0.6,
        completeness_coverage_threshold=0.90,
        tilt_angle_threshold=3.0,
        blur_score_threshold=40.0
    ),
    "receipt": QualityThresholds(
        detection_confidence_threshold=0.4,
        completeness_coverage_threshold=0.80,
        tilt_angle_threshold=8.0,
        blur_score_threshold=25.0
    ),
    # Add new profiles here
}

def analyzeImage(image, profile="default"):
    thresholds = QUALITY_PROFILES.get(profile, DEFAULT_THRESHOLDS)
    return _analyze_with_thresholds(image, thresholds)
```

### 3. Additional Image Processing

```python
# Extend ImageProcessor in services/image_processor.py
class ImageProcessor:
    @staticmethod
    async def apply_ocr(image_path: str) -> Dict[str, Any]:
        """Extract text from image using OCR."""
        # Integration with Tesseract, AWS Textract, etc.
        pass
    
    @staticmethod
    async def detect_barcode(image_path: str) -> Dict[str, Any]:
        """Detect and decode barcodes/QR codes."""
        # Integration with zbar, pyzbar, etc.
        pass
    
    @staticmethod
    async def auto_crop(image_path: str, corners: List[List[int]]) -> str:
        """Auto-crop document based on detected corners."""
        # Perspective transform and crop
        pass
```

### 4. New API Endpoints

```python
# Add new router in routers/
# Example: routers/ocr.py
from fastapi import APIRouter

router = APIRouter(prefix="/ocr")

@router.post("/extract")
async def extract_text(image_id: str):
    """Extract text from an uploaded image."""
    pass

@router.post("/validate")
async def validate_document(image_id: str, document_type: str):
    """Validate document against known patterns."""
    pass

# Register in main.py
app.include_router(ocr.router, prefix="/api/v1", tags=["OCR"])
```

### 5. Mobile App Extensions

```dart
// Add new capture modes in lib/screens/
// Example: id_capture_screen.dart
class IDCaptureScreen extends StatelessWidget {
  // ID-specific capture with:
  // - Front/back capture
  // - ID-specific overlay
  // - MRZ detection for passports
}

// Add new document type support in models/
// Example: id_document.dart
class IDDocument extends Document {
  final String documentType;
  final String? idNumber;
  final DateTime? expiryDate;
  // ID-specific fields
}
```

### 6. Plugin Architecture

```python
# Create plugin interface for custom processors
from abc import ABC, abstractmethod

class DocumentProcessorPlugin(ABC):
    @abstractmethod
    async def process(self, image_path: str, options: dict) -> dict:
        pass
    
    @abstractmethod
    def supported_types(self) -> List[str]:
        pass

# Example plugin implementation
class InvoiceProcessor(DocumentProcessorPlugin):
    async def process(self, image_path: str, options: dict) -> dict:
        # Extract invoice number, date, total, etc.
        pass
    
    def supported_types(self) -> List[str]:
        return ["invoice", "bill"]

# Plugin registry
PLUGIN_REGISTRY: Dict[str, DocumentProcessorPlugin] = {}

def register_plugin(name: str, plugin: DocumentProcessorPlugin):
    PLUGIN_REGISTRY[name] = plugin

def get_processor(document_type: str) -> Optional[DocumentProcessorPlugin]:
    for plugin in PLUGIN_REGISTRY.values():
        if document_type in plugin.supported_types():
            return plugin
    return None
```

---

## Technology Stack Summary

| Layer | Technology | Purpose |
|-------|------------|---------|
| **Mobile** | Flutter 3.x | Cross-platform UI |
| **Mobile State** | BLoC / Provider | State management |
| **Backend** | FastAPI | API framework |
| **Backend Runtime** | Python 3.11+ | Server logic |
| **CV/ML** | OpenCV, NumPy | Image processing |
| **Image Processing** | Pillow (PIL) | Image manipulation |
| **Testing** | pytest, flutter_test | Test automation |
| **Documentation** | OpenAPI/Swagger | API docs |

---

## Performance Considerations

| Component | Target | Optimization |
|-----------|--------|--------------|
| API Response | < 200ms | Async processing, caching |
| Image Upload | < 5s | Chunked upload, compression |
| Quality Analysis | < 100ms/frame | Downsample, ROI processing |
| Mobile UI | 60 FPS | Efficient rebuilds, image caching |

---

*For more information, see the [API Contracts](api-contracts.md) and [Local Setup](local-setup.md) documentation.*
