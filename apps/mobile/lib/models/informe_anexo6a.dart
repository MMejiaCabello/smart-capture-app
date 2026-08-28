/// Modelo de la respuesta `200` de `POST /smart-capture/upload`.
///
/// A diferencia de `/mobile/config`, este contrato SÍ está declarado en el
/// OpenAPI DEV de ITSE (`components.schemas.InformeAnexo6a`,
/// `ItemAuditoria` y `LowConfidenceField`), así que los campos aquí no son
/// una suposición: coinciden 1:1 con los nombres, tipos y nulabilidad del
/// esquema publicado en
/// `https://actas-itse-backend-43741751766.us-central1.run.app/openapi.json`.
library;

/// Ítem individual de la auditoría (una fila del Anexo 6a).
class ItemAuditoria {
  final int? pagina;
  final String? grupo;
  final String? subgrupo;
  final String? numItem;
  final String? criterio;

  /// "SI", "NO" o "N/A".
  final String? cumple;
  final String? referenciaNormativa;
  final String? tipoRegistro;
  final String? areaResponsable;

  const ItemAuditoria({
    this.pagina,
    this.grupo,
    this.subgrupo,
    this.numItem,
    this.criterio,
    this.cumple,
    this.referenciaNormativa,
    this.tipoRegistro,
    this.areaResponsable,
  });

  factory ItemAuditoria.fromJson(Map<String, dynamic> json) {
    return ItemAuditoria(
      pagina: (json['pagina'] as num?)?.toInt(),
      grupo: json['grupo'] as String?,
      subgrupo: json['subgrupo'] as String?,
      numItem: json['num_item'] as String?,
      criterio: json['criterio'] as String?,
      cumple: json['cumple'] as String?,
      referenciaNormativa: json['referencia_normativa'] as String?,
      tipoRegistro: json['tipo_registro'] as String?,
      areaResponsable: json['area_responsable'] as String?,
    );
  }
}

/// Campo que el extractor marcó con confianza baja o validación fallida.
class LowConfidenceField {
  final String field;
  final String label;
  final String? value;
  final double confidence;
  final String reason;

  const LowConfidenceField({
    required this.field,
    required this.label,
    this.value,
    required this.confidence,
    required this.reason,
  });

  factory LowConfidenceField.fromJson(Map<String, dynamic> json) {
    return LowConfidenceField(
      field: json['field'] as String? ?? '',
      label: json['label'] as String? ?? '',
      value: json['value'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      reason: json['reason'] as String? ?? '',
    );
  }
}

/// Informe completo del Anexo 6a devuelto por ITSE tras procesar el PDF.
///
/// Todos los campos son opcionales en el esquema (`anyOf: [tipo, null]`),
/// así que este modelo nunca lanza al parsear: si ITSE no llenó un campo,
/// simplemente queda en `null`. `raw` conserva el JSON completo para
/// diagnóstico seguro (sin tokens ni credenciales, ya que la respuesta no
/// los incluye).
class InformeAnexo6a {
  final String? id;
  final String? establecimiento;
  final List<ItemAuditoria> items;

  /// "CUMPLE" o "NO CUMPLE".
  final String? resultadoFinal;
  final String? fechaAuditoria;
  final String? ruc;
  final String? codigoLocal;
  final String? localNombre;
  final String? responsable;
  final String? provincia;
  final String? departamento;
  final String? distrito;
  final String? formato;
  final String? fechaInspeccion;
  final String? fechaVencimientoItse;
  final String? fechaAperturaLocal;
  final String? captureId;

  /// "web_upload" o "smart_capture_mobile".
  final String? source;
  final String? capturedAt;
  final String? deviceId;
  final String? userId;

  /// Confianza global híbrida de extracción del acta (0.0–1.0).
  final double? extractionConfidence;
  final List<LowConfidenceField> lowConfidenceFields;

  /// JSON completo de la respuesta, para diagnóstico seguro.
  final Map<String, dynamic> raw;

  const InformeAnexo6a({
    this.id,
    this.establecimiento,
    this.items = const [],
    this.resultadoFinal,
    this.fechaAuditoria,
    this.ruc,
    this.codigoLocal,
    this.localNombre,
    this.responsable,
    this.provincia,
    this.departamento,
    this.distrito,
    this.formato,
    this.fechaInspeccion,
    this.fechaVencimientoItse,
    this.fechaAperturaLocal,
    this.captureId,
    this.source,
    this.capturedAt,
    this.deviceId,
    this.userId,
    this.extractionConfidence,
    this.lowConfidenceFields = const [],
    required this.raw,
  });

  factory InformeAnexo6a.fromJson(Map<String, dynamic> json) {
    return InformeAnexo6a(
      id: json['id'] as String?,
      establecimiento: json['establecimiento'] as String?,
      items: (json['items'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(ItemAuditoria.fromJson)
              .toList() ??
          const [],
      resultadoFinal: json['resultado_final'] as String?,
      fechaAuditoria: json['fecha_auditoria'] as String?,
      ruc: json['ruc'] as String?,
      codigoLocal: json['codigo_local'] as String?,
      localNombre: json['local_nombre'] as String?,
      responsable: json['responsable'] as String?,
      provincia: json['provincia'] as String?,
      departamento: json['departamento'] as String?,
      distrito: json['distrito'] as String?,
      formato: json['formato'] as String?,
      fechaInspeccion: json['fecha_inspeccion'] as String?,
      fechaVencimientoItse: json['fecha_vencimiento_itse'] as String?,
      fechaAperturaLocal: json['fecha_apertura_local'] as String?,
      captureId: json['capture_id'] as String?,
      source: json['source'] as String?,
      capturedAt: json['captured_at'] as String?,
      deviceId: json['device_id'] as String?,
      userId: json['user_id'] as String?,
      extractionConfidence: (json['extraction_confidence'] as num?)?.toDouble(),
      lowConfidenceFields: (json['low_confidence_fields'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(LowConfidenceField.fromJson)
              .toList() ??
          const [],
      raw: json,
    );
  }
}
