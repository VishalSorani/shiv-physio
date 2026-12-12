import 'dart:math' as math;

import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';

/// Circular progress with a label in the middle.
class AppProgressRing extends StatelessWidget {
  final double value;
  final String label;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Color labelColor;
  final double labelSize;

  const AppProgressRing({
    super.key,
    required this.value,
    required this.label,
    this.size = 60,
    this.strokeWidth = 7,
    this.color = AppColors.primary,
    this.trackColor = AppColors.tint,
    this.labelColor = AppColors.ink,
    this.labelSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: AppConstants.longAnimation,
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => CustomPaint(
        painter: _RingPainter(progress, strokeWidth, color, trackColor),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: labelSize,
              fontWeight: FontWeight.w800,
              color: labelColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.width, this.color, this.track);
  final double progress, width;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Rounded horizontal progress bar.
class AppProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;

  const AppProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.trackColor = AppColors.tint,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 8,
        color: trackColor,
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: AppConstants.longAnimation,
          curve: Curves.easeOutCubic,
          widthFactor: value.clamp(0, 1).toDouble(),
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }
}
