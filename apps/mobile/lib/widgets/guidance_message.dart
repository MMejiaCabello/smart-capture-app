library;

import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/capture_quality.dart';

class GuidanceMessage extends StatelessWidget {
  final CaptureQuality quality;
  final bool compact;

  const GuidanceMessage({
    super.key,
    required this.quality,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final guidanceType = quality.guidanceType;
    final isReady = guidanceType == GuidanceType.ready;

    if (compact) {
      return _CompactGuidance(message: guidanceType.message, isReady: isReady);
    }

    return _FullGuidance(
      message: guidanceType.message,
      isReady: isReady,
      quality: quality,
    );
  }
}

class _FullGuidance extends StatelessWidget {
  final String message;
  final bool isReady;
  final CaptureQuality quality;

  const _FullGuidance({
    required this.message,
    required this.isReady,
    required this.quality,
  });

  @override
  Widget build(BuildContext context) {
    final bool noDocument = quality.guidanceType == GuidanceType.noDocument ||
        quality.guidanceType == GuidanceType.lowConfidence;

    final Color baseColor = isReady
        ? const Color(0xFF1A8A3A)
        : noDocument
            ? const Color(0xFF8A1A1A)
            : const Color(0xFF8A5C00);

    final Color glowColor = isReady
        ? AppColors.qualityGood
        : noDocument
            ? AppColors.qualityBad
            : Colors.amber;

    final IconData icon = isReady
        ? Icons.check_circle_outline_rounded
        : noDocument
            ? Icons.search_rounded
            : Icons.warning_amber_rounded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: baseColor.withOpacity(0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: glowColor.withOpacity(0.35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.25),
            blurRadius: 18,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: child,
                ),
                child: Icon(
                  icon,
                  key: ValueKey(icon),
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    message,
                    key: ValueKey(message),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          if (!isReady) ...[
            const SizedBox(height: 8),
            _QualityDetails(quality: quality),
          ],
        ],
      ),
    );
  }
}

class _CompactGuidance extends StatelessWidget {
  final String message;
  final bool isReady;

  const _CompactGuidance({required this.message, required this.isReady});

  @override
  Widget build(BuildContext context) {
    final color = isReady
        ? AppColors.qualityGood.withOpacity(0.9)
        : AppColors.qualityBad.withOpacity(0.9);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isReady ? Icons.check : Icons.info,
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: AppDimensions.paddingS),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppDimensions.fontSizeM,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityDetails extends StatelessWidget {
  final CaptureQuality quality;

  const _QualityDetails({required this.quality});

  @override
  Widget build(BuildContext context) {
    final issues = <String>[];

    if (!quality.hasDocument) {
      issues.add('Sin documento');
    } else {
      if (!quality.isSharpnessAcceptable) issues.add('Imagen borrosa');
      if (!quality.isTiltAcceptable) issues.add('Documento inclinado');
      if (!quality.isCompletenessAcceptable) issues.add('Fuera de encuadre');
      if (!quality.isConfidenceAcceptable) issues.add('Acércate más');
    }

    if (issues.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: issues.map((issue) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: Colors.white.withOpacity(0.25), width: 0.5),
          ),
          child: Text(
            issue,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class AnimatedGuidanceMessage extends StatelessWidget {
  final CaptureQuality quality;

  const AnimatedGuidanceMessage({super.key, required this.quality});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 350),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 8),
            child: child,
          ),
        );
      },
      child: GuidanceMessage(quality: quality),
    );
  }
}

class GuidancePulse extends StatelessWidget {
  final bool isActive;

  const GuidancePulse({super.key, this.isActive = true});

  @override
  Widget build(BuildContext context) {
    if (!isActive) return const SizedBox.shrink();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.5 + value * 0.5),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3 * value),
                blurRadius: 8 * value,
                spreadRadius: 2 * value,
              ),
            ],
          ),
        );
      },
    );
  }
}
