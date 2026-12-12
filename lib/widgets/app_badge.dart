import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/data/models/enums.dart';

enum AppTone { teal, green, amber, orange, red, neutral, peach }

/// Small rounded status label.
class AppBadge extends StatelessWidget {
  final String label;
  final AppTone tone;

  const AppBadge(this.label, {super.key, this.tone = AppTone.teal});

  /// Badge for an appointment's status.
  factory AppBadge.appointment(AppointmentStatus status) {
    final (label, tone) = switch (status) {
      AppointmentStatus.pending => ('Pending'.tr, AppTone.amber),
      AppointmentStatus.confirmed => ('Confirmed'.tr, AppTone.teal),
      AppointmentStatus.completed => ('Completed'.tr, AppTone.green),
      AppointmentStatus.cancelled => ('Cancelled'.tr, AppTone.neutral),
      AppointmentStatus.noShow => ('No show'.tr, AppTone.red),
    };
    return AppBadge(label, tone: tone);
  }

  static (Color, Color) colorsFor(AppTone tone) => switch (tone) {
    AppTone.teal => (AppColors.tint, AppColors.primary),
    AppTone.green => (AppColors.successBg, AppColors.success),
    AppTone.amber => (AppColors.warningBg, AppColors.warning),
    AppTone.orange => (AppColors.orangeBg, AppColors.orange),
    AppTone.red => (AppColors.dangerBg, AppColors.danger),
    AppTone.neutral => (AppColors.neutral, AppColors.body),
    AppTone.peach => (AppColors.peach, AppColors.ink),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colorsFor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
