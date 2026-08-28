/// Resultado de enviar el acta ITSE a `POST /smart-capture/upload`.
///
/// En éxito envuelve el [InformeAnexo6a] devuelto por ITSE; en error solo
/// trae un mensaje accionable para mostrar en pantalla (ver
/// [FpsActasService] en `services/fps_actas_service.dart`).
library;

import 'informe_anexo6a.dart';

class OcrResult {
  /// true si ITSE devolvió HTTP 200 con un informe válido.
  final bool success;

  /// Identificador de la auditoría (`InformeAnexo6a.id`) cuando hay éxito.
  final String? taskId;

  /// Mensaje amigable: motivo de error, o resumen en éxito.
  final String? message;

  /// Confianza global de extracción (0.0–1.0), si ITSE la incluyó.
  final double? confidence;

  /// JSON completo de la respuesta de ITSE, para diagnóstico seguro.
  final Map<String, dynamic>? rawResponse;

  /// Informe completo, tipado, cuando el envío fue exitoso.
  final InformeAnexo6a? informe;

  const OcrResult({
    required this.success,
    this.taskId,
    this.message,
    this.confidence,
    this.rawResponse,
    this.informe,
  });

  /// Crea un OcrResult de error con mensaje amigable.
  factory OcrResult.error(String message) {
    return OcrResult(success: false, message: message);
  }

  /// Crea un OcrResult de éxito a partir del informe devuelto por ITSE.
  factory OcrResult.fromInforme(InformeAnexo6a informe) {
    return OcrResult(
      success: true,
      taskId: informe.id,
      confidence: informe.extractionConfidence,
      message: _buildMessage(informe),
      rawResponse: informe.raw,
      informe: informe,
    );
  }

  static String _buildMessage(InformeAnexo6a informe) {
    final resultado = informe.resultadoFinal;
    if (informe.id != null && resultado != null) {
      return 'Auditoría ${informe.id} registrada: $resultado.';
    }
    if (resultado != null) return 'Acta procesada: $resultado.';
    return 'Acta procesada correctamente.';
  }

  /// Resumen legible para mostrar en pantalla.
  String get displaySummary {
    final result = informe;
    if (result == null) {
      if (message != null && message!.isNotEmpty) return message!;
      return success ? 'Procesado correctamente.' : 'Sin detalle de respuesta.';
    }
    final buffer = StringBuffer();
    if (result.establecimiento != null) {
      buffer.writeln('Establecimiento: ${result.establecimiento}');
    }
    if (result.resultadoFinal != null) {
      buffer.writeln('Resultado: ${result.resultadoFinal}');
    }
    if (result.lowConfidenceFields.isNotEmpty) {
      buffer.writeln(
        '${result.lowConfidenceFields.length} campo(s) requieren revisión manual.',
      );
    }
    final text = buffer.toString().trim();
    return text.isEmpty ? 'Acta procesada correctamente.' : text;
  }
}
