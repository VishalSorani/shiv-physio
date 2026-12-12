import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

/// A schedule line: the time on the left and its content on the right.
class AppTimeRow extends StatelessWidget {
  final String time;
  final Widget child;

  const AppTimeRow({super.key, required this.time, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          padding: const EdgeInsets.only(top: 14, right: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              time,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.body,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    );
  }
}

/// A booked visit with a coloured edge showing its status.
class AppVisitRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color edgeColor;
  final Widget badge;
  final VoidCallback onTap;

  const AppVisitRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.edgeColor,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: edgeColor,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.only(left: 4),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              badge,
            ],
          ),
        ),
      ),
    );
  }
}

/// A bookable time, drawn with a dashed outline.
class AppFreeSlotRow extends StatelessWidget {
  final VoidCallback onTap;

  const AppFreeSlotRow({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: const AppDashedBorderPainter(radius: 12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppIcon(AppIcons.plus, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Free slot · add appointment'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Time the doctor has blocked, with diagonal stripes.
class AppBlockedRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const AppBlockedRow({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          painter: const _StripesPainter(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const AppIcon(AppIcons.block, size: 18, color: AppColors.body),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dashed rounded outline, used for empty places that can be filled.
class AppDashedBorderPainter extends CustomPainter {
  final double radius;

  const AppDashedBorderPainter({required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = AppColors.dashed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(AppDashedBorderPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

class _StripesPainter extends CustomPainter {
  const _StripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.neutral);
    final stripe = Paint()
      ..color = AppColors.track
      ..strokeWidth = 8;
    for (var x = -size.height; x < size.width + size.height; x += 22.6) {
      canvas.drawLine(
        Offset(x, size.height + 6),
        Offset(x + size.height + 12, -6),
        stripe,
      );
    }
  }

  @override
  bool shouldRepaint(_StripesPainter oldDelegate) => false;
}
