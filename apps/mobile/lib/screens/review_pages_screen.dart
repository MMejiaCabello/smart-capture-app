/// Pantalla de revisión de páginas capturadas.
///
/// Esta pantalla permite al usuario revisar las páginas capturadas,
/// aprobarlas, volver a capturar o eliminar páginas individuales.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import '../models/document.dart';
import '../utils/constants.dart';
import 'capture_screen.dart';
import 'summary_submit_screen.dart';

/// Pantalla de revisión de páginas
class ReviewPagesScreen extends StatefulWidget {
  /// Documento con las páginas a revisar
  final Document document;

  const ReviewPagesScreen({
    super.key,
    required this.document,
  });

  @override
  State<ReviewPagesScreen> createState() => _ReviewPagesScreenState();
}

class _ReviewPagesScreenState extends State<ReviewPagesScreen> {
  /// Documento actual (puede cambiar al eliminar/retomar páginas)
  late Document _document;

  /// Página actualmente seleccionada para vista previa
  int _currentPageIndex = 0;

  /// Modo de revisión (grid o detalle)
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    _document = widget.document;
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _document.pageCount >= ItseActaPages.totalPages;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isComplete
              ? '${AppStrings.reviewTitle} ✓ (${_document.pageCount}/${ItseActaPages.totalPages})'
              : '${AppStrings.reviewTitle} (${_document.pageCount}/${ItseActaPages.totalPages})',
        ),
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGridView = !_isGridView),
            tooltip: _isGridView ? 'Vista lista' : 'Vista cuadrícula',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  /// Construye el cuerpo de la pantalla
  Widget _buildBody() {
    if (_document.pages.isEmpty) {
      return _buildEmptyState();
    }

    return _isGridView ? _buildGridView() : _buildDetailView();
  }

  /// Construye el estado vacío
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: AppColors.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: AppDimensions.paddingL),
          const Text(
            AppStrings.msgNoPages,
            style: TextStyle(
              fontSize: AppDimensions.fontSizeXL,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingXL),
          ElevatedButton.icon(
            onPressed: _addMorePages,
            icon: const Icon(Icons.add_a_photo),
            label: const Text(AppStrings.btnAddPage),
          ),
        ],
      ),
    );
  }

  /// Construye la vista de cuadrícula
  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: AppDimensions.paddingM,
        mainAxisSpacing: AppDimensions.paddingM,
      ),
      itemCount: _document.pages.length,
      itemBuilder: (context, index) {
        final page = _document.pages[index];
        final pageNum = page.pageNumber > 0 ? page.pageNumber : index + 1;
        return _PageGridItem(
          page: page,
          index: pageNum,
          pageName: ItseActaPages.getPage(pageNum)?.name,
          onTap: () {
            setState(() {
              _currentPageIndex = index;
              _isGridView = false;
            });
          },
          onRetake: () => _retakePage(index),
          onDelete: () => _deletePage(index),
        );
      },
    );
  }

  /// Construye la vista de detalle
  Widget _buildDetailView() {
    final page = _document.pages[_currentPageIndex];

    return Column(
      children: [
        // Vista previa de la página
        Expanded(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Center(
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
        ),

        // Información y controles de la página
        Container(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Indicador de página con nombre de hoja
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _currentPageIndex > 0
                        ? () => setState(() => _currentPageIndex--)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hoja ${_currentPageIndex + 1} de ${_document.pageCount}',
                        style: const TextStyle(
                          fontSize: AppDimensions.fontSizeL,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (page.pageNumber > 0)
                        Text(
                          ItseActaPages.getPage(page.pageNumber)?.name ?? '',
                          style: const TextStyle(
                            fontSize: AppDimensions.fontSizeS,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    onPressed: _currentPageIndex < _document.pageCount - 1
                        ? () => setState(() => _currentPageIndex++)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),

              const SizedBox(height: AppDimensions.paddingM),

              // Acciones de la página
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.refresh,
                    label: AppStrings.btnRetake,
                    color: AppColors.warning,
                    onPressed: () => _retakePage(_currentPageIndex),
                  ),
                  _buildActionButton(
                    icon: Icons.delete_outline,
                    label: AppStrings.btnDelete,
                    color: AppColors.error,
                    onPressed: () => _deletePage(_currentPageIndex),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Construye un botón de acción
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
      ),
    );
  }

  /// Construye la barra inferior
  Widget _buildBottomBar() {
    final isComplete = _document.pageCount >= ItseActaPages.totalPages;
    final missing = ItseActaPages.totalPages - _document.pageCount;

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
            // Banner de estado del acta
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingM,
                vertical: AppDimensions.paddingS,
              ),
              decoration: BoxDecoration(
                color: isComplete
                    ? AppColors.qualityGood.withOpacity(0.12)
                    : AppColors.warning.withOpacity(0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(
                  color: isComplete
                      ? AppColors.qualityGood.withOpacity(0.5)
                      : AppColors.warning.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isComplete
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,
                    color:
                        isComplete ? AppColors.qualityGood : AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppDimensions.paddingS),
                  Expanded(
                    child: Text(
                      isComplete
                          ? 'Acta completa: ${_document.pageCount}/${ItseActaPages.totalPages} hojas'
                          : 'Faltan $missing hoja${missing > 1 ? 's' : ''} '
                              '(${_document.pageCount}/${ItseActaPages.totalPages})',
                      style: TextStyle(
                        fontSize: AppDimensions.fontSizeM,
                        fontWeight: FontWeight.w600,
                        color: isComplete
                            ? AppColors.qualityGood
                            : AppColors.warning,
                      ),
                    ),
                  ),
                  if (!isComplete)
                    TextButton.icon(
                      onPressed: _addMorePages,
                      icon: const Icon(Icons.add_a_photo, size: 16),
                      label: const Text('Agregar'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.warning,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.paddingS),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: AppDimensions.paddingM),

            // Botón continuar
            SizedBox(
              width: double.infinity,
              height: AppDimensions.buttonHeight,
              child: ElevatedButton(
                onPressed: _document.pageCount > 0 ? _continueToSummary : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isComplete ? AppColors.primary : AppColors.warning,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(isComplete
                        ? AppStrings.btnContinue
                        : 'Continuar (incompleto)'),
                    const SizedBox(width: AppDimensions.paddingS),
                    const Icon(Icons.arrow_forward),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vuelve a capturar una página
  Future<void> _retakePage(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Volver a capturar'),
        content: Text('¿Deseas volver a capturar la página ${index + 1}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.btnCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
            ),
            child: const Text(AppStrings.btnRetake),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      // Navegar a captura y esperar resultado
      final newPage = await Navigator.push<CapturedPage>(
        context,
        MaterialPageRoute(
          builder: (context) => CaptureScreen(document: _document),
        ),
      );

      if (newPage != null && mounted) {
        setState(() {
          _document = _document.replacePage(
            _document.pages[index].id,
            newPage,
          );
        });
      }
    }
  }

  /// Elimina una página
  Future<void> _deletePage(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.msgDeleteConfirm),
        content: Text('¿Estás seguro de eliminar la página ${index + 1}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.btnCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text(AppStrings.btnDelete),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _document = _document.removePage(_document.pages[index].id);

        // Ajustar índice si es necesario
        if (_currentPageIndex >= _document.pageCount &&
            _document.pageCount > 0) {
          _currentPageIndex = _document.pageCount - 1;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Página eliminada'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  /// Agrega más páginas
  void _addMorePages() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CaptureScreen(document: _document),
      ),
    ).then((_) {
      // Recargar documento al volver
      setState(() {});
    });
  }

  /// Continúa al resumen
  void _continueToSummary() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SummarySubmitScreen(document: _document),
      ),
    );
  }
}

/// Item de página en vista de cuadrícula
class _PageGridItem extends StatelessWidget {
  final CapturedPage page;
  final int index;
  final String? pageName;
  final VoidCallback onTap;
  final VoidCallback onRetake;
  final VoidCallback onDelete;

  const _PageGridItem({
    required this.page,
    required this.index,
    this.pageName,
    required this.onTap,
    required this.onRetake,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Imagen
            Image.file(
              File(page.imagePath),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Icon(
                    Icons.broken_image,
                    size: 48,
                    color: AppColors.textSecondary,
                  ),
                );
              },
            ),

            // Número de hoja
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Hoja $index',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),

            // Nombre de la sección
            if (pageName != null)
              Positioned(
                bottom: 44,
                left: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  color: Colors.black.withOpacity(0.55),
                  child: Text(
                    pageName!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            // Indicador de calidad
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: page.qualityScore >= 0.8
                      ? AppColors.qualityGood
                      : AppColors.warning,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  page.qualityScore >= 0.8 ? Icons.check : Icons.warning,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),

            // Botones de acción
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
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
                    IconButton(
                      onPressed: onRetake,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      tooltip: AppStrings.btnRetake,
                    ),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete, color: Colors.white),
                      tooltip: AppStrings.btnDelete,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
