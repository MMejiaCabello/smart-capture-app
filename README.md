# 📸 Smart Capture Platform

> A mobile-first document capture system with intelligent validation

---

## 🎯 Overview

The **Smart Capture Platform** is a production-oriented MVP for capturing document photos with intelligent validation BEFORE allowing capture. It ensures high-quality document images by providing real-time feedback to users.

### Key Features

| Feature | Description |
|---------|-------------|
| 📱 **Flutter Mobile App** | Cross-platform iOS/Android application |
| 🔍 **Real-time Quality Analysis** | Document detection, blur, tilt, and completeness checking |
| 🚫 **Capture Blocking** | Prevents capture until ALL quality conditions are met |
| 💾 **Document Management** | Multi-page document creation and submission |
| 🌐 **FastAPI Backend** | RESTful API with comprehensive endpoints |
| 🧪 **Full Test Coverage** | pytest suite for backend validation |

---

## 📁 Project Structure

```
smart_capture_platform/
├── README.md                    # This file
├── apps/
│   └── mobile/                  # Flutter application
│       ├── lib/
│       │   ├── main.dart        # App entry point
│       │   ├── screens/         # 6 UI screens
│       │   ├── widgets/         # Reusable widgets
│       │   ├── models/          # Data models
│       │   └── services/        # API & capture services
│       ├── pubspec.yaml         # Flutter dependencies
│       └── test/                # Widget tests
├── services/
│   └── api/                     # FastAPI backend
│       ├── app/
│       │   ├── main.py          # FastAPI app
│       │   ├── core/            # Quality engine
│       │   ├── models/          # Pydantic schemas
│       │   ├── routers/         # API endpoints
│       │   └── services/        # Business logic
│       ├── tests/               # pytest suite
│       └── requirements.txt     # Python dependencies
├── docs/
│   ├── architecture.md          # System architecture
│   ├── api-contracts.md         # API documentation
│   └── local-setup.md           # Setup instructions
├── scripts/
│   ├── setup.sh                 # Setup script
│   └── run-local.sh             # Run locally
└── infra/
    └── docker-compose.yml       # Docker services
```

---

## 🚀 Quick Start

### Prerequisites

- Python 3.11+
- Flutter 3.16+
- OpenCV dependencies

### Backend Setup

```bash
cd services/api
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Mobile App Setup

```bash
cd apps/mobile
flutter pub get
flutter run
```

---

## 🖥️ Desarrollo local del app móvil

### Simular diseño móvil en la laptop

Corre el app en Chrome y usa las DevTools para simular un teléfono:

```bash
cd apps/mobile
flutter run -d chrome
```

Una vez abierto, presiona `F12` → ícono de dispositivo (o `Ctrl+Shift+M`) → selecciona el modelo (ej. Pixel 7).

> La cámara no funciona en Chrome, pero el login, la home y toda la UI sí son navegables.

### Ver cambios en el celular conectado por USB

Con el teléfono conectado via USB y depuración USB activada:

```bash
# Verificar que Flutter detecta el dispositivo
flutter devices

# Correr en el celular
flutter run -d <device-id>
```

Una vez corriendo, los cambios se aplican desde la terminal sin reiniciar:

| Tecla | Acción | Cuándo usarla |
|-------|--------|---------------|
| `r` | Hot reload | Cambios de UI (widgets, colores, textos) — instantáneo |
| `R` | Hot restart | Cambios en lógica, estado inicial, modelos |
| `q` | Salir | Detener el proceso |

### Run Tests

```bash
cd services/api
pytest tests/ -v
```

---

## 📱 Mobile App Screens

1. **HomeScreen** - List of documents with "New Document" button
2. **CreateDocumentScreen** - Form for store info and notes
3. **CaptureScreen** - Camera with real-time quality feedback (MAIN)
4. **ReviewPagesScreen** - Review captured pages, retake option
5. **SummarySubmitScreen** - Final review before submission
6. **SuccessErrorScreen** - Submission result

### Capture Screen Features

- Camera preview with document overlay frame
- 3 real-time quality indicators:
  - Sharpness (green/red)
  - Tilt (green/red)
  - Completeness (green/red)
- Dynamic guidance messages (Spanish):
  - "ubica el documento dentro del marco"
  - "acércate un poco"
  - "faltan bordes del documento"
  - "endereza el documento"
  - "la imagen está borrosa"
  - "listo para capturar"
- Capture button disabled until ALL conditions pass

---

## 🔌 API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check |
| POST | `/api/v1/documents` | Create new document |
| GET | `/api/v1/documents/{id}` | Get document by ID |
| GET | `/api/v1/documents` | List all documents |
| POST | `/api/v1/documents/{id}/pages` | Add page to document |
| GET | `/api/v1/documents/{id}/pages` | Get document pages |
| POST | `/api/v1/documents/{id}/submit` | Submit document |

---

## 🧠 Quality Engine

The Capture Quality Engine is a separate module providing:

- `detectDocument()` - Document detection using OpenCV
- `checkCompleteness()` - Verify all edges are in frame
- `calculateSkew()` - Calculate tilt angle
- `calculateBlur()` - Sharpness analysis using Laplacian variance
- `canCapture()` - Check if ALL conditions pass
- `getGuidanceMessage()` - Get appropriate user guidance

### Capture Conditions (ALL must pass)

- ✅ Document is detected
- ✅ Document is complete (all edges inside frame)
- ✅ Image is not blurry
- ✅ Document is not severely tilted

---

## 📊 Data Model

```json
{
  "document_id": "ITSE-2026-000123",
  "store_id": "BOT-245",
  "store_name": "Inkafarma X",
  "municipality": "Miraflores",
  "captured_by": "usuario123",
  "captured_at": "2026-03-27T10:15:00",
  "status": "completed",
  "notes": "Acta tomada durante visita municipal",
  "pages": [
    {
      "page_number": 1,
      "filename": "pagina_1.jpg",
      "quality_metrics": {
        "document_detected": true,
        "detection_confidence": 0.95,
        "is_complete": true,
        "coverage": 0.85,
        "tilt_angle": 2.5,
        "is_tilted": false,
        "sharpness_score": 85.0,
        "is_blurry": false
      }
    }
  ]
}
```

---

## 🧪 Testing

### Backend Tests (41 tests)

```bash
cd services/api
pytest tests/ -v
```

Test coverage includes:
- Health endpoint
- Document CRUD operations
- Page management
- Document submission
- Quality engine functions
- Document ID generation

---

## 📚 Documentation

- [Architecture](docs/architecture.md) - System design and data flow
- [API Contracts](docs/api-contracts.md) - Complete API reference
- [Local Setup](docs/local-setup.md) - Detailed setup instructions

---

## 🛠️ Tech Stack

### Backend
- **FastAPI** - Modern Python web framework
- **Pydantic v2** - Data validation
- **OpenCV** - Computer vision
- **pytest** - Testing framework

### Mobile
- **Flutter** - Cross-platform UI
- **camera** - Camera access
- **provider** - State management
- **http** - API communication

---

## 📝 License

MIT License - See LICENSE file for details

---

## 🚧 What's Implemented

### ✅ Implemented
- Complete Flutter mobile app with 6 screens
- FastAPI backend with all endpoints
- Quality engine with OpenCV integration
- Real-time capture validation
- Document management (create, read, submit)
- Comprehensive test suite (41 tests)
- Full documentation

### 🔮 Mocked (MVP)
- Document detection uses simple edge detection (can be replaced with ML)
- Some quality thresholds are simplified
- Image storage is in-memory (can be replaced with S3/database)

### 🚀 Next Steps
- Integrate ML-based document detection
- Add database persistence (PostgreSQL/MongoDB)
- Implement user authentication
- Add OCR for document text extraction
- Cloud deployment (AWS/GCP)
- Add more document types (invoices, prescriptions)

---

Built with ❤️ for intelligent document capture

---

## Integración móvil con ITSE

El aplicativo móvil funciona como una entrada adicional al flujo existente de
ITSE. El teléfono no se conecta directamente a Google Cloud Storage ni incluye
credenciales de GCP.

### Flujo definitivo

```text
Administrador asigna usuario/local en ITSE
                    ↓
El operador inicia sesión en el celular
                    ↓
GET /mobile/config devuelve el local asignado
                    ↓
El operador confirma el local una sola vez
                    ↓
Captura las páginas 1, 2, 3 y 4 del acta
                    ↓
El móvil crea un PDF único de cuatro páginas
                    ↓
POST /smart-capture/upload envía el PDF y metadata
                    ↓
ITSE almacena en GCS y ejecuta la extracción
                    ↓
El resultado aparece en "Actas procesadas"
```

El local configurado por el administrador de ITSE es la fuente de verdad. El
operador no debe seleccionar libremente otro local desde el aplicativo. La
configuración confirmada se guarda en el teléfono y se vuelve a validar contra
`/mobile/config` al iniciar una sesión.

Las cuatro fotografías pertenecen a una sola acta. Por eso el aplicativo debe
generar un PDF de cuatro páginas y ejecutar una sola carga. Enviar cuatro JPG
independientes podría producir cuatro auditorías distintas.

### Backend DEV

```text
https://actas-itse-backend-43741751766.us-central1.run.app
```

Endpoints consumidos:

| Método | Endpoint | Uso |
|---|---|---|
| `POST` | `/auth/login` | Autenticar al operador y obtener el token |
| `GET` | `/mobile/config` | Obtener y validar el local asignado en ITSE |
| `POST` | `/smart-capture/upload` | Enviar un PDF multipart y procesar el acta |

La carga utiliza `Authorization: Bearer <token>` y `multipart/form-data`. El
archivo viaja en el campo `file` con MIME `application/pdf`; los datos del
local se envían como campos adicionales del formulario.

### Actualización pendiente del aplicativo

Los prompts para que Claude Code implemente el flujo móvil están en:

- [Prompts de integración Smart Capture Mobile–ITSE](docs/claude-code-prompts-mobile-itse.md)

Se ejecutan en este orden:

1. Local asignado desde ITSE.
2. Cuatro fotos, PDF único y carga multipart.
3. Auditoría, compilación y preparación de la prueba física.

Los documentos de URLs firmadas quedaron marcados como propuesta histórica y
no deben utilizarse en la integración vigente.

### Ejecutar en el celular de prueba

Con el dispositivo `ZY22H26DL8` conectado:

```powershell
cd "C:\Users\miguel.mejia\Documents\Farmacias Peruanas\11. actas_itse\smart_capture_platform\apps\mobile"

flutter run -d ZY22H26DL8 `
  --dart-define=FPS_ACTAS_BASE_URL=https://actas-itse-backend-43741751766.us-central1.run.app
```

Antes de considerar aprobada la integración debe realizarse una prueba
autorizada con un usuario de local, cuatro fotografías reales y verificación
del mismo `id` de auditoría en la sección **Actas procesadas** de ITSE.
