/// Servicio de análisis de calidad de captura.
///
/// Este servicio proporciona análisis en tiempo real de la calidad de
/// las imágenes capturadas por la cámara, evaluando nitidez, inclinación,
/// completitud y confianza de detección.
library;

import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import '../models/capture_quality.dart';

/// Interfaz para el analizador de calidad
abstract class QualityAnalyzer {
  /// Analiza un frame de la cámara y retorna métricas de calidad
  Future<CaptureQuality> analyze(CameraImage image);
}

/// Servicio principal de captura y análisis de calidad
class CaptureService {
  // Singleton pattern
  static final CaptureService _instance = CaptureService._internal();
  factory CaptureService() => _instance;
  CaptureService._internal();

  /// Analizador de calidad actual
  QualityAnalyzer? _analyzer;

  /// Stream controller para emitir métricas de calidad
  StreamController<CaptureQuality>? _qualityController;

  /// Timer para análisis periódico
  Timer? _analysisTimer;

  /// Imagen actual de la cámara
  CameraImage? _currentImage;

  /// Indica si el servicio está activo
  bool _isActive = false;

  /// Métricas históricas
  final QualityMetrics _metrics = QualityMetrics();

  /// Inicializa el servicio con un analizador específico
  void initialize({QualityAnalyzer? analyzer}) {
    _analyzer = analyzer ?? MockQualityAnalyzer();
    _qualityController = StreamController<CaptureQuality>.broadcast();
  }

  /// Stream de métricas de calidad
  Stream<CaptureQuality>? get qualityStream => _qualityController?.stream;

  /// Métricas históricas
  QualityMetrics get metrics => _metrics;

  /// Indica si el servicio está activo
  bool get isActive => _isActive;

  /// Inicia el análisis periódico de calidad
  void startAnalysis({int intervalMs = 200}) {
    if (_isActive) return;
    if (_qualityController == null) {
      throw StateError(
          'CaptureService no inicializado. Llame a initialize() primero.');
    }

    _isActive = true;

    _analysisTimer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _performAnalysis(),
    );
  }

  /// Detiene el análisis de calidad
  void stopAnalysis() {
    _isActive = false;
    _analysisTimer?.cancel();
    _analysisTimer = null;
  }

  /// Actualiza la imagen actual de la cámara
  void updateImage(CameraImage image) {
    _currentImage = image;
  }

  /// Limpia la referencia al último frame recibido.
  ///
  /// Debe llamarse cuando se detiene el `imageStream` de la cámara (por
  /// ejemplo, justo antes de tomar una foto fija) para evitar que el
  /// análisis periódico siga evaluando un frame obsoleto mientras la
  /// sesión de cámara se reconfigura.
  void clearCurrentImage() {
    _currentImage = null;
  }

  /// Realiza un análisis de calidad
  Future<void> _performAnalysis() async {
    if (_currentImage == null || _analyzer == null) return;

    try {
      final quality = await _analyzer!.analyze(_currentImage!);
      _metrics.add(quality);
      _qualityController?.add(quality);
    } catch (e) {
      // Emitir calidad inicial en caso de error
      _qualityController?.add(CaptureQuality.initial());
    }
  }

  /// Realiza un análisis único (para captura manual)
  Future<CaptureQuality> analyzeOnce(CameraImage image) async {
    if (_analyzer == null) {
      throw StateError('CaptureService no inicializado');
    }
    return await _analyzer!.analyze(image);
  }

  /// Libera recursos
  void dispose() {
    stopAnalysis();
    _qualityController?.close();
    _qualityController = null;
  }
}

/// Implementación mock del analizador de calidad
///
/// Esta implementación simula el análisis de calidad para desarrollo
/// y pruebas. En producción, se reemplazaría con un analizador real
/// que use procesamiento de imagen o ML.
class MockQualityAnalyzer implements QualityAnalyzer {
  /// Generador de números aleatorios para simulación
  final math.Random _random = math.Random();

  /// Contador de frames para simular transiciones suaves
  int _frameCount = 0;

  /// Estado objetivo actual (para transiciones suaves)
  CaptureQuality? _targetQuality;

  /// Estado actual interpolado
  CaptureQuality _currentQuality = CaptureQuality.initial();

  @override
  Future<CaptureQuality> analyze(CameraImage image) async {
    _frameCount++;

    // Cambiar el estado objetivo cada ~3 segundos (aprox 15 frames)
    if (_frameCount % 15 == 0 || _targetQuality == null) {
      _targetQuality = _generateRandomQuality();
    }

    // Interpolar suavemente hacia el estado objetivo
    _currentQuality =
        _interpolateQuality(_currentQuality, _targetQuality!, 0.2);

    return _currentQuality;
  }

  /// Genera un estado de calidad aleatorio para simulación
  CaptureQuality _generateRandomQuality() {
    final scenarios = [
      // Escenario 1: No hay documento
      CaptureQuality(
        sharpness: 0.3 + _random.nextDouble() * 0.3,
        tilt: 0.5 + _random.nextDouble() * 0.4,
        completeness: 0.1 + _random.nextDouble() * 0.2,
        confidence: 0.1 + _random.nextDouble() * 0.2,
        hasDocument: false,
        analyzedAt: DateTime.now(),
      ),
      // Escenario 2: Documento detectado pero lejos
      CaptureQuality(
        sharpness: 0.4 + _random.nextDouble() * 0.3,
        tilt: 0.2 + _random.nextDouble() * 0.3,
        completeness: 0.3 + _random.nextDouble() * 0.3,
        confidence: 0.4 + _random.nextDouble() * 0.2,
        hasDocument: true,
        analyzedAt: DateTime.now(),
      ),
      // Escenario 3: Documento incompleto
      CaptureQuality(
        sharpness: 0.6 + _random.nextDouble() * 0.2,
        tilt: 0.1 + _random.nextDouble() * 0.2,
        completeness: 0.5 + _random.nextDouble() * 0.3,
        confidence: 0.7 + _random.nextDouble() * 0.2,
        hasDocument: true,
        analyzedAt: DateTime.now(),
      ),
      // Escenario 4: Documento inclinado
      CaptureQuality(
        sharpness: 0.7 + _random.nextDouble() * 0.2,
        tilt: 0.5 + _random.nextDouble() * 0.4,
        completeness: 0.9 + _random.nextDouble() * 0.1,
        confidence: 0.8 + _random.nextDouble() * 0.15,
        hasDocument: true,
        analyzedAt: DateTime.now(),
      ),
      // Escenario 5: Documento borroso
      CaptureQuality(
        sharpness: 0.3 + _random.nextDouble() * 0.3,
        tilt: 0.1 + _random.nextDouble() * 0.15,
        completeness: 0.9 + _random.nextDouble() * 0.08,
        confidence: 0.75 + _random.nextDouble() * 0.2,
        hasDocument: true,
        analyzedAt: DateTime.now(),
      ),
      // Escenario 6: Todo perfecto
      CaptureQuality(
        sharpness: 0.85 + _random.nextDouble() * 0.15,
        tilt: _random.nextDouble() * 0.2,
        completeness: 0.9 + _random.nextDouble() * 0.1,
        confidence: 0.85 + _random.nextDouble() * 0.15,
        hasDocument: true,
        analyzedAt: DateTime.now(),
      ),
    ];

    return scenarios[_random.nextInt(scenarios.length)];
  }

  /// Interpola entre dos estados de calidad para transiciones suaves
  CaptureQuality _interpolateQuality(
    CaptureQuality current,
    CaptureQuality target,
    double factor,
  ) {
    double lerp(double a, double b, double t) => a + (b - a) * t;

    return CaptureQuality(
      sharpness: lerp(current.sharpness, target.sharpness, factor),
      tilt: lerp(current.tilt, target.tilt, factor),
      completeness: lerp(current.completeness, target.completeness, factor),
      confidence: lerp(current.confidence, target.confidence, factor),
      hasDocument: target.confidence > 0.5, // Cambiar basado en confianza
      analyzedAt: DateTime.now(),
    );
  }
}

/// Analizador de calidad basado en reglas simples
///
/// Este analizador usa métricas básicas de procesamiento de imagen
/// para evaluar la calidad. Es una implementación más realista que
/// el mock pero aún sin ML.
class RuleBasedQualityAnalyzer implements QualityAnalyzer {
  @override
  Future<CaptureQuality> analyze(CameraImage image) async {
    // Calcular métricas básicas de la imagen
    final sharpness = _calculateSharpness(image);
    final brightness = _calculateBrightness(image);
    final variance = _calculateVariance(image);

    // Determinar si hay documento basado en varianza y brillo
    final hasDocument = variance > 1000 && brightness > 30 && brightness < 230;

    // Calcular confianza
    final confidence =
        hasDocument ? 0.6 + (variance / 10000).clamp(0.0, 0.4) : 0.0;

    // Estimar inclinación (simplificado)
    final tilt = hasDocument ? _estimateTilt(image) : 1.0;

    // Estimar completitud
    final completeness = hasDocument ? _estimateCompleteness(image) : 0.0;

    return CaptureQuality(
      sharpness: sharpness,
      tilt: tilt,
      completeness: completeness,
      confidence: confidence,
      hasDocument: hasDocument,
      analyzedAt: DateTime.now(),
    );
  }

  /// Calcula la nitidez usando varianza del Laplaciano (simplificado)
  double _calculateSharpness(CameraImage image) {
    // Implementación simplificada
    // En producción, usar OpenCV o similar
    final planes = image.planes;
    if (planes.isEmpty) return 0.0;

    final yPlane = planes[0];
    final bytes = yPlane.bytes;

    // Calcular gradientes simples
    double sumGradient = 0;
    int count = 0;

    final width = image.width;
    final height = image.height;
    final rowStride = yPlane.bytesPerRow;

    for (int y = 1; y < height - 1; y += 4) {
      for (int x = 1; x < width - 1; x += 4) {
        final idx = y * rowStride + x;
        if (idx >= bytes.length - 1) continue;

        final pixel = bytes[idx];
        final right = bytes[idx + 1];
        final bottom = bytes[math.min(idx + rowStride, bytes.length - 1)];

        final gradX = (pixel - right).abs();
        final gradY = (pixel - bottom).abs();

        sumGradient += gradX + gradY;
        count++;
      }
    }

    if (count == 0) return 0.0;

    final avgGradient = sumGradient / count;
    return (avgGradient / 50).clamp(0.0, 1.0);
  }

  /// Calcula el brillo promedio
  double _calculateBrightness(CameraImage image) {
    final planes = image.planes;
    if (planes.isEmpty) return 0.0;

    final yPlane = planes[0];
    final bytes = yPlane.bytes;

    if (bytes.isEmpty) return 0.0;

    int sum = 0;
    // Muestreo cada 10 píxeles para rendimiento
    for (int i = 0; i < bytes.length; i += 10) {
      sum += bytes[i];
    }

    return (sum / (bytes.length / 10));
  }

  /// Calcula la varianza de la imagen
  double _calculateVariance(CameraImage image) {
    final planes = image.planes;
    if (planes.isEmpty) return 0.0;

    final yPlane = planes[0];
    final bytes = yPlane.bytes;

    if (bytes.isEmpty) return 0.0;

    // Calcular media
    double sum = 0;
    int count = 0;
    for (int i = 0; i < bytes.length; i += 10) {
      sum += bytes[i];
      count++;
    }
    final mean = sum / count;

    // Calcular varianza
    double variance = 0;
    for (int i = 0; i < bytes.length; i += 10) {
      variance += (bytes[i] - mean) * (bytes[i] - mean);
    }

    return variance / count;
  }

  /// Estima la inclinación del documento
  double _estimateTilt(CameraImage image) {
    // Implementación simplificada
    // En producción, usar detección de bordes y líneas
    return 0.2; // Valor por defecto
  }

  /// Estima la completitud del documento en el marco
  double _estimateCompleteness(CameraImage image) {
    // Implementación simplificada
    // En producción, analizar bordes y esquinas
    return 0.9; // Valor por defecto
  }
}
