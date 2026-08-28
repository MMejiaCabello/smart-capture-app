# Prompts para Claude Code en fps-web-ms-actas-itse (propuesta reemplazada)

> **No ejecutar para la integración móvil actual.** El backend ITSE ya expone
> `/mobile/config` y `/smart-capture/upload`. El flujo vigente está documentado
> en [claude-code-prompts-mobile-itse.md](claude-code-prompts-mobile-itse.md) y
> no requiere URLs firmadas ni cambios en ITSE.

Ejecutar estos prompts dentro del repositorio ITSE. No ejecutar desde el
repositorio del aplicativo móvil.

## Prompt 1: implementar el contrato

```text
Trabaja exclusivamente en este repositorio fps-web-ms-actas-itse. Primero
inspecciona su arquitectura, AGENTS.md, autenticación, configuración GCP,
cliente de Google Cloud Storage, persistencia y flujo existente de
procesamiento OCR/IA. Preserva el comportamiento actual y no inventes un
segundo pipeline de procesamiento.

Objetivo: agregar el contrato para que el aplicativo móvil solicite URLs V4
firmadas, suba directamente cuatro fotos privadas a GCS y confirme el lote
para que ITSE dispare su procesamiento existente.

Implementa estos endpoints autenticados:

1) POST /api/v1/mobile/actas/upload-sessions
Headers: Authorization: Bearer <JWT>, Content-Type: application/json y
X-Idempotency-Key: <client_document_id>.

Request:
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

Debe exigir exactamente cuatro páginas, numeradas 1..4 sin duplicados;
content-type image/jpeg, image/png o image/webp; tamaño mayor que cero y
máximo 10 MiB por página. Valida que el usuario JWT tenga acceso a store_id.

Genera nombres de objeto controlados por el servidor, nunca usando rutas del
cliente, bajo:
actas_itse/{document_id}/pagina_{page_number}.{extension}

Genera URLs V4 firmadas PUT con expiración de 15 minutos y Content-Type
firmado. El bucket debe permanecer privado. Persiste una sesión con estado
created, usuario, local, metadata esperada, objetos, expiración y clave de
idempotencia.

Respuesta 201:
{
  "upload_id": "uuid",
  "document_id": "ITSE-2026-000123",
  "expires_at": "2026-08-17T15:20:00Z",
  "uploads": [
    {
      "page_number": 1,
      "upload_url": "https://storage.googleapis.com/...",
      "method": "PUT",
      "object_name": "actas_itse/ITSE-2026-000123/pagina_1.jpg",
      "headers": {"Content-Type": "image/jpeg"}
    }
  ]
}

Repetir el request con la misma combinación usuario +
X-Idempotency-Key debe devolver la misma sesión mientras sea reutilizable y
nunca crear documentos duplicados.

2) POST /api/v1/mobile/actas/upload-sessions/{upload_id}/complete
Request:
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

Busca la sesión y verifica propiedad/autorización. No confíes solamente en
el body: consulta metadata/HEAD de cada objeto en GCS y verifica existencia,
nombre exacto, tamaño permitido y Content-Type esperado. Rechaza objetos
faltantes o diferentes. Cuando los cuatro sean válidos, cambia el estado de
forma atómica y encola/invoca UNA sola vez el pipeline OCR/IA que ya existe en
este repositorio. No proceses dentro del request si el pipeline soporta cola.

Respuesta 202:
{
  "status": "processing",
  "task_id": "uuid-job",
  "document_id": "ITSE-2026-000123",
  "message": "Acta recibida para procesamiento."
}

La confirmación debe ser idempotente: si ya existe task_id, devuelve la misma
tarea sin duplicar OCR. Usa errores JSON consistentes con detail/message para
400, 401, 403, 404, 409, 413, 422 y 500.

Configuración: reutiliza las variables GCS existentes. Si faltan, agrega
variables documentadas para bucket, prefijo, expiración y límite de tamaño.
No agregues claves privadas al repositorio. En Cloud Run usa la service
account/ADC. Documenta permisos mínimos necesarios para firmar URLs y operar
objetos.

Pruebas obligatorias, sin acceder a GCS real:
- sesión exitosa y cuatro URLs;
- JWT ausente/inválido y usuario sin acceso al local;
- menos/más de cuatro páginas, duplicados, MIME y tamaño inválidos;
- idempotencia de crear sesión;
- complete con cuatro objetos válidos;
- complete con objeto faltante, nombre/tamaño/MIME diferente;
- complete repetido no duplica el job;
- fallo al encolar deja estado recuperable y permite reintento seguro.

Al terminar ejecuta formatter, linter y suite de pruebas del repositorio.
Entrega resumen de archivos modificados, variables de entorno, migraciones,
comandos ejecutados y ejemplos curl redactando URLs firmadas y secretos.
No despliegues ni cambies recursos GCP sin autorización explícita.
```

## Prompt 2: auditar y preparar la prueba integrada

```text
Revisa la implementación del contrato mobile upload-sessions de este
repositorio como una auditoría de producción. No cambies el contrato esperado
por el cliente Flutter.

Contrato que debe permanecer compatible:
- POST /api/v1/mobile/actas/upload-sessions
- PUT directo a cada upload_url con los headers devueltos
- POST /api/v1/mobile/actas/upload-sessions/{upload_id}/complete
- campos y respuestas definidos en docs/itse-mobile-gcs-contract.md del
  repositorio smart_capture_platform.

Comprueba seguridad (JWT y acceso por local), bucket privado, URLs V4 de 15
minutos, nombres de objeto controlados por servidor, Content-Type firmado,
límite 10 MiB, verificación real de cuatro objetos antes del job,
idempotencia concurrente y ausencia de secretos en logs/respuestas.

Ejecuta pruebas unitarias y de integración usando emuladores/mocks. Si existe
un ambiente dev ya autorizado, prepara pero no ejecutes sin permiso una prueba
smoke con cuatro imágenes y entrega:
1. variables de entorno requeridas;
2. roles IAM exactos de la service account;
3. comandos curl para crear sesión y completar;
4. cómo verificar los objetos en GCS y el job OCR;
5. rollback de cambios de configuración;
6. riesgos o bloqueos restantes.

Corrige solamente defectos dentro del alcance del contrato. No redespliegues,
no cambies datos reales y no hagas público el bucket.
```
