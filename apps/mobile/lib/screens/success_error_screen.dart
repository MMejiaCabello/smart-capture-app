/// Pantalla de resultado (éxito o error).
///
/// Esta pantalla muestra el resultado final del proceso de envío,
/// ya sea exitoso o con error, con opciones para continuar.
library;

import 'package:flutter/material.dart';
import '../models/document.dart';
import '../models/ocr_result.dart';
import '../utils/constants.dart';
import 'home_screen.dart';
import 'summary_submit_screen.dart';

/// Pantalla de resultado de envío
class SuccessErrorScreen extends StatelessWidget {
  /// Indica si el envío fue exitoso
  final bool isSuccess;

  /// Documento enviado (si fue exitoso)
  final Document? document;

  /// Resultado del servicio OCR/IA
  final OcrResult? ocrResult;

  /// Mensaje de error (si hubo error)
  final String? errorMessage;

  const SuccessErrorScreen({
    super.key,
    required this.isSuccess,
    this.document,
    this.ocrResult,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Prevenir navegación hacia atrás
      onWillPop: () async => false,
      child: Scaffold(
        body: SafeArea(
          child:
              isSuccess ? _buildSuccessView(context) : _buildErrorView(context),
        ),
      ),
    );
  }

  // ===========================================================================
  // VISTA DE ÉXITO
  // ===========================================================================

  /// Construye la vista de éxito
  Widget _buildSuccessView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icono de éxito animado
          _AnimatedSuccessIcon(),

          const SizedBox(height: AppDimensions.paddingXL),

          // Título
          const Text(
            AppStrings.successTitle,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeTitle,
              fontWeight: FontWeight.bold,
              color: AppColors.success,
            ),
          ),

          const SizedBox(height: AppDimensions.paddingM),

          // Mensaje
          const Text(
            AppStrings.msgDocumentSubmitted,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeL,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: AppDimensions.paddingXL),

          // Detalles del documento enviado
          if (document != null) ...[
            _buildSuccessDetails(),
            const SizedBox(height: AppDimensions.paddingL),
          ],

          // Resultado del servicio OCR/IA
          if (ocrResult != null) ...[
            _buildOcrResultCard(ocrResult!),
            const SizedBox(height: AppDimensions.paddingL),
          ],

          // Espacio flexible
          const Spacer(),

          // Botones de acción
          _buildSuccessButtons(context),
        ],
      ),
    );
  }

  /// Construye los detalles del documento exitoso
  Widget _buildSuccessDetails() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(
          color: AppColors.success.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          _buildDetailRow(
            icon: Icons.store,
            label: 'Tienda',
            value: document!.storeName,
          ),
          const SizedBox(height: AppDimensions.paddingS),
          _buildDetailRow(
            icon: Icons.photo_library,
            label: 'Páginas',
            value: '${document!.pageCount}',
          ),
          const SizedBox(height: AppDimensions.paddingS),
          _buildDetailRow(
            icon: Icons.access_time,
            label: 'Enviado',
            value: _formatDate(document!.updatedAt),
          ),
        ],
      ),
    );
  }

  /// Muestra el resultado de la auditoría (InformeAnexo6a) en un card.
  Widget _buildOcrResultCard(OcrResult result) {
    final taskLabel =
        result.taskId != null ? 'ID de auditoría: ${result.taskId}' : null;
    final confidenceLabel = result.confidence != null
        ? 'Confianza: ${(result.confidence! * 100).toStringAsFixed(0)}%'
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.document_scanner_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: AppDimensions.paddingS),
              const Text(
                'Resultado de la auditoría ITSE',
                style: TextStyle(
                  fontSize: AppDimensions.fontSizeM,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (taskLabel != null) ...[
            const SizedBox(height: AppDimensions.paddingS),
            Text(
              taskLabel,
              style: const TextStyle(
                fontSize: AppDimensions.fontSizeS,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (confidenceLabel != null) ...[
            const SizedBox(height: 2),
            Text(
              confidenceLabel,
              style: const TextStyle(
                fontSize: AppDimensions.fontSizeS,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.paddingS),
          Text(
            result.displaySummary,
            style: const TextStyle(fontSize: AppDimensions.fontSizeS),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Esta acta aparecerá en "Actas procesadas" en unos minutos.',
                  style: TextStyle(
                    fontSize: AppDimensions.fontSizeS,
                    color: AppColors.textSecondary.withOpacity(0.9),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construye los botones de acción para éxito
  Widget _buildSuccessButtons(BuildContext context) {
    return Column(
      children: [
        // Botón principal: Nuevo documento
        SizedBox(
          width: double.infinity,
          height: AppDimensions.buttonHeight,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.add),
            label: const Text(AppStrings.btnNewDocument),
          ),
        ),

        const SizedBox(height: AppDimensions.paddingM),

        // Botón secundario: Volver al inicio
        SizedBox(
          width: double.infinity,
          height: AppDimensions.buttonHeight,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.home_outlined),
            label: const Text('Ir al Inicio'),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // VISTA DE ERROR
  // ===========================================================================

  /// Construye la vista de error
  Widget _buildErrorView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icono de error
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline,
              size: 64,
              color: AppColors.error,
            ),
          ),

          const SizedBox(height: AppDimensions.paddingXL),

          // Título
          const Text(
            AppStrings.errorTitle,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeTitle,
              fontWeight: FontWeight.bold,
              color: AppColors.error,
            ),
          ),

          const SizedBox(height: AppDimensions.paddingM),

          // Mensaje
          const Text(
            AppStrings.msgSubmitError,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeL,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: AppDimensions.paddingL),

          // Detalles del error
          if (errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(
                  color: AppColors.error.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: AppDimensions.paddingM),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: TextStyle(
                        fontSize: AppDimensions.fontSizeS,
                        color: AppColors.error.withOpacity(0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.paddingXL),
          ],

          // Espacio flexible
          const Spacer(),

          // Botones de acción
          _buildErrorButtons(context),
        ],
      ),
    );
  }

  /// Construye los botones de acción para error
  Widget _buildErrorButtons(BuildContext context) {
    return Column(
      children: [
        // Botón principal: Reintentar
        SizedBox(
          width: double.infinity,
          height: AppDimensions.buttonHeight,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.refresh),
            label: const Text(AppStrings.btnRetry),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.paddingM),

        // Botón secundario: Volver al resumen
        SizedBox(
          width: double.infinity,
          height: AppDimensions.buttonHeight,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.arrow_back),
            label: const Text('Volver al Resumen'),
          ),
        ),

        const SizedBox(height: AppDimensions.paddingM),

        // Botón terciario: Cancelar
        TextButton.icon(
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          },
          icon: const Icon(Icons.home_outlined),
          label: const Text('Ir al Inicio'),
        ),
      ],
    );
  }

  // ===========================================================================
  // UTILIDADES
  // ===========================================================================

  /// Construye una fila de detalle
  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppColors.success,
        ),
        const SizedBox(width: AppDimensions.paddingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: AppDimensions.fontSizeS,
                  color: AppColors.textSecondary.withOpacity(0.8),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: AppDimensions.fontSizeM,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Formatea una fecha
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) {
      return 'Ahora mismo';
    } else if (diff.inHours < 1) {
      return 'Hace ${diff.inMinutes} min';
    } else if (diff.inDays < 1) {
      return 'Hace ${diff.inHours} h';
    }

    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

/// Icono de éxito con animación
class _AnimatedSuccessIcon extends StatefulWidget {
  @override
  State<_AnimatedSuccessIcon> createState() => _AnimatedSuccessIconState();
}

class _AnimatedSuccessIconState extends State<_AnimatedSuccessIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.2),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 1.0),
        weight: 40,
      ),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _opacityAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 64,
                color: AppColors.success,
              ),
            ),
          ),
        );
      },
    );
  }
}
