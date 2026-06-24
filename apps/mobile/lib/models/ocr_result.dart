/// Modelo de respuesta del servicio OCR/IA fps-web-ms-actas-itse.
library;

/// Resultado de procesamiento de una imagen por el servicio externo.
///
/// La estructura exacta depende del contrato de fps-web-ms-actas-itse.
/// Los campos marcados TODO deben ajustarse una vez confirmado el contrato.
class OcrResult {
  /// true si el servicio procesó la imagen correctamente
  final bool success;

  /// Identificador asignado por el servicio (task_id, document_id, etc.)
  // TODO: Confirmar nombre del campo ID en la respuesta real
  final String? taskId;

  /// Datos extraídos del documento (estructura libre según el servicio)
  // TODO: Tipar los campos una vez conocida la respuesta real
  final Map<String, dynamic>? extractedData;

  /// Mensaje del servicio (descripción de éxito o de error)
  final String? message;

  /// Nivel de confianza del OCR, 0.0–1.0, si el servicio lo incluye
  final double? confidence;

  /// Respuesta JSON completa tal como la devuelve el servicio
  final Map<String, dynamic>? rawResponse;

  OcrResult({
    required this.success,
    this.taskId,
    this.extractedData,
    this.message,
    this.confidence,
    this.rawResponse,
  });

  /// Crea un OcrResult de error con mensaje amigable.
  factory OcrResult.error(String message) {
    return OcrResult(success: false, message: message);
  }

  /// Parsea la respuesta JSON del servicio.
  ///
  /// TODO: Ajustar los nombres de campos al contrato real de fps-web-ms-actas-itse.
  /// Ejemplo esperado (completar con el contrato real):
  /// {
  ///   "success": true,
  ///   "task_id": "abc-123",
  ///   "data": { ... campos extraídos ... },
  ///   "message": "Procesado correctamente",
  ///   "confidence": 0.95
  /// }
  factory OcrResult.fromJson(Map<String, dynamic> json) {
    return OcrResult(
      success: _parseSuccess(json),
      // TODO: Ajustar nombres de campo según contrato real
      taskId: json['task_id'] as String? ??
          json['id'] as String? ??
          json['document_id'] as String?,
      extractedData: json['data'] as Map<String, dynamic>? ??
          json['extracted_data'] as Map<String, dynamic>? ??
          json['result'] as Map<String, dynamic>? ??
          json['ocr_result'] as Map<String, dynamic>?,
      message: json['message'] as String? ?? json['msg'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      rawResponse: json,
    );
  }

  static bool _parseSuccess(Map<String, dynamic> json) {
    final s = json['success'];
    if (s is bool) return s;
    final status = json['status'] as String?;
    if (status != null) {
      final lower = status.toLowerCase();
      return lower == 'success' || lower == 'ok' || lower == 'completed';
    }
    return false;
  }

  /// Resumen legible para mostrar en pantalla.
  String get displaySummary {
    if (extractedData != null && extractedData!.isNotEmpty) {
      final buffer = StringBuffer();
      for (final entry in extractedData!.entries.take(5)) {
        final key = entry.key.replaceAll('_', ' ');
        buffer.writeln('$key: ${entry.value}');
      }
      if (extractedData!.length > 5) {
        buffer.write('... y ${extractedData!.length - 5} campos más');
      }
      return buffer.toString().trim();
    }
    if (message != null && message!.isNotEmpty) return message!;
    return success ? 'Procesado correctamente.' : 'Sin detalle de respuesta.';
  }

  Map<String, dynamic> toJson() => {
        'success': success,
        if (taskId != null) 'task_id': taskId,
        if (extractedData != null) 'data': extractedData,
        if (message != null) 'message': message,
        if (confidence != null) 'confidence': confidence,
      };
}
