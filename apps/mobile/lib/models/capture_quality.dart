/// Modelo de calidad de captura para el análisis en tiempo real.
/// 
/// Este modelo contiene las métricas de calidad que determinan si una
/// imagen es apta para captura, incluyendo nitidez, inclinación y
/// completitud del documento.
library;

/// Tipos de mensajes de guía para el usuario
enum GuidanceType {
  /// No se detecta documento
  noDocument,
  
  /// Confianza baja en la detección
  lowConfidence,
  
  /// Faltan bordes del documento
  incomplete,
  
  /// Documento inclinado
  tilted,
  
  /// Imagen borrosa
  blurry,
  
  /// Todo listo para capturar
  ready,
}

/// Extensión para obtener mensajes en español
extension GuidanceTypeMessages on GuidanceType {
  /// Mensaje de guía en español para mostrar al usuario
  String get message {
    switch (this) {
      case GuidanceType.noDocument:
        return 'ubica el documento dentro del marco';
      case GuidanceType.lowConfidence:
        return 'acércate un poco';
      case GuidanceType.incomplete:
        return 'faltan bordes del documento';
      case GuidanceType.tilted:
        return 'endereza el documento';
      case GuidanceType.blurry:
        return 'la imagen está borrosa';
      case GuidanceType.ready:
        return 'listo para capturar';
    }
  }

  /// Indica si este mensaje representa un estado exitoso
  bool get isSuccess => this == GuidanceType.ready;
}

/// Modelo que representa el estado de calidad de una captura
class CaptureQuality {
  /// Nivel de nitidez (0.0 - 1.0)
  /// Valores mayores a 0.7 se consideran aceptables
  final double sharpness;
  
  /// Nivel de inclinación (0.0 - 1.0)
  /// 0.0 = perfectamente alineado, 1.0 = muy inclinado
  /// Valores menores a 0.3 se consideran aceptables
  final double tilt;
  
  /// Completitud del documento (0.0 - 1.0)
  /// Qué porcentaje del documento está visible en el marco
  /// Valores mayores a 0.85 se consideran aceptables
  final double completeness;
  
  /// Confianza en la detección del documento (0.0 - 1.0)
  /// Valores mayores a 0.6 se consideran aceptables
  final double confidence;
  
  /// Indica si se detectó un documento en la imagen
  final bool hasDocument;
  
  /// Timestamp del análisis
  final DateTime analyzedAt;

  const CaptureQuality({
    required this.sharpness,
    required this.tilt,
    required this.completeness,
    required this.confidence,
    required this.hasDocument,
    required this.analyzedAt,
  });

  /// Crea un estado de calidad inicial/vacío
  factory CaptureQuality.initial() {
    return CaptureQuality(
      sharpness: 0.0,
      tilt: 1.0,
      completeness: 0.0,
      confidence: 0.0,
      hasDocument: false,
      analyzedAt: DateTime.now(),
    );
  }

  /// Crea un estado de calidad óptimo (para pruebas)
  factory CaptureQuality.perfect() {
    return CaptureQuality(
      sharpness: 1.0,
      tilt: 0.0,
      completeness: 1.0,
      confidence: 1.0,
      hasDocument: true,
      analyzedAt: DateTime.now(),
    );
  }

  /// Verifica si la nitidez es aceptable
  bool get isSharpnessAcceptable => sharpness >= 0.7;

  /// Verifica si la inclinación es aceptable
  bool get isTiltAcceptable => tilt <= 0.3;

  /// Verifica si la completitud es aceptable
  bool get isCompletenessAcceptable => completeness >= 0.85;

  /// Verifica si la confianza es aceptable
  bool get isConfidenceAcceptable => confidence >= 0.6;

  /// Verifica si TODAS las condiciones de calidad pasan
  bool get allConditionsPass {
    return hasDocument &&
           isSharpnessAcceptable &&
           isTiltAcceptable &&
           isCompletenessAcceptable &&
           isConfidenceAcceptable;
  }

  /// Obtiene el tipo de guía basado en el estado actual
  GuidanceType get guidanceType {
    if (!hasDocument) {
      return GuidanceType.noDocument;
    }
    
    if (!isConfidenceAcceptable) {
      return GuidanceType.lowConfidence;
    }
    
    if (!isCompletenessAcceptable) {
      return GuidanceType.incomplete;
    }
    
    if (!isTiltAcceptable) {
      return GuidanceType.tilted;
    }
    
    if (!isSharpnessAcceptable) {
      return GuidanceType.blurry;
    }
    
    return GuidanceType.ready;
  }

  /// Mensaje de guía actual en español
  String get guidanceMessage => guidanceType.message;

  /// Indica si el botón de captura debe estar habilitado
  bool get canCapture => allConditionsPass;

  /// Puntuación general de calidad (0.0 - 1.0)
  double get overallScore {
    if (!hasDocument) return 0.0;
    
    return (sharpness + (1.0 - tilt) + completeness + confidence) / 4.0;
  }

  /// Crea una copia con valores modificados
  CaptureQuality copyWith({
    double? sharpness,
    double? tilt,
    double? completeness,
    double? confidence,
    bool? hasDocument,
    DateTime? analyzedAt,
  }) {
    return CaptureQuality(
      sharpness: sharpness ?? this.sharpness,
      tilt: tilt ?? this.tilt,
      completeness: completeness ?? this.completeness,
      confidence: confidence ?? this.confidence,
      hasDocument: hasDocument ?? this.hasDocument,
      analyzedAt: analyzedAt ?? this.analyzedAt,
    );
  }

  /// Convierte a formato JSON
  Map<String, dynamic> toJson() {
    return {
      'sharpness': sharpness,
      'tilt': tilt,
      'completeness': completeness,
      'confidence': confidence,
      'hasDocument': hasDocument,
      'analyzedAt': analyzedAt.toIso8601String(),
    };
  }

  /// Crea desde formato JSON
  factory CaptureQuality.fromJson(Map<String, dynamic> json) {
    return CaptureQuality(
      sharpness: (json['sharpness'] as num).toDouble(),
      tilt: (json['tilt'] as num).toDouble(),
      completeness: (json['completeness'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      hasDocument: json['hasDocument'] as bool,
      analyzedAt: DateTime.parse(json['analyzedAt'] as String),
    );
  }

  @override
  String toString() {
    return 'CaptureQuality(sharpness: ${sharpness.toStringAsFixed(2)}, '
           'tilt: ${tilt.toStringAsFixed(2)}, '
           'completeness: ${completeness.toStringAsFixed(2)}, '
           'confidence: ${confidence.toStringAsFixed(2)}, '
           'hasDocument: $hasDocument)';
  }
}

/// Clase para almacenar métricas históricas de calidad
class QualityMetrics {
  final List<CaptureQuality> _history = [];
  
  /// Agrega una métrica al historial
  void add(CaptureQuality quality) {
    _history.add(quality);
    // Mantener solo las últimas 100 mediciones
    if (_history.length > 100) {
      _history.removeAt(0);
    }
  }
  
  /// Obtiene el historial completo
  List<CaptureQuality> get history => List.unmodifiable(_history);
  
  /// Obtiene la última métrica registrada
  CaptureQuality? get last => _history.isNotEmpty ? _history.last : null;
  
  /// Calcula el promedio de nitidez
  double get averageSharpness {
    if (_history.isEmpty) return 0.0;
    return _history.map((q) => q.sharpness).reduce((a, b) => a + b) / _history.length;
  }
  
  /// Calcula el promedio de inclinación
  double get averageTilt {
    if (_history.isEmpty) return 1.0;
    return _history.map((q) => q.tilt).reduce((a, b) => a + b) / _history.length;
  }
  
  /// Limpia el historial
  void clear() => _history.clear();
  
  /// Cantidad de mediciones almacenadas
  int get count => _history.length;
}
