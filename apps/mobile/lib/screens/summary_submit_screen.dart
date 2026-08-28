/// Pantalla de resumen y envío.
///
/// Esta pantalla muestra un resumen completo del documento antes de
/// enviarlo al servidor, incluyendo todos los datos y páginas capturadas.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import '../models/document.dart';
import '../services/fps_actas_service.dart';
import '../utils/constants.dart';
import 'home_screen.dart';
import 'success_error_screen.dart';

/// Pantalla de resumen antes del envío
class SummarySubmitScreen extends StatefulWidget {
  /// Documento a enviar
  final Document document;

  /// Servicio de envío, inyectable para pruebas de widget. En uso normal
  /// se crea uno con las dependencias reales (sesión de [AuthService],
  /// etc.).
  final FpsActasService? fpsService;

  const SummarySubmitScreen({
    super.key,
    required this.document,
    this.fpsService,
  });

  @override
  State<SummarySubmitScreen> createState() => _SummarySubmitScreenState();
}

class _SummarySubmitScreenState extends State<SummarySubmitScreen> {
  late final FpsActasService _fpsService =
      widget.fpsService ?? FpsActasService();

  bool _isSubmitting = false;
  String _uploadProgressMessage = '';

  /// Página seleccionada para vista previa
  int? _selectedPageIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.summaryTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  /// Construye el cuerpo de la pantalla
  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado
          _buildHeader(),

          const SizedBox(height: AppDimensions.paddingL),

          // Información del documento
          _buildDocumentInfo(),

          const SizedBox(height: AppDimensions.paddingL),

          // Vista previa de páginas
          _buildPagesPreview(),

          const SizedBox(height: AppDimensions.paddingL),

          // Resumen de calidad
          _buildQualitySummary(),

          const SizedBox(height: AppDimensions.paddingXL),
        ],
      ),
    );
  }

  /// Construye el encabezado
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_turned_in_outlined,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(width: AppDimensions.paddingM),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revisa tu documento',
                  style: TextStyle(
                    fontSize: AppDimensions.fontSizeXL,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Verifica que toda la información sea correcta antes de enviar.',
                  style: TextStyle(
                    fontSize: AppDimensions.fontSizeM,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Construye la información del documento
  Widget _buildDocumentInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Información del Documento',
              style: TextStyle(
                fontSize: AppDimensions.fontSizeL,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(height: AppDimensions.paddingL),
            _buildInfoRow(
              icon: Icons.store_outlined,
              label: AppStrings.labelStoreId,
              value: widget.document.storeId,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            _buildInfoRow(
              icon: Icons.business_outlined,
              label: AppStrings.labelStoreName,
              value: widget.document.storeName,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            _buildInfoRow(
              icon: Icons.location_on_outlined,
              label: AppStrings.labelMunicipality,
              value: widget.document.municipality,
            ),
            if (widget.document.notes.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.paddingM),
              _buildInfoRow(
                icon: Icons.notes_outlined,
                label: AppStrings.labelNotes,
                value: widget.document.notes,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Construye una fila de información
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: AppDimensions.paddingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: AppDimensions.fontSizeS,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: AppDimensions.fontSizeM,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Construye la vista previa de páginas
  Widget _buildPagesPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Páginas Capturadas',
                  style: TextStyle(
                    fontSize: AppDimensions.fontSizeL,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingM,
                    vertical: AppDimensions.paddingXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  child: Text(
                    '${widget.document.pageCount}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: AppDimensions.paddingL),

            // Lista horizontal de miniaturas
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: widget.document.pages.length,
                itemBuilder: (context, index) {
                  final page = widget.document.pages[index];
                  return Padding(
                    padding:
                        const EdgeInsets.only(right: AppDimensions.paddingS),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedPageIndex = index;
                        });
                        _showPagePreview(index);
                      },
                      child: Container(
                        width: 80,
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusS),
                          border: Border.all(
                            color: page.qualityScore >= 0.8
                                ? AppColors.qualityGood
                                : AppColors.warning,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusS - 2),
                          child: Image.file(
                            File(page.imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(Icons.broken_image);
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construye el resumen de calidad
  Widget _buildQualitySummary() {
    final avgQuality = widget.document.pages.isEmpty
        ? 0.0
        : widget.document.pages
                .map((p) => p.qualityScore)
                .reduce((a, b) => a + b) /
            widget.document.pageCount;

    final qualityColor = avgQuality >= 0.8
        ? AppColors.qualityGood
        : avgQuality >= 0.5
            ? AppColors.warning
            : AppColors.qualityBad;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Calidad de Captura',
              style: TextStyle(
                fontSize: AppDimensions.fontSizeL,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(height: AppDimensions.paddingL),
            Row(
              children: [
                // Indicador circular de calidad
                SizedBox(
                  width: 80,
                  height: 80,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: avgQuality,
                        strokeWidth: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(qualityColor),
                      ),
                      Center(
                        child: Text(
                          '${(avgQuality * 100).toInt()}%',
                          style: TextStyle(
                            fontSize: AppDimensions.fontSizeXL,
                            fontWeight: FontWeight.bold,
                            color: qualityColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: AppDimensions.paddingL),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        avgQuality >= 0.8
                            ? 'Excelente calidad'
                            : avgQuality >= 0.5
                                ? 'Calidad aceptable'
                                : 'Calidad baja',
                        style: TextStyle(
                          fontSize: AppDimensions.fontSizeL,
                          fontWeight: FontWeight.w600,
                          color: qualityColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        avgQuality >= 0.8
                            ? 'Todas las páginas tienen buena calidad.'
                            : avgQuality >= 0.5
                                ? 'Algunas páginas podrían mejorarse.'
                                : 'Se recomienda volver a capturar algunas páginas.',
                        style: const TextStyle(
                          fontSize: AppDimensions.fontSizeM,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Construye la barra inferior
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Checkbox de confirmación
            Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.paddingS),
                Expanded(
                  child: Text(
                    'Al enviar, confirmas que la información es correcta.',
                    style: TextStyle(
                      fontSize: AppDimensions.fontSizeS,
                      color: AppColors.textSecondary.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppDimensions.paddingM),

            // Botón de envío
            SizedBox(
              width: double.infinity,
              height: AppDimensions.buttonHeight,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitDocument,
                child: _isSubmitting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.paddingM),
                          Flexible(
                            child: Text(
                              _uploadProgressMessage.isEmpty
                                  ? 'Preparando...'
                                  : _uploadProgressMessage,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(AppStrings.btnSubmit),
                          SizedBox(width: AppDimensions.paddingS),
                          Icon(Icons.send),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Muestra vista previa de una página
  void _showPagePreview(int index) {
    final page = widget.document.pages[index];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(AppDimensions.paddingM),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text('Página ${index + 1}'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.file(
                  File(page.imagePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.broken_image,
                      size: 64,
                      color: AppColors.textSecondary,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Envía el documento al servicio externo fps-web-ms-actas-itse.
  Future<void> _submitDocument() async {
    setState(() {
      _isSubmitting = true;
      _uploadProgressMessage = 'Validando las 4 páginas...';
    });

    final ocrResult = await _fpsService.submitDocument(
      widget.document,
      onProgress: (progress) {
        if (!mounted) return;
        setState(() => _uploadProgressMessage = progress.message);
      },
    );

    if (!mounted) return;

    if (ocrResult.success) {
      final submittedDoc = widget.document.copyWith(
        status: DocumentStatus.submitted,
        updatedAt: DateTime.now(),
      );

      // Registrar en el historial de sesión para HomeScreen
      HomeScreen.addSubmittedDocument(submittedDoc);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => SuccessErrorScreen(
            isSuccess: true,
            document: submittedDoc,
            ocrResult: ocrResult,
          ),
        ),
        (route) => route.isFirst,
      );
    } else {
      setState(() {
        _isSubmitting = false;
        _uploadProgressMessage = '';
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SuccessErrorScreen(
            isSuccess: false,
            ocrResult: ocrResult,
            errorMessage: ocrResult.message,
          ),
        ),
      );
    }
  }
}
