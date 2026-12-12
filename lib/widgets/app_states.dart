import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_buttons.dart';
import 'app_icon.dart';

/// Friendly message for an empty or failed list.
class AppEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final AppIcons icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Smaller version used inside cards and sections.
  final bool compact;

  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.clipboard,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 12 : 40,
        horizontal: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 56 : 88,
            height: compact ? 56 : 88,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.tint,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              icon,
              size: compact ? 26 : 38,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: compact ? 12 : 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            AppButton(actionLabel!, onPressed: onAction, height: 46),
          ],
        ],
      ),
    );
  }
}

/// Centered spinner for a section that is loading.
class AppLoading extends StatelessWidget {
  final double padding;

  const AppLoading({super.key, this.padding = 48});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(padding),
      child: const Center(
        child: SizedBox.square(
          dimension: 30,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
    );
  }
}
