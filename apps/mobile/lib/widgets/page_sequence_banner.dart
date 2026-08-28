/// Widget que muestra el progreso secuencial de captura del ACTA ITSE (4 páginas).
library;

import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Barra de progreso de 4 pasos para la captura guiada del ACTA ITSE.
///
/// Muestra círculos numerados: completadas (verde ✓), actual (cyan resaltado)
/// y pendientes (gris). Debajo aparece el nombre de la página actual.
class PageSequenceBanner extends StatelessWidget {
  /// Página que se está capturando ahora (1–4).
  final int currentPage;

  const PageSequenceBanner({
    super.key,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.72),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(ItseActaPages.totalPages, (index) {
              final pageNum = index + 1;
              final isCompleted = pageNum < currentPage;
              final isCurrent = pageNum == currentPage;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepDot(
                    pageNum: pageNum,
                    isCompleted: isCompleted,
                    isCurrent: isCurrent,
                  ),
                  if (index < ItseActaPages.totalPages - 1)
                    _StepConnector(filled: isCompleted),
                ],
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(
            'Hoja $currentPage de ${ItseActaPages.totalPages}  ·  '
            '${ItseActaPages.getPage(currentPage)?.name ?? ''}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: AppDimensions.fontSizeS,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final int pageNum;
  final bool isCompleted;
  final bool isCurrent;

  const _StepDot({
    required this.pageNum,
    required this.isCompleted,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Widget child;

    if (isCompleted) {
      bg = AppColors.qualityGood;
      child = const Icon(Icons.check_rounded, color: Colors.white, size: 13);
    } else if (isCurrent) {
      bg = AppColors.techCyan;
      child = Text(
        '$pageNum',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      );
    } else {
      bg = Colors.white.withOpacity(0.25);
      child = Text(
        '$pageNum',
        style: TextStyle(
          color: Colors.white.withOpacity(0.6),
          fontSize: 11,
        ),
      );
    }

    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: isCurrent ? Border.all(color: Colors.white, width: 2) : null,
        boxShadow: isCurrent
            ? [
                BoxShadow(
                    color: AppColors.techCyan.withOpacity(0.5), blurRadius: 6)
              ]
            : null,
      ),
      child: Center(child: child),
    );
  }
}

class _StepConnector extends StatelessWidget {
  final bool filled;

  const _StepConnector({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 2,
      color: filled ? AppColors.qualityGood : Colors.white.withOpacity(0.25),
    );
  }
}

/// Tarjeta con la instrucción específica para la página actual.
class PageInstructionCard extends StatelessWidget {
  final int currentPage;

  const PageInstructionCard({super.key, required this.currentPage});

  @override
  Widget build(BuildContext context) {
    final info = ItseActaPages.getPage(currentPage);
    if (info == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingS),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.techCyan.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            info.instruction,
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppDimensions.fontSizeM,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: info.keyTexts
                .map(
                  (text) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.techCyan.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: AppColors.techCyan.withOpacity(0.45)),
                    ),
                    child: Text(
                      '"$text"',
                      style: const TextStyle(
                        color: AppColors.techCyan,
                        fontSize: AppDimensions.fontSizeS,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
