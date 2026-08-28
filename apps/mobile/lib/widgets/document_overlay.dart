library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/capture_quality.dart';

class DocumentFramePainter extends CustomPainter {
  final Color frameColor;
  final double strokeWidth;
  final double cornerSize;
  final double cornerRadius;
  final double scanProgress;

  DocumentFramePainter({
    required this.frameColor,
    this.strokeWidth = AppDimensions.documentFrameBorderWidth,
    this.cornerSize = AppDimensions.documentFrameCornerSize,
    this.cornerRadius = 8.0,
    this.scanProgress = 0.5,
  });

  Rect _computeFrameRect(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxWidth = size.width - (AppDimensions.documentFrameMargin * 2);
    final maxHeight = size.height - (AppDimensions.documentFrameMargin * 4);
    final frameWidth = math.min(
      maxWidth,
      maxHeight * AppDimensions.documentAspectRatio,
    );
    final frameHeight = frameWidth / AppDimensions.documentAspectRatio;
    return Rect.fromCenter(
        center: center, width: frameWidth, height: frameHeight);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = _computeFrameRect(size);
    _drawOverlay(canvas, size, rect);
    _drawCorners(canvas, rect);
    _drawScanLine(canvas, rect);
  }

  void _drawOverlay(Canvas canvas, Size size, Rect frameRect) {
    final paint = Paint()
      ..color = const Color(0xBB000000)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(frameRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  void _drawCorners(Canvas canvas, Rect rect) {
    // Glow layer
    final glowPaint = Paint()
      ..color = frameColor.withOpacity(0.25)
      ..strokeWidth = strokeWidth + 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    _drawCornerPaths(canvas, rect, glowPaint);

    // Crisp corner brackets
    final cornerPaint = Paint()
      ..color = frameColor
      ..strokeWidth = strokeWidth + 1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    _drawCornerPaths(canvas, rect, cornerPaint);
  }

  void _drawCornerPaths(Canvas canvas, Rect rect, Paint paint) {
    final cs = cornerSize + 8;
    final path = Path()
      // Top-left
      ..moveTo(rect.left, rect.top + cs)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left + cs, rect.top)
      // Top-right
      ..moveTo(rect.right - cs, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + cs)
      // Bottom-right
      ..moveTo(rect.right, rect.bottom - cs)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.right - cs, rect.bottom)
      // Bottom-left
      ..moveTo(rect.left + cs, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.bottom - cs);

    canvas.drawPath(path, paint);
  }

  void _drawScanLine(Canvas canvas, Rect rect) {
    final lineY = rect.top + scanProgress * rect.height;

    // Outer glow
    final glowPaint = Paint()
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          frameColor.withOpacity(0.2),
          frameColor.withOpacity(0.2),
          Colors.transparent,
        ],
        stops: const [0.0, 0.15, 0.85, 1.0],
      ).createShader(Rect.fromLTWH(rect.left, lineY - 3, rect.width, 6));
    canvas.drawLine(
        Offset(rect.left, lineY), Offset(rect.right, lineY), glowPaint);

    // Core line
    final linePaint = Paint()
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          frameColor.withOpacity(0.9),
          frameColor,
          frameColor.withOpacity(0.9),
          Colors.transparent,
        ],
        stops: const [0.0, 0.1, 0.5, 0.9, 1.0],
      ).createShader(Rect.fromLTWH(rect.left, lineY - 1, rect.width, 2));
    canvas.drawLine(
        Offset(rect.left, lineY), Offset(rect.right, lineY), linePaint);
  }

  @override
  bool shouldRepaint(covariant DocumentFramePainter oldDelegate) {
    return oldDelegate.frameColor != frameColor ||
        oldDelegate.scanProgress != scanProgress ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class DocumentOverlay extends StatefulWidget {
  final CaptureQuality quality;

  const DocumentOverlay({super.key, required this.quality});

  @override
  State<DocumentOverlay> createState() => _DocumentOverlayState();
}

class _DocumentOverlayState extends State<DocumentOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _scanAnimation = CurvedAnimation(
      parent: _scanController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frameColor =
        widget.quality.canCapture ? AppColors.qualityGood : AppColors.techCyan;

    return AnimatedBuilder(
      animation: _scanAnimation,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: DocumentFramePainter(
            frameColor: frameColor,
            scanProgress: _scanAnimation.value,
          ),
        );
      },
    );
  }
}

class DocumentGuideLines extends StatelessWidget {
  const DocumentGuideLines({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final center = Offset(
          constraints.maxWidth / 2,
          constraints.maxHeight / 2,
        );
        final maxWidth =
            constraints.maxWidth - (AppDimensions.documentFrameMargin * 2);
        final maxHeight =
            constraints.maxHeight - (AppDimensions.documentFrameMargin * 4);
        final frameWidth = math.min(
          maxWidth,
          maxHeight * AppDimensions.documentAspectRatio,
        );
        final frameHeight = frameWidth / AppDimensions.documentAspectRatio;
        final rect = Rect.fromCenter(
          center: center,
          width: frameWidth,
          height: frameHeight,
        );
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _GuideLinesPainter(rect: rect),
        );
      },
    );
  }
}

class _GuideLinesPainter extends CustomPainter {
  final Rect rect;

  _GuideLinesPainter({required this.rect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    final thirdX = rect.width / 3;
    final thirdY = rect.height / 3;

    canvas.drawLine(
      Offset(rect.left + thirdX, rect.top),
      Offset(rect.left + thirdX, rect.bottom),
      paint,
    );
    canvas.drawLine(
      Offset(rect.left + thirdX * 2, rect.top),
      Offset(rect.left + thirdX * 2, rect.bottom),
      paint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + thirdY),
      Offset(rect.right, rect.top + thirdY),
      paint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + thirdY * 2),
      Offset(rect.right, rect.top + thirdY * 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
