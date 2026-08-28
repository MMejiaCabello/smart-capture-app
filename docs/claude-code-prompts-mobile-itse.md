# Prompts para actualizar Smart Capture Mobile e integrarlo con ITSE

Estos prompts deben ejecutarse **en orden**, dentro del repositorio
`smart_capture_platform`. Trabajan solamente sobre `apps/mobile` y su
documentación. No autorizan cambios ni despliegues en el backend ITSE.

Backend DEV actualmente publicado:

```text
https://actas-itse-backend-43741751766.us-central1.run.app
```

Contrato existente que debe consumirse, sin sustituirlo por URLs firmadas:

```text
POST /auth/login
GET  /mobile/config
POST /smart-capture/upload
```

## Prompt 1: local asignado desde ITSE

```text
Trabaja exclusivamente en el repositorio smart_capture_platform y limita los
cambios a apps/mobile, sus pruebas y la documentación relacionada. No cambies
services/api, no modifiques fps-web-ms-actas-itse, no despliegues servicios y
no alteres recursos de Google Cloud.

Antes de editar:
1. Lee cualquier AGENTS.md aplicable.
2. Revisa git status y git diff; conserva todos los cambios existentes del
   usuario.
3. Inspecciona el login, Local, SharedPreferences, HomeScreen, SetupScreen,
   constants.dart y las pruebas actuales.
4. Toma como contrato autoritativo el OpenAPI DEV de:
   https://actas-itse-backend-43741751766.us-central1.run.app/openapi.json

Objetivo: el local del operador debe provenir de la asignación realizada por
el administrador en ITSE. El archivo assets/data/locales.json no debe ser la
fuente de verdad durante el login.

Implementa este flujo:
1. POST {FPS_ACTAS_BASE_URL}/auth/login con las credenciales actuales.
2. Guarda temporalmente el access_token solamente después de validar la
   respuesta; no lo escribas en logs.
3. GET {FPS_ACTAS_BASE_URL}/mobile/config con:
   Authorization: Bearer <access_token>
   Accept: application/json
4. Parsea en un modelo tipado la configuración y el local asignado: RUC,
   codigo_local, local_nombre, responsable, provincia, departamento, distrito,
   formato, fecha_vencimiento_itse y cualquier identificador de usuario que el
   endpoint realmente devuelva.
5. No inventes silenciosamente la estructura de /mobile/config. Si OpenAPI no
   declara el esquema, inspecciona el código cliente existente y agrega una
   prueba/fixture explícita del JSON esperado. Permite aliases controlados para
   snake_case y las claves mayúsculas heredadas, pero falla con un mensaje útil
   si faltan codigo_local o local_nombre.
6. Si ITSE responde que no hay local asignado, bloquea el acceso y muestra:
   "Tu cuenta no tiene un local asignado. Contacta al administrador de ITSE."
7. La primera vez, muestra una pantalla de confirmación de solo lectura con el
   local asignado. El usuario confirma una sola vez; no debe poder escoger otro
   local de la lista general.
8. Guarda en SharedPreferences la configuración confirmada y una clave estable
   que permita detectar si ITSE cambió la asignación.
9. En los siguientes arranques, conserva la experiencia rápida pero valida
   /mobile/config con el token vigente. Si el local no cambió, entra a Home. Si
   cambió, solicita una nueva confirmación. Si el token expiró, vuelve al login.
10. Logout debe eliminar token, usuario, configuración y confirmación.
11. Mantén FPS_ACTAS_BASE_URL configurable con --dart-define y sin slash final.

Requisitos de calidad:
- Centraliza las llamadas y el manejo 401/403/404/422/5xx en un servicio; no
  dejes HTTP disperso en widgets.
- No muestres tokens, contraseñas ni respuestas sensibles.
- No uses assets/data/locales.json como fallback silencioso. Puede mantenerse
  únicamente si otra pantalla de demostración todavía lo requiere.
- Conserva compatibilidad con Android y el flujo de cámara existente.

Pruebas mínimas con clientes HTTP simulados:
- login correcto seguido de /mobile/config correcto;
- Authorization Bearer enviado;
- local sin asignación;
- token vencido;
- respuesta mal formada;
- primera confirmación;
- misma asignación reutiliza confirmación;
- asignación cambiada solicita confirmación otra vez;
- logout limpia toda la sesión.

Ejecuta dart format, flutter analyze y flutter test. No corrijas advertencias
históricas fuera del alcance. Entrega un resumen de archivos modificados,
contrato JSON utilizado, pruebas ejecutadas y bloqueos reales.
```

## Prompt 2: cuatro fotos, un PDF y una carga a ITSE

Ejecuta este prompt después de que el Prompt 1 termine y sus pruebas pasen.

```text
Continúa en smart_capture_platform sobre los cambios ya realizados por el
Prompt 1. Limita los cambios a apps/mobile, sus pruebas y documentación. No
toques ni despliegues el backend ITSE ni services/api. Conserva cambios del
usuario y revisa el diff antes de editar.

Objetivo funcional: las cuatro fotos capturadas representan UNA sola acta
ITSE. El móvil debe convertirlas, en orden 1..4, en un único PDF y enviar una
sola petición multipart al endpoint ITSE ya desplegado:

POST {FPS_ACTAS_BASE_URL}/smart-capture/upload
Authorization: Bearer <access_token>
Content-Type: multipart/form-data (deja que la librería genere el boundary)

No uses el flujo upload-sessions ni URLs firmadas. El móvil no debe contener
credenciales GCS. ITSE es responsable de almacenar en GCS, procesar el acta y
publicarla en "Actas procesadas".

Implementa:
1. Exige exactamente cuatro CapturedPage aprobadas, con page_number 1,2,3,4,
   sin duplicados, archivos existentes y tamaño válido.
2. Ordena siempre por page_number, nunca por el orden accidental de la lista.
3. Agrega una dependencia Flutter mantenida para crear PDF (por ejemplo pdf),
   compatible con las versiones actuales del proyecto.
4. Genera un PDF temporal de cuatro páginas, una fotografía por página,
   respetando orientación y proporción, sin recortar contenido del acta.
5. Controla memoria y tamaño: decodifica/procesa una imagen a la vez, corrige
   orientación cuando sea necesario y reduce dimensiones/calidad solamente si
   evita cargas excesivas sin volver ilegible el texto. Documenta los límites.
6. Nombre del archivo:
   acta_itse_{codigo_local}_{capture_id}.pdf
7. Genera capture_id una vez por acta y reutilízalo en reintentos. No generes
   un ID nuevo después de timeout porque podría duplicar auditorías.
8. Envía un solo archivo multipart en el campo file y estos campos usando los
   valores autoritativos de /mobile/config:
   - ruc
   - codigo_local
   - local_nombre
   - responsable
   - provincia
   - departamento
   - distrito
   - formato
   - fecha_vencimiento_itse
   - capture_id
   - captured_at en UTC ISO 8601
   - device_id si está disponible de forma estable y segura
   - user_id si lo entrega la sesión/configuración
9. No envíes Content-Type application/json globalmente. Para multipart, deja
   que http.MultipartRequest establezca el boundary. El archivo debe declarar
   application/pdf.
10. Usa el token de SharedPreferences en Authorization Bearer.
11. Configura un timeout apropiado para la auditoría síncrona y diferencia
    claramente timeout, falta de red, 401, 403, 413, 422 y 5xx.
12. Muestra progreso por etapas:
    "Validando páginas", "Creando PDF", "Enviando a ITSE" y
    "Procesando acta". No anuncies éxito hasta recibir HTTP 2xx y una respuesta
    válida.
13. Parsea la respuesta InformeAnexo6a. Como mínimo conserva id,
    resultado_final, establecimiento, fecha_auditoria, extraction_confidence,
    low_confidence_fields, source y el JSON completo para diagnóstico seguro.
14. En éxito, muestra el ID de auditoría y resultado, registra el documento en
    el historial local y explica que aparecerá en "Actas procesadas".
15. En error, conserva las cuatro fotos y capture_id para reintentar. Elimina
    el PDF temporal cuando ya no sea necesario, sin borrar las capturas antes
    de confirmar éxito.
16. Elimina o reemplaza el cliente upload-sessions, constantes, modelos y
    pruebas que hayan quedado obsoletos; no mantengas dos flujos activos.

Pruebas mínimas:
- rechaza menos/más de cuatro páginas y numeración duplicada;
- genera un PDF válido de cuatro páginas en orden;
- hace exactamente un POST a /smart-capture/upload;
- multipart contiene un file application/pdf y todos los metadatos;
- incluye Bearer token y no incluye credenciales GCS;
- respuesta InformeAnexo6a se interpreta correctamente;
- 401, 403, 413, 422, timeout y 500 producen mensajes accionables;
- retry conserva capture_id;
- las fotos no se borran al fallar;
- prueba de widget para progreso, éxito y error.

Ejecuta dart format, flutter analyze, flutter test y flutter build apk --debug
con:
--dart-define=FPS_ACTAS_BASE_URL=https://actas-itse-backend-43741751766.us-central1.run.app

No instales el APK ni llames al endpoint real sin autorización porque una carga
real puede crear una auditoría. Entrega resumen, pruebas, ruta del APK y riesgos
restantes.
```

## Prompt 3: auditoría y prueba en el celular

Ejecuta este prompt solamente después de completar los dos anteriores.

```text
Audita el aplicativo móvil actualizado sin modificar ITSE ni desplegar nada.
Revisa el diff completo y verifica que el flujo final sea exactamente:

auth/login -> mobile/config -> confirmación del local asignado -> captura de
4 páginas -> PDF único -> POST multipart /smart-capture/upload -> respuesta
InformeAnexo6a -> visualización posterior en Actas procesadas.

Comprueba especialmente:
- ninguna credencial GCS dentro del código o APK;
- ninguna referencia activa a upload-sessions o URLs firmadas;
- el local siempre proviene de ITSE y no de locales.json;
- usuario no puede alterar codigo_local desde la UI;
- las cuatro páginas forman un único PDF y una única petición;
- token Bearer, MIME application/pdf y metadata correctos;
- capture_id estable en reintentos;
- fotos preservadas ante fallos;
- mensajes claros y ausencia de secretos en logs.

Ejecuta formatter, analyzer, suite completa y build debug. Luego prepara, sin
ejecutar una carga real, el comando para el equipo ZY22H26DL8:

flutter run -d ZY22H26DL8 \
  --dart-define=FPS_ACTAS_BASE_URL=https://actas-itse-backend-43741751766.us-central1.run.app

Entrega una lista corta de pasos manuales para probar: login, confirmación del
local, cuatro fotos, revisión, envío, ID recibido y verificación en "Actas
procesadas". Señala cualquier bloqueo; no declares el flujo end-to-end aprobado
sin efectuar y verificar una carga real autorizada.
```

