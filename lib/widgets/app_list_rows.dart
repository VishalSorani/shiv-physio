import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

/// Icon in a tinted rounded square.
class AppIconTile extends StatelessWidget {
  final AppIcons icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color background;
  final Color color;

  const AppIconTile(
    this.icon, {
    super.key,
    this.size = 44,
    this.iconSize = 22,
    this.radius = 12,
    this.background = AppColors.tint,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: AppIcon(icon, size: iconSize, color: color),
    );
  }
}

/// Settings-style row: icon, title, subtitle, chevron.
class AppMenuRow extends StatelessWidget {
  final AppIcons icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const AppMenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            AppIconTile(icon, size: 40, iconSize: 20, radius: 14),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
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
            const AppIcon(
              AppIcons.chevronRight,
              size: 20,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Label on the left, value on the right.
class AppKeyValueRow extends StatelessWidget {
  final String label;
  final String value;

  const AppKeyValueRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.body),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stacked caption + text, used for patient details.
class AppDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const AppDetailRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Column whose children are separated by hairlines.
class AppDividedColumn extends StatelessWidget {
  final List<Widget> children;

  const AppDividedColumn({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          children[i],
        ],
      ],
    );
  }
}
