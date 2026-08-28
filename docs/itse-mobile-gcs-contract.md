# Contrato móvil → GCS → ITSE (propuesta reemplazada)

> **Documento histórico: no implementar para el flujo actual.** La integración
> definitiva utiliza `/mobile/config` y envía un PDF único mediante
> `/smart-capture/upload`; ITSE realiza internamente el almacenamiento en GCS y
> el procesamiento. Consulta
> [claude-code-prompts-mobile-itse.md](claude-code-prompts-mobile-itse.md).

Este documento define el contrato que consume el aplicativo móvil. La app no
contiene credenciales de Google Cloud: ITSE genera URLs V4 firmadas y temporales.

## 1. Crear sesión de carga

`POST /api/v1/mobile/actas/upload-sessions`

Headers:

```http
Authorization: Bearer <JWT>
Content-Type: application/json
X-Idempotency-Key: <client_document_id>
```

Body resumido:

```json
{
  "client_document_id": "mobile-doc-123",
  "document_type": "acta_itse",
  "store_id": "BOT-245",
  "store_name": "Inkafarma Miraflores",
  "municipality": "Miraflores",
  "notes": "",
  "captured_at": "2026-08-17T15:00:00Z",
  "pages": [
    {
      "page_number": 1,
      "file_name": "pagina_1.jpg",
      "content_type": "image/jpeg",
      "size_bytes": 1500000,
      "quality_score": 0.9,
      "captured_at": "2026-08-17T15:01:00Z"
    }
  ]
}
```

Respuesta `201`:

```json
{
  "upload_id": "uuid",
  "document_id": "ITSE-2026-000123",
  "expires_at": "2026-08-17T15:20:00Z",
  "uploads": [
    {
      "page_number": 1,
      "upload_url": "https://storage.googleapis.com/...firma...",
      "method": "PUT",
      "object_name": "actas_itse/ITSE-2026-000123/pagina_1.jpg",
      "headers": {"Content-Type": "image/jpeg"}
    }
  ]
}
```

ITSE debe validar cuatro páginas numeradas del 1 al 4, JPEG/PNG/WebP, máximo
10 MB por archivo, usuario autorizado para el local e idempotencia.

## 2. Subir a GCS

La app ejecuta un `PUT` a cada `upload_url` con los headers devueltos. La URL
debe expirar en 15 minutos. El bucket no necesita ser público.

La configuración CORS del bucket debe permitir `PUT` desde los orígenes web si
alguna vez se habilita Flutter Web. Android/iOS nativos no dependen de CORS.

## 3. Confirmar y disparar procesamiento

`POST /api/v1/mobile/actas/upload-sessions/{upload_id}/complete`

```json
{
  "client_document_id": "mobile-doc-123",
  "pages": [
    {
      "page_number": 1,
      "object_name": "actas_itse/ITSE-2026-000123/pagina_1.jpg",
      "size_bytes": 1500000
    }
  ]
}
```

Antes de responder, ITSE debe comprobar mediante metadata de GCS que existen
los cuatro objetos esperados y que su tamaño/content-type coincide. Luego debe
encolar el procesamiento existente y responder `202`:

```json
{
  "status": "processing",
  "task_id": "uuid-job",
  "document_id": "ITSE-2026-000123",
  "message": "Acta recibida para procesamiento."
}
```

Repetir `complete` debe devolver la misma tarea y no lanzar OCR duplicado.

## Ejecución del aplicativo

En un celular conectado a la misma red que el backend local:

```powershell
flutter run -d <device-id> `
  --dart-define=FPS_ACTAS_BASE_URL=http://192.168.1.50:8080
```

Contra un ambiente desplegado:

```powershell
flutter run -d <device-id> `
  --dart-define=FPS_ACTAS_BASE_URL=https://itse-backend.example.com
```

El token se toma de `auth_token`, guardado durante el login. Para una prueba
aislada puede usarse `--dart-define=FPS_ACTAS_TOKEN=<token>`.
