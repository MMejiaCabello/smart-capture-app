/// Constantes de la aplicación Smart Capture Platform.
/// 
/// Este archivo contiene todas las constantes utilizadas en la aplicación
/// incluyendo colores, textos, dimensiones y configuraciones.
library;

import 'package:flutter/material.dart';

// =============================================================================
// COLORES DE LA APLICACIÓN
// =============================================================================

/// Colores principales de la aplicación
class AppColors {
  AppColors._(); // Constructor privado para evitar instanciación
  
  /// Color primario - Azul eléctrico
  static const Color primary = Color(0xFF0057FF);

  /// Color primario oscuro
  static const Color primaryDark = Color(0xFF003ECC);

  /// Color primario claro
  static const Color primaryLight = Color(0xFF4D8EFF);

  /// Color secundario/acento - Cyan tecnológico
  static const Color secondary = Color(0xFF00D4FF);

  /// Cyan tech — usado en la línea de escaneo y el marco del overlay
  static const Color techCyan = Color(0xFF00D4FF);

  /// Color de fondo principal
  static const Color background = Color(0xFFF2F4F8);

  /// Color de superficie (tarjetas, etc.)
  static const Color surface = Colors.white;

  /// Color de error
  static const Color error = Color(0xFFFF3B30);

  /// Color de éxito
  static const Color success = Color(0xFF34C759);

  /// Color de advertencia
  static const Color warning = Color(0xFFFF9F0A);

  /// Color de texto principal
  static const Color textPrimary = Color(0xFF1A1A2E);

  /// Color de texto secundario
  static const Color textSecondary = Color(0xFF6B7280);

  /// Color de texto en fondos oscuros
  static const Color textOnDark = Colors.white;

  /// Color del overlay de cámara (semi-transparente)
  static const Color cameraOverlay = Color(0xCC000000);

  /// Color del marco del documento
  static const Color documentFrame = Colors.white;

  /// Color del marco cuando está listo
  static const Color documentFrameReady = Color(0xFF34C759);

  /// Indicador de calidad positivo (verde iOS)
  static const Color qualityGood = Color(0xFF34C759);

  /// Indicador de calidad negativo (rojo iOS)
  static const Color qualityBad = Color(0xFFFF3B30);

  /// Indicador de calidad neutral (gris)
  static const Color qualityNeutral = Color(0xFF9E9E9E);
}

// =============================================================================
// TEXTOS DE LA APLICACIÓN (EN ESPAÑOL)
// =============================================================================

/// Textos utilizados en la interfaz de usuario
class AppStrings {
  AppStrings._(); // Constructor privado
  
  // Títulos de pantallas
  static const String appName = 'Smart Capture';
  static const String homeTitle = 'Mis Documentos';
  static const String createDocumentTitle = 'Nuevo Documento';
  static const String captureTitle = 'Capturar Documento';
  static const String reviewTitle = 'Revisar Páginas';
  static const String summaryTitle = 'Resumen';
  static const String successTitle = '¡Éxito!';
  static const String errorTitle = 'Error';
  
  // Botones
  static const String btnNewDocument = 'Nuevo Documento';
  static const String btnContinue = 'Continuar';
  static const String btnCapture = 'Capturar';
  static const String btnRetake = 'Volver a Capturar';
  static const String btnApprove = 'Aprobar';
  static const String btnAddPage = 'Agregar Página';
  static const String btnSubmit = 'Enviar Documento';
  static const String btnBack = 'Volver';
  static const String btnDone = 'Terminar';
  static const String btnRetry = 'Reintentar';
  static const String btnDelete = 'Eliminar';
  static const String btnCancel = 'Cancelar';
  static const String btnSave = 'Guardar';
  
  // Labels de formulario
  static const String labelStoreId = 'ID de Tienda';
  static const String labelStoreName = 'Nombre de Tienda';
  static const String labelMunicipality = 'Municipio';
  static const String labelNotes = 'Notas (opcional)';
  static const String labelPageCount = 'Páginas capturadas';
  static const String labelTotalPages = 'Total de páginas';
  
  // Hints de formulario
  static const String hintStoreId = 'Ej: TIENDA-001';
  static const String hintStoreName = 'Ej: Tienda Centro';
  static const String hintMunicipality = 'Ej: Ciudad de México';
  static const String hintNotes = 'Agrega notas adicionales...';
  
  // Validaciones
  static const String validationRequired = 'Este campo es obligatorio';
  static const String validationMinLength = 'Mínimo {0} caracteres';
  
  // Mensajes de calidad (ya definidos en GuidanceType)
  // Ver models/capture_quality.dart
  
  // Indicadores de calidad
  static const String indicatorSharpness = 'Nitidez';
  static const String indicatorTilt = 'Inclinación';
  static const String indicatorCompleteness = 'Completitud';
  
  // Estados de documento
  static const String statusDraft = 'Borrador';
  static const String statusPending = 'Pendiente';
  static const String statusReady = 'Listo';
  static const String statusSubmitted = 'Enviado';
  static const String statusError = 'Error';
  
  // Mensajes de éxito/error
  static const String msgDocumentCreated = 'Documento creado exitosamente';
  static const String msgPageCaptured = 'Página capturada';
  static const String msgDocumentSubmitted = 'Documento enviado correctamente';
  static const String msgSubmitError = 'Error al enviar el documento';
  static const String msgNoDocuments = 'No hay documentos';
  static const String msgNoPages = 'No hay páginas capturadas';
  static const String msgDeleteConfirm = '¿Eliminar esta página?';
  
  // Permisos
  static const String permissionCameraTitle = 'Permiso de Cámara';
  static const String permissionCameraMessage = 
      'Se necesita acceso a la cámara para capturar documentos';
  static const String permissionSettings = 'Abrir Configuración';
}

// =============================================================================
// DIMENSIONES Y ESTILOS
// =============================================================================

/// Dimensiones y tamaños utilizados en la aplicación
class AppDimensions {
  AppDimensions._(); // Constructor privado
  
  // Padding y márgenes
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;
  
  // Bordes redondeados
  static const double radiusS = 4.0;
  static const double radiusM = 8.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  
  // Tamaños de fuente
  static const double fontSizeS = 12.0;
  static const double fontSizeM = 14.0;
  static const double fontSizeL = 16.0;
  static const double fontSizeXL = 20.0;
  static const double fontSizeXXL = 24.0;
  static const double fontSizeTitle = 28.0;
  
  // Alturas de elementos
  static const double buttonHeight = 48.0;
  static const double inputHeight = 56.0;
  static const double appBarHeight = 56.0;
  static const double indicatorSize = 12.0;
  static const double indicatorSizeLarge = 16.0;
  
  // Marco del documento (proporción A4)
  static const double documentAspectRatio = 210 / 297; // A4
  static const double documentFrameMargin = 32.0;
  static const double documentFrameBorderWidth = 2.0;
  static const double documentFrameCornerSize = 24.0;
}

// =============================================================================
// CONFIGURACIÓN DE CÁMARA
// =============================================================================

/// Configuración de la cámara y captura
class CameraConfig {
  CameraConfig._(); // Constructor privado
  
  /// Resolución de la cámara (usar ResolutionPreset del paquete camera)
  /// Valores: low, medium, high, veryHigh, ultraHigh, max
  static const String resolution = 'high';
  
  /// Intervalo de análisis de calidad (ms)
  static const int qualityAnalysisInterval = 200;
  
  /// Umbral de nitidez aceptable
  static const double sharpnessThreshold = 0.7;
  
  /// Umbral de inclinación aceptable
  static const double tiltThreshold = 0.3;
  
  /// Umbral de completitud aceptable
  static const double completenessThreshold = 0.85;
  
  /// Umbral de confianza aceptable
  static const double confidenceThreshold = 0.6;
  
  /// Formato de imagen de salida
  static const String imageFormat = 'jpg';
  
  /// Calidad de compresión JPEG (0-100)
  static const int jpegQuality = 90;
}

// =============================================================================
// CONFIGURACIÓN DE API
// =============================================================================

/// Configuración del servicio API local (backend de este repo, si aplica)
class ApiConfig {
  ApiConfig._(); // Constructor privado

  /// URL base configurable via --dart-define=API_BASE_URL=http://...
  /// En emulador Android, 10.0.2.2 apunta al localhost del PC host.
  /// Ejemplo de uso: flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8000/api/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Timeout para peticiones (segundos)
  static const int timeoutSeconds = 30;

  /// Headers por defecto
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // Endpoints (backend local del repo — no son los de fps-web-ms-actas-itse)
  static const String endpointDocuments = '/documents';
  static const String endpointUpload = '/documents/upload';
  static const String endpointStatus = '/documents/status';
}

// =============================================================================
// CONFIGURACIÓN DEL SERVICIO EXTERNO fps-web-ms-actas-itse
// =============================================================================

/// Configuración del servicio OCR/IA externo fps-web-ms-actas-itse.
///
/// PASOS PARA COMPLETAR LA INTEGRACIÓN:
/// 1. Reemplaza los valores TODO con los datos reales del servicio.
/// 2. Para probar sin recompilar, usa --dart-define en el comando de ejecución:
///    flutter run \
///      --dart-define=FPS_ACTAS_BASE_URL=https://mi-servidor.com \
///      --dart-define=FPS_ACTAS_TOKEN=mi-token-aqui
class FpsActasConfig {
  FpsActasConfig._();

  // ---------------------------------------------------------------------------
  // TODO #1 — URL BASE
  // Reemplaza con la URL real del servicio fps-web-ms-actas-itse.
  // Ejemplo: https://fps-web-ms-actas-itse.farmaciasperuanas.pe
  // ---------------------------------------------------------------------------
  static const String baseUrl = String.fromEnvironment(
    'FPS_ACTAS_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080', // TODO: Cambiar por URL real
  );

  // ---------------------------------------------------------------------------
  // TODO #2 — ENDPOINT DE SUBIDA
  // Confirmar el path exacto del endpoint que recibe la imagen/documento.
  // Ejemplo: /api/v1/actas/upload  o  /upload  o  /process
  // ---------------------------------------------------------------------------
  static const String uploadEndpoint = '/api/v1/upload'; // TODO: Verificar path

  // ---------------------------------------------------------------------------
  // TODO #3 — MÉTODO HTTP
  // Confirmar si es POST (más común) o PUT.
  // ---------------------------------------------------------------------------
  static const String uploadMethod = 'POST'; // TODO: Verificar método

  // ---------------------------------------------------------------------------
  // TODO #4 — AUTENTICACIÓN Y HEADERS
  // Descomentar y completar según el mecanismo de auth del servicio:
  //   Bearer token:  'Authorization': 'Bearer $token'
  //   API Key:       'X-Api-Key': '<clave>'
  //   Basic Auth:    manejarlo en el request, no aquí
  // Para token configurable via --dart-define=FPS_ACTAS_TOKEN=xxx usa:
  //   static const _token = String.fromEnvironment('FPS_ACTAS_TOKEN');
  // ---------------------------------------------------------------------------
  static const Map<String, String> headers = {
    'Accept': 'application/json',
    // TODO: Agregar header de autenticación del servicio
    // 'Authorization': 'Bearer <TOKEN>',
  };

  // ---------------------------------------------------------------------------
  // TODO #5 — NOMBRE DEL CAMPO MULTIPART PARA LA IMAGEN
  // Confirmar el nombre del campo en el que el servicio espera recibir el archivo.
  // Valores comunes: 'file', 'image', 'document', 'foto', 'acta'
  // ---------------------------------------------------------------------------
  static const String imageFieldName = 'file'; // TODO: Verificar nombre de campo

  // ---------------------------------------------------------------------------
  // TODO #6 — CAMPOS ADICIONALES DEL FORMULARIO
  // Si el servicio requiere campos extra en el body multipart, agrégalos
  // directamente en FpsActasService.submitDocument() en fps_actas_service.dart.
  // Campos ya incluidos por defecto: store_id, store_name, municipality, notes.
  // ---------------------------------------------------------------------------

  /// Timeout en segundos para la subida (mayor al default porque las imágenes pesan)
  static const int timeoutSeconds = 60;

  /// Tamaño máximo de imagen por archivo (10 MB)
  // TODO: Ajustar según límite real del servicio
  static const int maxImageSizeBytes = 10 * 1024 * 1024;
}

// =============================================================================
// CONFIGURACIÓN DE ACTA ITSE (4 PÁGINAS)
// =============================================================================

/// Información de una hoja del acta ITSE
class ItseActaPageInfo {
  final int pageNumber;
  final String name;
  final String instruction;
  final List<String> keyTexts;

  const ItseActaPageInfo({
    required this.pageNumber,
    required this.name,
    required this.instruction,
    required this.keyTexts,
  });
}

/// Definición de las 4 páginas del ANEXO 6a (ITSE)
class ItseActaPages {
  ItseActaPages._();

  static const int totalPages = 4;

  static const List<ItseActaPageInfo> pages = [
    ItseActaPageInfo(
      pageNumber: 1,
      name: 'Riesgo de Incendio',
      instruction: 'Hoja con encabezado "ANEXO 6a" — riesgo de incendio e instalaciones eléctricas',
      keyTexts: ['ANEXO 6a', 'RIESGO DE INCENDIO', 'INSTALACIONES ELÉCTRICAS'],
    ),
    ItseActaPageInfo(
      pageNumber: 2,
      name: 'Riesgo de Colapso / Estructuras',
      instruction: 'Hoja con "RIESGO DE COLAPSO" — estructuras de concreto, albañilería, madera',
      keyTexts: ['RIESGO DE COLAPSO', 'Estructuras de concreto', 'OFICINAS ADMINISTRATIVAS'],
    ),
    ItseActaPageInfo(
      pageNumber: 3,
      name: 'Otros Riesgos / Observaciones',
      instruction: 'Hoja con "OTROS RIESGOS VINCULADOS" — electrocución, caídas y observaciones',
      keyTexts: ['OTROS RIESGOS VINCULADOS', 'Riesgo de Electrocución', 'OBSERVACIONES'],
    ),
    ItseActaPageInfo(
      pageNumber: 4,
      name: 'Firmas y Verificación Final',
      instruction: 'Última hoja con ítems 9–16 y firma del inspector',
      keyTexts: ['NOMBRE DEL INSPECTOR', 'FIRMA', 'DNI'],
    ),
  ];

  static ItseActaPageInfo? getPage(int pageNumber) {
    if (pageNumber < 1 || pageNumber > totalPages) return null;
    return pages[pageNumber - 1];
  }
}

// =============================================================================
// TEMA DE LA APLICACIÓN
// =============================================================================

/// Tema principal de la aplicación
class AppTheme {
  AppTheme._(); // Constructor privado
  
  /// Tema claro de la aplicación
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        background: AppColors.background,
        error: AppColors.error,
        onPrimary: AppColors.textOnDark,
        onSecondary: AppColors.textOnDark,
        onSurface: AppColors.textPrimary,
        onBackground: AppColors.textPrimary,
        onError: AppColors.textOnDark,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnDark,
        titleTextStyle: TextStyle(
          fontSize: AppDimensions.fontSizeL,
          fontWeight: FontWeight.w700,
          color: AppColors.textOnDark,
          letterSpacing: 0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnDark,
          minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
          textStyle: const TextStyle(
            fontSize: AppDimensions.fontSizeL,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
          textStyle: const TextStyle(
            fontSize: AppDimensions.fontSizeL,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontSize: AppDimensions.fontSizeL,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: const BorderSide(color: AppColors.textSecondary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingM,
          vertical: AppDimensions.paddingS,
        ),
        labelStyle: const TextStyle(
          fontSize: AppDimensions.fontSizeM,
          color: AppColors.textSecondary,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        margin: const EdgeInsets.all(AppDimensions.paddingS),
      ),
      dividerTheme: const DividerThemeData(
        space: AppDimensions.paddingM,
        thickness: 1,
        color: AppColors.textSecondary,
      ),
    );
  }
}
