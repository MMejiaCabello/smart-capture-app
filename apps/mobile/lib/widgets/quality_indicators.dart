library;

import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/capture_quality.dart';

class QualityIndicators extends StatelessWidget {
  final CaptureQuality quality;

  const QualityIndicators({super.key, required this.quality});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingL,
        vertical: AppDimensions.paddingS + 2,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A14).withOpacity(0.88),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QualityIndicator(
            icon: Icons.center_focus_strong_outlined,
            label: 'Nitidez',
            isGood: quality.isSharpnessAcceptable,
            value: quality.sharpness,
          ),
          _buildDivider(),
          _QualityIndicator(
            icon: Icons.crop_rotate_outlined,
            label: 'Alineación',
            isGood: quality.isTiltAcceptable,
            value: 1.0 - quality.tilt,
          ),
          _buildDivider(),
          _QualityIndicator(
            icon: Icons.fit_screen_outlined,
            label: 'Encuadre',
            isGood: quality.isCompletenessAcceptable,
            value: quality.completeness,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: Colors.white.withOpacity(0.1),
    );
  }
}

class _QualityIndicator extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isGood;
  final double value;

  const _QualityIndicator({
    required this.icon,
    required this.label,
    required this.isGood,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final color = isGood ? AppColors.qualityGood : AppColors.qualityBad;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            border: Border.all(color: color.withOpacity(0.35), width: 1),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.65),
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 5),
        _StrengthMeter(value: value, color: color),
      ],
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  final double value;
  final Color color;

  const _StrengthMeter({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final filled = (value.clamp(0.0, 1.0) * 5).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final isFilled = i < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? color : Colors.white.withOpacity(0.15),
            boxShadow: isFilled
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.5),
                      blurRadius: 4,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

class QualityIndicatorsCompact extends StatelessWidget {
  final CaptureQuality quality;

  const QualityIndicatorsCompact({super.key, required this.quality});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CompactIndicator(
          isGood: quality.isSharpnessAcceptable,
          tooltip: AppStrings.indicatorSharpness,
        ),
        const SizedBox(width: AppDimensions.paddingS),
        _CompactIndicator(
          isGood: quality.isTiltAcceptable,
          tooltip: AppStrings.indicatorTilt,
        ),
        const SizedBox(width: AppDimensions.paddingS),
        _CompactIndicator(
          isGood: quality.isCompletenessAcceptable,
          tooltip: AppStrings.indicatorCompleteness,
        ),
      ],
    );
  }
}

class _CompactIndicator extends StatelessWidget {
  final bool isGood;
  final String tooltip;

  const _CompactIndicator({required this.isGood, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: AppDimensions.indicatorSize,
        height: AppDimensions.indicatorSize,
        decoration: BoxDecoration(
          color: isGood ? AppColors.qualityGood : AppColors.qualityBad,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class OverallQualityStatus extends StatelessWidget {
  final CaptureQuality quality;
  final VoidCallback? onTap;

  const OverallQualityStatus({super.key, required this.quality, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isReady = quality.canCapture;
    final color = isReady ? AppColors.qualityGood : AppColors.qualityBad;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingM,
          vertical: AppDimensions.paddingS,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.9),
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isReady ? Icons.check_circle : Icons.warning,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: AppDimensions.paddingS),
            Text(
              isReady ? 'LISTO' : 'AJUSTAR',
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppDimensions.fontSizeM,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QualityProgressBar extends StatelessWidget {
  final CaptureQuality quality;

  const QualityProgressBar({super.key, required this.quality});

  @override
  Widget build(BuildContext context) {
    final overallScore = quality.overallScore;
    final color = overallScore >= 0.8
        ? AppColors.qualityGood
        : overallScore >= 0.5
            ? AppColors.warning
            : AppColors.qualityBad;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Calidad general',
              style: TextStyle(
                fontSize: AppDimensions.fontSizeS,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              '${(overallScore * 100).toInt()}%',
              style: TextStyle(
                fontSize: AppDimensions.fontSizeS,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: overallScore,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}
