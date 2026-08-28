/// Pantalla de captura - PANTALLA PRINCIPAL.
///
/// Esta es la pantalla más importante de la aplicación. Proporciona:
/// - Vista previa de la cámara en tiempo real
/// - Marco de documento superpuesto (CustomPainter)
/// - Indicadores de calidad en tiempo real (nitidez, inclinación, completitud)
/// - Mensajes de guía dinámicos en español
/// - Botón de captura condicionado a calidad
/// - Análisis de calidad en tiempo real usando streams
library;

import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/document.dart';
import '../models/capture_quality.dart';
import '../services/capture_service.dart';
import '../utils/constants.dart';
import '../widgets/document_overlay.dart';
import '../widgets/guidance_message.dart';
import '../widgets/page_sequence_banner.dart';
import '../widgets/quality_indicators.dart';
import 'review_pages_screen.dart';

/// Pantalla principal de captura de documentos
class CaptureScreen extends StatefulWidget {
  /// Documento al que se agregarán las páginas
  final Document document;

  const CaptureScreen({
    super.key,
    required this.document,
  });

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// Controlador de la cámara
  CameraController? _cameraController;

  /// Lista de cámaras disponibles
  List<CameraDescription> _cameras = [];

  /// Indica si la cámara está inicializada
  bool _isCameraInitialized = false;

  /// Indica si hay error de cámara
  String? _cameraError;

  /// Servicio de análisis de calidad
  final CaptureService _captureService = CaptureService();

  /// Estado de calidad actual
  CaptureQuality _currentQuality = CaptureQuality.initial();

  /// Suscripción al stream de calidad
  StreamSubscription<CaptureQuality>? _qualitySubscription;

  /// Indica si se está procesando una captura
  bool _isCapturing = false;

  /// Contador de páginas capturadas en esta sesión
  int _pagesCaptured = 0;

  /// Controlador para la animación de pulso del botón de captura
  late AnimationController _pulseController;

  /// Documento con las páginas acumuladas durante la sesión
  late Document _document;

  @override
  void initState() {
    super.initState();
    _document = widget.document;
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _initializeCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Manejar cambios de ciclo de vida de la app
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _captureService.stopAnalysis();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _qualitySubscription?.cancel();
    _captureService.dispose();
    _cameraController?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Inicializa la cámara
  Future<void> _initializeCamera() async {
    // En web no hay cámara nativa: activar modo simulación
    if (kIsWeb) {
      if (mounted) setState(() => _isCameraInitialized = true);
      return;
    }

    try {
      // Verificar permisos
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() {
          _cameraError = 'Permiso de cámara denegado';
        });
        return;
      }

      // Obtener cámaras disponibles
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _cameraError = 'No se encontraron cámaras';
        });
        return;
      }

      // Usar cámara trasera
      final backCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      // Crear controlador
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      // Inicializar
      await _cameraController!.initialize();

      // Configurar stream de imágenes para análisis
      await _cameraController!.startImageStream(_onCameraImage);

      // Inicializar servicio de captura
      _captureService.initialize();

      // Suscribirse a métricas de calidad
      _qualitySubscription = _captureService.qualityStream?.listen(
        (quality) {
          if (mounted) {
            setState(() {
              _currentQuality = quality;
            });
          }
        },
      );

      // Iniciar análisis
      _captureService.startAnalysis(
        intervalMs: CameraConfig.qualityAnalysisInterval,
      );

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      setState(() {
        _cameraError = 'Error al inicializar cámara: $e';
      });
    }
  }

  /// Callback cuando llega una imagen de la cámara
  void _onCameraImage(CameraImage image) {
    _captureService.updateImage(image);
  }

  /// Reactiva el stream de imágenes después de tomar una foto fija.
  ///
  /// Alternar `stopImageStream()` -> `takePicture()` -> `startImageStream()`
  /// obliga al hardware de cámara a reconfigurar dos veces la sesión de
  /// captura. En varios dispositivos Android esa reconfiguración tarda o
  /// se traba, dejando el `CameraPreview` congelado con el último frame o
  /// en negro (sin ningún error visible). Por eso: se da un pequeño margen
  /// para que la sesión anterior se libere, se aplica un timeout a
  /// `startImageStream`, y si no responde se cae a una reinicialización
  /// completa del controlador en vez de dejar la vista atascada.
  Future<void> _restartPreviewStream() async {
    if (kIsWeb || _cameraController == null) return;

    await Future.delayed(const Duration(milliseconds: 250));

    try {
      await _cameraController!
          .startImageStream(_onCameraImage)
          .timeout(const Duration(seconds: 4));
    } catch (e) {
      // La sesión de cámara no respondió a tiempo: reinicializar por
      // completo en vez de dejar la pantalla congelada/negra.
      await _reinitializeCamera();
    }
  }

  /// Reinicializa el controlador de cámara desde cero.
  ///
  /// Se usa como último recurso cuando la sesión queda en un estado
  /// inconsistente tras una captura (ver [_restartPreviewStream]). Al
  /// crear un controlador nuevo se genera una textura nueva para
  /// [CameraPreview], lo que recupera la vista previa aunque la anterior
  /// haya quedado congelada. Mientras se reinicializa, `_buildBody()`
  /// muestra el estado de carga ("Iniciando cámara...") en vez de dejar
  /// la pantalla sin ningún indicio de que algo se está resolviendo.
  Future<void> _reinitializeCamera() async {
    await _qualitySubscription?.cancel();
    _qualitySubscription = null;
    _captureService.stopAnalysis();

    await _cameraController?.dispose();
    _cameraController = null;

    if (mounted) {
      setState(() => _isCameraInitialized = false);
    }

    await _initializeCamera();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _buildBody(),
    );
  }

  /// Construye el cuerpo de la pantalla
  Widget _buildBody() {
    if (_cameraError != null) {
      return _buildErrorState();
    }

    if (!_isCameraInitialized || (!kIsWeb && _cameraController == null)) {
      return _buildLoadingState();
    }

    return _buildCameraPreview();
  }

  /// Construye el estado de carga
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
          SizedBox(height: AppDimensions.paddingM),
          Text(
            'Iniciando cámara...',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// Construye el estado de error
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: AppColors.error,
          ),
          const SizedBox(height: AppDimensions.paddingM),
          Text(
            _cameraError!,
            style: const TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.paddingM),
          ElevatedButton(
            onPressed: _initializeCamera,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  /// Construye la vista previa de la cámara con overlays
  Widget _buildCameraPreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // En web: fondo simulado. En dispositivo: cámara real.
        if (kIsWeb)
          _buildWebSimulationBackground()
        else
          CameraPreview(_cameraController!),

        DocumentOverlay(quality: _currentQuality),
        const DocumentGuideLines(),
        _buildOverlayUI(),
      ],
    );
  }

  Widget _buildWebSimulationBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0D1117),
            Color(0xFF0A0F1E),
            Color(0xFF111827),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.document_scanner_outlined,
              size: 64,
              color: AppColors.techCyan.withAlpha(30),
            ),
            const SizedBox(height: 10),
            Text(
              'SIMULACIÓN WEB',
              style: TextStyle(
                color: AppColors.techCyan.withAlpha(50),
                fontSize: 10,
                letterSpacing: 3.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Página objetivo actual (la siguiente a capturar), clamped 1–4.
  int get _targetPage =>
      (_document.pageCount + 1).clamp(1, ItseActaPages.totalPages);

  /// Construye la UI superpuesta
  Widget _buildOverlayUI() {
    final allCaptured = _document.pageCount >= ItseActaPages.totalPages;

    return SafeArea(
      child: Column(
        children: [
          // Barra superior
          _buildTopBar(),

          const SizedBox(height: AppDimensions.paddingS),

          // Banner de progreso secuencial (4 pasos)
          Center(
            child: PageSequenceBanner(
              currentPage: allCaptured ? ItseActaPages.totalPages : _targetPage,
            ),
          ),

          // Espacio flexible (área de cámara)
          const Expanded(child: SizedBox()),

          // Instrucción específica de la página actual
          if (!allCaptured) PageInstructionCard(currentPage: _targetPage),

          const SizedBox(height: AppDimensions.paddingS),

          // Indicadores de calidad
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingM,
            ),
            child: QualityIndicators(quality: _currentQuality),
          ),

          const SizedBox(height: AppDimensions.paddingM),

          // Mensaje de guía
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingM,
            ),
            child: allCaptured
                ? _buildAllCapturedBadge()
                : AnimatedGuidanceMessage(quality: _currentQuality),
          ),

          const SizedBox(height: AppDimensions.paddingL),

          // Barra inferior con controles
          _buildBottomControls(),
        ],
      ),
    );
  }

  /// Badge verde cuando las 4 hojas están capturadas
  Widget _buildAllCapturedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      decoration: BoxDecoration(
        color: AppColors.qualityGood.withOpacity(0.85),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          SizedBox(width: 6),
          Text(
            '¡Las 4 hojas del acta capturadas!',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Construye la barra superior
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          // Botón volver
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),

          const Expanded(
            child: Text(
              AppStrings.captureTitle,
              style: TextStyle(
                color: Colors.white,
                fontSize: AppDimensions.fontSizeL,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // Badge de progreso: X/4
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingM,
              vertical: AppDimensions.paddingS,
            ),
            decoration: BoxDecoration(
              color: _document.pageCount >= ItseActaPages.totalPages
                  ? AppColors.qualityGood.withOpacity(0.85)
                  : Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _document.pageCount >= ItseActaPages.totalPages
                      ? Icons.check_circle_outline
                      : Icons.photo_library_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: AppDimensions.paddingS),
                Text(
                  '${_document.pageCount}/${ItseActaPages.totalPages}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Construye los controles inferiores
  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withOpacity(0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Botón: Ver páginas capturadas
          _buildControlButton(
            icon: Icons.photo_library,
            label: 'Ver',
            onPressed: _pagesCaptured > 0 ? _reviewPages : null,
          ),

          // Botón principal: Capturar
          _buildCaptureButton(),

          // Botón: Finalizar
          _buildControlButton(
            icon: Icons.check,
            label: 'Listo',
            onPressed: _pagesCaptured > 0 ? _finishCapture : null,
          ),
        ],
      ),
    );
  }

  /// Construye un botón de control secundario
  Widget _buildControlButton({
    required IconData icon,
    required String label,
    VoidCallback? onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onPressed,
          icon: Icon(icon),
          color:
              onPressed != null ? Colors.white : Colors.white.withOpacity(0.3),
          iconSize: 28,
        ),
        Text(
          label,
          style: TextStyle(
            color: onPressed != null
                ? Colors.white
                : Colors.white.withOpacity(0.3),
            fontSize: AppDimensions.fontSizeS,
          ),
        ),
      ],
    );
  }

  /// Construye el botón principal de captura.
  /// El botón siempre está activo; la calidad es orientativa, no un bloqueo.
  Widget _buildCaptureButton() {
    final isReady = _currentQuality.canCapture;
    final isActive = !_isCapturing;

    final Color ringColor = _isCapturing
        ? Colors.white.withAlpha(80)
        : isReady
            ? AppColors.qualityGood
            : Colors.amber;

    final Color fillColor = _isCapturing
        ? Colors.white.withAlpha(60)
        : isReady
            ? AppColors.qualityGood
            : Colors.amber;

    final button = GestureDetector(
      onTap: isActive ? _captureImage : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ringColor, width: 3.5),
          color: ringColor.withAlpha(40),
          boxShadow: [
            BoxShadow(
              color: ringColor.withOpacity(0.3),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fillColor,
            ),
            child: _isCapturing
                ? const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  )
                : const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 30),
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final pulseOpacity =
            isActive && isReady ? 0.45 * (1.0 - _pulseController.value) : 0.0;
        final pulseScale = isActive ? 1.0 + _pulseController.value * 0.38 : 1.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: pulseScale,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringColor.withOpacity(pulseOpacity),
                    width: 2,
                  ),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: button,
    );
  }

  /// Captura una imagen (real en Android/iOS, simulada en web)
  Future<void> _captureImage() async {
    if (!kIsWeb &&
        (_cameraController == null ||
            !_cameraController!.value.isInitialized)) {
      return;
    }

    setState(() => _isCapturing = true);

    try {
      String imagePath;

      if (kIsWeb) {
        // Modo simulación: pequeña pausa visual y ruta ficticia
        await Future.delayed(const Duration(milliseconds: 400));
        imagePath = 'web_simulation_${DateTime.now().millisecondsSinceEpoch}';
      } else {
        await _cameraController!.stopImageStream();
        _captureService.clearCurrentImage();
        final XFile photo = await _cameraController!.takePicture();
        final directory = await getApplicationDocumentsDirectory();
        final fileName = 'page_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedPath = '${directory.path}/$fileName';
        final savedFile = await File(photo.path).copy(savedPath);
        imagePath = savedFile.path;
      }

      // Asignar el número de hoja secuencialmente
      final capturedPageNumber = _targetPage;

      final page = CapturedPage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        imagePath: imagePath,
        capturedAt: DateTime.now(),
        qualityScore: _currentQuality.overallScore,
        isApproved: true,
        pageNumber: capturedPageNumber,
      );

      if (mounted) {
        setState(() {
          _document = _document.addPage(page);
          _pagesCaptured++;
        });

        final isComplete = _document.pageCount >= ItseActaPages.totalPages;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isComplete
                ? '✓ Hoja $capturedPageNumber capturada — ¡acta completa!'
                : '✓ Hoja $capturedPageNumber de ${ItseActaPages.totalPages} capturada'),
            backgroundColor:
                isComplete ? AppColors.qualityGood : AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );

        if (isComplete) {
          // Auto-navegar a revisión al completar las 4 hojas
          if (mounted) setState(() => _isCapturing = false);
          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted) _finishCapture();
          return;
        }

        // Se mantiene _isCapturing = true (spinner en el botón) hasta que
        // la vista previa vuelve a estar lista, en vez de "soltar" la UI
        // como disponible mientras la cámara aún se reconfigura.
        if (!kIsWeb) {
          await _restartPreviewStream();
        }

        if (mounted) {
          setState(() => _isCapturing = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al capturar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        if (!kIsWeb) {
          await _restartPreviewStream();
        }
        if (mounted) {
          setState(() => _isCapturing = false);
        }
      }
    }
  }

  /// Navega a revisión de páginas
  void _reviewPages() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewPagesScreen(document: _document),
      ),
    );
  }

  /// Finaliza la captura y navega a revisión.
  /// Si faltan hojas, muestra una advertencia antes de continuar.
  void _finishCapture() {
    final missing = ItseActaPages.totalPages - _document.pageCount;

    if (missing > 0) {
      showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hojas incompletas'),
          content: Text(
            'El acta requiere ${ItseActaPages.totalPages} hojas y solo '
            'tienes ${_document.pageCount}. '
            'Faltan $missing hoja${missing > 1 ? 's' : ''}.\n\n'
            '¿Deseas continuar de todas formas?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Seguir capturando'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warning,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Continuar igual'),
            ),
          ],
        ),
      ).then((confirmed) {
        if (confirmed == true && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ReviewPagesScreen(document: _document),
            ),
          );
        }
      });
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewPagesScreen(document: _document),
      ),
    );
  }
}
